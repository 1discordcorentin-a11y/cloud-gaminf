-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/core/scale.lua
local S = MutinyUI.M

local IsValid = IsValid
local ipairs = ipairs
local pairs = pairs

F4Menu.Fonts = F4Menu.Fonts or {}

function F4Menu:CreateFont(name, size, weight, merge)
	self.Fonts[name] = {size, weight, merge}
	XeninUI:CreateFont(name, S(size + 2) - 2, weight, merge)
end

function F4Menu:RebuildFonts()
	for name, font in pairs(self.Fonts) do
		XeninUI:CreateFont(name, S(font[1] + 2) - 2, font[2], font[3])
	end
end

function F4Menu:FontHeight(font)
	surface.SetFont(font)
	local _, h = surface.GetTextSize("W")

	return h
end

F4Menu:CreateFont("F4Menu.Frame.Title", 28)
F4Menu:CreateFont("F4Menu.Sidebar.Name", 20)
F4Menu:CreateFont("F4Menu.Sidebar.Desc", 16)
F4Menu:CreateFont("F4Menu.Sidebar.DescSmall", 14)
F4Menu:CreateFont("F4Menu.Navigator", 16)
F4Menu:CreateFont("F4Menu.TextEntry", 18)
F4Menu:CreateFont("F4Menu.Checkbox", 18)
F4Menu:CreateFont("F4Menu.Navbar", 25)
F4Menu:CreateFont("F4Menu.Dropdown", 19)

function F4Menu:ScaleFrame(frame)
	frame.title:SetFont("F4Menu.Frame.Title")
	frame.title:SizeToContents()
	if not IsValid(frame.branding) then
		frame.title:DockMargin(S(10), 0, 0, 0)
	end

	frame.closeBtn.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Red, pnl.Alpha))

		local pad = S(12)
		surface.SetDrawColor(pnl.CloseButton)
		surface.SetMaterial(XeninUI.Materials.CloseButton)
		surface.DrawTexturedRect(pad, pad, w - pad * 2, h - pad * 2)
	end
end

function F4Menu:LayoutFrame(frame)
	frame.top:SetTall(S(40))

	if IsValid(frame.branding) then
		frame.branding:SetWide(frame.top:GetTall())
	end

	frame.closeBtn:SetWide(frame.top:GetTall())
end

function F4Menu:ScaleTextEntry(entry)
	entry:SetFont("F4Menu.TextEntry")
	entry.textentry:DockMargin(S(8), S(8), S(8), S(8))

	if IsValid(entry.icon) then
		entry.icon:DockMargin(S(10), S(10), 0, S(10))
	end
end

