-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/party.lua

local PlyMeta = FindMetaTable("Player")
local PlySteamID64 = PlyMeta.SteamID64
local PlyGetParty = PlyMeta.GetParty
local PlyGetPartyID = PlyMeta.GetPartyID
local LocalPlayer = LocalPlayer
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local draw_SimpleText = draw.SimpleText

PARTY.Funcs:CreateFont( "PARTY.Party.Premium", 28, 0 )
PARTY.Funcs:CreateFont( "PARTY.Party.Title", 32, 0 )
PARTY.Funcs:CreateFont( "PARTY.Party.Leave", 18, 0 )

PARTY.Funcs:CreateFont( "PARTY.Party.Stats.Title", 24, 0 )
PARTY.Funcs:CreateFont( "PARTY.Party.Stats.Value", 26, 0 )

surface.CreateFont( "PARTY.Party.Desc", {
	font = "Trebuchet MS",
	size = 22,
	italic = true
})

PARTY.Funcs:CreateFont( "PARTY.Party.Create", 24, 0 )

local PANEL = {}

AccessorFunc( PANEL, "party_id", "PartyID" )
AccessorFunc( PANEL, "display_shit", "DisplayShit" )

function PANEL:Init()
end

function PANEL:LoadParty( id )
	if id then
		self:SetPartyID( tonumber( id ) or false )
	elseif id == false then
		self:SetPartyID( false )
	else
		self:SetPartyID( PlyGetParty(LocalPlayer()) and PlyGetParty(LocalPlayer()):GetID() or false )
	end

	self:AddHook( "PARTY.CL.PostPartyCreated", "PARTY.Party.RecreateOnCreation", function( s, party )
		if party and IsValid( s.create ) and IsValid( s.create.popup ) and party:GetOwner() == LocalPlayer() then
			s.create.popup:Remove()

			for k, v in pairs( s:GetChildren() ) do
				v:Remove()
			end

			s:LoadParty( party:GetID() )
		end
	end )

	self:AddHook( "PARTY.CL.PostMemberJoined", "PARTY.Party.RecreateOnJoin", function( s, id, p )
		if p == LocalPlayer() then
			s:LoadParty( id )
		end
	end )

	self:AddHook( "PARTY.CL.PostPartyUpdate", "PARTY.Party.RecreateOnUpdate", function( s, id )
		if s:GetPartyID() == id then
			s.create.popup:Remove()

			for k, v in pairs( s:GetChildren() ) do
				v:Remove()
			end

			s:LoadParty( id )
		end
	end )

	self:AddHook( "PARTY.CL.PostUpdateMembers", "PARTY.Party.UpdateMemberList", function( s, id, old_members )
		if s:GetPartyID() == id and IsValid( s.player_c ) then
			s.player_c:Refresh()
			s:CalculateDisplayShit()
			print("updating members 1")
		end
	end )

	self:AddHook( "PARTY.CL.PostMemberRemoved", "PARTY.Party.UpdateMemberList", function( s, id, p )
		if s:GetPartyID() == id and IsValid( s.player_c ) then
			if p == LocalPlayer() then
				self:LoadParty( false )
				return
			end
		end
	end )

	self:AddHook( "PARTY.CL.PostPartyRemove", "PARTY.Party.Remove", function( s, id )
		if s:GetPartyID() == id then
			self:LoadParty( false )
		end
	end )

	self:AddHook( "PARTY.CL.UpdatedJoinMode", "PARTY.Party.UpdatedJoinMode", function( s, id )
		if s:GetPartyID() == id then
			self.joinmode:Refresh()

			self.options:SetDisabled( false )
			self.options:SetAwaitingResponse( false )
		end
	end )

	self:AddHook( "PARTY.CL.UpdatedFF", "PARTY.Party.UpdatedFF", function( s, id )
		if s:GetPartyID() == id then
			self.joinmode:Refresh()

			self.options:SetDisabled( false )
			self.options:SetAwaitingResponse( false )
		end
	end )

	self:AddHook( "PARTY.CL.UpdateName", "PARTY.Party.UpdateName", function( s, id, name )
		if s:GetPartyID() == id then
			self.title:SetText( name )
			self.title:SizeToContentsX()
		end
	end )

	self:AddHook( "PARTY.CL.UpdateDesc", "PARTY.Party.UpdateDesc", function( s, id, desc )
		if s:GetPartyID() == id then
			self.desc:SetText( desc != "" and ( '"' .. desc .. '"') or "(no description)" )
			self.desc:SizeToContentsX()
		end
	end )

	self:AddHook( "Think", "PARTY.Party.GayMethodToUpdateStatsEcksdeee", function( s )
		s.LastDisplayUpdate = s.LastDisplayUpdate or 0

		if s.LastDisplayUpdate + 1 < CurTime() then
			s:CalculateDisplayShit()
			s.LastDisplayUpdate = CurTime()
		end
	end )

	self:CalculateDisplayShit()

	self:CreatePanels()
	self.CanLayout = true
	self:FadeInChildren()

	if IsValid( self.player_c ) then
		self.player_c:Refresh()
	end
