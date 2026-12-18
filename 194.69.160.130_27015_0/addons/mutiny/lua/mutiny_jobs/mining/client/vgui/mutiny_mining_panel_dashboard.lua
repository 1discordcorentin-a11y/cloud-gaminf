-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/vgui/mutiny_mining_panel_dashboard.lua
local PANEL = {}

function PANEL:Init()
    local T = MUTINY_Mining.Theme

    self:DockPadding(16, 16, 16, 16)
    self._needsLayout = true

    local ply = LocalPlayer()

    self.welcomePanel = self:Add("DPanel")
    self.welcomePanel:Dock(TOP)
    self.welcomePanel:SetTall(80)
    self.welcomePanel:DockMargin(0, 0, 0, 8)
    self.welcomePanel.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Navbar)

        local nick = ply:Nick() or ""
        local level = ply:MUTINY_Mining_GetLevel() or 0
        draw.SimpleText("Welcome back, " .. nick, "Mutiny.Mining.Subtitle", 16, 12, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("Level " .. level, "Mutiny.Mining.Small", 16, 34, T.Accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local xp = ply:MUTINY_Mining_GetXP() or 0
        local xpReq = ply:MUTINY_Mining_XPRequiredForLevel() or 1

        local barX, barY, barW, barH = 16, 56, w - 32, 14
        XeninUI:DrawRoundedBox(barH / 2, barX, barY, barW, barH, T.Bar)

        local ratio = math.Clamp(xp / math.max(xpReq, 1), 0, 1)
        local fillW = ratio * barW
        if fillW > 0 then
            XeninUI:Mask(function()
                XeninUI:DrawRoundedBox(barH / 2, barX, barY, barW, barH, T.Text)
            end, function()
                draw.SimpleLinearGradient(barX, barY, fillW, barH, T.Accent, T.AccentLight, true)
            end)
        end

        local pct = math.floor(ratio * 100)
        draw.SimpleText(string.Comma(xp) .. " / " .. string.Comma(xpReq) .. " XP (" .. pct .. "%)", "Mutiny.Mining.Small", w - 16, 34, T.TextMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end

    self.statsPanel = self:Add("DPanel")
    self.statsPanel:Dock(TOP)
    self.statsPanel:SetTall(60)
    self.statsPanel:DockMargin(0, 0, 0, 8)
    self.statsPanel.Paint = function() end
    self.statsPanel.PerformLayout = function(pnl, w, h)
        local gap = 8
        local badgeW = math.floor((w - gap * (#pnl:GetChildren() - 1)) / #pnl:GetChildren())
        for i, child in ipairs(pnl:GetChildren()) do
            child:SetWide(badgeW)
        end
    end

    local statDefs = {
        {
            label = "Level",
            getValue = function()
                return tostring(ply:MUTINY_Mining_GetLevel() or 0)
            end,
            color = T.Accent,
        },
        {
            label = "Skill Points",
            getValue = function()
                return tostring(ply:MUTINY_Mining_GetSkillPointsTotal() or 0)
            end,
            color = T.Gold,
        },
        {
            label = "Total Minerals",
            getValue = function()
                local inv = ply.MUTINY_Mining_Inventory
                if not inv then return "0" end
                local total = 0
                for _, count in pairs(inv) do
                    total = total + count
                end
                return string.Comma(total)
            end,
            color = T.Green,
        },
    }

    for i, def in ipairs(statDefs) do
        local badge = self.statsPanel:Add("DPanel")
        badge:Dock(LEFT)
        if i < #statDefs then
            badge:DockMargin(0, 0, 8, 0)
        end
        badge.def = def
        badge.Paint = function(pnl, w, h)
            XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Navbar)
            XeninUI:DrawRoundedBox(2, 0, 0, 4, h, pnl.def.color)

            local val = pnl.def.getValue()
            XeninUI:DrawShadowText(val, "Mutiny.Mining.Header", w / 2, h / 2 - 10, T.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 80)
            XeninUI:DrawShadowText(pnl.def.label, "Mutiny.Mining.Small", w / 2, h / 2 + 16, T.TextDim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 60)
        end
    end

    self.mineralLabel = self:Add("DLabel")
    self.mineralLabel:Dock(TOP)
    self.mineralLabel:SetTall(28)
    self.mineralLabel:DockMargin(0, 0, 0, 6)
    self.mineralLabel:SetFont("Mutiny.Mining.Subtitle")
    self.mineralLabel:SetTextColor(T.Text)
    self.mineralLabel:SetText("Mineral Prices")

    self.mineralScroll = self:Add("DScrollPanel")
    self.mineralScroll:Dock(FILL)
    self.mineralScroll.Paint = function() end
    local sbar = self.mineralScroll:GetVBar()
    sbar:SetHideButtons(true)
    sbar.Paint = function() end
    sbar.btnGrip.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(w / 2, 0, 0, w, h, T.TextMuted)
    end

    self.gridPanel = self.mineralScroll:Add("DPanel")
    self.gridPanel:Dock(TOP)
    self.gridPanel.Paint = function() end
end

function PANEL:PerformLayout(w, h)
    if self._needsLayout then
        self._needsLayout = false
        self:BuildContent(w, h)
    end
end

function PANEL:BuildContent(w, h)
    local T = MUTINY_Mining.Theme
    local ply = LocalPlayer()

    local minerals = {}
    if MUTINY_Mining.MineralPrices then
        for _, v in pairs(MUTINY_Mining.MineralPrices) do
            table.insert(minerals, v)
        end
    end

    table.sort(minerals, function(a, b)
        return (a.Price or 0) > (b.Price or 0)
    end)

    if #minerals == 0 then
        self.gridPanel:SetTall(100)
        local empty = self.gridPanel:Add("DPanel")
        empty:Dock(FILL)
        empty.Paint = function(pnl, ew, eh)
            XeninUI:DrawShadowText("No mineral prices available", "Mutiny.Mining.Body", ew / 2, eh / 2, T.TextMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 60)
        end
        return
    end

    local padding = 16
    local gap = 8
    local contentW = w - (padding * 2)
    local columns = contentW >= 700 and 4 or (contentW >= 500 and 3 or 2)
    local cardW = math.floor((contentW - (columns - 1) * gap) / columns)
    local cardH = 120
    local rows = math.ceil(#minerals / columns)

    self.gridPanel:SetTall(rows * cardH + (rows - 1) * gap)

    for i, mineral in ipairs(minerals) do
        local col = (i - 1) % columns
        local row = math.floor((i - 1) / columns)

        local card = self.gridPanel:Add("DPanel")
        card:SetPos(col * (cardW + gap), row * (cardH + gap))
        card:SetSize(cardW, cardH)
        card.mineral = mineral
        card.hoverAlpha = 0

        card.OnCursorEntered = function(pnl)
            pnl.hovering = true
        end
        card.OnCursorExited = function(pnl)
            pnl.hovering = false
        end

        card._paintCol = Color(T.Card.r, T.Card.g, T.Card.b)
        card.Paint = function(pnl, cw, ch)
            pnl.hoverAlpha = Lerp(FrameTime() * 8, pnl.hoverAlpha, pnl.hovering and 1 or 0)

            pnl._paintCol.r = Lerp(pnl.hoverAlpha, T.Card.r, T.CardHover.r)
            pnl._paintCol.g = Lerp(pnl.hoverAlpha, T.Card.g, T.CardHover.g)
            pnl._paintCol.b = Lerp(pnl.hoverAlpha, T.Card.b, T.CardHover.b)
            local bgCol = pnl._paintCol

            XeninUI:DrawRoundedBox(6, 0, 0, cw, ch, bgCol)

            local m = pnl.mineral
            if not m then return end
            local rockInfo = MUTINY_Mining.Rocks and MUTINY_Mining.Rocks[m.Name]
            if not rockInfo then return end

            surface.SetDrawColor(rockInfo.Color or T.Text)
            surface.SetMaterial(MUTINY_Mining.Materials.Diamond)
            surface.DrawTexturedRect(12, 12, 32, 32)

            draw.SimpleText(rockInfo.DisplayName or m.Name, "Mutiny.Mining.Body", 52, 16, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            local inv = ply.MUTINY_Mining_Inventory
            local amt = (inv and inv[m.Name]) or 0
            draw.SimpleText(string.Comma(amt) .. " owned", "Mutiny.Mining.Small", 52, 36, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            draw.SimpleText(MUTINY_Mining.FormatMoney(m.Price), "Mutiny.Mining.Body", 12, 62, T.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            local change = m.Change or 0
            if change > 0 then
                surface.SetDrawColor(T.Text)
                surface.SetMaterial(MUTINY_Mining.Materials.ArrowUpIcon)
                surface.DrawTexturedRect(12, 86, 14, 14)
                draw.SimpleText("+" .. change .. "%", "Mutiny.Mining.Small", 30, 93, T.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            elseif change < 0 then
                surface.SetDrawColor(T.Text)
                surface.SetMaterial(MUTINY_Mining.Materials.ArrowDownIcon)
                surface.DrawTexturedRect(12, 86, 14, 14)
                draw.SimpleText(change .. "%", "Mutiny.Mining.Small", 30, 93, T.Red, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText("--", "Mutiny.Mining.Small", 12, 93, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end
end

function PANEL:Paint(w, h) end

vgui.Register("MutinyMining.Dashboard", PANEL, "DPanel")

