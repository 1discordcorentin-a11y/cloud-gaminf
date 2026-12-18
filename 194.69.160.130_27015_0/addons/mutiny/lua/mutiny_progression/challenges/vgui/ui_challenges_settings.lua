-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/challenges/vgui/ui_challenges_settings.lua
local PANEL = {}

local gray = Color(170, 170, 170)
function PANEL:Init()
    self.Content = self:Add("XeninUI.ScrollPanel")

    for key, tbl in pairs(Challenges.Settings) do
        local panel = self.Content:Add("XeninUI.Panel")
        panel:Dock(TOP)
        panel:DockMargin(10, 20, 0, 0)
        panel:SetTall(40)
        panel.Paint = function(pnl, w, h)
            local x = 74
            draw.SimpleText(tbl.Name, "XeninUI.SidebarV2.Name", x, h / 4, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(tbl.Description, "XeninUI.SidebarV2.DescSmall", x, h / 4 * 3, gray, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local checkBox = panel:Add("XeninUI.Checkbox.Slider")
        checkBox:Dock(LEFT)
        checkBox:DockMargin(10, 10, 0, 10)
        checkBox:SetWide(50)
        checkBox:SetState(tbl.Value)
        checkBox:UpdateState(true)
        checkBox.OnStateChanged = function(pnl, state)
            GetConVar("mutiny_challenges_" .. key):SetBool(state)
        end
    end
end

function PANEL:PerformLayout(w, h)
    self.Content:SetSize(w, h)
end

vgui.Register("Challenges.Settings", PANEL, "XeninUI.Panel")
