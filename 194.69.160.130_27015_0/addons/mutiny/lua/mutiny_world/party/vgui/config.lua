-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/config.lua

local pairs = pairs

PARTY.Funcs:CreateFont( "PARTY.Config.Title", 30, 0 )
PARTY.Funcs:CreateFont( "PARTY.Config.Checkbox", 24, 0 )
PARTY.Funcs:CreateFont( "PARTY.Config.Disclaimer", 24, 0 )
PARTY.Funcs:CreateFont( "PARTY.Config.Key", 20, 0 )

local PANEL = {}

function PANEL:Init()
	self:OnActivate()
end

function PANEL:OnActivate()

	self.CanLayout = false
	self:Clear()

	self:CreatePanels()
end

function PANEL:CreatePanels()
	self:DockPadding( 16, 16, 16, 16 )

	self.top = self:Add("Panel")
	self.top:Dock(TOP)
	self.top:SetTall( 40 )

	self.title = self.top:Add("DLabel")
	self.title:Dock(TOP)
	self.title:SetFont("PARTY.Config.Title")
	self.title:SetTextColor(Color(210, 210, 210))
	self.title:SetText( "Personal Settings" )
	self.title:SizeToContentsY()

	self.scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.scroll:Dock(FILL)
	self.scroll:DockMargin(0, 8, 0, 0)

	self.layout = self.scroll:Add("DListLayout")

	self.block = self.layout:Add( "Panel" )
	self.block:Dock( TOP )
	self.block:SetTall( 34 )

		self.block.text = self.block:Add( "DLabel" )
		self.block.text:Dock( FILL )
		self.block.text:DockMargin( 16, 0, 0, 0 )
		self.block.text:SetText( "Block all incoming invites" )
		self.block.text:SetFont( "PARTY.Config.Checkbox" )
		self.block.text:SetContentAlignment( TEXT_ALIGN_LEFT )
		self.block.text:SetTextColor( Color( 200, 200, 200 ) )

		self.block.cb = self.block:Add( "XeninUI.Checkbox" )
		self.block.cb:Dock( RIGHT )
		self.block.cb:DockMargin( 0, 0, 16 + 16, 0 )
		self.block.cb:SetWide( 150 )
		self.block.cb.state = GetConVar( "party_block_invites" ):GetBool() and true or false
		self.block.cb:SetState( self.block.cb.state, true )
		self.block.cb.OnStateChanged = function( s, state, instant )
			GetConVar( "party_block_invites" ):SetBool( tobool( state ) )
		end
		self.block.cb.Think = function( s )
			local new = GetConVar( "party_block_invites" ):GetBool() and true or false
			local old = s.state

			if old != new then
				s:SetState( new )
			end
		end

	self.haloSwitch = self.layout:Add("Panel")
	self.haloSwitch:Dock(TOP)
	self.haloSwitch:SetTall(34)

	self.haloSwitch.text = self.haloSwitch:Add("DLabel")
	self.haloSwitch.text:Dock(FILL)
	self.haloSwitch.text:DockMargin(16, 0, 0, 0)
	self.haloSwitch.text:SetText("Disable Halo (+Performance)")
	self.haloSwitch.text:SetFont("PARTY.Config.Checkbox")
	self.haloSwitch.text:SetContentAlignment(TEXT_ALIGN_LEFT)
	self.haloSwitch.text:SetTextColor(Color(200, 200, 200))

	self.haloSwitch.cb = self.haloSwitch:Add("XeninUI.Checkbox")
	self.haloSwitch.cb:Dock(RIGHT)
	self.haloSwitch.cb:DockMargin(0, 0, 16 + 16, 0)
	self.haloSwitch.cb:SetWide(150)
	self.haloSwitch.cb.state = GetConVar("party_disable_halo"):GetBool() and true or false
	self.haloSwitch.cb:SetState(self.haloSwitch.cb.state, true)
	self.haloSwitch.cb.OnStateChanged = function(s, state, instant)
		GetConVar("party_disable_halo"):SetBool(tobool(state))
	end
	self.haloSwitch.cb.Think = function(s)
		local new = GetConVar("party_disable_halo"):GetBool() and true or false
		local old = s.state

		if old != new then
			s:SetState(new)
		end
	end

	self.hudSwitch = self.layout:Add("Panel")
	self.hudSwitch:Dock(TOP)
	self.hudSwitch:SetTall(34)

	self.hudSwitch.text = self.hudSwitch:Add("DLabel")
	self.hudSwitch.text:Dock(FILL)
	self.hudSwitch.text:DockMargin(16, 0, 0, 0)
	self.hudSwitch.text:SetText("Party HUD")
	self.hudSwitch.text:SetFont("PARTY.Config.Checkbox")
	self.hudSwitch.text:SetContentAlignment(TEXT_ALIGN_LEFT)
	self.hudSwitch.text:SetTextColor(Color(200, 200, 200))

	self.hudSwitch.cb = self.hudSwitch:Add("XeninUI.Checkbox")
	self.hudSwitch.cb:Dock(RIGHT)
	self.hudSwitch.cb:DockMargin(0, 0, 16 + 16, 0)
	self.hudSwitch.cb:SetWide(150)
	self.hudSwitch.cb.state = GetConVar("party_disable_hud"):GetBool() and true or false
	self.hudSwitch.cb:SetState(self.hudSwitch.cb.state, true)
	self.hudSwitch.cb.OnStateChanged = function(s, state, instant)
		GetConVar("party_disable_hud"):SetBool(tobool(state))
	end
	self.hudSwitch.cb.Think = function(s)
		local new = GetConVar("party_disable_hud"):GetBool() and true or false
		local old = s.state

		if old != new then
			s:SetState(new)
		end
	end

	self.pingSection = self.layout:Add("Panel")
	self.pingSection:Dock(TOP)
	self.pingSection:SetTall(40)
	self.pingSection:DockMargin(0, 20, 0, 0)

	self.pingTitle = self.pingSection:Add("DLabel")
	self.pingTitle:Dock(TOP)
	self.pingTitle:SetFont("PARTY.Config.Title")
	self.pingTitle:SetTextColor(Color(210, 210, 210))
	self.pingTitle:SetText("Ping System")
	self.pingTitle:SizeToContentsY()

	self.pingBind = self.layout:Add("Panel")
	self.pingBind:Dock(TOP)
	self.pingBind:SetTall(40)

	self.pingBind.text = self.pingBind:Add("DLabel")
	self.pingBind.text:Dock(FILL)
	self.pingBind.text:DockMargin(16, 0, 0, 0)
	self.pingBind.text:SetText("Ping Keybind")
	self.pingBind.text:SetFont("PARTY.Config.Checkbox")
	self.pingBind.text:SetContentAlignment(TEXT_ALIGN_LEFT)
	self.pingBind.text:SetTextColor(Color(200, 200, 200))

	self.pingBind.button = self.pingBind:Add("XeninUI.Button")
	self.pingBind.button:Dock(RIGHT)
	self.pingBind.button:DockMargin(0, 5, 16 + 16, 5)
	self.pingBind.button:SetWide(150)
	self.pingBind.button:SetTall(30)
	self.pingBind.button:SetText(input.GetKeyName(GetConVar("party_ping_key"):GetInt()) or "NONE")
	self.pingBind.button:SetFont("PARTY.Config.Key")
	self.pingBind.button:SetRoundness(4)
	self.pingBind.button.listening = false
	self.pingBind.button:SetTextColorOn(Color(255, 255, 255))
	self.pingBind.button:SetTextColorOff(Color(200, 200, 200))
	self.pingBind.button:SetBackgroundColorOn(XeninUI.Theme.Green)
	self.pingBind.button:SetBackgroundColorOff(XeninUI.Theme.Navbar)

	self.pingBind.button.DoClick = function(s)
		s.listening = true
		s:SetText("Press any key...")
	end

	self.pingBind.button.Think = function(s)
		if not s.listening then return end

		for k = KEY_FIRST, KEY_LAST do
			if input.IsKeyDown(k) then
				GetConVar("party_ping_key"):SetInt(k)
				s:SetText(input.GetKeyName(k) or "KEY " .. k)
				s.listening = false
				break
			end
		end
	end
	self.pingBind.button:PostInit()

		self.pingChat = self.layout:Add("Panel")
	self.pingChat:Dock(TOP)
	self.pingChat:SetTall(34)

	self.pingChat.text = self.pingChat:Add("DLabel")
	self.pingChat.text:Dock(FILL)
	self.pingChat.text:DockMargin(16, 0, 0, 0)
	self.pingChat.text:SetText("Disable ping chat messages")
	self.pingChat.text:SetFont("PARTY.Config.Checkbox")
	self.pingChat.text:SetContentAlignment(TEXT_ALIGN_LEFT)
	self.pingChat.text:SetTextColor(Color(200, 200, 200))

	self.pingChat.cb = self.pingChat:Add("XeninUI.Checkbox")
	self.pingChat.cb:Dock(RIGHT)
	self.pingChat.cb:DockMargin(0, 0, 16 + 16, 0)
	self.pingChat.cb:SetWide(150)
	self.pingChat.cb.state = GetConVar("party_disable_ping_chat"):GetBool() and true or false
	self.pingChat.cb:SetState(self.pingChat.cb.state, true)
	self.pingChat.cb.OnStateChanged = function(s, state, instant)
		GetConVar("party_disable_ping_chat"):SetBool(tobool(state))
	end
	self.pingChat.cb.Think = function(s)
		local new = GetConVar("party_disable_ping_chat"):GetBool() and true or false
		local old = s.state

		if old != new then
			s:SetState(new)
		end
	end

	self.deathSound = self.layout:Add("Panel")
	self.deathSound:Dock(TOP)
	self.deathSound:SetTall(34)

	self.deathSound.text = self.deathSound:Add("DLabel")
	self.deathSound.text:Dock(FILL)
	self.deathSound.text:DockMargin(16, 0, 0, 0)
	self.deathSound.text:SetText("Disable death ping sounds")
	self.deathSound.text:SetFont("PARTY.Config.Checkbox")
	self.deathSound.text:SetContentAlignment(TEXT_ALIGN_LEFT)
	self.deathSound.text:SetTextColor(Color(200, 200, 200))

	self.deathSound.cb = self.deathSound:Add("XeninUI.Checkbox")
	self.deathSound.cb:Dock(RIGHT)
	self.deathSound.cb:DockMargin(0, 0, 16 + 16, 0)
	self.deathSound.cb:SetWide(150)
	self.deathSound.cb.state = GetConVar("party_disable_death_sound"):GetBool() and true or false
	self.deathSound.cb:SetState(self.deathSound.cb.state, true)
	self.deathSound.cb.OnStateChanged = function(s, state, instant)
		GetConVar("party_disable_death_sound"):SetBool(tobool(state))
	end
	self.deathSound.cb.Think = function(s)
		local new = GetConVar("party_disable_death_sound"):GetBool() and true or false
		local old = s.state

		if old != new then
			s:SetState(new)
		end
	end

	self.CanLayout = true
end

function PANEL:PerformLayout( w, h )
	if !self.CanLayout then return end

	self.layout:SetWide(w - 16)
end

function PANEL:OnForceRefresh()
	self.CanLayout = false

	for k, v in pairs( self:GetChildren() ) do
		v:Remove()
	end

	self:OnActivate()
end

function PANEL:Paint( w, h )
end

vgui.Register( "PARTY.Config", PANEL, "Panel" )
