-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/vgui/mutiny_mining_panel_inventory.lua
local PANEL = {}

function PANEL:Init()
    self:DockPadding(16, 16, 16, 16)

    local T = MUTINY_Mining.Theme

    local headerBar = self:Add("DPanel")
    headerBar:Dock(TOP)
    headerBar:SetTall(36)
    headerBar:DockMargin(0, 0, 0, 8)
    headerBar.Paint = function(pnl, w, h)
        draw.SimpleText("Inventory", "Mutiny.Mining.Header", 0, h / 2, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local sellAllBtn = headerBar:Add("DButton")
    sellAllBtn:Dock(RIGHT)
    sellAllBtn:SetWide(120)
    sellAllBtn:SetText("")
    sellAllBtn.Paint = function(btn, w, h)
        local col = btn:IsHovered() and T.RedLight or T.Red
        XeninUI:DrawRoundedBox(4, 0, 4, w, h - 8, col)
        draw.SimpleText("Sell All", "Mutiny.Mining.Small", w / 2, h / 2, T.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    sellAllBtn.DoClick = function()
        net.Start("MUTINY_Mining_Net_SellAllMinerals")
        net.SendToServer()
        if IsValid(MUTINY_Mining.MenuFrame) then
            MUTINY_Mining.MenuFrame:Remove()
        end
    end

    self.capacityBar = self:Add("DPanel")
    self.capacityBar:Dock(TOP)
    self.capacityBar:SetTall(32)
    self.capacityBar:DockMargin(0, 0, 0, 8)
    self.capacityBar.Paint = function(pnl, w, h)
        local ply = LocalPlayer()
        local inv = ply.MUTINY_Mining_Inventory
        local totalMinerals = 0
        if inv then
            for _, count in pairs(inv) do
                totalMinerals = totalMinerals + count
            end
        end
        local capLevel = ply:MUTINY_Mining_GetSkillPoints("Capacity") or 0
        local maxCapacity = (MUTINY_Mining.Skills and MUTINY_Mining.Skills["Capacity"] and MUTINY_Mining.Skills["Capacity"].Levels and MUTINY_Mining.Skills["Capacity"].Levels[capLevel]) or 200

        XeninUI:DrawRoundedBox(6, 0, 0, w, h, T.CardDark)

        local barX, barY, barW, barH = 12, 18, w - 24, 10
        XeninUI:DrawRoundedBox(barH / 2, barX, barY, barW, barH, T.Bar)

        local ratio = math.Clamp(totalMinerals / math.max(maxCapacity, 1), 0, 1)
        local fillW = ratio * barW
        if fillW > 0 then
            XeninUI:Mask(function()
                XeninUI:DrawRoundedBox(barH / 2, barX, barY, barW, barH, color_white)
            end, function()
                local fillCol = ratio < 0.9 and T.Accent or T.Red
                local fillColEnd = ratio < 0.9 and T.AccentLight or T.RedLight
                draw.SimpleLinearGradient(barX, barY, fillW, barH, fillCol, fillColEnd, true)
            end)
        end

        local capacityText = string.Comma(totalMinerals) .. " / " .. string.Comma(maxCapacity)
        draw.SimpleText(capacityText, "Mutiny.Mining.Small", 12, 4, T.TextDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local pct = math.floor(ratio * 100) .. "%"
        draw.SimpleText(pct, "Mutiny.Mining.Small", w - 12, 4, T.TextMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end

    self.scroll = self:Add("XeninUI.ScrollPanel")
    self.scroll:Dock(FILL)

    self._needsLayout = true
end

function PANEL:PerformLayout(w, h)
    if self._needsLayout then
        self._needsLayout = false
        timer.Simple(0, function()
            if not IsValid(self) then return end
            self:BuildContent()
        end)
    end
end

function PANEL:BuildContent()
    local T = MUTINY_Mining.Theme
    local ply = LocalPlayer()

    if IsValid(self.grid) then
        self.grid:Remove()
    end
    if IsValid(self.emptyLabel) then
        self.emptyLabel:Remove()
    end

    local inv = ply.MUTINY_Mining_Inventory
    local ownedMinerals = {}

    if MUTINY_Mining.Rocks and inv then
        for name, rockInfo in pairs(MUTINY_Mining.Rocks) do
            local amount = inv[name] or 0
            if amount > 0 then
                table.insert(ownedMinerals, {
                    name = name,
                    rockInfo = rockInfo,
                    priceInfo = MUTINY_Mining.MineralPrices and MUTINY_Mining.MineralPrices[name],
                    amount = amount,
                })
            end
        end
    end

    table.sort(ownedMinerals, function(a, b)
        if a.amount ~= b.amount then return a.amount > b.amount end
        return a.name < b.name
    end)

    if #ownedMinerals == 0 then
        self.emptyLabel = self.scroll:Add("DPanel")
        self.emptyLabel:Dock(TOP)
        self.emptyLabel:SetTall(200)
        self.emptyLabel.Paint = function(pnl, pw, ph)
            surface.SetDrawColor(T.TextMuted)
            surface.SetMaterial(MUTINY_Mining.Materials.Diamond)
            surface.DrawTexturedRect(pw / 2 - 24, ph / 2 - 56, 48, 48)

            draw.SimpleText("No minerals in inventory", "Mutiny.Mining.Subtitle", pw / 2, ph / 2 + 8, T.TextMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Start mining to collect minerals!", "Mutiny.Mining.Small", pw / 2, ph / 2 + 32, Color(100, 105, 115), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    local gridW = self.scroll:GetWide()
    if gridW < 10 then gridW = self:GetWide() - 32 end

    local cols = gridW >= 550 and 3 or (gridW >= 300 and 2 or 1)
    local gap = 8
    local cardW = math.floor((gridW - (cols - 1) * gap) / cols)
    local cardH = 180
    local rows = math.ceil(#ownedMinerals / cols)
    local totalH = rows * cardH + (rows - 1) * gap

    self.grid = self.scroll:Add("DPanel")
    self.grid:Dock(TOP)
    self.grid:SetTall(totalH)
    self.grid.Paint = function() end

    for i, mineralData in ipairs(ownedMinerals) do
        local mineral = mineralData.name
        local mineralInfo = mineralData.rockInfo
        local mineralPrices = mineralData.priceInfo
        if not mineralPrices then continue end

        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)

        local card = self.grid:Add("DPanel")
        card:SetPos(col * (cardW + gap), row * (cardH + gap))
        card:SetSize(cardW, cardH)
        card.hoverAlpha = 0
        card.Think = function(pnl)
            if pnl:IsHovered() then
                pnl.hoverAlpha = math.Approach(pnl.hoverAlpha, 20, FrameTime() * 200)
            else
                pnl.hoverAlpha = math.Approach(pnl.hoverAlpha, 0, FrameTime() * 200)
            end
        end
        card.Paint = function(pnl, cw, ch)
            XeninUI:DrawRoundedBox(6, 0, 0, cw, ch, T.Card)
            if pnl.hoverAlpha > 0 then
                XeninUI:DrawRoundedBox(6, 0, 0, cw, ch, Color(255, 255, 255, pnl.hoverAlpha))
            end

            local currentInv = LocalPlayer().MUTINY_Mining_Inventory
            local currentAmt = (currentInv and currentInv[mineral]) or 0

            local iconColor = mineralInfo.Color or T.Text
            surface.SetDrawColor(iconColor)
            surface.SetMaterial(MUTINY_Mining.Materials.Diamond)
            surface.DrawTexturedRect(12, 12, 36, 36)

            draw.SimpleText(mineralInfo.DisplayName or mineralInfo.Name, "Mutiny.Mining.Subtitle", 56, 16, T.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(string.Comma(currentAmt) .. " minerals", "Mutiny.Mining.Small", 56, 38, T.TextDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            draw.SimpleText(MUTINY_Mining.FormatMoney(mineralPrices.Price), "Mutiny.Mining.Subtitle", 12, 60, T.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText("per mineral", "Mutiny.Mining.Small", 12, 82, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            local change = mineralPrices.Change or 0
            if change > 0 then
                surface.SetDrawColor(T.Text)
                surface.SetMaterial(MUTINY_Mining.Materials.ArrowUpIcon)
                surface.DrawTexturedRect(12, 102, 14, 14)
                draw.SimpleText("+" .. change .. "%", "Mutiny.Mining.Small", 30, 109, T.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            elseif change < 0 then
                surface.SetDrawColor(T.Text)
                surface.SetMaterial(MUTINY_Mining.Materials.ArrowDownIcon)
                surface.DrawTexturedRect(12, 102, 14, 14)
                draw.SimpleText(change .. "%", "Mutiny.Mining.Small", 30, 109, T.Red, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText("--", "Mutiny.Mining.Small", 12, 109, T.TextMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end

        local btnW = math.floor((cardW - 24) / 2)

        local sellBtn = card:Add("XeninUI.Button")
        sellBtn:SetPos(8, cardH - 48)
        sellBtn:SetSize(btnW, 36)
        sellBtn:SetText("Sell")
        sellBtn:SetFont("Mutiny.Mining.Small")
        sellBtn:SetBackgroundColorOff(T.Green)
        sellBtn:SetBackgroundColorOn(T.GreenLight)
        sellBtn:SetTextColorOff(T.Text)
        sellBtn:SetTextColorOn(T.Text)
        sellBtn:SetRoundness(4)
        sellBtn.DoClick = function()
            local currentInv = LocalPlayer().MUTINY_Mining_Inventory
            local currentAmt = (currentInv and currentInv[mineral]) or 0
            if currentAmt <= 0 then
                surface.PlaySound("common/wpn_denyselect.wav")
                return
            end
            MUTINY_Mining.SellMineralMenu(mineral)
        end
        sellBtn:PostInit()

        local sendBtn = card:Add("XeninUI.Button")
        sendBtn:SetPos(8 + btnW + 8, cardH - 48)
        sendBtn:SetSize(btnW, 36)
        sendBtn:SetText("Send")
        sendBtn:SetFont("Mutiny.Mining.Small")
        sendBtn:SetBackgroundColorOff(T.Accent)
        sendBtn:SetBackgroundColorOn(T.AccentLight)
        sendBtn:SetTextColorOff(T.Text)
        sendBtn:SetTextColorOn(T.Text)
        sendBtn:SetRoundness(4)
        sendBtn.DoClick = function()
            local currentInv = LocalPlayer().MUTINY_Mining_Inventory
            local currentAmt = (currentInv and currentInv[mineral]) or 0
            if currentAmt <= 0 then
                surface.PlaySound("common/wpn_denyselect.wav")
                return
            end
            MUTINY_Mining.SendMineralMenu(mineral)
        end
        sendBtn:PostInit()
    end
end

function PANEL:Paint(w, h) end

vgui.Register("MutinyMining.Inventory", PANEL, "DPanel")