end

function PANEL:OnActivate()
	self:Init()
end

function PANEL:CreatePanels()
	self:Clear()
	self:DockPadding( 16, 8, 16, 16 )

	local party = PARTY.Funcs:GetByID( self:GetPartyID() )

	if !party then
		self.create = self:Add("DButton")
		self.create:SetText( "Create a party" )
		self.create:SetFont( "PARTY.Party.Create" )
		self.create:SetTextColor( XeninUI.Theme.Green )
		self.create.alpha = 0
		self.create.textColor = Color(39, 174, 96)
		self.create.borderColor = self.create.textColor
		self.create.backgroundColor = XeninUI.Theme.Background
		self.create.Paint = function(pnl, w, h)
			pnl:SetTextColor(pnl.textColor)

			local x, y = pnl:LocalToScreen(0, 0)

			BSHADOWS.BeginShadow()
					draw.RoundedBox(6, x, y, w, h, pnl.borderColor)
					draw.RoundedBox(6, x + 1, y + 1, w - 2, h - 2, pnl.backgroundColor)
			BSHADOWS.EndShadow(2, 2, 2, pnl.alpha, 0, 0)
		end
		self.create.OnCursorEntered = function(pnl)
			pnl:Lerp("alpha", 150 )
			pnl:LerpColor("textColor", XeninUI.Theme.Background)
			pnl:LerpColor("backgroundColor", Color(39, 174, 96))
		end
		self.create.OnCursorExited = function(pnl)
			pnl:Lerp("alpha", 0 )
			pnl:LerpColor("textColor", Color(39, 174, 96))
			pnl:LerpColor("backgroundColor", XeninUI.Theme.Background)
		end
		self.create.DoClick = function( pnl )
			pnl.popup = vgui.Create( "PARTY.Create" )
			pnl.popup.RealParent = self
			pnl.popup:Center()
			pnl.popup:MakePopup()
		end

		return
	end

	self.top = self:Add("Panel")
	self.top:Dock(TOP)
	self.top:SetTall( 40 )
	self.top.PerformLayout = function(s, w, h)
		if IsValid( self.options ) then
			self.options:SizeToContentsX(32)
			self.options:SizeToContentsY(18)
			self.options:SetPos( s:GetWide() - self.options:GetWide(), 8 )
		end
	end

	self.joinmode = self.top:Add( "PARTY.Prefix" )
	self.joinmode:Dock( LEFT )
	self.joinmode:DockMargin( 0, 8, 0, 0 )
	self.joinmode:SetBackgroundColor( XeninUI.Theme.Navbar )
	self.joinmode.Refresh = function( s )
		s:SetTextColor( party:GetJoinMode() == PARTY_JOINMODE_PUBLIC and XeninUI.Theme.Green or XeninUI.Theme.Red )
		s:SetTextColor( Color( 210, 210, 210 ) )
		s:SetText( party:GetJoinMode() == PARTY_JOINMODE_PUBLIC and "Public" or "Private" )
		s:InvalidateLayout()
	end
	self.joinmode:Refresh()
	self.joinmode:PostInit()

	self.title = self.top:Add("DLabel")
	self.title:Dock(LEFT)
	self.title:DockMargin( 8, 4, 0, 0 )
	self.title:SetText( party:GetName() )
	self.title:SetFont("PARTY.Party.Title")
	self.title:SetTextColor( Color(255,255,255) )
	self.title:SizeToContents()

	self.options = self.top:Add( "XeninUI.Button" )
	self.options:SetText( "Options" )
	self.options:SetFont( "PARTY.Party.Leave" )
	self.options:SetTextColor( XeninUI.Theme.Navbar )
	self.options:SetTextColorOn( XeninUI.Theme.Background )
	self.options:SetTextColorOff( Color( 150, 150, 150 ) )
	self.options:SetBackgroundColorOn( Color( 220, 220, 220 ) )
	self.options:SetBackgroundColorOff( XeninUI.Theme.Navbar )
	self.options.DoClick = function(pnl)
		if pnl.disabled then return end

		local pos_x, pos_y = pnl:LocalToScreen()
		local popup = XeninUI:DropdownPopup( pos_x - 12, pos_y - 12 )

		if party:IsMember( LocalPlayer() ) then
			popup:AddChoice( "Leave party", function()
				net.Start( "PARTY.Leave" )
				net.SendToServer()

				pnl.disabled = true
				pnl.awaiting_response = true
			end, XeninUI.Theme.Red )
		else
			local jm = party:GetJoinMode()
			local lp_party = PlyGetParty(LocalPlayer())

			popup:AddChoice( "Join", function()
				if jm != PARTY_JOINMODE_PUBLIC and not party:GetPassword() then
					self:Notification( "Party is not public", XeninUI.Theme.Red )
					return
				elseif party:IsFull() then
					self:Notification( "Party is full", XeninUI.Theme.Red )
					return
				elseif lp_party then

					return
				elseif jm == PARTY_JOINMODE_INVITE and party:GetPassword() then
					local passwordPopup = vgui.Create("PARTY.EnterPassword")
					passwordPopup:Init(party:GetID())
					passwordPopup:CreatePanels()
					passwordPopup:MakePopup()

				else
					net.Start( "PARTY.Option.Join" )
					net.WriteInt( party:GetID(), 32 )
					net.WriteString("no")
				net.SendToServer()
				end

				pnl.disabled = true
				pnl.awaiting_response = true

				net.Receive( "PARTY.Option.Join", function()
					if IsValid( PARTY.Interface.CurrentFuckingView ) then
						PARTY.Interface.CurrentFuckingView:Remove()
					end
					if PARTY.Interface.Frame and IsValid(PARTY.Interface.Frame.navbar) then
						PARTY.Interface.Frame.navbar:SetActive( "MY PARTY" )
					end
				end )
			end, jm != PARTY_JOINMODE_PUBLIC and XeninUI.Theme.Red
				or party:IsFull() and XeninUI.Theme.Red
				or lp_party and XeninUI.Theme.Yellow
				or XeninUI.Theme.Green
			 )
		end

		if party:GetOwner() == LocalPlayer() then
			popup:AddChoice( "Disband party", function()
				net.Start( "PARTY.Option.Disband" )
				net.SendToServer()

				pnl.disabled = true
				pnl.awaiting_response = true
			end, XeninUI.Theme.Red )

			popup:AddChoice( "Change name", function()
				local pnl = vgui.Create( "PARTY.ChangeNameDesc" )
				pnl:SetTitle( "Name" )
				pnl:SetChangeType( PARTY_CHANGETYPE_NAME )
				pnl:PostInit()
				pnl:MakePopup()
			end )

			popup:AddChoice( "Change description", function()
				local pnl = vgui.Create( "PARTY.ChangeNameDesc" )
				pnl:SetTitle( "Description" )
				pnl:SetChangeType( PARTY_CHANGETYPE_DESC )
				pnl:PostInit()
				pnl:MakePopup()
			end )

			if party:GetJoinMode() == PARTY_JOINMODE_PUBLIC then
				popup:AddChoice( "Make invite-only", function()
					net.Start( "PARTY.Update.JoinMode" )
						net.WriteInt( PARTY_JOINMODE_INVITE, 32 )
					net.SendToServer()

					pnl.disabled = true
					pnl.awaiting_response = true
				end )
			else
				popup:AddChoice( "Make public", function()
					net.Start( "PARTY.Update.JoinMode" )
						net.WriteInt( PARTY_JOINMODE_PUBLIC, 32 )
					net.SendToServer()

					pnl.disabled = true
					pnl.awaiting_response = true
				end )
				popup:AddChoice( "Set Password", function()
					local popup = vgui.Create( "PARTY.CreatePassword" )
					popup:MakePopup()
				end )
			end

			if party:GetFF() == PARTY_FF_ON then
				popup:AddChoice( "Disable Friendly Fire", function()
					net.Start( "PARTY.Update.FF" )
						net.WriteInt(PARTY_FF_OFF, 32)
					net.SendToServer()

					pnl.disabled = true
					pnl.awaiting_response = true
				end )
			else
				popup:AddChoice( "Enable Friendly Fire", function()
					net.Start( "PARTY.Update.FF" )
						net.WriteInt(PARTY_FF_ON, 32)
					net.SendToServer()

					pnl.disabled = true
					pnl.awaiting_response = true
				end )
			end
			popup:AddChoice( PARTY.PingsEnabled and "Disable ping system" or "Enable ping system", function()
    net.Start( "PARTY.Ping.Toggle" )
        net.WriteBool(not PARTY.PingsEnabled)
    net.SendToServer()

    pnl.disabled = true
    pnl.awaiting_response = true
end )

		end
        if party:GetOwner() == LocalPlayer() or party:IsOfficer(LocalPlayer()) then
		popup:AddChoice( "Invite player", function()
			local popup = vgui.Create( "PARTY.Party.Invite" )
			popup:MakePopup()
		end )
	end

	end
	self.options:PostInit()

	self.desc_c = self:Add("Panel")
	self.desc_c:Dock(TOP)
	self.desc_c:SetTall( 40 )
	self.desc_c.PerformLayout = function( s, w, h )
		self.desc:Center()
	end

	local desc = party:GetDescription() != "" and ( '"' .. party:GetDescription() .. '"') or "(no description)"
	self.desc = self.desc_c:Add("DLabel")
	self.desc:SetText( desc )
	self.desc:SetFont( "PARTY.Party.Desc" )
	self.desc:SetTextColor(Color(210, 210, 210))
	self.desc:SetContentAlignment( 4 )
	self.desc:SizeToContentsX()

	self.infopanel = self:Add( "Panel" )
	self.infopanel:Dock(TOP)
	self.infopanel:DockMargin( 0, 0, 0, 8 )
	self.infopanel:SetTall( 85 )
	self.infopanel.Refresh = function(s)

	end
	self.infopanel:Refresh()
	self.infopanel.Paint = function( s, w, h )
		local section = w/3
		local gap = 12

		local y_off = -5

		local data = self:GetDisplayShit()

		if !data then return end

		local x_a = (w/2)/3
		local x_p = w - x_a
        local fftext
		local col
		if party:GetFF() == PARTY_FF_OFF or not party:GetFF() then
			fftext = "Off"
			col = Color(0, 255, 0)
		else
			fftext = "On"
			col = Color(255, 0, 0)
		end
		self.infopanel.Paint = function( s, w, h )
			local section = w / 3
			local gap = 12

			local y_off = -5

			local data = self:GetDisplayShit()

			if not data then return end

			local x_a = (w / 2) / 3
			local x_p = w - x_a
			local fftext
			local col
			if party:GetFF() == PARTY_FF_OFF or not party:GetFF() then
				fftext = "Off"
				col = Color(0, 255, 0)
			else
				fftext = "On"
				col = Color(255, 0, 0)
			end

			draw.SimpleText("Friendly Fire", "PARTY.Party.Stats.Title", x_a, h / 2 - gap + y_off, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(fftext, "PARTY.Party.Stats.Value", x_a, h / 2 + gap + y_off, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			draw.SimpleText("Members", "PARTY.Party.Stats.Title", x_p, h / 2 - gap + y_off, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(table.Count(party:GetMembers()), "PARTY.Party.Stats.Value", x_p, h / 2 + gap + y_off, Color(255, 255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			local password = party:GetPassword()
			if password == "nil" then
				password = "None"
			end
			if password then
				password = "True"
			else
				password = "False"
			end
			local x_pw = (w / 2)
			draw.SimpleText("Password", "PARTY.Party.Stats.Title", x_pw, h / 2 - gap + y_off, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(password, "PARTY.Party.Stats.Value", x_pw, h / 2 + gap + y_off, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

	end

	local function UpdateRefresh()
		self.infopanel:Refresh()
		self.infopanel:InvalidateLayout()
	end

	UpdateRefresh()

	self:AddHook( "PARTY.CL.PostUpdateMembers", "PARTY.Party.UpdateRefresh", function( s, id, old_members )
		if s:GetPartyID() == id then
			UpdateRefresh()
			self.listLayout:Refresh()
		end
	end )

self.scrollpanel = self:Add("XeninUI.Scrollpanel.Wyvern")
self.scrollpanel:Dock(FILL)

self.listLayout = vgui.Create("DListLayout", self.scrollpanel)
self.listLayout:Dock(FILL)

self.listLayout.Refresh = function(s)
    s:Clear()

    local party = PARTY.Funcs:GetByID(self:GetPartyID())
    if not party then return end

    local is_owner = false
    local lp = party:GetMembers()[PlySteamID64(LocalPlayer())]
    if lp and lp.owner then
        is_owner = true
    end

	local is_officer = false
    local lp = party:GetMembers()[PlySteamID64(LocalPlayer())]
    if lp and lp.officer then
        is_officer = true
    end

    local members = {}
    local players = party:GetMembers()

    for k, v in pairs(players) do
        v.sid64 = k
        table.insert(members, v)
    end

    table.sort(members, function(a, b)
        return a.owner or (not a.owner and not b.owner and a.joined < b.joined)
    end)

    for k, v in pairs(members) do
        local pnl = vgui.Create("PARTY.Party.MemberRow", self.listLayout)
        pnl:SetPlayer(v.player)
        pnl:SetOwner(tobool(v.owner))
        pnl:SetOwnerView(is_owner)
		pnl:SetOfficerView(is_officer)
        pnl:SetNick(IsValid(v.player) and v.player:Nick() or "Disconnected?")
        pnl:SetSteamID64(v.sid64)
		pnl:SetParty(party)
		pnl:SetTall(64)
        pnl:PostInit()
        pnl:Dock(TOP)
    end

    local left = PARTY.Funcs:GetFreeSlots(party)
    for i = 1, left do
        local pnl = vgui.Create("PARTY.Party.MemberRow", self.listLayout)
        pnl:SetEmpty(true)
        pnl:PostInit()
		pnl:SetTall(64)
        pnl:Dock(TOP)
    end
end

self.listLayout:Refresh()

end

function PANEL:CalculateDisplayShit()
	local party = PARTY.Funcs:GetByID( self:GetPartyID() )

	if !party then

		return
	end

	local function gay(t)
		local sum = 0
		for k,v in pairs(t) do
			sum = sum + v
		end

		return sum
	end

	local playtime = 0
	local sessiontime = 0

	self:SetDisplayShit( {

		playtime = XeninUI:SecondsToTimeString( playtime or 0, "%02dd %02dh %02dm" ),
		sessiontime = string.NiceTime( sessiontime or 0 )
	} )
end

function PANEL:PerformLayout( w, h )
	if !self.CanLayout then return end

	if IsValid( self.create ) then
		self.create:SizeToContentsX(32)
		self.create:SizeToContentsY(16)
		self.create:Center()
	end
end

function PANEL:FadeInChildren()
	for k, v in pairs( self:GetChildren() ) do
		v:SetAlpha( 0 )
		v:AlphaTo( 255, .33 )
	end
end

function PANEL:Paint( w, h )
end

vgui.Register("PARTY.Party", PANEL, "XeninUI.Panel")
