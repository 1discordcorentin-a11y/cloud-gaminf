-- oink.industries
-- lua source: addons/mutiny/lua/entities/ent_poker_game/cl_init.lua
include("shared.lua")

ENT.localDeck = {}
ENT.deckPot = NULL
ENT.handStrength = nil
ENT.handValue = nil
ENT.activeCards = {}

local gradientMat = Material("gui/gradient")
local blur = Material("pp/blurscreen")

local potBgColor = Color(13, 13, 13, 220)
local potShadowColor = Color(0, 0, 0, 180)
local pokerSpinAng = Angle()
local pokerBobPos = Vector()

local notificationQueue = {}
local maxNotifications = 5
local notificationDuration = 8

local function DrawBlurRect(x, y, w, h, amount)
    amount = amount or 3
    surface.SetDrawColor(255, 255, 255)
    surface.SetMaterial(blur)
    for i = 1, amount do
        blur:SetFloat("$blur", (i / amount) * 4)
        blur:Recompute()
        render.UpdateScreenEffectTexture()
        render.SetScissorRect(x, y, x + w, y + h, true)
        surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
        render.SetScissorRect(0, 0, 0, 0, false)
    end
end

local function ShadowText(text, font, x, y, col, alignX, alignY, shadowOff)
    shadowOff = shadowOff or 1
    draw.SimpleText(text, font, x + shadowOff, y + shadowOff, Color(0, 0, 0, 180), alignX, alignY)
    draw.SimpleText(text, font, x, y, col, alignX, alignY)
end

function MutinyPoker.AddNotification(text, notifType)
    notifType = notifType or "info"
    local color = MutinyPoker.Colors.text
    if notifType == "success" then
        color = MutinyPoker.Colors.success
    elseif notifType == "error" then
        color = MutinyPoker.Colors.error
    elseif notifType == "warning" then
        color = MutinyPoker.Colors.warning
    elseif notifType == "money" then
        color = MutinyPoker.Colors.money
    elseif notifType == "action" then
        color = MutinyPoker.Colors.accent
    end

    table.insert(notificationQueue, 1, {
        text = text,
        color = color,
        time = CurTime(),
        alpha = 0
    })

    while #notificationQueue > maxNotifications do
        table.remove(notificationQueue)
    end
end

