-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/invite_row.lua

local PlyMeta = FindMetaTable("Player")
local PlyGetParty = PlyMeta.GetParty
local LocalPlayer = LocalPlayer
local IsValid = IsValid
local CurTime = CurTime
local draw_SimpleText = draw.SimpleText
local draw_RoundedBox = draw.RoundedBox

PARTY.Funcs:CreateFont( "HITMAN.Offers.Create.PlayerRow.Name", 15, 0 )
PARTY.Funcs:CreateFont( "HITMAN.Offers.Create.PlayerRow.Label", 18, 0 )

local PANEL = {}

AccessorFunc( PANEL, "sid64", "SteamID64", FORCE_STRING )
AccessorFunc( PANEL, "blocked", "Blocked" )
AccessorFunc( PANEL, "player", "Player" )
AccessorFunc( PANEL, "selected", "Selected" )

function PANEL:Init()
	self:SetText( "" )
	self:SetBlocked( false )
	self:DockMargin( 3, 0, 3, 3 )
end

function PANEL:PostInit()
	if !self:GetPlayer() then

	end

	local party = PlyGetParty(LocalPlayer())
	local p = self:GetPlayer()
	if not party or not IsValid(p) then return end
	local invites = party:GetInvites()
	local sid64 = p:IsBot() and PARTY.Funcs:BotSteamID64( p:Nick() ) or self:GetPlayer():SteamID64()
	local blocked = false

	self.avatar = vgui.Create( "XeninUI.Avatar", self )
	self.avatar:SetSteamID( sid64, 64 )
	self.avatar:SetVertices( 30 )

	self.label = vgui.Create( "DLabel", self )
	self.label:SetFont( "HITMAN.Offers.Create.PlayerRow.Label" )
	self.label:SetText( "" )

	if p:GetParty() then
		blocked = PARTY_ERROR_INVITE_ALREADYINPARTY
	elseif p:GetNW2Bool( "PARTY.BlockInvites" ) and !p:IsBot() then
		blocked = PARTY_ERROR_INVITE_BLOCKEDBYUSER
	elseif invites.active[sid64] then
		blocked = PARTY_ERROR_INVITE_ACTIVE
	elseif invites.history[sid64] and invites.history[sid64] + PARTY.Config.Cooldowns.invite > CurTime() then
		blocked = PARTY_ERROR_INVITE_COOLDOWN
	end

	self:SetBlocked( blocked )

	self.job_name, self.job_color = team.GetName( self:GetPlayer():Team() ), team.GetColor( self:GetPlayer():Team() )

	if self:GetBlocked() then
		self.label:SetTextColor( Color(255,0,0) )

		self.label.Think = function(s)
			local old_text = s:GetText()

			local is_cooldown = self:GetBlocked() == PARTY_ERROR_INVITE_COOLDOWN
			local cd_left = is_cooldown and invites.history[sid64] + PARTY.Config.Cooldowns.invite - CurTime()
			local text = PARTY.Config.InviteErrorsShort[self:GetBlocked()] or "?"

			if is_cooldown then
				text = string.format( text, math.Round( cd_left ) )
			end

			s:SetText( text )

			if old_text != s:GetText() then
				self:InvalidateLayout( true )
			end

			if cd_left and cd_left < 0 then
				s:SetText( "" )
				s:SetTextColor( Color( 200, 200, 200 ) )
				s.Think = nil

				self:SetDisabled( false )
				self:SetCursor( "hand" )
				self:InvalidateLayout( true )
			end
		end

		self:SetCursor( "no" )
		self:SetDisabled( true )
	end

	self.PostInit = true
end

function PANEL:PerformLayout( w, h )
	if not IsValid(self.avatar) then return end

	self.avatar:SetSize( h - 8, h - 8 )
	self.avatar:SetPos( 4 + 4, 4 )

	self.label:SizeToContents()
	self.label:SetPos( w - self.label:GetWide() - 8, h/2 - self.label:GetTall()/2 )
end

function PANEL:Paint(w, h)
	if not self.PostInit then return end
    if not IsValid(self.avatar) then return end

	local x, y = self:LocalToScreen(0, 0)
	render.SetScissorRect(x, y, x + 3, y + h, true)
		draw.RoundedBox(5, 0, 0, w, h, self.job_color or color_white)
	render.SetScissorRect(0, 0, 0, 0, false)

	draw.RoundedBoxEx(8, 3, 0, w, h, self:GetSelected() and XeninUI.Theme.Primary or XeninUI.Theme.Navbar, false, true, false, true)

	if IsValid(self:GetPlayer()) then
		draw.SimpleText(self:GetPlayer():Nick(), "HITMAN.Offers.Create.PlayerRow.Name", 3 + 4 + self.avatar:GetSize() + 4 + 3, h / 2 - 8, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	else
		self:Remove()
	end

	draw.SimpleText(self.job_name, "HITMAN.Offers.Create.PlayerRow.Name", 3 + 4 + self.avatar:GetSize() + 4 + 3, h / 2 + 8, Color(200, 200, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

vgui.Register("PARTY.Party.Invite.Row", PANEL, "DButton")
