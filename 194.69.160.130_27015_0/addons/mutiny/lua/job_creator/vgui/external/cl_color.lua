-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/external/cl_color.lua
local PANEL = {}

local function MakeChannelRow(self, channelColor, key)
    local row = vgui.Create("Panel", self.sliders)
    row:Dock(TOP)

    local input = vgui.Create("XeninUI.TextEntry", row)
    input:Dock(LEFT)
    input:SetText(0)
    input.textentry:SetUpdateOnType(true)

    local slider = vgui.Create("XeninUI.Slider", row)
    slider:Dock(FILL)
    slider:DockMargin(6, 0, 0, 0)
    slider:SetMin(0)
    slider:SetMax(255)
    slider:SetColor(channelColor)

    slider.OnValueChanged = function(pnl, frac)
        local num = math.floor(frac * 255)
        self.lastValid[key] = num
        input:SetText(num)
        self:ColChanged(self:GetValue())
    end

    input.textentry.OnValueChange = function(pnl, value)
        local num = tonumber(value)
        if not num then
            num = self.lastValid[key]
            pnl:SetText(num)
        else
            local clamped = math.Clamp(math.floor(num), 0, 255)
            if clamped ~= num then
                pnl:SetText(clamped)
            end
            num = clamped
        end

        self.lastValid[key] = num
        slider.fraction = num / 255
        slider:InvalidateLayout()
        self:ColChanged(self:GetValue())
    end

    return row, input, slider
end

function PANEL:Init()
    self.lastValid = {r = 0, g = 0, b = 0}

    self.sliders = vgui.Create("Panel", self)
    self.sliders:Dock(LEFT)
    self.sliders:DockMargin(0, 0, 5, 0)

    self.red, self.rInput, self.rSlider = MakeChannelRow(self, XeninUI.Theme.Red, "r")
    self.green, self.gInput, self.gSlider = MakeChannelRow(self, XeninUI.Theme.Green, "g")
    self.blue, self.bInput, self.bSlider = MakeChannelRow(self, XeninUI.Theme.Blue, "b")

    self.preview = vgui.Create("Panel", self)
    self.preview:Dock(FILL)
    self.preview:DockMargin(5, 5, 5, 5)

    self.preview.Paint = function(pnl, w, h)
        draw.RoundedBox(4, 0, 0, w, h, self:GetValue())
    end
end

function PANEL:ColChanged()
end

function PANEL:SetValue(color)
    self.lastValid.r = color.r
    self.lastValid.g = color.g
    self.lastValid.b = color.b

    self.rSlider.fraction = color.r / 255
    self.rInput:SetText(color.r)
    self.gSlider.fraction = color.g / 255
    self.gInput:SetText(color.g)
    self.bSlider.fraction = color.b / 255
    self.bInput:SetText(color.b)
end

function PANEL:GetValue()
    return Color(math.floor(self.rSlider.fraction * 255), math.floor(self.gSlider.fraction * 255), math.floor(self.bSlider.fraction * 255))
end

function PANEL:PerformLayout(w, h)
    self.sliders:SetWide(w * .8)

    self.red:SetTall(h / 3)
    self.rInput:SetWide(self.red:GetWide() * .14)

    self.green:SetTall(h / 3)
    self.gInput:SetWide(self.green:GetWide() * .14)

    self.blue:SetTall(h / 3)
    self.bInput:SetWide(self.blue:GetWide() * .14)
end

vgui.Register("XeninUI.ColorMixer.Fixed", PANEL)