function F4Menu:ScaleDropdown(panel)
	panel:DockPadding(0, S(8), 0, S(8))

	for _, v in ipairs(panel.choices) do
		v.panel:SetTall(S(48))
		v.panel:SetFont("F4Menu.Dropdown")
		v.panel:SetTextInset(S(16), 0)
	end

	panel.PerformLayout = function(pnl)
		surface.SetFont("F4Menu.Dropdown")

		local wide = S(112)
		for _, v in ipairs(pnl.choices) do
			wide = math.max(wide, surface.GetTextSize(v.str) + S(32))
		end

		pnl:SetSize(wide, S(16) + #pnl.choices * S(48))
	end

	panel:InvalidateLayout(true)
end

local SIDEBAR = {}

function SIDEBAR:CreateDivider(startCol, endCol)
	startCol = startCol or Color(164, 43, 115)
	endCol = endCol or Color(198, 66, 110)

	local divider = self.Scroll:Add("DPanel")
	divider:Dock(TOP)
	divider:SetTall(S(10))
	divider.Paint = function(pnl, w, h)
		local aX, aY = pnl:LocalToScreen()
		local pad = S(4)
		draw.SimpleLinearGradient(aX + pad, aY + pad, w - pad * 2, h - pad * 2, startCol, endCol, true)
	end
end

function SIDEBAR:CreatePanel(name, desc, panelClass, icon, tbl)
	self.BaseClass.CreatePanel(self, name, desc, panelClass, icon, tbl)

	local btn = self.Sidebar[#self.Sidebar]
	local startCol = btn.Tbl.colors[1] or Color(158, 53, 210)
	local endCol = btn.Tbl.colors[2] or Color(109, 77, 213)

	btn:SetTall(S(btn.Tbl.Height or 64))
	btn.DescFont = btn.SmallFont and "F4Menu.Sidebar.DescSmall" or "F4Menu.Sidebar.Desc"
	btn.Paint = function(pnl, w, h)
		XeninUI:Mask(function()
			XeninUI:DrawRoundedBox(0, 0, 0, w, h, color_white)
		end, function()
			local aX, aY = pnl:LocalToScreen()
			draw.SimpleLinearGradient(aX, aY, w, h, ColorAlpha(startCol, pnl.GradientAlpha), ColorAlpha(endCol, pnl.GradientAlpha), true)
		end)

		local pad = S(16)
		local x = icon and h or S(12)
		local y = h / 2 + (pnl.SmallFont and S(1) or 0)
		XeninUI:DrawIcon(pad, pad, h - pad * 2, h - pad * 2, pnl)

		XeninUI:DrawShadowText(name, "F4Menu.Sidebar.Name", x, y, color_white, TEXT_ALIGN_LEFT, desc and TEXT_ALIGN_BOTTOM or TEXT_ALIGN_CENTER, S(1), 125)

		if desc then
			XeninUI:DrawShadowText(desc, pnl.DescFont, x, y, Color(171, 171, 171), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, S(1), 125)
		end
	end
end

vgui.Register("F4Menu.Sidebar", SIDEBAR, "XeninUI.SidebarV2F4")
function F4Menu:CheckboxSize(h)
	h = h + 1
	if h >= 24 then
		return h - h % 2
	end

	return h - h % 4
end

function F4Menu:CheckboxMargins(inner, margin)
	local free = inner - margin * 2
	local extra = free - self:CheckboxSize(free)

	return margin, margin + math.floor(extra / 2), margin, margin + math.ceil(extra / 2)
end

local iconW, iconH, iconR

local function iconMask()
	MutinyUI.Ellipse(iconW / 2, iconH / 2, iconR, iconR, 90, color_white)
end

local function iconCorners()
	surface.SetDrawColor(XeninUI.Theme.Primary)
	surface.DrawRect(0, 0, iconW, iconH)
end

function F4Menu:PaintIconCircle(w, h, outline)
	local r = math.min(w, h) / 2
	iconW, iconH, iconR = w, h, r - 1
	XeninUI:MaskInverse(iconMask, iconCorners)
	MutinyUI.DrawRing(w / 2, h / 2, r, outline and math.max(1, S(1)) or 1.5, outline or XeninUI.Theme.Primary)
end

function F4Menu:RoundAvatar(avatar, edge)
	local inner = avatar.avatar
	local paintInner = function()
		if IsValid(inner) then
			inner:PaintManual()
		end
	end

	avatar.Paint = function(pnl, w, h)
		local r = math.min(w, h) / 2
		MutinyUI.CircleMask(w / 2, h / 2, r, paintInner, edge)
	end
end

local XENIN_TOP = 48

local CATEGORY = {}

function CATEGORY:Init()
	self:SetTopHeight(S(XENIN_TOP))
	self:SetXOffset(S(16))
	self:SetBorder(S(8))
	self:SetLayoutX(S(8))
	self:SetLayoutY(S(8))
	self:SetColumnHeight(S(48))
	self:SetLayoutType(XENINUI_LAYOUT_ROW)

	self.Top.Paint = function(pnl, w, h)
		local roundedBottom = self:GetTall() <= self:GetTopHeight()
		local col = self:GetCategoryColor()

		if col then
			local strip = S(4)
			XeninUI:DrawRoundedBoxEx(self:GetRounded(), 0, 0, w * 0.4, h, col, true, true, roundedBottom, roundedBottom)
			XeninUI:DrawRoundedBoxEx(self:GetRounded(), strip, 0, w - strip, h, pnl.background, false, true, false, roundedBottom)
		else
			XeninUI:DrawRoundedBoxEx(self:GetRounded(), 0, 0, w, h, pnl.background, true, true, roundedBottom, roundedBottom)
		end

		draw.SimpleText(self:GetName(), self:GetFont(), self:GetXOffset(), h / 2, pnl.textColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local size = h / 3
		XeninUI:DrawIconRotated(w - size / 2 - S(16), h / 2, size, size, pnl.rotation, pnl, pnl.textColor)
	end
end

function CATEGORY:SetLayoutType(layoutType)
	self.BaseClass.SetLayoutType(self, layoutType)

	if layoutType == XENINUI_LAYOUT_GRID then
		self.Layout:SetBorder(S(8))
	end
end

function CATEGORY:Expand(state)
	self.Top:LerpColor("textColor", state and self:GetTopTextColorActive() or self:GetTopTextColorHover())
	self.Top:LerpColor("background", state and self:GetTopColorActive() or self:GetTopColorHover())

	local top = self:GetTopHeight()
	local height = state and top + self.Layout:GetTall() or top
	self:SetExpanded(state)

	self.Top.NextHeight = state and self.Top:GetTall() or self:GetTall()
	self.Top:Lerp("NextHeight", height)
	self.invalidateLayout = true

	self:OnToggle(self:GetExpanded())
end

function CATEGORY:CalculateHeight(childrenModifier)
	local height, children = self.BaseClass.CalculateHeight(self, childrenModifier)

	return height - XENIN_TOP + self:GetTopHeight(), children
end

function CATEGORY:FeedData(tbl, index, expand)
	self.BaseClass.FeedData(self, tbl, index, expand)

	if expand then
		self.Top.NextHeight = self.Top.NextHeight - XENIN_TOP + self:GetTopHeight()
		self:InvalidateLayout(true)
	end
end

vgui.Register("F4Menu.Category", CATEGORY, "XeninUI.Category")

