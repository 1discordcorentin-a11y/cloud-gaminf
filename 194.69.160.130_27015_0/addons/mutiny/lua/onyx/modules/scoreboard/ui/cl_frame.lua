-- oink.industries
-- lua source: addons/mutiny/lua/onyx/modules/scoreboard/ui/cl_frame.lua
local COLOR_PRIMARY = onyx:Config('colors.primary')
local COLOR_SECONDARY = onyx:Config('colors.secondary')
local COLOR_TERTIARY = onyx:Config('colors.tertiary')
local COLOR_ACCENT = onyx:Config('colors.accent')
local COLOR_GRAY = Color(149, 149, 149)

local PANEL = {}

function PANEL:Init()
    self:SetTitle("")

    self.blur = onyx.scoreboard.IsBlurActive()

    self.container = self:Add('onyx.Panel')

    local playersTabContent = vgui.Create('onyx.Scoreboard.PlayerList')
    playersTabContent:SetParent(self.container)
    playersTabContent:Dock(FILL)

    self.container.content = playersTabContent
end

function PANEL:PerformLayout(w, h)
    local margin = onyx.ScaleTall(10)

    self.BaseClass.PerformLayout(self, w, h)

    self.container:Dock(FILL)
    self.container:DockMargin(margin, margin, margin, margin)

end

function PANEL:Paint(w, h)
    if (self.blur) then
        onyx.DrawBlurExpensive(self, 9)
        draw.RoundedBox(8, 0, 0, w, h, ColorAlpha(onyx.ColorBetween(COLOR_PRIMARY, color_black), 230))
    else
        self.BaseClass.Paint(self, w, h)
    end
end

function PANEL:Think()
    if (self.closeDisabled) then
        local bindButtonName = input.LookupBinding('+showscores', true)
        local bindButtonInt = bindButtonName and input.GetKeyCode(bindButtonName)
        if (not bindButtonInt) then return end

        local newState = input.IsKeyDown(bindButtonInt)
        if (self.oldState == nil) then
            self.oldState = newState
        elseif (self.oldState ~= newState) then
            if (newState) then
                self:Remove()
            end
            self.oldState = newState
        end
    end
end

onyx.gui.Register('onyx.Scoreboard.Frame', PANEL, 'onyx.Frame')

