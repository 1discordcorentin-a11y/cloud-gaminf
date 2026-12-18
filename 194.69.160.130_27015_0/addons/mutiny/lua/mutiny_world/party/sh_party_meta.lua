-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/sh_party_meta.lua

local PARTY_META = {}
PARTY_META.__index = PARTY_META

AccessorFunc( PARTY_META, "id", "ID", FORCE_NUMBER )
AccessorFunc( PARTY_META, "name", "Name" )
AccessorFunc( PARTY_META, "desc", "Description", FORCE_STRING )
AccessorFunc( PARTY_META, "members", "Members" )
AccessorFunc( PARTY_META, "invites", "Invites" )
AccessorFunc( PARTY_META, "premium", "Premium", FORCE_BOOL )
AccessorFunc( PARTY_META, "joinmode", "JoinMode", FORCE_NUMBER )
AccessorFunc( PARTY_META, "ff", "FF", FORCE_NUMBERL )
AccessorFunc( PARTY_META, "password", "Password", FORCE_BOOL )
AccessorFunc( PARTY_META, "created", "Created", FORCE_NUMBER )

function PARTY_META.New( id )
	local self = setmetatable({}, PARTY_META)
	self:SetID( id )
	self:SetInvites( {
		active = {},
		history = {}
	} )
	self:SetCreated( CurTime() )
	self.Timers = {}
	self.Hooks = {}

	return self
end

function PARTY_META:IsValid()
	return PARTY.List[self:GetID()] == self
end

function PARTY_META:OnInternalInit()
	self:AddTimer( "CheckValid", 5, 0, function( s )
		if !PARTY.List[s:GetID()] then
			self:Remove( PARTY_REMOVE_INVALID )
		end
	end )

	self:AddHook( "PlayerDisconnected", function( s, p )
		local sid64 = p:IsBot() and PARTY.Funcs:BotSteamID64( p:Nick() ) or p:SteamID64()
		if s:IsMember( p ) then
			p:LeaveParty( PARTY_LEAVE_DISCONNECT )
		end
	end )

	self:OnInit()
end

function PARTY_META:OnInit()
end

function PARTY_META:AddHook( id, func )
	self.Hooks[id] = func
end

function PARTY_META:ActivateHooks()
	for k, v in pairs( self.Hooks ) do
		hook.Add( k, "PARTY." .. k .. " [" .. self:GetID() .. "]", function( ... ) return v( self, ... ) end )
	end
end

function PARTY_META:RemoveHooks()
	for k, v in pairs( self.Hooks ) do
		hook.Remove( k, "PARTY." .. k .. " [" .. self:GetID() .. "]" )
	end
end

function PARTY_META:AddTimer( id, delay, reps, func, now )
	self.Timers[id] = { delay = delay, reps = reps, func = func }

	if now then
		timer.Create( "PARTY." .. id .. " [" .. self:GetID() .. "]", delay, reps, function() func( self ) end )
	end
end

function PARTY_META:RemoveTimer( id )
	if self.Timers[id] then
		timer.Remove( "PARTY." .. id .. " [" .. self:GetID() .. "]" )
	end
end

function PARTY_META:ActivateTimers()
	for k, v in pairs( self.Timers ) do
		timer.Create( "PARTY." .. k .. " [" .. self:GetID() .. "]", v.delay, v.reps, function() v.func( self ) end )
	end
end

function PARTY_META:RemoveTimers()
	for k, v in pairs( self.Timers ) do
		timer.Remove( "PARTY." .. k .. " [" .. self:GetID() .. "]" )
	end
end

function PARTY_META:IsPublic()
	return self:GetJoinMode() == PARTY_JOINMODE_PUBLIC
end

function PARTY_META:GetOwner()
	for k, v in pairs( self:GetMembers() ) do
		if v.owner then
			return v.player
		end
	end

	return false
end

function PARTY_META:IsOfficer(player)
    for k, v in pairs(self:GetMembers()) do
        if v.officer and v.player == player then
            return true
        end
    end
    return false
end

function PARTY_META:IsOwner( p )
	return self:GetOwner() == p
end

function PARTY_META:IsMember( p )
	return table.HasValue( self:GetMembersAsPlayers(), p )
end

function PARTY_META:GetMembersAsPlayers()
	local tbl = {}
	for k, v in pairs( self:GetMembers() or {} ) do
		table.insert( tbl, v.player )
	end

	return tbl
end

function PARTY_META:IsFull()
	return PARTY.Funcs:GetFreeSlots( self ) <= 0
end

function PARTY_META:GetMaxMembers()
	return 15
end

function PARTY_META:BroadcastMessage( s )
	if CLIENT then return end

	net.Start( "PARTY.BroadcastPartyMessage" )
		net.WriteString( s )
	net.Send( self:GetMembersAsPlayers() )
end

function PARTY_META:SendMessage( p, s )
	if CLIENT then return end

	net.Start( "PARTY.BroadcastPartyMessage" )
		net.WriteString( s )
	net.Send( p )
