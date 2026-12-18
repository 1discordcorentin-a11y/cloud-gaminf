-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/cl_net.lua

local PlyMeta = FindMetaTable("Player")
local PlyGetParty = PlyMeta.GetParty
local LocalPlayer = LocalPlayer

PARTYDrawmembers = PARTYDrawmembers or {}

local function applyTeamDisplayLayout(x, y, w, h, scale, hidden)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local pnl = ply.partyTeamDisplay
    if not IsValid(pnl) then return end

    pnl:ApplyHUDLayout(x, y, scale)

    pnl:SetAlpha(255 * MutinyHUD.Opacity("party.teamdisplay"))
    pnl.hudHidden = hidden
    pnl:UpdateVisibility()
end

local function updateTeamDisplay(party, player)
    if not IsValid(player) then return end
    if player:GetParty() == party then
        PARTYDrawmembers = {}
        for _, memberData in pairs(party:GetMembers()) do
            if memberData.player and IsValid(memberData.player) then
                table.insert(PARTYDrawmembers, memberData.player)
            end
        end

        local existingTeamDisplay = player.partyTeamDisplay

        local collapsed = IsValid(existingTeamDisplay) and existingTeamDisplay.collapsed or false
        local animProgress = IsValid(existingTeamDisplay) and existingTeamDisplay.animProgress or 0
        if IsValid(existingTeamDisplay) then
            existingTeamDisplay:Remove()
        end
        local newTeamDisplay = vgui.Create("PARTY.TeamDisplay", vgui.GetWorldPanel())
        newTeamDisplay:SetMouseInputEnabled(false)
        newTeamDisplay:SetPlayers(PARTYDrawmembers)
        newTeamDisplay.collapsed = collapsed
        newTeamDisplay.animProgress = animProgress
        newTeamDisplay.rowsCollapsed = animProgress >= 1

        player.partyTeamDisplay = newTeamDisplay

        MutinyHUD.Bind("party.teamdisplay", applyTeamDisplayLayout)

        newTeamDisplay:PostInit()
        newTeamDisplay:Think()
    end
	local existingTeamDisplay = player.partyTeamDisplay
	if not player:GetParty() and IsValid(existingTeamDisplay) then
		existingTeamDisplay:Remove()
		PARTYDrawmembers = {}
	end
end

timer.Simple(0, function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply.GetParty then return end
    local party = ply:GetParty()
    if party then updateTeamDisplay(party, ply) end
end)

local function setRoster( party, members )
	local pending
	for sid64, member in pairs( members ) do
		if !IsValid( member.player ) then
			member.player = player.GetBySteamID64( sid64 )
			if !IsValid( member.player ) then
				pending = pending or {}
				pending[sid64] = member
				members[sid64] = nil
			end
		end
	end
	party.pendingMembers = pending
	party:SetMembers( members )
end

hook.Add( "NetworkEntityCreated", "PARTY.ResolvePlayer", function( ply )
	if !IsValid( ply ) or !ply:IsPlayer() or ply:IsBot() then return end
	timer.Simple( 0, function()
		if !IsValid( ply ) then return end
		local sid64 = ply:SteamID64()
		for id, party in pairs( PARTY.List ) do
			local pending = party.pendingMembers
			local members = party:GetMembers()
			local member = members[sid64] or (pending and pending[sid64])
			if member and (!IsValid( member.player ) or member.player == ply) then
				local old = table.Copy( members )
				member.player = ply
				members[sid64] = member
				if pending then
					pending[sid64] = nil
					if !next( pending ) then party.pendingMembers = nil end
				end
				ply:SetParty( party )
				updateTeamDisplay( party, LocalPlayer() )
				hook.Run( "PARTY.CL.PostUpdateMembers", id, old )
				return
			end
		end
	end )
end )

local function receive_members( data )
	local party = PARTY.Funcs:GetByID( data.id )
	if !party then
		return
	end

	local old_members = party:GetMembers()
	for k, v in pairs( old_members ) do
		v.sid64 = v.sid64 or k

		if !v.sid64 then

			return
		end

		local p = v.player or player.GetBySteamID64( v.sid64 )
		if IsValid( p ) then
			if !data.members[v.sid64] then
				p:SetParty( nil )

				if party:GetInvites().history and party:GetInvites().active then
					party:GetInvites().history[v.sid64] = nil
					party:GetInvites().active[v.sid64] = nil
				end

				if IsValid(LocalPlayer()) and p == LocalPlayer() then
                    hook.Run( "PARTY.CL.PostPartyRemove", data.id, "Removed", LocalPlayer() )
				else
					hook.Run( "PARTY.CL.PostMemberRemoved", data.id, p )
                end
			end
		else
			if v.sid64 then
				party:GetInvites().history[v.sid64] = nil
				party:GetInvites().active[v.sid64] = nil
			end
		end
	end

	setRoster( party, data.members )

	if !party.pendingMembers and table.Count(party:GetMembers()) == 0 then
		party:Remove(PARTY_REMOVE_EMPTY)
		hook.Run("PARTY.CL.PostPartyRemove", data.id, PARTY_REMOVE_EMPTY)
		updateTeamDisplay(party, LocalPlayer())
		return
	else

		for k, v in pairs(party:GetMembers()) do
			local player = v.player
			if IsValid(player) and player.GetPartyID then
				if not player:GetPartyID() then
					player:SetParty(party)
					hook.Run("PARTY.CL.PostMemberJoined", data.id, player)
				end
			end
		end
		updateTeamDisplay(party, LocalPlayer())
	end
	hook.Run( "PARTY.CL.PostUpdateMembers", data.id, old_members )
