-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_easyskins_x.lua
local PANEL = {}

function PANEL:Init()
	self.panelTall = self:GetTall()

	self.RefreshCategory = function()
		self:Clear()

		local panel = vgui.Create("p_easyskins_inventory", self)
		panel:SetPos(25, 25)
		panel:SetSize(self:GetWide() - 50, self:GetTall() - 50)
		panel:Init(true)

		self.builtW, self.builtH = self:GetSize()
	end
end

function PANEL:FillPanel()
	self.relayoutAt = SysTime()
end

function PANEL:PerformLayout(w, h)
	if not self.builtW or (self.builtW == w and self.builtH == h) then return end

	self.builtW, self.builtH = w, h
	self.relayoutAt = SysTime() + 0.15
end

function PANEL:Think()
	if not self.relayoutAt or SysTime() < self.relayoutAt then return end
	self.relayoutAt = nil

	self.RefreshCategory()
end

function PANEL:Paint(w, h)
	surface.SetDrawColor(BRICKS_SERVER.Func.GetTheme(3, 50))
	surface.DrawRect(0, 0, w, h)

	surface.SetDrawColor(BRICKS_SERVER.Func.GetTheme(3))
	surface.DrawRect(30, 25, w - 60, 40)
end

vgui.Register("bricks_server_unboxingmenu_easyskins_x", PANEL, "DPanel")

