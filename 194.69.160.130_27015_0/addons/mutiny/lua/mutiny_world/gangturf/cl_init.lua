-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/gangturf/cl_init.lua
GANGTURF.Colors = {
    background = Color(22, 22, 22),
    backgroundLight = Color(32, 32, 32),
    navbar = Color(26, 26, 26),
    primary = Color(255, 165, 0),
    accent = Color(255, 120, 50),
    ally = Color(34, 197, 94),
    enemy = Color(239, 68, 68),
    success = Color(34, 197, 94),
    warning = Color(245, 158, 11),
    error = Color(239, 68, 68),
    text = Color(255, 255, 255),
    textMuted = Color(156, 163, 175),
    textDark = Color(107, 114, 128),
    money = Color(34, 197, 94),
    border = Color(45, 45, 45)
}

hook.Add("InitPostEntity", "GANGTURF.ClientInit", function()
    local ss = ScrH() / 1080
    XeninUI:CreateFont("GangTurf.Title", math.Round(28 * ss))
    XeninUI:CreateFont("GangTurf.Header", math.Round(22 * ss))
    XeninUI:CreateFont("GangTurf.Text", math.Round(16 * ss))
    XeninUI:CreateFont("GangTurf.TextSmall", math.Round(14 * ss))
    XeninUI:CreateFont("GangTurf.HUD", math.Round(20 * ss))
    XeninUI:CreateFont("GangTurf.HUDLarge", math.Round(32 * ss))
    XeninUI:CreateFont("GangTurf.Tab", math.Round(18 * ss))
    XeninUI:CreateFont("GangTurf.ZoneLabel", math.Round(26 * ss))
    XeninUI:CreateFont("GangTurf.ZoneStatus", math.Round(20 * ss))

    GANGTURF.State = GANGTURF.State or {
        status = GANGTURF_INACTIVE,
        lastEventEnd = 0,
        targetTerritory = nil,
        initiatingGang = nil,
        participants = {},
        scores = {},
        startTime = 0,
        endTime = 0,
        joinEndTime = 0
    }

    GANGTURF.TerritoryOwners = GANGTURF.TerritoryOwners or {}
end)

function GANGTURF.ShadowText(text, font, x, y, col, alignX, alignY, offset)
    offset = offset or 1
    draw.SimpleText(text, font, x + offset, y + offset, Color(0, 0, 0, 180), alignX, alignY)
    draw.SimpleText(text, font, x, y, col, alignX, alignY)
end

concommand.Add("gangturf_menu", function()
    GANGTURF:OpenTerritoryMenu()
end)

