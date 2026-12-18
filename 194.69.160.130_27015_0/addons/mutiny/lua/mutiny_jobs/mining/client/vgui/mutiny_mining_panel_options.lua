-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/vgui/mutiny_mining_panel_options.lua
local PANEL = {}

local T = MUTINY_Mining.Theme

function PANEL:Init()
    self:DockPadding(16, 16, 16, 16)

    local ply = LocalPlayer()

    local headerCard = self:Add("DPanel")
    headerCard:Dock(TOP)
    headerCard:SetTall(70)
    headerCard:DockMargin(0, 0, 0, 12)
    headerCard.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, T.Card)
        XeninUI:DrawShadowText("Options", "Mutiny.Mining.Title", 20, 16, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, 80)
        XeninUI:DrawShadowText("These options allow you to customize your mining experience.", "Mutiny.Mining.Body", 20, 44, T.TextDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, 60)
    end

    local scroll = self:Add("XeninUI.ScrollPanel")
    scroll:Dock(FILL)

    local function createToggleRow(parent, labelText, convarName)
        local row = parent:Add("DPanel")
        row:Dock(TOP)
        row:SetTall(50)
        row:DockMargin(0, 0, 0, 6)
        row.Paint = function(pnl, w, h)
            XeninUI:DrawRoundedBox(6, 0, 0, w, h, T.Card)
            draw.SimpleText(labelText, "Mutiny.Mining.Body", 16, h / 2, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local toggle = row:Add("DButton")
        toggle:Dock(RIGHT)
        toggle:SetWide(60)
        toggle:DockMargin(0, 8, 12, 8)
        toggle:SetText("")
        toggle._checked = GetConVar(convarName):GetInt() == 1
        toggle._circleX = toggle._checked and 1 or 0
        toggle.Paint = function(btn, w, h)
            btn._circleX = Lerp(FrameTime() * 10, btn._circleX, btn._checked and 1 or 0)
            local bgCol = T.Accent
            local offCol = T.Disabled
            btn._paintCol = btn._paintCol or Color(0, 0, 0)
            btn._paintCol.r = Lerp(btn._circleX, offCol.r, bgCol.r)
            btn._paintCol.g = Lerp(btn._circleX, offCol.g, bgCol.g)
            btn._paintCol.b = Lerp(btn._circleX, offCol.b, bgCol.b)
            XeninUI:DrawRoundedBox(h / 2, 0, 0, w, h, btn._paintCol)
            local circleX = 4 + btn._circleX * (w - h)
            XeninUI:DrawRoundedBox((h - 8) / 2, circleX, 4, h - 8, h - 8, T.Text)
        end
        toggle.DoClick = function(btn)
            btn._checked = not btn._checked
            local val = btn._checked and "1" or "0"
            ply:ConCommand(convarName .. " " .. val)
        end

        return row
    end

    local function createSliderRow(parent, labelText, convarName)
        local row = parent:Add("DPanel")
        row:Dock(TOP)
        row:SetTall(56)
        row:DockMargin(0, 0, 0, 6)

        local cv = GetConVar(convarName)
        local sliderVal = cv and cv:GetFloat() or 0.5

        row.Paint = function(pnl, w, h)
            XeninUI:DrawRoundedBox(6, 0, 0, w, h, T.Card)
            draw.SimpleText(labelText, "Mutiny.Mining.Body", 16, h / 2, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local barX = w - 220
            local barY = h / 2 - 4
            local barW = 180
            local barH = 8

            XeninUI:DrawRoundedBox(4, barX, barY, barW, barH, T.Bar)
            local fillW = sliderVal * barW
            if fillW > 0 then
                XeninUI:DrawRoundedBox(4, barX, barY, fillW, barH, T.Accent)
            end

            XeninUI:DrawRoundedBox(8, barX + fillW - 8, barY - 4, 16, 16, T.AccentLight)

            draw.SimpleText(math.Round(sliderVal * 100) .. "%", "Mutiny.Mining.Small", w - 12, h / 2, T.TextDim, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local sliderArea = row:Add("DButton")
        sliderArea:SetText("")
        sliderArea.Paint = function() end

        row.PerformLayout = function(pnl, w, h)
            sliderArea:SetPos(w - 230, 0)
            sliderArea:SetSize(200, h)
        end

        sliderArea.OnMousePressed = function(btn, keyCode)
            if keyCode ~= MOUSE_LEFT then return end
            btn._dragging = true
            btn:MouseCapture(true)
        end

        sliderArea.OnMouseReleased = function(btn, keyCode)
            if keyCode ~= MOUSE_LEFT then return end
            btn._dragging = false
            btn:MouseCapture(false)
        end

        sliderArea.Think = function(btn)
            if not btn._dragging then return end
            local x, _ = btn:CursorPos()
            local frac = math.Clamp(x / btn:GetWide(), 0, 1)
            sliderVal = frac
            ply:ConCommand(convarName .. " " .. string.format("%.2f", frac))
        end

        return row
    end

    createToggleRow(scroll, "Display mineral inventory on HUD?", "MUTINY_Mining_DrawMiningInventory")
    createToggleRow(scroll, "Display level progress on HUD?", "MUTINY_Mining_DrawMiningLevel")

    local divider = scroll:Add("DPanel")
    divider:Dock(TOP)
    divider:SetTall(16)
    divider.Paint = function() end

    createSliderRow(scroll, "X position for the inventory HUD", "MUTINY_Mining_InventoryHUD_X")
    createSliderRow(scroll, "Y position for the inventory HUD", "MUTINY_Mining_InventoryHUD_Y")
    createSliderRow(scroll, "X position for the level HUD", "MUTINY_Mining_LevelHUD_X")
    createSliderRow(scroll, "Y position for the level HUD", "MUTINY_Mining_LevelHUD_Y")
end

function PANEL:Paint(w, h) end

vgui.Register("MutinyMining.Options", PANEL, "DPanel")