end

local function receive_party( data )
	local did_exist = false
	local party = PARTY.Funcs:GetByID( data.id )
	if !party then
		party = PARTY:CreatePartyObject( data.id )
		did_exist = false
	end

	party:SetName( data.name )
	party:SetDescription( data.desc )
	party:SetPremium( data.premium )
	party:SetJoinMode( data.joinmode )
	party:SetFF( data.FF )
	party:SetInvites( {
		active = {},
		history = {}
	} )
	setRoster( party, data.members )
	party:SetPassword( data.password )

	if !did_exist then
		PARTY.List[party:GetID()] = party:Register()

		for k, v in pairs( party:GetMembers() ) do
			if IsValid( v.player ) then
				v.player:SetParty( party )
			end
		end

		hook.Run( "PARTY.CL.PostPartyCreated", party )
		updateTeamDisplay(party, LocalPlayer())
		return
	end

	hook.Run( "PARTY.CL.PostPartyUpdate", data.id )
end

local function receive_full( data, len )
	data = util.Decompress( data )
	data = von.deserialize( data )

	table.Empty( PARTY.List )

	local missing = false
	for k, v in pairs( data ) do
		v.id = k
		receive_party( v )
		if PARTY.List[k].pendingMembers then missing = true end
	end

	if missing then
		timer.Create( "PARTY.RequestNewFullUpdate", 15, 1, function()
			net.Start( "PARTY.RequestNewFullUpdate" )
			net.SendToServer()
		end )
	end

end

local function receive_joinmode( data )
	local party = PARTY.Funcs:GetByID( data.id )

	if !party then
		return
	end

	party:SetJoinMode( data.joinmode )

	hook.Run( "PARTY.CL.UpdatedJoinMode", data.id, data.joinmode )
end

local function receive_ff( data )
	local party = PARTY.Funcs:GetByID( data.id )

	if !party then
		return
	end

	party:SetFF( data.ff )
	hook.Run( "PARTY.CL.UpdatedFF", data.id, data.FF )
end

local function receive_password(data)
	local party = PARTY.Funcs:GetByID( data.id )

	if !party then
		return
	end

	party:SetPassword( data.password )
end

local function receive_invites( data )
	local party = PlyGetParty(LocalPlayer())

	data.active = data.active or {}
	data.history = data.history or {}

	if party then
		party:SetInvites( data )
	end
end

local function receive_name( data )
	local party = PARTY.Funcs:GetByID( data.id )
	if party then
		party:SetName( data.name )
		hook.Run( "PARTY.CL.UpdateName", data.id, data.name )
	end
end

local function receive_desc( data )
	local party = PARTY.Funcs:GetByID( data.id )
	if party then
		party:SetDescription( data.desc )
		hook.Run( "PARTY.CL.UpdateDesc", data.id, data.desc )
	end
end

net.Receive( "PARTY.Update", function()
	local type = net.ReadInt( 32 )
	local lenshit = type == PARTY_UPDATE_FULL and net.ReadUInt( 32 )
	local data = type != PARTY_UPDATE_FULL and net.ReadTable() or net.ReadData( lenshit )

	if type == PARTY_UPDATE_FULL then
		receive_full( data )
	elseif type == PARTY_UPDATE_PARTY then
		receive_party( data )
	elseif type == PARTY_UPDATE_MEMBERS then
		receive_members( data )
	elseif type == PARTY_UPDATE_JOINMODE then
		receive_joinmode( data )
	elseif type == PARTY_UPDATE_FF then
		receive_ff( data )
	elseif type == PARTY_UPDATE_INVITES then
		receive_invites( data )
	elseif type == PARTY_UPDATE_NAME then
		receive_name( data )
	elseif type == PARTY_UPDATE_DESC then
		receive_desc( data )
	elseif type == PARTY_UPDATE_PASSWORD then
		receive_password( data )
	end
end )

net.Receive( "PARTY.Invite.New.Target", function()
	local data = net.ReadTable()
	PARTY.Interface:QueueInvite( data )
end )

net.Receive( "PARTY.BroadcastPartyMessage", function()
	local s = net.ReadString()
	chat.AddText( XeninUI.Theme.Yellow, "MUTINY Party | ", color_white, s )
end )

cvars.AddChangeCallback( "party_block_invites", function( name, old, new )
	net.Start( "PARTY.BlockInvites" )
		net.WriteBool( tobool( new ) )
	net.SendToServer()
end )

function PARTY:CreateDefaultParty()
	net.Start("PARTY.CreateDefault")
	net.SendToServer()
end

