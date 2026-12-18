-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/teamdisplay_row.lua

local PlyMeta = FindMetaTable("Player")
local PlySteamID64 = PlyMeta.SteamID64
local LocalPlayer = LocalPlayer

PARTY.Funcs:CreateFont( "PARTY.TeamDisplay.Nick", 22 )
PARTY.Funcs:CreateFont( "PARTY.TeamDisplay.Nick20", 20 )
PARTY.Funcs:CreateFont( "PARTY.TeamDisplay.Nick18", 18 )
PARTY.Funcs:CreateFont( "PARTY.TeamDisplay.Nick15", 15 )

local tintMat = Material( "gui/gradient_up" )

local function TintPoly( w, h, inset )
	local r = h / 2 - inset
	local left, right, mid = inset + r, w - inset - r, h / 2
	local poly = {}

	for i = 0, 12 do
		local a = math.rad( -90 + i * 15 )
		local x, y = right + math.cos( a ) * r, mid + math.sin( a ) * r
		poly[#poly + 1] = { x = x + 0.5, y = y + 0.5, u = x / w, v = math.Clamp( y / h, 0.004, 0.996 ) }
	end

	for i = 0, 12 do
		local a = math.rad( 90 + i * 15 )
		local x, y = left + math.cos( a ) * r, mid + math.sin( a ) * r
		poly[#poly + 1] = { x = x + 0.5, y = y + 0.5, u = x / w, v = math.Clamp( y / h, 0.004, 0.996 ) }
	end

	return poly
end

local PANEL = {}

AccessorFunc( PANEL, "player", "Player" )
AccessorFunc( PANEL, "dead", "Dead" )

function PANEL:Init()
	self:SetAlpha( 0 )

	self.last_change = 0

	self.lerpval_alpha = 1
	self.lerpval_fire = 0

	self.fire_mat = Material( "xenin/party/fire_indicator.png", "smooth" )
	self.skull = Material( "xenin/party/skull.png", "smooth" )
	self:UpdateVisibility()

end

function PANEL:PostInit()
	if not IsValid(self:GetPlayer()) then return end
	self.avatar = vgui.Create( "XeninUI.Avatar", self )
	self.avatar:SetSteamID( self:GetPlayer():SteamID64() or PlySteamID64(LocalPlayer()), 64 )
	self.avatar:SetVertices( 80 )

	self.nick = vgui.Create( "DLabel", self )
	self.nick:SetText( self:GetPlayer():Nick() )
	self.nick:SetTextColor( color_white )

	self.bar_hp = vgui.Create( "Panel", self )
	self.bar_hp.Paint = function( s, w, h )
		local ply = self:GetPlayer()
		if not IsValid(ply) then return end
		local frac = math.Clamp(ply:Health() / math.max(ply:GetMaxHealth(), 1), 0, 1)
		local clr = XeninUI:LerpColor(frac, XeninUI.Theme.Red, XeninUI.Theme.Green )

		local bw = w * frac
		if bw < 2 then return end
		XeninUI:DrawRoundedBox( math.min( h, bw ) / 2, 0, 0, bw, h, clr )
	end

	self:InvalidateLayout(true)
end

function PANEL:ApplyHUDScale(unit, font)
	self.unit = unit
	self.nickFont = font
	self:InvalidateLayout(true)
end

function PANEL:PerformLayout(w, h)
	if w ~= self.polyW or h ~= self.polyH then
		self.tintPoly = TintPoly(w, h, 0)
		self.polyW, self.polyH = w, h
	end
	if not IsValid(self.avatar) or not IsValid(self.nick) or not IsValid(self.bar_hp) then return end
	local unit = self.unit or 1
	local dead = self:GetDead() and true or false
	if self.laidW == w and self.laidH == h and self.laidUnit == unit and self.laidFont == self.nickFont and self.laidDead == dead then return end
	self.laidW, self.laidH, self.laidUnit, self.laidFont, self.laidDead = w, h, unit, self.nickFont, dead
	local gap = math.Round(18 * unit)
	local inset = math.Round(gap / 2)
	local avatarSize = math.max(1, h - gap)
	local textX = gap + avatarSize
	local contentWidth = math.max(1, w - textX - math.Round(17 * unit))
	self.avatar:SetSize(avatarSize, avatarSize)
	self.avatar:SetPos(inset, inset)
	self.nick:SetFont(self.nickFont or "PARTY.TeamDisplay.Nick")
	self.nick:SizeToContents()
	self.nick:SetWide(contentWidth)
	self.nick:SetPos(textX, math.Round((h - self.nick:GetTall()) / 2 - (self:GetDead() and 0 or 9 * unit)))
	self.bar_hp:SetSize(contentWidth, math.max(1, math.Round(10 * unit)))
	self.bar_hp:SetPos(textX, math.Round((h - self.bar_hp:GetTall()) / 2 + 9 * unit))
end

function PANEL:SetDead( b )
	if b and b != self.dead then
		self:SetAlpha( 255 )
		self:AlphaTo( 100, .5, 0 )
		self.bar_hp:Hide()
		self.nick:CenterVertical( .5 )
		self.avatar:Hide()
	end

	self.dead = b
end

function PANEL:DoFireIndicator()
	self.lerpval_fire = 1
	self.last_change = CurTime()
end

function PANEL:Paint( w, h )
	local unit = self.unit or 1
	local dead = self:GetDead()
	local glass = dead and 1 or Lerp( self.lerpval_alpha, 150, 255 ) / 255
	XeninUI:DrawRoundedBox(h / 2, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Navbar, 230 * glass))
	XeninUI:DrawRoundedBox(h / 2, unit, unit, w - 2 * unit, h - 2 * unit, ColorAlpha(XeninUI.Theme.Navbar, 200 * glass))

	local p = self:GetPlayer()

	if not IsValid(p) then self:Remove() return end

	if dead then
		surface.SetMaterial( self.skull )
		surface.SetDrawColor( color_white )
		local size = h - 18 * unit
		surface.DrawTexturedRect(8 * unit, (h - size) / 2, size, size)
		return
	end

	if self:GetAlpha() < 255 then self:SetAlpha( 255 ) end

	local frac = math.Clamp( p:Health() / math.max( p:GetMaxHealth(), 1 ), 0, 1 )
	if frac ~= self.tintFrac then
		self.tintFrac = frac
		self.tintCol = XeninUI:LerpColor( frac, XeninUI.Theme.Red, XeninUI.Theme.Green )
	end

	if self.tintPoly then
		local tint = self.tintCol
		surface.SetMaterial( tintMat )
		surface.SetDrawColor( tint.r, tint.g, tint.b, 50 * glass )
		surface.DrawPoly( self.tintPoly )
	end

	local fadein = self.last_change + 1 > CurTime()
	self.lerpval_alpha = Lerp( FrameTime()*(fadein and 20 or 1), self.lerpval_alpha, fadein and 1 or 0 )

	self.last_hp = self.last_hp or p:Health()
	if p:Health() != self.last_hp then
		self.last_change = CurTime()
		self.last_hp = p:Health()
	end

	self.lerpval_fire = Lerp( FrameTime() * 15, self.lerpval_fire, 0 )

	local _w, _h = 60 * unit, 60 * unit
	local clipping = DisableClipping( true )
		surface.SetMaterial( self.fire_mat )
		surface.SetDrawColor( 255, 255, 255, 255*self.lerpval_fire )
		surface.DrawTexturedRect( w, h/2 - _h/2, _w, _h )
	DisableClipping( clipping )
end

function PANEL:UpdateVisibility()
    local parent = self:GetParent()
    self:SetVisible(not IsValid(parent) or not parent.rowsCollapsed)
end

vgui.Register( "PARTY.TeamDisplay.Row", PANEL, "DPanel" )

local ATTACK_EVENTS = {
	[PLAYERANIMEVENT_ATTACK_PRIMARY] = true,
	[PLAYERANIMEVENT_ATTACK_SECONDARY] = true,
}

hook.Add( "DoAnimationEvent", "PARTY.TeamDisplay.Fire", function( ply, event )
	if not ATTACK_EVENTS[event] then return end

	local client = LocalPlayer()
	local display = IsValid( client ) and client.partyTeamDisplay
	if not IsValid( display ) or not display.player_panels then return end

	for _, row in pairs( display.player_panels ) do
		if IsValid( row ) and row:GetPlayer() == ply then
			local wep = ply:GetActiveWeapon()
			if not IsValid( wep ) or wep:GetPrimaryAmmoType() ~= -1 then
				row:DoFireIndicator()
			end
			break
		end
	end
end )

do
	local client = LocalPlayer()
	if IsValid( client ) and IsValid( client.partyTeamDisplay ) then
		client.partyTeamDisplay:Rebuild()
	end
end


