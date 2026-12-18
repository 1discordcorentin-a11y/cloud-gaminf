-- oink.industries
-- lua source: addons/mutiny/lua/yaws/ui/elements/inputs/cl_combo.lua
local IsValid = IsValid
local ipairs = ipairs
local draw_RoundedBox = draw.RoundedBox

local PANEL = {}

function PANEL:Init()
    local colors = YAWS.UI.ColorScheme()

    self:SetTextColor(colors['text_main'])
    self:SetFont("yaws.6")

    self.disableTint = Color(0, 0, 0, 50)
    self.DropButton.ChevPreviousState = nil
    self.DropButton.Paint = function(s, w, h)

        self.DropButton.ChevPreviousState = YAWS.UI.DrawAnimatedChevron(0, 0, w, h, self.DropButton.ChevPreviousState, self:IsMenuOpen())
    end

    self.frameTime = 0
    self.borderColor = YAWS.UI.ColorScheme()['text_entry_border_inactive']

    self.sideShadow = vgui.Create("yaws.shadow", self:GetParent())
    self.bottomShadow = vgui.Create("yaws.shadow", self:GetParent())
    self.bottomShadow:Down()
end

function PANEL:Paint(w, h)
    self.frameTime = RealFrameTime()
    local colors = YAWS.UI.ColorScheme()

    if(self:IsMenuOpen()) then
        self.borderColor = YAWS.UI.LerpColor(self.frameTime * 5, self.borderColor, colors['text_entry_border_active'])
    else
        self.borderColor = YAWS.UI.LerpColor(self.frameTime * 5, self.borderColor, colors['text_entry_border_inactive'])
    end

    draw.RoundedBox(0, 0, 0, w, h, self.borderColor)
    draw.RoundedBox(0, 1, 1, w - 2, h - 2, colors['input_bg'])

    if(!self:IsEnabled()) then
        draw.RoundedBox(0, 0, 0, w, h, self.disableTint)
        self:DrawTextEntryText(colors["text_placeholder"], colors["theme"], colors["theme"])
    else
        self:DrawTextEntryText(colors["text_main"], colors["theme"], colors["theme"])
    end
end

function PANEL:LayoutShadows(w, h)
    local x,y = self:GetPos()
    if(IsValid(self.sideShadow)) then
        self.sideShadow:SetPos(x + w, y)
        self.sideShadow:SetSize(3, h)
    end

    if(IsValid(self.bottomShadow)) then
        self.bottomShadow:SetPos(x, y + h)
        self.bottomShadow:SetSize(w + 1, 3)
    end
end

function PANEL:PerformLayout(w, h)
    self.DropButton:Dock(RIGHT)
    self.DropButton:DockMargin(0, h * 0.35, h * 0.35, h * 0.35)
    self.DropButton:SetSize(h * 0.55, h * 0.1)

	DButton.PerformLayout( self, w, h )

    self:LayoutShadows(w, h)
end

function PANEL:Dim() end

vgui.Register("yaws.combo", PANEL, "DComboBox")