function ENT:CalculateHandStrength()
    if not self.localDeck or #self.localDeck < 1 then
        self.handStrength = nil
        self.handValue = nil
        self.activeCards = {}
        return
    end

    local cards = table.Copy(self.localDeck)
    if self.communityDeck then
        for _, v in pairs(self.communityDeck) do
            if v.reveal then
                cards[#cards + 1] = v
            end
        end
    end

    if #cards < 2 then
        self.handStrength = nil
        self.handValue = nil
        self.activeCards = {}
        return
    end

    self.handStrength, self.handValue = self:getDeckValue(cards)
    self.activeCards = self:GetActiveCards(cards, self.handStrength, self.handValue)
end

function ENT:GetActiveCards(deck, strength, value)
    local active = {}

    if strength == 0 then
        local highRank = math.floor(value)
        for _, card in pairs(deck) do
            if card.rank == highRank then
                active[card.suit .. "_" .. card.rank] = true
                break
            end
        end
    elseif strength == 1 then
        local pairRank = math.floor(value)
        for _, card in pairs(deck) do
            if card.rank == pairRank then
                active[card.suit .. "_" .. card.rank] = true
            end
        end
    elseif strength == 2 then
        local highPair = math.floor(value)
        local lowPair = math.Round((value - highPair) * 100)
        for _, card in pairs(deck) do
            if card.rank == highPair or card.rank == lowPair then
                active[card.suit .. "_" .. card.rank] = true
            end
        end
    elseif strength == 3 then
        local tripRank = math.floor(value)
        for _, card in pairs(deck) do
            if card.rank == tripRank then
                active[card.suit .. "_" .. card.rank] = true
            end
        end
    elseif strength == 4 then
        local highCard = math.floor(value)
        local straightRanks = {}
        for i = highCard - 4, highCard do
            straightRanks[i] = true
        end
        for _, card in pairs(deck) do
            if straightRanks[card.rank] then
                active[card.suit .. "_" .. card.rank] = true
            end
        end
    elseif strength == 5 then
        local suits = {}
        for _, card in pairs(deck) do
            suits[card.suit] = (suits[card.suit] or 0) + 1
        end
        local flushSuit = nil
        for suit, count in pairs(suits) do
            if count >= 5 then flushSuit = suit break end
        end
        if flushSuit then
            for _, card in pairs(deck) do
                if card.suit == flushSuit then
                    active[card.suit .. "_" .. card.rank] = true
                end
            end
        end
    elseif strength == 6 then
        local tripRank = math.floor(value)
        local pairRank = math.Round((value - tripRank) * 100)
        for _, card in pairs(deck) do
            if card.rank == tripRank or card.rank == pairRank then
                active[card.suit .. "_" .. card.rank] = true
            end
        end
    elseif strength == 7 then
        local quadRank = math.floor(value)
        for _, card in pairs(deck) do
            if card.rank == quadRank then
                active[card.suit .. "_" .. card.rank] = true
            end
        end
    elseif strength >= 8 then
        for _, card in pairs(deck) do
            active[card.suit .. "_" .. card.rank] = true
        end
    end

    return active
end

function ENT:Draw()
    self:DrawModel()

    if not IsValid(self.deckPot) then
        self.deckPot = ClientsideModel("models/cards/stack.mdl", RENDERGROUP_BOTH)
        self.deckPot:SetParent(self)
        self.deckPot:SetLocalPos(Vector(0, 0, 39))
        self.deckPot:SetModelScale(1.75)
        self:SyncPotModel()
    end

    if IsValid(self.deckPot) then
        self.deckPot:DrawModel()

        if self:GetGameState() > -1 and self:GetPos():DistToSqr(LocalPlayer():GetPos()) <= 1000 * 1000 then
            local ang = EyeAngles()
            ang.p = 0
            ang.r = 0
            ang:RotateAroundAxis(ang:Up(), -90)
            ang:RotateAroundAxis(ang:Forward(), 90)

            local gameState = self:GetGameState()
            local timerName = "MutinyPoker_intermission" .. self:EntIndex()
            local isIntermission = gameState == 0

            if isIntermission then
                local text
                if timer.Exists(timerName) then
                    text = tostring(math.floor(timer.TimeLeft(timerName)) + 1)
                else
                    text = "..."
                end
                cam.Start3D2D(self.deckPot:GetPos() + self.deckPot:GetUp() * 32, ang, 0.08)
                    surface.SetFont("JobCreator:72")
                    local tw, th = surface.GetTextSize(text)
                    draw.RoundedBox(8, -tw/2 - 16, -th/2 - 8, tw + 32, th + 16, potBgColor)
                    draw.SimpleText(text, "JobCreator:72", 1, 1, potShadowColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    draw.SimpleText(text, "JobCreator:72", 0, 0, MutinyPoker.Colors.money, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                cam.End3D2D()
            elseif self.sidePots and #self.sidePots > 1 then
                local yOffset = 0
                cam.Start3D2D(self.deckPot:GetPos() + self.deckPot:GetUp() * 32, ang, 0.06)
                    for i, pot in ipairs(self.sidePots) do
                        local label = pot.isMain and "Main" or ("Side " .. (i - 1))
                        local amount = MutinyPoker.FormatMoney(pot.amount)
                        local text = label .. ": " .. amount

                        surface.SetFont("JobCreator:48")
                        local tw, th = surface.GetTextSize(text)

                        local bgColor = pot.isMain and potBgColor or Color(30, 20, 10, 220)
                        local textColor = pot.isMain and MutinyPoker.Colors.money or MutinyPoker.Colors.gold

                        draw.RoundedBox(6, -tw/2 - 12, yOffset - th/2 - 6, tw + 24, th + 12, bgColor)
                        draw.SimpleText(text, "JobCreator:48", 1, yOffset + 1, potShadowColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        draw.SimpleText(text, "JobCreator:48", 0, yOffset, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                        yOffset = yOffset + th + 16
                    end
                cam.End3D2D()
            else
                local potAmount = self:GetPot()
                if self.sidePots and #self.sidePots >= 1 then
                    potAmount = self.sidePots[1].amount
                end
                if potAmount <= 0 then
                    potAmount = self:GetPot()
                end
                if self._potStrAmount ~= potAmount then
                    self._potStr = MutinyPoker.FormatMoney(potAmount)
                    self._potStrAmount = potAmount
                end
                local text = self._potStr
                cam.Start3D2D(self.deckPot:GetPos() + self.deckPot:GetUp() * 32, ang, 0.08)
                    surface.SetFont("JobCreator:72")
                    local tw, th = surface.GetTextSize(text)
                    draw.RoundedBox(8, -tw/2 - 16, -th/2 - 8, tw + 32, th + 16, potBgColor)
                    draw.SimpleText(text, "JobCreator:72", 1, 1, potShadowColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    draw.SimpleText(text, "JobCreator:72", 0, 0, MutinyPoker.Colors.money, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                cam.End3D2D()
            end
        end

        pokerSpinAng:SetUnpacked(0, CurTime() % 360 * 10, 0)
        self.deckPot:SetLocalAngles(pokerSpinAng)
        pokerBobPos:SetUnpacked(0, 0, math.sin(CurTime() * 3) + 39)
        self.deckPot:SetLocalPos(pokerBobPos)
    end

    if self:GetPos():Distance(LocalPlayer():GetPos()) > 256 then return end

    for k, v in pairs(self.players) do
        local ent = Entity(v.ind)
        if not IsValid(ent) then continue end

        local ang = EyeAngles()
        ang.p = 0
        ang.r = 0
        ang:RotateAroundAxis(ang:Up(), -90)
        ang:RotateAroundAxis(ang:Forward(), 90)

        local mult = ent:IsPlayer() and 15 or 45
        local pos = ent:IsPlayer() and (ent:EyePos() + ent:GetUp() * mult) or (ent:GetPos() + Vector(0, 0, 80))

        cam.Start3D2D(pos, ang, 0.06)
            local nick = "Player"
            if ent:IsPlayer() then
                nick = ent:Nick()
            elseif v.botName then
                nick = "[Bot] " .. v.botName
            else
                nick = "[Bot]"
            end

            surface.SetFont("JobCreator:48")
            local fontW, fontH = surface.GetTextSize(nick)

            local isCurrentTurn = self:GetGameState() > 0 and self:GetGameState() < 10 and self:GetTurn() == k
            local isWinner = self:GetWinner() > 0 and self:GetWinner() == k
            local isFolded = v.fold

            local statusText = ""
            local statusColor = MutinyPoker.Colors.textMuted
            local hasChips = (v.chipStack or 0) > 0

            if v.strength ~= nil then
                statusText = MutinyPoker.HandStrength[v.strength] or "Unknown"
                statusColor = MutinyPoker.GetStrengthColor(v.strength)
            elseif not hasChips and self:GetGameState() >= 2 and not isFolded then
                statusText = "All in"
                statusColor = MutinyPoker.Colors.gold
            elseif not hasChips then
                statusText = "Buying in..."
                statusColor = MutinyPoker.Colors.warning
            elseif isFolded and v.joinedMidGame then
                statusText = "Next round"
                statusColor = MutinyPoker.Colors.primary
            elseif isFolded then
                statusText = "Folded"
                statusColor = MutinyPoker.Colors.error
            elseif v.lastAction then
                statusText = v.lastAction
                statusColor = MutinyPoker.Colors.accent
            elseif isCurrentTurn then
                statusText = "Thinking..."
                statusColor = MutinyPoker.Colors.warning
            elseif v.ready and self:GetGameState() > 2 then
                statusText = "Waiting"
                statusColor = MutinyPoker.Colors.textMuted
            elseif hasChips and self:GetGameState() <= 0 then
                statusText = "Ready"
                statusColor = MutinyPoker.Colors.success
            end

            surface.SetFont("JobCreator:36")
            local statusW, statusH = surface.GetTextSize(statusText)

            local margin = 16
            local bgW = math.max(fontW, statusW) + margin * 2
            local bgH = fontH + (statusText ~= "" and statusH + 8 or 0) + margin * 2

            local alpha = (isCurrentTurn or isWinner) and 255 or 200

            local accentColor = MutinyPoker.Colors.primary
            if isWinner then
                accentColor = MutinyPoker.Colors.gold
            elseif isFolded then
                accentColor = MutinyPoker.Colors.error
            elseif isCurrentTurn then
                accentColor = MutinyPoker.Colors.success
            end

            draw.RoundedBox(8, -bgW/2, -bgH/2, bgW, bgH, Color(13, 13, 13, alpha))
            surface.SetDrawColor(accentColor.r, accentColor.g, accentColor.b, alpha)
            surface.DrawRect(-bgW/2, -bgH/2, bgW, 4)

            local positionLabel = nil
            local positionColor = Color(255, 255, 255)
            if self:GetGameState() >= 2 then
                if k == self:GetDealer() then
                    positionLabel = "Dealer"
                    positionColor = Color(255, 215, 0)
                elseif k == self:GetSmallBlindPlayer() then
                    positionLabel = "Small blind"
                    positionColor = Color(100, 180, 255)
                elseif k == self:GetBigBlindPlayer() then
                    positionLabel = "Big blind"
                    positionColor = Color(255, 140, 100)
                end
            end

            local aboveBoxY = -bgH/2 - 10

            if isCurrentTurn and self:GetTurnStartTime() > 0 then
                local elapsed = CurTime() - self:GetTurnStartTime()
                local remaining = math.Clamp(1 - (elapsed / 30), 0, 1)
                local timerBarW = bgW - 16
                local timerBarH = 6

                draw.RoundedBox(3, -timerBarW/2, aboveBoxY - timerBarH, timerBarW, timerBarH, Color(40, 40, 40, alpha))

                local timerColor = remaining > 0.3 and MutinyPoker.Colors.success or (remaining > 0.15 and MutinyPoker.Colors.warning or MutinyPoker.Colors.error)
                draw.RoundedBox(3, -timerBarW/2, aboveBoxY - timerBarH, timerBarW * remaining, timerBarH, timerColor)

                aboveBoxY = aboveBoxY - timerBarH - 8
            end

            if positionLabel then
                surface.SetFont("JobCreator:36")
                local lblW, lblH = surface.GetTextSize(positionLabel)
                draw.RoundedBox(6, -lblW/2 - 12, aboveBoxY - lblH - 8, lblW + 24, lblH + 8, Color(0, 0, 0, 240))
                surface.SetDrawColor(positionColor.r, positionColor.g, positionColor.b, alpha)
                surface.DrawRect(-lblW/2 - 12, aboveBoxY - lblH - 8, lblW + 24, 3)
                draw.SimpleText(positionLabel, "JobCreator:36", 1, aboveBoxY - lblH/2 - 4 + 1, Color(0, 0, 0, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText(positionLabel, "JobCreator:36", 0, aboveBoxY - lblH/2 - 4, positionColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            draw.SimpleText(nick, "JobCreator:48", 1, -bgH/2 + margin + 1, Color(0, 0, 0, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            draw.SimpleText(nick, "JobCreator:48", 0, -bgH/2 + margin, MutinyPoker.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

            if statusText ~= "" then
                draw.SimpleText(statusText, "JobCreator:36", 1, -bgH/2 + margin + fontH + 9, Color(0, 0, 0, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
                draw.SimpleText(statusText, "JobCreator:36", 0, -bgH/2 + margin + fontH + 8, statusColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            end

            local chipStack = v.chipStack or 0
            local chipText = MutinyPoker.FormatMoney(chipStack)
            surface.SetFont("JobCreator:32")
            local chipW, chipH = surface.GetTextSize(chipText)
            local chipBoxW = chipW + 24
            local chipBoxH = chipH + 8
            local chipY = bgH/2 + 8

            draw.RoundedBox(6, -chipBoxW/2, chipY, chipBoxW, chipBoxH, Color(13, 13, 13, alpha))
            draw.SimpleText(chipText, "JobCreator:32", 1, chipY + chipBoxH/2 + 1, Color(0, 0, 0, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(chipText, "JobCreator:32", 0, chipY + chipBoxH/2, MutinyPoker.Colors.money, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        cam.End3D2D()
    end
end

function ENT:Initialize()
    self.players = {}
    self.communityDeck = {}
    self.localDeck = {}
    self.sidePots = nil

    self.deckPot = ClientsideModel("models/cards/stack.mdl", RENDERGROUP_BOTH)
    self.deckPot:SetParent(self)
    self.deckPot:SetLocalPos(Vector(0, 0, 39))
    self.deckPot:SetModelScale(1.75)
    self.revealedPlayerCards = {}

    self:SyncPotModel()
end

function ENT:SyncPotModel()
    if not IsValid(self.deckPot) then return end
    if not MutinyPoker or not MutinyPoker.BetModels then return end

    local state = self:GetGameState()
    if state < 1 then
        self.deckPot:SetModel("models/cards/stack.mdl")
        self.deckPot:SetModelScale(1.75)
        return
    end

    local pot = self:GetPot()
    local fallback = MutinyPoker.BetModels[#MutinyPoker.BetModels]
    for i = 1, #MutinyPoker.BetModels do
        if pot < MutinyPoker.BetModels[i].val then
            self.deckPot:SetModel(MutinyPoker.BetModels[i].mdl)
            self.deckPot:SetModelScale(MutinyPoker.BetModels[i].scale)
            return
        end
    end
    if fallback then
        self.deckPot:SetModel(fallback.mdl)
        self.deckPot:SetModelScale(fallback.scale)
    end
end

function ENT:OnRemove()
    if IsValid(self.deckPot) then self.deckPot:Remove() end
end

function ENT:Think()
    local gameState = self:GetGameState()

    if gameState ~= self.lastHandState then
        self.lastHandState = gameState
        self.handDirty = true
    end

    if self.handDirty then
        self:CalculateHandStrength()
        self.handDirty = false
    end

    if gameState < 0 then
        self.revealedPlayerCards = nil
        self.sidePots = nil
    elseif gameState <= 1 then
        self.revealedPlayerCards = nil
    elseif gameState < 10 and (self.lastDrawnGameState or 0) >= 10 then
        self.revealedPlayerCards = nil
    end

    self.lastDrawnGameState = gameState

    local timerName = "MutinyPoker_intermission" .. self:EntIndex()
    if self:GetGameState() == 0 and not timer.Exists(timerName) then
        timer.Create(timerName, self.intermission, 1, function() end)
    end
end

function ENT:GetPlayerChipStack()
    local key = self:getPlayerKey(LocalPlayer())
    if not key or not self.players[key] then return 0 end
    return self.players[key].chipStack or 0
end

function ENT:openEntryFeeDerma()
    local w, h = 280, 120

    local win = vgui.Create("DFrame")
    win:SetTitle("")
    win:SetSize(w, h)
    win:Center()
    win:SetDraggable(false)
    win:ShowCloseButton(false)
    win.Paint = function(pnl, pw, ph)
        XeninUI:DrawRoundedBox(8, 0, 0, pw, ph, Color(24, 24, 24))
        XeninUI:DrawRoundedBoxEx(8, 0, 0, pw, 32, MutinyPoker.Colors.primary, true, true, false, false)
        draw.SimpleText("Buy In", "JobCreator:18", pw / 2, 16, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    win:MakePopup()

    local entryFee = self:GetEntryBet()
    local canAfford = MutinyPoker.CanAfford(LocalPlayer(), entryFee)
    local feeText = entryFee > 0 and MutinyPoker.FormatMoney(entryFee) or "Free"

    local feeLabel = vgui.Create("DLabel", win)
    feeLabel:SetPos(0, 40)
    feeLabel:SetSize(w, 24)
    feeLabel:SetText(feeText)
    feeLabel:SetFont("JobCreator:22")
    feeLabel:SetTextColor(canAfford and MutinyPoker.Colors.money or MutinyPoker.Colors.error)
    feeLabel:SetContentAlignment(5)

    local btnW = (w - 30) / 2

    local pay = vgui.Create("DButton", win)
    pay:SetPos(10, h - 40)
    pay:SetSize(btnW, 30)
    pay:SetText(entryFee > 0 and "Pay" or "Join")
    pay:SetFont("JobCreator:16")
    pay:SetTextColor(color_white)
    pay:SetEnabled(canAfford)
    pay.HoverAmount = 0
    pay.Paint = function(btn, bw, bh)
        local col = btn:IsEnabled() and MutinyPoker.Colors.success or Color(60, 60, 60)
        if btn:IsEnabled() and btn:IsHovered() then col = Color(col.r + 20, col.g + 20, col.b + 20) end
        XeninUI:DrawRoundedBox(6, 0, 0, bw, bh, col)
    end
    pay.DoClick = function()
        net.Start("MutinyPoker.PayEntry", false)
            net.WriteEntity(self)
            net.WriteBool(true)
        net.SendToServer()
        win:Close()
    end

    local leave = vgui.Create("DButton", win)
    leave:SetPos(w - btnW - 10, h - 40)
    leave:SetSize(btnW, 30)
    leave:SetText("Leave")
    leave:SetFont("JobCreator:16")
    leave:SetTextColor(color_white)
    leave.Paint = function(btn, bw, bh)
        local col = btn:IsHovered() and MutinyPoker.Colors.error or Color(40, 40, 40)
        XeninUI:DrawRoundedBox(6, 0, 0, bw, bh, col)
    end
    leave.DoClick = function()
        net.Start("MutinyPoker.PayEntry", false)
            net.WriteEntity(self)
            net.WriteBool(false)
        net.SendToServer()
        win:Close()
    end
end

function ENT:openBettingDerma(check, curbet)
    curbet = curbet or 0

    if IsValid(self.bettingWindow) then
        self.bettingWindow:Remove()
    end
    if IsValid(self.leaveWindow) then
        self.leaveWindow:Remove()
        self.leaveRequested = false
    end

    local key = self:getPlayerKey(LocalPlayer())
    local chipStack = key and self.players[key] and self.players[key].chipStack or 0
    local paidBet = key and self.players[key] and self.players[key].paidBet or 0

    local w, h = 260, 142

    local win = vgui.Create("DFrame")
    self.bettingWindow = win
    win:SetTitle("")
    win:SetSize(w, h)
    win:Center()
    win:SetDraggable(false)
    win:ShowCloseButton(false)
    win.Paint = function(pnl, pw, ph)
        XeninUI:DrawRoundedBox(8, 0, 0, pw, ph, Color(24, 24, 24))
    end
    win.Think = function()
        if not IsValid(self) then
            self.bettingWindow = nil
            win:Remove()
            return
        end
        local key = self:getPlayerKey(LocalPlayer())
        if self:GetTurn() ~= key or (key and self.players[key] and self.players[key].ready) then
            self.bettingWindow = nil
            win:Remove()
        end
    end
    win.OnRemove = function()
        self.bettingWindow = nil
    end
    win:MakePopup()

    local timerBarH = 8
    local timerPanel = vgui.Create("DPanel", win)
    timerPanel:SetPos(8, 8)
    timerPanel:SetSize(w - 16, timerBarH)
    timerPanel.Paint = function(pnl, pw, ph)
        XeninUI:DrawRoundedBox(4, 0, 0, pw, ph, Color(40, 40, 40))

        if self:GetTurnStartTime() > 0 then
            local elapsed = CurTime() - self:GetTurnStartTime()
            local remaining = math.Clamp(1 - (elapsed / 30), 0, 1)
            local timerColor = remaining > 0.3 and MutinyPoker.Colors.success or (remaining > 0.15 and MutinyPoker.Colors.warning or MutinyPoker.Colors.error)
            XeninUI:DrawRoundedBox(4, 0, 0, pw * remaining, ph, timerColor)
        end
    end

    local infoH = 28
    local infoPanel = vgui.Create("DPanel", win)
    infoPanel:SetPos(8, 8 + timerBarH + 4)
    infoPanel:SetSize(w - 16, infoH)
    infoPanel.Paint = function(pnl, pw, ph)
        XeninUI:DrawRoundedBox(4, 0, 0, pw, ph, Color(30, 30, 30))
        draw.SimpleText(MutinyPoker.FormatMoney(chipStack), "JobCreator:16", 10, ph/2, MutinyPoker.Colors.money, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if self.handStrength then
            local handName = MutinyPoker.HandStrength[self.handStrength] or "?"
            draw.SimpleText(handName, "JobCreator:16", pw - 10, ph/2, MutinyPoker.GetStrengthColor(self.handStrength), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    local bigBlind = self:GetBigBlind() or 100
    local selectedBet
    if check then
        if curbet > 0 then
            selectedBet = math.min(curbet * 2, chipStack)
        else
            selectedBet = math.min(bigBlind, chipStack)
        end
    else
        selectedBet = math.min(curbet * 2, chipStack + paidBet)
    end
    local btnY = 8 + timerBarH + 4 + infoH + 4
    local btnH = 28
    local gap = 6
    local btnW = (w - 16 - gap * 2) / 3

    if check then
        local isBBOption = curbet > 0

        local checkBtn = vgui.Create("DButton", win)
        checkBtn:SetPos(8, btnY)
        checkBtn:SetSize(btnW, btnH)
        checkBtn:SetText("Check")
        checkBtn:SetFont("JobCreator:14")
        checkBtn:SetTextColor(color_white)
        checkBtn.Paint = function(btn, bw, bh)
            local col = btn:IsHovered() and Color(79, 150, 255) or MutinyPoker.Colors.primary
            XeninUI:DrawRoundedBox(6, 0, 0, bw, bh, col)
        end
        checkBtn.DoClick = function()
            net.Start("MutinyPoker.BettingAction", false)
                net.WriteEntity(self)
                net.WriteUInt(0, 3)
                net.WriteUInt(0, 32)
            net.SendToServer()
        end

        local canBet = isBBOption and (chipStack > curbet) or (chipStack >= bigBlind)

        local betBtn = vgui.Create("DButton", win)
        betBtn:SetPos(8 + btnW + gap, btnY)
        betBtn:SetSize(btnW, btnH)
        betBtn:SetFont("JobCreator:14")
        betBtn:SetTextColor(color_white)
        betBtn:SetEnabled(canBet)
        local function updateBetBtnText()
            if selectedBet >= chipStack then
                betBtn:SetText("All in")
            else
                betBtn:SetText(isBBOption and "Raise" or "Bet")
            end
        end
        updateBetBtnText()
        betBtn.Paint = function(btn, bw, bh)
            local col = btn:IsEnabled() and (btn:IsHovered() and Color(66, 224, 133) or MutinyPoker.Colors.success) or Color(60, 60, 60)
            XeninUI:DrawRoundedBox(6, 0, 0, bw, bh, col)
        end
        betBtn.DoClick = function()
            if selectedBet <= 0 then return end
            if isBBOption then
                if selectedBet <= curbet then return end
            else
                if selectedBet < bigBlind then return end
            end
            net.Start("MutinyPoker.BettingAction", false)
                net.WriteEntity(self)
                net.WriteUInt(isBBOption and 3 or 1, 3)
                net.WriteUInt(selectedBet, 32)
            net.SendToServer()
        end

        local foldBtn = vgui.Create("DButton", win)
        foldBtn:SetPos(8 + btnW * 2 + gap * 2, btnY)
        foldBtn:SetSize(btnW, btnH)
        foldBtn:SetText("Fold")
        foldBtn:SetFont("JobCreator:14")
        foldBtn:SetTextColor(color_white)
        foldBtn.Paint = function(btn, bw, bh)
            local col = btn:IsHovered() and Color(255, 88, 88) or MutinyPoker.Colors.error
            XeninUI:DrawRoundedBox(6, 0, 0, bw, bh, col)
        end
        foldBtn.DoClick = function()
            net.Start("MutinyPoker.BettingAction", false)
                net.WriteEntity(self)
                net.WriteUInt(4, 3)
                net.WriteUInt(0, 32)
            net.SendToServer()
        end

        local sliderY = btnY + btnH + 4
        local sliderPanel = vgui.Create("DPanel", win)
        sliderPanel:SetPos(8, sliderY)
        sliderPanel:SetSize(w - 16, 40)
        sliderPanel.Paint = function() end

        local betLabel = vgui.Create("DLabel", sliderPanel)
        betLabel:SetPos(0, 0)
        betLabel:SetSize(w - 16, 18)
        betLabel:SetFont("JobCreator:16")
        betLabel:SetTextColor(MutinyPoker.Colors.money)
        betLabel:SetContentAlignment(5)
        betLabel:SetText(MutinyPoker.FormatMoney(selectedBet))

        local minBet = isBBOption and (curbet + 1) or bigBlind
        local maxBet = chipStack

        selectedBet = math.floor(selectedBet)
        selectedBet = math.Clamp(selectedBet, minBet, maxBet)
        betLabel:SetText(MutinyPoker.FormatMoney(selectedBet))
        updateBetBtnText()

        local slider = vgui.Create("DSlider", sliderPanel)
        slider:SetPos(0, 20)
        slider:SetSize(w - 16, 16)
        local slideX = (selectedBet - minBet) / math.max(1, maxBet - minBet)
        slider:SetSlideX(math.Clamp(slideX, 0, 1))
        slider.Paint = function(s, sw, sh)
            XeninUI:DrawRoundedBox(4, 0, sh/2 - 3, sw, 6, Color(40, 40, 40))
            XeninUI:DrawRoundedBox(4, 0, sh/2 - 3, sw * s:GetSlideX(), 6, MutinyPoker.Colors.primary)
        end
        slider.TranslateValues = function(s, x, y)
            selectedBet = math.floor(minBet + x * (maxBet - minBet))
            selectedBet = math.Clamp(selectedBet, minBet, maxBet)
            betLabel:SetText(MutinyPoker.FormatMoney(selectedBet))
            updateBetBtnText()
            return x, y
        end
    else
        local callAmount = curbet - paidBet
        local isAllIn = chipStack < callAmount and chipStack > 0
        local canCall = (chipStack >= callAmount or isAllIn) and callAmount > 0
        local canRaise = chipStack > callAmount

        local callBtn = vgui.Create("DButton", win)
        callBtn:SetPos(8, btnY)
        callBtn:SetSize(btnW, btnH)
        callBtn:SetText(isAllIn and "All in" or "Call")
        callBtn:SetFont("JobCreator:14")
        callBtn:SetTextColor(color_white)
        callBtn:SetEnabled(canCall)
        callBtn.Paint = function(btn, bw, bh)
            local col = btn:IsEnabled() and (btn:IsHovered() and Color(79, 150, 255) or MutinyPoker.Colors.primary) or Color(60, 60, 60)
            XeninUI:DrawRoundedBox(6, 0, 0, bw, bh, col)
        end
        callBtn.DoClick = function()
            net.Start("MutinyPoker.BettingAction", false)
                net.WriteEntity(self)
                net.WriteUInt(2, 3)
                net.WriteUInt(0, 32)
            net.SendToServer()
        end

        local raiseBtn = vgui.Create("DButton", win)
        raiseBtn:SetPos(8 + btnW + gap, btnY)
        raiseBtn:SetSize(btnW, btnH)
        raiseBtn:SetFont("JobCreator:14")
        raiseBtn:SetTextColor(color_white)
        raiseBtn:SetEnabled(canRaise)
        local function updateRaiseBtnText()
            if selectedBet >= chipStack + paidBet then
                raiseBtn:SetText("All in")
            else
                raiseBtn:SetText("Raise")
            end
        end
        updateRaiseBtnText()
        raiseBtn.Paint = function(btn, bw, bh)
            local col = btn:IsEnabled() and (btn:IsHovered() and Color(66, 224, 133) or MutinyPoker.Colors.success) or Color(60, 60, 60)
            XeninUI:DrawRoundedBox(6, 0, 0, bw, bh, col)
        end
        raiseBtn.DoClick = function()
            if selectedBet <= curbet then return end
            local clampedBet = math.min(selectedBet, chipStack + paidBet)
            if clampedBet <= curbet then return end
            local raiseAmount = math.min(clampedBet - paidBet, chipStack)
            if raiseAmount <= 0 then return end
            net.Start("MutinyPoker.BettingAction", false)
                net.WriteEntity(self)
                net.WriteUInt(3, 3)
                net.WriteUInt(selectedBet, 32)
            net.SendToServer()
        end

        local foldBtn = vgui.Create("DButton", win)
        foldBtn:SetPos(8 + btnW * 2 + gap * 2, btnY)
        foldBtn:SetSize(btnW, btnH)
        foldBtn:SetText("Fold")
        foldBtn:SetFont("JobCreator:14")
        foldBtn:SetTextColor(color_white)
        foldBtn.Paint = function(btn, bw, bh)
            local col = btn:IsHovered() and Color(255, 88, 88) or MutinyPoker.Colors.error
            XeninUI:DrawRoundedBox(6, 0, 0, bw, bh, col)
        end
        foldBtn.DoClick = function()
            net.Start("MutinyPoker.BettingAction", false)
                net.WriteEntity(self)
                net.WriteUInt(4, 3)
                net.WriteUInt(0, 32)
            net.SendToServer()
        end

        local sliderY = btnY + btnH + 4
        local sliderPanel = vgui.Create("DPanel", win)
        sliderPanel:SetPos(8, sliderY)
        sliderPanel:SetSize(w - 16, 40)
        sliderPanel.Paint = function() end

        local betLabel = vgui.Create("DLabel", sliderPanel)
        betLabel:SetPos(0, 0)
        betLabel:SetSize(w - 16, 18)
        betLabel:SetFont("JobCreator:16")
        betLabel:SetTextColor(MutinyPoker.Colors.money)
        betLabel:SetContentAlignment(5)
        betLabel:SetText(MutinyPoker.FormatMoney(selectedBet))

        local minRaise = curbet + 1
        local maxRaise = chipStack + paidBet

        selectedBet = math.floor(selectedBet)
        selectedBet = math.Clamp(selectedBet, minRaise, maxRaise)
        betLabel:SetText(MutinyPoker.FormatMoney(selectedBet))
        updateRaiseBtnText()

        local slider = vgui.Create("DSlider", sliderPanel)
        slider:SetPos(0, 20)
        slider:SetSize(w - 16, 16)
        local slideX = (selectedBet - minRaise) / math.max(1, maxRaise - minRaise)
        slider:SetSlideX(math.Clamp(slideX, 0, 1))
        slider.Paint = function(s, sw, sh)
            XeninUI:DrawRoundedBox(4, 0, sh/2 - 3, sw, 6, Color(40, 40, 40))
            XeninUI:DrawRoundedBox(4, 0, sh/2 - 3, sw * s:GetSlideX(), 6, MutinyPoker.Colors.primary)
        end
        slider.TranslateValues = function(s, x, y)
            selectedBet = math.floor(minRaise + x * (maxRaise - minRaise))
            selectedBet = math.Clamp(selectedBet, minRaise, maxRaise)
            betLabel:SetText(MutinyPoker.FormatMoney(selectedBet))
            updateRaiseBtnText()
            return x, y
        end
    end
end

function ENT:openLeaveRequest()
    if self.leaveRequested then return end
    self.leaveRequested = true

    if IsValid(self.bettingWindow) then
        self.bettingWindow:Remove()
        self.bettingWindow = nil
    end

    local w, h = 240, 100

    local win = vgui.Create("DFrame")
    self.leaveWindow = win
    win:SetTitle("")
    win:SetSize(w, h)
    win:Center()
    win:SetDraggable(false)
    win:ShowCloseButton(false)
    win.Paint = function(pnl, pw, ph)
        XeninUI:DrawRoundedBox(8, 0, 0, pw, ph, Color(24, 24, 24))
        XeninUI:DrawRoundedBoxEx(8, 0, 0, pw, 28, MutinyPoker.Colors.warning, true, true, false, false)
        draw.SimpleText("Leave Table?", "JobCreator:16", pw / 2, 14, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    win:MakePopup()

    local warnLabel = vgui.Create("DLabel", win)
    warnLabel:SetPos(0, 32)
    warnLabel:SetSize(w, 24)
    warnLabel:SetText("Forfeit pot money!")
    warnLabel:SetFont("JobCreator:14")
    warnLabel:SetTextColor(MutinyPoker.Colors.warning)
    warnLabel:SetContentAlignment(5)

    local btnW = (w - 24) / 2

    local leaveBtn = vgui.Create("DButton", win)
    leaveBtn:SetPos(8, h - 38)
    leaveBtn:SetSize(btnW, 30)
    leaveBtn:SetText("Leave")
    leaveBtn:SetFont("JobCreator:16")
    leaveBtn:SetTextColor(color_white)
    leaveBtn.Paint = function(btn, bw, bh)
        local col = btn:IsHovered() and Color(255, 88, 88) or MutinyPoker.Colors.error
        XeninUI:DrawRoundedBox(6, 0, 0, bw, bh, col)
    end
    leaveBtn.DoClick = function()
        self.leaveRequested = false
        self.leaveWindow = nil
        win:Remove()
        if not IsValid(self) then return end
        net.Start("MutinyPoker.Leave")
            net.WriteEntity(self)
        net.SendToServer()
    end

    local cancelBtn = vgui.Create("DButton", win)
    cancelBtn:SetPos(w - btnW - 8, h - 38)
    cancelBtn:SetSize(btnW, 30)
    cancelBtn:SetText("Cancel")
    cancelBtn:SetFont("JobCreator:16")
    cancelBtn:SetTextColor(color_white)
    cancelBtn.Paint = function(btn, bw, bh)
        local col = btn:IsHovered() and Color(79, 150, 255) or MutinyPoker.Colors.primary
        XeninUI:DrawRoundedBox(6, 0, 0, bw, bh, col)
    end
    cancelBtn.DoClick = function()
        self.leaveRequested = false
        self.leaveWindow = nil
        win:Remove()
        if IsValid(self) and self:GetTurn() == self:getPlayerKey(LocalPlayer()) then
            local key = self:getPlayerKey(LocalPlayer())
            if key and self.players[key] and not self.players[key].fold and not self.players[key].ready then
                self:openBettingDerma(self:GetCheck(), self:GetBet())
            end
        end
    end
end

hook.Add("HUDPaint", "MutinyPoker.HandStrengthHUD", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if not ply:InVehicle() then return end

    local veh = ply:GetVehicle()
    if not IsValid(veh) then return end

    local parent = veh:GetParent()
    if not IsValid(parent) then return end
    if parent:GetClass() ~= "ent_poker_game" then return end

    local ss = ScrH() / 1080

    local poker = parent
    local key = poker:getPlayerKey(ply)
    if not key then return end

    local gameState = poker:GetGameState()
    local bgColor = Color(13, 13, 13, 220)
    local cardW, cardH = 75 * ss, 105 * ss
    local cardSpacing = 8 * ss
    local padding = 12 * ss

    local cards = {}
    if gameState >= 2 and poker.localDeck then
        for _, cardData in pairs(poker.localDeck) do
            if cardData.suit ~= nil and cardData.rank ~= nil then
                table.insert(cards, cardData)
            end
        end
    end

    local communityCards = {}
    if gameState >= 2 and poker.communityDeck then
        for _, cardData in pairs(poker.communityDeck) do
            if cardData.suit ~= nil and cardData.rank ~= nil then
                table.insert(communityCards, cardData)
            end
        end
    end

    local numCards = #cards
    local numCommunity = #communityCards
    local baseX = ScrW() / 2
    local baseY = ScrH() - 12 * ss

    local chipStack = 0
    if key and poker.players[key] then
        chipStack = poker.players[key].chipStack or 0
    end

    local role = nil
    if poker:GetDealer() == key then
        role = "Dealer"
    end
    if poker:GetSmallBlindPlayer() == key then
        role = role and (role .. " / Small blind") or "Small blind"
    end
    if poker:GetBigBlindPlayer() == key then
        role = role and (role .. " / Big blind") or "Big blind"
    end

    local handBoxW = 200 * ss
    local handBoxH = role and 74 * ss or 58 * ss
    local handX = baseX - handBoxW / 2
    local handY = baseY - handBoxH

    DrawBlurRect(handX, handY, handBoxW, handBoxH, 3)
    draw.RoundedBox(8 * ss, handX, handY, handBoxW, handBoxH, bgColor)

    local yOffset = 12 * ss
    if role then
        local roleColor = Color(255, 200, 50)
        if role == "Small blind" then roleColor = Color(100, 180, 255)
        elseif role == "Big blind" then roleColor = Color(255, 130, 80) end
        draw.SimpleText(role, "JobCreator:" .. math.Round(12 * ss), baseX, handY + yOffset, roleColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        yOffset = yOffset + 14 * ss
    end

    draw.SimpleText("Chips: " .. MutinyPoker.FormatMoney(chipStack), "JobCreator:" .. math.Round(14 * ss), baseX, handY + yOffset, MutinyPoker.Colors.money, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    if gameState >= 2 and poker.handStrength then
        local handName = MutinyPoker.HandStrength[poker.handStrength] or "Unknown"
        local handColor = MutinyPoker.GetStrengthColor(poker.handStrength)
        local strength = poker.handStrength

        draw.SimpleText(handName, "JobCreator:" .. math.Round(18 * ss), baseX, handY + yOffset + 20 * ss, handColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local barW = handBoxW - 20 * ss
        local barH = 4 * ss
        local barX = handX + 10 * ss
        local barY = handY + handBoxH - 10 * ss
        draw.RoundedBox(2 * ss, barX, barY, barW, barH, Color(40, 40, 40))
        local fillW = (strength / 9) * barW
        draw.RoundedBox(2 * ss, barX, barY, fillW, barH, handColor)
    elseif gameState >= 2 then
        draw.SimpleText("No Hand Yet", "JobCreator:" .. math.Round(16 * ss), baseX, handY + yOffset + 24 * ss, MutinyPoker.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    elseif gameState == 0 then
        draw.SimpleText("Next round starting...", "JobCreator:" .. math.Round(12 * ss), baseX, handY + yOffset + 20 * ss, MutinyPoker.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    elseif gameState == 1 then
        draw.SimpleText("Waiting for buy-ins...", "JobCreator:" .. math.Round(12 * ss), baseX, handY + yOffset + 20 * ss, MutinyPoker.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        draw.SimpleText("Waiting for players...", "JobCreator:" .. math.Round(12 * ss), baseX, handY + yOffset + 20 * ss, MutinyPoker.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    baseY = handY - 8 * ss

    if numCards > 0 then
        local cardsBoxW = cardW * numCards + cardSpacing * (numCards - 1) + padding * 2
        local cardsBoxH = cardH + padding * 2 + 18 * ss
        local cardsX = baseX - cardsBoxW / 2
        local cardsY = baseY - cardsBoxH

        DrawBlurRect(cardsX, cardsY, cardsBoxW, cardsBoxH, 3)
        draw.RoundedBox(8 * ss, cardsX, cardsY, cardsBoxW, cardsBoxH, bgColor)
        surface.SetDrawColor(MutinyPoker.Colors.primary)
        surface.DrawRect(cardsX, cardsY, cardsBoxW, 3 * ss)

        draw.SimpleText("Your cards", "JobCreator:" .. math.Round(12 * ss), baseX, cardsY + 12 * ss, MutinyPoker.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        for i, cardData in ipairs(cards) do
            local cardX = cardsX + padding + (i - 1) * (cardW + cardSpacing)
            local cardY = cardsY + 22 * ss
            local mat = MutinyPoker.CardMaterials[cardData.suit] and MutinyPoker.CardMaterials[cardData.suit][cardData.rank]

            local isActive = poker.activeCards and poker.activeCards[cardData.suit .. "_" .. cardData.rank] and (poker.handStrength or 0) >= 1

            if isActive then
                local pulse = math.sin(CurTime() * 1.5) * 0.15 + 0.85
                draw.RoundedBox(3 * ss, cardX - 3 * ss, cardY - 3 * ss, cardW + 6 * ss, cardH + 6 * ss, ColorAlpha(Color(255, 255, 0), 255 * pulse))
            end

            if mat then
                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(mat)
                surface.DrawTexturedRect(cardX, cardY, cardW, cardH)
            end
        end

        baseY = cardsY - 8 * ss
    end

    if numCommunity > 0 then
        local commCardW, commCardH = 65 * ss, 91 * ss
        local commSpacing = 6 * ss
        local commPadding = 10 * ss
        local commBoxW = commCardW * numCommunity + commSpacing * (numCommunity - 1) + commPadding * 2
        local commBoxH = commCardH + commPadding * 2 + 18 * ss
        local commX = baseX - commBoxW / 2
        local commY = baseY - commBoxH

        DrawBlurRect(commX, commY, commBoxW, commBoxH, 3)
        draw.RoundedBox(8 * ss, commX, commY, commBoxW, commBoxH, bgColor)
        surface.SetDrawColor(MutinyPoker.Colors.accent)
        surface.DrawRect(commX, commY, commBoxW, 3 * ss)

        draw.SimpleText("Community", "JobCreator:" .. math.Round(12 * ss), baseX, commY + 12 * ss, MutinyPoker.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        for i, cardData in ipairs(communityCards) do
            local cX = commX + commPadding + (i - 1) * (commCardW + commSpacing)
            local cY = commY + 22 * ss
            local mat = MutinyPoker.CardMaterials[cardData.suit] and MutinyPoker.CardMaterials[cardData.suit][cardData.rank]

            local isActive = poker.activeCards and poker.activeCards[cardData.suit .. "_" .. cardData.rank] and (poker.handStrength or 0) >= 1

            if isActive then
                local pulse = math.sin(CurTime() * 1.5) * 0.15 + 0.85
                draw.RoundedBox(3 * ss, cX - 2 * ss, cY - 2 * ss, commCardW + 4 * ss, commCardH + 4 * ss, ColorAlpha(Color(255, 255, 0), 255 * pulse))
            end

            if mat then
                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(mat)
                surface.DrawTexturedRect(cX, cY, commCardW, commCardH)
            end
        end
    end
end)

hook.Add("HUDPaint", "MutinyPoker.NotificationSystem", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if not ply:InVehicle() then return end

    local veh = ply:GetVehicle()
    if not IsValid(veh) then return end

    local parent = veh:GetParent()
    if not IsValid(parent) then return end
    if parent:GetClass() ~= "ent_poker_game" then return end

    local ss = ScrH() / 1080

    local baseX = ScrW() - 20 * ss
    local baseY = ScrH() / 2 - 100 * ss
    local notifW = 240 * ss
    local notifH = 32 * ss
    local spacing = 4 * ss

    for i = #notificationQueue, 1, -1 do
        local notif = notificationQueue[i]
        local age = CurTime() - notif.time

        if age > notificationDuration then
            table.remove(notificationQueue, i)
        else
            local targetAlpha = 255
            if age < 0.3 then
                targetAlpha = (age / 0.3) * 255
            elseif age > notificationDuration - 0.5 then
                targetAlpha = ((notificationDuration - age) / 0.5) * 255
            end
            notif.alpha = Lerp(FrameTime() * 10, notif.alpha, targetAlpha)

            local yOffset = (i - 1) * (notifH + spacing)
            local x = baseX - notifW
            local y = baseY + yOffset

            local slideIn = math.min(1, age / 0.2)
            x = x + (1 - slideIn) * 100 * ss

            draw.RoundedBox(6 * ss, x, y, notifW, notifH, ColorAlpha(Color(13, 13, 13), notif.alpha * 0.85))
            surface.SetDrawColor(notif.color.r, notif.color.g, notif.color.b, notif.alpha)
            surface.DrawRect(x, y, 3 * ss, notifH)

            draw.SimpleText(notif.text, "JobCreator:" .. math.Round(14 * ss), x + 10 * ss, y + notifH / 2, ColorAlpha(notif.color, notif.alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
end)

hook.Add("HUDPaint", "MutinyPoker.RevealedCardsHUD", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if not ply:InVehicle() then return end

    local veh = ply:GetVehicle()
    if not IsValid(veh) then return end

    local parent = veh:GetParent()
    if not IsValid(parent) or parent:GetClass() ~= "ent_poker_game" then return end

    local poker = parent
    local key = poker:getPlayerKey(ply)
    if not key then return end

    local state = poker:GetGameState()
    if state < 10 and state > 0 then
        return
    elseif state <= 0 then
        poker.revealedPlayerCards = nil
        return
    end
    if not poker.revealedPlayerCards then return end
    if not next(poker.revealedPlayerCards) then return end
    if not poker.players then return end

    local ss = ScrH() / 1080

    local cardW, cardH = 55 * ss, 77 * ss
    local cardSpacing = 5 * ss
    local padding = 10 * ss
    local panelSpacing = 12 * ss

    local revealedList = {}
    for k, v in pairs(poker.players) do
        if poker.revealedPlayerCards[k] then
            local name = "Unknown"
            local ent = Entity(v.ind)
            if IsValid(ent) then
                if ent:IsPlayer() then
                    name = ent:Nick()
                else
                    name = "[Bot] " .. (v.botName or "Bot")
                end
            end

            local handName = nil
            local handColor = MutinyPoker.Colors.textMuted
            if v.strength then
                handName = MutinyPoker.HandStrength[v.strength] or "Unknown"
                handColor = MutinyPoker.GetStrengthColor(v.strength)
            end

            revealedList[#revealedList + 1] = {
                key = k,
                name = name,
                cards = poker.revealedPlayerCards[k],
                handName = handName,
                handColor = handColor,
                isWinner = (poker:GetWinner() == k)
            }
        end
    end

    if #revealedList == 0 then return end

    local numCards = 2
    local panelW = cardW * numCards + cardSpacing * (numCards - 1) + padding * 2
    local panelH = cardH + padding * 2 + 36 * ss

    local totalW = panelW * #revealedList + panelSpacing * (#revealedList - 1)
    local startX = (ScrW() - totalW) / 2

    local commCardH = 91 * ss
    local commPadding = 10 * ss
    local commBoxH = commCardH + commPadding * 2 + 18 * ss
    local yourCardsH = 105 * ss + 12 * ss * 2 + 18 * ss
    local handBoxH = 58 * ss

    local baseY = ScrH() - 12 * ss - handBoxH - 8 * ss - yourCardsH - 8 * ss - commBoxH - 20 * ss - panelH

    for i, data in ipairs(revealedList) do
        local panelX = startX + (i - 1) * (panelW + panelSpacing)

        local accentColor = data.isWinner and MutinyPoker.Colors.gold or MutinyPoker.Colors.primary
        local bgColor = Color(13, 13, 13, 230)

        DrawBlurRect(panelX, baseY, panelW, panelH, 3)
        draw.RoundedBox(8 * ss, panelX, baseY, panelW, panelH, bgColor)
        surface.SetDrawColor(accentColor)
        surface.DrawRect(panelX, baseY, panelW, 3 * ss)

        local nameY = baseY + 12 * ss
        draw.SimpleText(data.name, "JobCreator:" .. math.Round(12 * ss), panelX + panelW / 2, nameY, MutinyPoker.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if data.handName then
            local handY = baseY + 26 * ss
            draw.SimpleText(data.handName, "JobCreator:" .. math.Round(10 * ss), panelX + panelW / 2, handY, data.handColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local cardsStartX = panelX + padding
        local cardsY = baseY + 38 * ss

        for j, cardData in ipairs(data.cards) do
            local cX = cardsStartX + (j - 1) * (cardW + cardSpacing)
            local mat = MutinyPoker.CardMaterials and MutinyPoker.CardMaterials[cardData.suit] and MutinyPoker.CardMaterials[cardData.suit][cardData.rank]

            if mat then
                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(mat)
                surface.DrawTexturedRect(cX, cardsY, cardW, cardH)
            end
        end

        if data.isWinner then
            surface.SetDrawColor(MutinyPoker.Colors.gold)
            surface.DrawRect(panelX, baseY + panelH - 3 * ss, panelW, 3 * ss)
        end
    end
end)

local isAtPokerTableFrame = -1
local isAtPokerTableResult = false
local function IsAtPokerTable()
    if isAtPokerTableFrame == FrameNumber() then
        return isAtPokerTableResult
    end
    isAtPokerTableFrame = FrameNumber()
    isAtPokerTableResult = false

    local ply = LocalPlayer()
    if not IsValid(ply) then return false end
    if not ply:InVehicle() then return false end

    local veh = ply:GetVehicle()
    if not IsValid(veh) then return false end

    local parent = veh:GetParent()
    if not IsValid(parent) then return false end

    isAtPokerTableResult = parent:GetClass() == "ent_poker_game"
    return isAtPokerTableResult
end

hook.Add("HUDDrawTargetID", "MutinyPoker.DisableTargetID", function()
    if IsAtPokerTable() then return false end
end)

hook.Add("HUDShouldDraw", "MutinyPoker.DisableHUDElements", function(name)
    if name ~= "DarkRP_EntityDisplay" and name ~= "DarkRP_LocalPlayerHUD" then return end
    if IsAtPokerTable() then
        return false
    end
end)

hook.Add("DrawOverheadInfo", "MutinyPoker.DisableOverhead", function()
    if IsAtPokerTable() then return false end
end)

hook.Add("PreDrawPlayerInfo", "MutinyPoker.DisablePlayerInfo", function()
    if IsAtPokerTable() then return false end
end)