end

function PARTY_META:CanInvite( p )
	if !IsValid( p ) then
		return false, PARTY_ERROR_INVITE_INVALID
	end

	if PARTY.Funcs:GetFreeSlots( self ) <= 0 then
		return false, PARTY_ERROR_INVITE_PARTYISFULL
	end

	if p:GetParty() then
		return false, PARTY_ERROR_INVITE_ALREADYINPARTY
	end

	local inv = self:GetInvites()
	if inv.active[p:SteamID64()] then
		return false, PARTY_ERROR_INVITE_ACTIVE
	end

	local last = inv.history[p:SteamID64()]
	if last and CurTime() - last < 120 then
		return false, PARTY_ERROR_INVITE_COOLDOWN
	end
		if p:GetNW2Bool( "PARTY.BlockInvites", false ) then

		end
	return true, nil
end

function PARTY_META:AddInvite( p, callback )
	local can, error = self:CanInvite( p )
	if !can then
		callback( false, error )
		return
	end

	self:GetInvites().active[p:SteamID64()] = CurTime()

	self:AddTimer( "PARTY.Invite - " .. self:GetID() .. " - " .. p:SteamID64(), PARTY.Config.invite_timeout, 1, function( s )
		if !IsValid( p ) then
			print("p is invalid")
			return
		end

		self:DeclineInvite( p, true )
	end, true )

	net.Start( "PARTY.Update" )
		net.WriteInt( PARTY_UPDATE_INVITES, 32 )
		net.WriteTable( {
			id = self:GetID(),
			invites = self:GetInvites()
		})
	net.Send( self:GetMembersAsPlayers() )

	self:BroadcastMessage( p:Nick() .. " has been invited to the party." )

	callback( true, nil )
end

function PARTY_META:CanJoin( p, password )
    if !IsValid( p ) then
        return false, PARTY_ERROR_JOIN_INVALID
    end

    if p:GetParty() then
        return false, PARTY_ERROR_JOIN_ALREADYINPARTY
    end

    if self:GetJoinMode() == PARTY_JOINMODE_INVITE then
        local hasInvite = self:GetInvites().active[p:SteamID64()] != nil

        if !hasInvite then
            local hasPassword = PARTY_PASSWORDS[self:GetID()] != nil
            if hasPassword then
                if password != PARTY_PASSWORDS[self:GetID()] then
                    return false, PARTY_ERROR_JOIN_NOINVITE
                end
            else
                return false, PARTY_ERROR_JOIN_NOINVITE
            end
        end
    end

    local max = self:GetMaxMembers()
    if table.Count( self:GetMembers() ) >= max then
        return false, PARTY_ERROR_JOIN_MAXMEMBERS
    end

    return true, nil
end

function PARTY_META:Join( p, callback, password )
	local can, error = self:CanJoin( p, password )
	if !can then
		callback( false, error )
		return
	end

	self:RemoveTimer( "PARTY.Invite - " .. self:GetID() .. " - " .. p:SteamID64() )

	self:BroadcastMessage( p:Nick() .. " joined." )
	self:SendMessage( p, 'You joined "' .. self:GetName() .. '".' )

	local sid64 = p:IsBot() and PARTY.Funcs:BotSteamID64( p:Nick() ) or p:SteamID64()

	self:GetMembers()[sid64] = {
		player = p,
		joined = CurTime()
	}

	if self:GetInvites().active[sid64] then
		self:GetInvites().active[sid64] = nil
		self:GetInvites().history[sid64] = CurTime()
	end

	self:OnJoin( p )

	callback( true, nil )
end

function PARTY_META:DeclineInvite( p, timeout )
	self:RemoveTimer( "PARTY.Invite - " .. self:GetID() .. " - " .. p:SteamID64() )

	if self:GetInvites().active[p:SteamID64()] then
		self:GetInvites().active[p:SteamID64()] = nil
		self:GetInvites().history[p:SteamID64()] = CurTime()
	end

	net.Start( "PARTY.Update" )
		net.WriteInt( PARTY_UPDATE_INVITES, 32 )
		net.WriteTable( {
			id = self:GetID(),
			invites = self:GetInvites()
		})
	net.Send( self:GetMembersAsPlayers() )

	if !timeout then
		self:BroadcastMessage( p:Nick() .. " declined the invite." )
	else
		self:BroadcastMessage( p:Nick() .. " didn't accept the invite in time." )
	end
end

function PARTY_META:OnJoin( p )
end