function GANGTURF:OpenTerritoryMenu()
    if IsValid(self.TerritoryMenu) then
        self.TerritoryMenu:Remove()
    end

    self.TerritoryMenu = vgui.Create("DFrame")
    self.TerritoryMenu:SetSize(650, 550)
    self.TerritoryMenu:Center()
    self.TerritoryMenu:MakePopup()
    self.TerritoryMenu:SetTitle("")
    self.TerritoryMenu:ShowCloseButton(false)

    self.TerritoryMenu.Paint = function(pnl, w, h)
        draw.RoundedBox(12, 0, 0, w, h, self.Colors.background)
        draw.RoundedBoxEx(12, 0, 0, w, 50, self.Colors.navbar, true, true, false, false)
        draw.RoundedBox(0, 0, 0, 4, h, self.Colors.primary)

        self.ShadowText("GANG TERRITORIES", "GangTurf.Title", 20, 25, self.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local cooldown = self:GetCooldownRemaining()
        local statusText = cooldown > 0 and ("Cooldown: " .. self:FormatTime(cooldown)) or "Ready"
        local statusColor = cooldown > 0 and self.Colors.error or self.Colors.success
        self.ShadowText(statusText, "GangTurf.TextSmall", w - 20, 25, statusColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local closeBtn = vgui.Create("DButton", self.TerritoryMenu)
    closeBtn:SetPos(610, 10)
    closeBtn:SetSize(30, 30)
    closeBtn:SetText("")
    closeBtn.hoverAmt = 0
    closeBtn.Paint = function(pnl, w, h)
        pnl.hoverAmt = Lerp(FrameTime() * 8, pnl.hoverAmt, pnl:IsHovered() and 1 or 0)
        local col = Color(Lerp(pnl.hoverAmt, 60, 239), Lerp(pnl.hoverAmt, 60, 68), Lerp(pnl.hoverAmt, 60, 68))
        draw.RoundedBox(6, 0, 0, w, h, col)
        self.ShadowText("✕", "GangTurf.Text", w / 2, h / 2, self.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    closeBtn.DoClick = function()
        surface.PlaySound("UI/buttonclick.wav")
        self.TerritoryMenu:Remove()
    end
    closeBtn.OnCursorEntered = function()
        surface.PlaySound("UI/buttonrollover.wav")
    end

    local scroll = vgui.Create("DScrollPanel", self.TerritoryMenu)
    scroll:SetPos(15, 60)
    scroll:SetSize(620, 475)

    local territories = self:GetMapTerritories()
    local myGangID = LocalPlayer():GetGangID()

    for id, territory in pairs(territories) do
        local ownerGangID = self.TerritoryOwners[id]
        local ownerName = ownerGangID and self:GetGangName(ownerGangID) or "Unclaimed"
        local isOwned = ownerGangID and ownerGangID > 0
        local isMine = ownerGangID == myGangID

        local card = vgui.Create("DPanel", scroll)
        card:Dock(TOP)
        card:DockMargin(0, 0, 0, 15)
        card:SetTall(100)

        card.Paint = function(pnl, w, h)
            draw.RoundedBox(8, 0, 0, w, h, self.Colors.backgroundLight)
            draw.RoundedBoxEx(8, 0, 0, w, 45, self.Colors.navbar, true, true, false, false)

            local accentCol = isMine and self.Colors.ally or (isOwned and self.Colors.enemy or self.Colors.primary)
            draw.RoundedBox(0, 0, 0, 4, h, accentCol)

            self.ShadowText(territory.name, "GangTurf.Header", 20, 22, self.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local statusCol = isMine and self.Colors.ally or (isOwned and self.Colors.error or self.Colors.textMuted)
            draw.SimpleText("Owner: " .. ownerName, "GangTurf.Text", 20, 60, statusCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText("$" .. string.Comma(self.Config.Rewards.Money) .. " + " .. self.Config.Rewards.XP .. " XP / " .. (self.Config.Rewards.Interval / 60) .. "min", "GangTurf.TextSmall", 20, 82, self.Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local startBtn = vgui.Create("DButton", card)
        startBtn:SetSize(130, 40)
        startBtn:SetText("")
        startBtn.territoryID = id
        startBtn.hoverAmt = 0

        card.PerformLayout = function(s, w, h)
            startBtn:SetPos(w - 145, 30)
        end

        startBtn.Paint = function(pnl, w, h)
            pnl.hoverAmt = Lerp(FrameTime() * 8, pnl.hoverAmt, pnl:IsHovered() and 1 or 0)

            local cooldown = self:GetCooldownRemaining()
            local isActive = self.State.status ~= GANGTURF_INACTIVE
            local validGang = myGangID and myGangID > 0
            local canStart = not isActive and validGang and cooldown <= 0

            local baseCol, hoverCol, text

            if isActive then
                baseCol, hoverCol = Color(60, 60, 60), Color(70, 70, 70)
                text = "WAR ACTIVE"
            elseif not validGang then
                baseCol, hoverCol = Color(60, 60, 60), Color(70, 70, 70)
                text = "NO GANG"
            elseif cooldown > 0 then
                baseCol, hoverCol = Color(60, 60, 60), Color(70, 70, 70)
                text = self:FormatTime(cooldown)
            else
                baseCol, hoverCol = Color(60, 60, 60), Color(70, 70, 70)
                text = "SCRAP STORE"
            end

            local col = Color(
                Lerp(pnl.hoverAmt, baseCol.r, hoverCol.r),
                Lerp(pnl.hoverAmt, baseCol.g, hoverCol.g),
                Lerp(pnl.hoverAmt, baseCol.b, hoverCol.b)
            )

            draw.RoundedBox(6, 0, 0, w, h, col)
            self.ShadowText(text, "GangTurf.Text", w / 2, h / 2, self.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        startBtn.OnCursorEntered = function()
            surface.PlaySound("UI/buttonrollover.wav")
        end

        startBtn.DoClick = function(pnl)
            surface.PlaySound("buttons/button10.wav")
            notification.AddLegacy("Start turf wars from the Scrap Store.", NOTIFY_GENERIC, 3)
        end
    end

    if table.Count(territories) == 0 then
        local emptyPanel = vgui.Create("DPanel", scroll)
        emptyPanel:Dock(TOP)
        emptyPanel:SetTall(200)
        emptyPanel.Paint = function(pnl, w, h)
            self.ShadowText("No territories configured for this map", "GangTurf.Header", w / 2, h / 2, self.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