function PARTY_META:Leave( p, reason, callback )
	if self._prevent_leave_func then
		return
	end

	if !IsValid( p ) then
		callback( false, PARTY_ERROR_LEAVE_INVALID )
		return
	end

	if !self:GetMembers()[p:SteamID64()] then
		callback( false, PARTY_ERROR_LEAVE_NOMEMBER )
		return
	end

	local disband = false
	if p == self:GetOwner() then
		if table.Count(self:GetMembers()) <= 1 then
			disband = true
		end
	end

	if disband then
		self._prevent_leave_func = true
		p:DisbandParty(reason == PARTY_LEAVE_DISCONNECT)
		local existingTeamDisplay = p.partyTeamDisplay
        if IsValid(existingTeamDisplay) then
            existingTeamDisplay:Remove()
		end
		return
	else
		if p == self:GetOwner() then

			self:GetMembers()[p:SteamID64()] = nil
			self:GetInvites().history[p:SteamID64()] = nil

			local new = table.Random( self:GetMembers() )
			new.player:PromoteToPartyLeader()
		end
	end

	self:GetMembers()[p:SteamID64()] = nil
	self:GetInvites().history[p:SteamID64()] = nil
    local existingTeamDisplay = p.partyTeamDisplay
        if IsValid(existingTeamDisplay) then
            existingTeamDisplay:Remove()
		end
	if reason == PARTY_LEAVE_KICKED then
		self:BroadcastMessage( p:Nick() .. " has been kicked from the party." )
		self:SendMessage( p, "You have been kicked from the party." )
	else
		self:BroadcastMessage( p:Nick() .. " has left the party." )
		self:SendMessage( p, 'You left the party.' )
	end

	callback( true, nil )
end

function PARTY_META:ChangeOwner( p, callback )
	if !IsValid( p ) then
		callback( false, PARTY_ERROR_CHANGEOWNER_INVALID )
		return
	end

	local member = self:GetMembers()[p:SteamID64()]
	if !self:GetMembers()[p:SteamID64()] then
		callback( false, PARTY_ERROR_CHANGEOWNER_NOMEMBER )
		return
	end

	local old_owner = self:GetOwner()
	if IsValid( old_owner ) then
		old_owner = self:GetMembers()[old_owner:SteamID64()]
		old_owner.owner = false
	end

	member.owner = true

	self:BroadcastMessage( p:Nick() .. " has become the new leader." )

	callback( true, nil )
end

function PARTY_META:AddOfficer( p, callback )
	if !IsValid( p ) then
		callback( false, PARTY_ERROR_CHANGEOWNER_INVALID )
		return
	end

	local member = self:GetMembers()[p:SteamID64()]
	if !self:GetMembers()[p:SteamID64()] then
		callback( false, PARTY_ERROR_CHANGEOWNER_NOMEMBER )
		return
	end

	member.officer = true

	self:BroadcastMessage( p:Nick() .. " has become a party Officer." )

	callback( true, nil )
end

function PARTY_META:Disband( by, callback )
	if by and self:GetOwner() != by then
		callback( false, PARTY_ERROR_DISBAND_PERMISSION )
		return
	end

	self:BroadcastMessage( "Party has been disbanded." )

	callback( true, nil )

	self:Remove( PARTY_REMOVE_DISBAND )
end

function PARTY_META:Remove( reason )
	if (!PARTY.List[self:GetID()]) then
		return
	end
	self:RemoveHooks()
	self:RemoveTimers()
	for k, v in pairs( self:GetMembers() ) do
		if IsValid( v.player ) then
			if SERVER then
				v.player:LeaveParty( PARTY_LEAVE_DISBAND )
			else
				v.player.PartyObject = nil
			end
		end
	end

	self:OnRemove( reason )

	PARTY.List[self:GetID()] = nil

	hook.Run("PARTY.PartyRemoved", self, reason)
end

function PARTY_META:SetName( name, update )
	if update and SERVER then
		if (!name or name == "") then
			return
		end

		net.Start( "PARTY.Update" )
			net.WriteInt( PARTY_UPDATE_NAME, 32 )
			net.WriteTable( {
				id = self:GetID(),
				name = name
			})
		net.Broadcast()

		self:BroadcastMessage( [[The party's name has changed to "]] .. name .. [["]] .. "." )

		hook.Run("PARTY.PartyNameChanged", self, self.name, name)
	end

	self.name = name
end

function PARTY_META:SetDescription( desc, update )
	if update and SERVER then
		net.Start( "PARTY.Update" )
			net.WriteInt( PARTY_UPDATE_DESC, 32 )
			net.WriteTable( {
				id = self:GetID(),
				desc = desc
			})
		net.Broadcast()

		if !desc or desc == "" then
			self:BroadcastMessage( "The party's description has been removed." )
		else
			self:BroadcastMessage( [[The party's description has changed to "]] .. desc .. [["]] .. "." )
		end

		hook.Run("PARTY.PartyDescriptionChanged", self, self.desc, desc)
	end

	self.desc = desc
end

function PARTY_META:OnRemove( reason )
end

function PARTY_META:Register()
	self:OnInternalInit()

	self:ActivateHooks()
	self:ActivateTimers()

	return self
end

function PARTY:CreatePartyObject( name, owner )
	return PARTY_META.New( name, owner )
end
