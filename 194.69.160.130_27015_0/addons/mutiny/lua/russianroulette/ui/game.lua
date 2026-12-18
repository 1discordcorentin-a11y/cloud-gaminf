-- oink.industries
-- lua source: addons/mutiny/lua/russianroulette/ui/game.lua
local PANEL = {}

local EntMeta = FindMetaTable("Entity")
local EntGetPos = EntMeta.GetPos
local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

XeninUI:CreateFont("RussianRoulette.Game.Name", 24)
XeninUI:CreateFont("RussianRoulette.Game.Money", 45)
XeninUI:CreateFont("RussianRoulette.Game.Status", 32)
XeninUI:CreateFont("RussianRoulette.Game.Turn", 28)
XeninUI:CreateFont("RussianRoulette.Game.Button", 18)

local COL_WIN = Color(100, 255, 100)
local COL_LOSS = Color(255, 100, 100)
local COL_PANEL = Color(30, 30, 30, 250)
local COL_CYLINDER = Color(30, 30, 30, 240)
local COL_MONEY_BG = Color(30, 30, 30, 230)
local COL_MONEY = Color(255, 215, 0)
local COL_LOADED = Color(20, 20, 20, 255)
local COL_EMPTY = Color(90, 90, 90, 255)
local COL_TURN = Color(255, 255, 255)
local COL_TURN_LOW = Color(220, 20, 60)

local function UnitRing(steps)
    local ring = {}
    for i = 0, steps do
        local angle = (i / steps) * math.pi * 2
        ring[i + 1] = { math.cos(angle), math.sin(angle) }
    end
    return ring
end

local RING32, RING20, RING16, RING12 = UnitRing(32), UnitRing(20), UnitRing(16), UnitRing(12)

local HEART = {}
for j = 0, 20 do
    local angle = j * math.pi / 10
    HEART[j + 1] = { 16 * math.sin(angle)^3, 13 * math.cos(angle) - 5 * math.cos(2*angle) - 2 * math.cos(3*angle) - math.cos(4*angle) }
end

local function Poly(count)
    local poly = {}
    for i = 1, count do poly[i] = { x = 0, y = 0, u = 0, v = 0 } end
    return poly
end

local function Place(poly, ring, x, y, r)
    for i = 1, #ring do
        local v, u = poly[i], ring[i]
        v.x, v.y = x + u[1] * r, y + u[2] * r
    end
    return poly
end

local function Tint(pnl, key, r, g, b, a)
    local col = pnl[key]
    if not col then
        col = Color(r, g, b, a)
        pnl[key] = col
    end
    col.a = math.min(a, 255)
    return col
end

local function PlayWin()
    if cvCasinoMute:GetBool() then return end
    UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav")
end

local function PlayBlip(pitch, vol)
    if cvCasinoMute:GetBool() then return end
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    UnifiedGambling.Audio.EmitSound(ply, "buttons/blip1.wav", 75, pitch, vol, CHAN_STATIC)
end

function PANEL:Init()
    self:SetSize(ScrW(), ScrH())
    self:SetTitle(RussianRoulette.i18n:get("ui.games.game.countdown", { number = 4 }, "Starting in :number:"))
    self:SetBackgroundWidth(1000)
    self:SetBackgroundHeight(700)
    self:MakePopup()

    self.chambers = {false, false, false, false, false, false}
    self.currentChamber = 1
    self.bulletChamber = 0
    self.gunAngle = 90
    self.targetGunAngle = 90
    self.currentPlayer = nil
    self.gameStarted = false
    self.muzzleFlash = 0
    self.recoilAmount = 0
    self.cylinderRotation = 0
    self.targetCylinderRotation = 0
    self.isSpinning = false
    self.cylinderOffset = 0
    self.chamberFireAnimation = 0
    self.leftSkullAlpha = 0
    self.rightSkullAlpha = 0
    self.skullMat = Material("xenin/party/skull.png", "smooth")
    self.timeRemaining = 0
    self.turnStartTime = 0
    self.isMyTurn = false
    self.showTimer = false

    self.background.Paint = self:CreateBackgroundPaint()
end

function PANEL:CreateBackgroundPaint()
    local oldPaint = self.background.Paint
    return function(pnl, w, h)
        oldPaint(pnl, w, h)

        draw.NoTexture()
        surface.SetDrawColor(25, 25, 25, 100)
        surface.DrawRect(0, 40, w, h - 40)

        if self.muzzleFlash > 0 then
            local alpha = self.muzzleFlash * 255
            surface.SetDrawColor(255, 200, 100, alpha * 0.2)
            surface.DrawRect(0, 0, w, h)

            surface.SetDrawColor(255, 220, 150, alpha)
            draw.NoTexture()
            local gunX, gunY = w/2, h/2 - 20
            for i = 1, 40 do
                local angle = (i / 40) * math.pi * 2
                local dist = 120 + math.random(0, 60)
                surface.DrawLine(gunX, gunY, gunX + math.cos(angle) * dist, gunY + math.sin(angle) * dist)
            end
        end
    end
end

function PANEL:SetInfo(tbl)
    if not tbl then return end

    local leftPlayer = tbl.author or LocalPlayer()
    local rightPlayer = tbl.challenger
    local money = tbl.money or 0
    self.tbl = tbl
    self.gameId = tbl.gameId or 0
    self.authorLives = tbl.authorLives or tbl.lives or 3
    self.challengerLives = tbl.challengerLives or tbl.lives or 3
    self.maxLives = tbl.lives or 3

    self.IdleTimerName = "RussianRoulette.Idle." .. self.gameId
    self:ArmIdleClose()

    local countdown = 4
    self.StartTimerName = "RussianRoulette.Starting." .. self.gameId
    timer.Create(self.StartTimerName, 1, countdown, function()
        if not IsValid(self) then return end

        countdown = countdown - 1

        if countdown > 0 then
            self:SetTitle(RussianRoulette.i18n:get("ui.games.game.countdown", { number = countdown }, "Starting in :number:"))
        else
            self:SetTitle("Russian Roulette")
            self:StartGame()
        end
    end)

    self:CreateLeftPanel(leftPlayer)
    self:CreateRightPanel(rightPlayer)
    self:CreateCenterContent(money, tbl.currency)
    self:CreateGunModel()
    self:CreateChamberDisplay()
    self:CreatePullTriggerButton()
end

function PANEL:ArmIdleClose()
    timer.Create(self.IdleTimerName, 45, 1, function()
        if IsValid(self) then
            self:Remove()
        end
    end)
end

function PANEL:CreatePullTriggerButton()
    self.PullTriggerBtn = self.background:Add("DButton")
    self.PullTriggerBtn:SetSize(160, 40)
    self.PullTriggerBtn:SetText(RussianRoulette.i18n:get("ui.games.game.pullTrigger", nil, "PULL TRIGGER"))
    self.PullTriggerBtn:SetFont("RussianRoulette.Game.Button")
    self.PullTriggerBtn:SetTextColor(Color(255, 255, 255))
    self.PullTriggerBtn:SetVisible(false)
    self.PullTriggerBtn.Alpha = 0
    self.PullTriggerBtn.HoverAlpha = 0
    self.PullTriggerBtn.Paint = function(pnl, w, h)
        local aX, aY = pnl:LocalToScreen()

        BSHADOWS.BeginShadow()
        XeninUI:DrawRoundedBox(6, aX, aY, w, h, Tint(pnl, "TintColor", 220, 20, 60, 200 + pnl.HoverAlpha * 55))
        BSHADOWS.EndShadow(1, 2, 2, 255, 0, 0)
    end
    self.PullTriggerBtn.Think = function(pnl)
        if pnl:IsHovered() then
            pnl.HoverAlpha = math.min(100, pnl.HoverAlpha + FrameTime() * 300)
        else
            pnl.HoverAlpha = math.max(0, pnl.HoverAlpha - FrameTime() * 300)
        end
    end
    self.PullTriggerBtn.DoClick = function(pnl)
        if not self.isMyTurn then return end

        net.Start("RussianRoulette.PullTrigger")
            net.WriteUInt(self.gameId, 24)
        net.SendToServer()

        pnl:SetVisible(false)
        self.isMyTurn = false
        self.showTimer = false
    end
end

function PANEL:CreateLeftPanel(player)
    local isPlayer = IsValid(player) and player:IsPlayer()

    self.LeftPanel = self.background:Add("Panel")
    self.LeftPanel:SetWide(240)
    self.LeftPanel:Dock(LEFT)
    self.LeftPanel:DockMargin(40, 140, 0, 140)
    self.LeftPanel.Alpha = 0
    self.LeftPanel.Paint = function(pnl, w, h)
        local aX, aY = pnl:LocalToScreen()

        BSHADOWS.BeginShadow()
        XeninUI:DrawRoundedBox(6, aX, aY, w, h, COL_PANEL)
        BSHADOWS.EndShadow(1, 2, 2, 255, 0, 0)

        if pnl.Alpha > 0 then
            draw.RoundedBox(6, 0, 0, w, h, Tint(pnl, "TintColor", 255, 255, 255, pnl.Alpha * 0.1))
        end
    end
    self.LeftPanel.Think = function(pnl)
        if self.currentPlayer == self.tbl.author then
            pnl.Alpha = math.min(100, pnl.Alpha + FrameTime() * 400)
        else
            pnl.Alpha = math.max(0, pnl.Alpha - FrameTime() * 400)
        end
    end

    self.LeftAvatar = self.LeftPanel:Add("XeninUI.Avatar")
    self.LeftAvatar:SetVertices(90)
    if isPlayer then
        self.LeftAvatar:SetPlayer(player, 128)
    end
    self.LeftAvatar:Dock(TOP)
    self.LeftAvatar:DockMargin(30, 25, 30, 10)
    self.LeftAvatar:SetTall(180)

    self.LeftName = self.LeftPanel:Add("DLabel")
    self.LeftName:SetFont("RussianRoulette.Game.Name")
    self.LeftName:SetTextColor(color_white)
    self.LeftName:SetContentAlignment(5)
    self.LeftName:SetText(isPlayer and player:Nick() or "Unknown")
    self.LeftName:Dock(TOP)
    self.LeftName:DockMargin(10, 0, 10, 10)

    self.LeftLivesPanel = self.LeftPanel:Add("Panel")
    self.LeftLivesPanel:Dock(TOP)
    self.LeftLivesPanel:SetTall(45)
    self.LeftLivesPanel:DockMargin(10, 5, 10, 15)
    self.LeftLivesPanel.Paint = function(pnl, w, h)
        self:DrawHearts(pnl, w, h, self.authorLives)
    end

    self.LeftPanel.PaintOver = function(pnl, w, h)
        if self.leftSkullAlpha > 0 then
            if IsValid(self.LeftAvatar) then
                self.LeftAvatar:SetVisible(false)
            end
            surface.SetMaterial(self.skullMat)
            surface.SetDrawColor(255, 255, 255, self.leftSkullAlpha)
            local avatarSize = 180
            local avatarX = 30
            local avatarY = 25
            local skullSize = avatarSize * 0.8
            local offsetX = avatarX + (avatarSize - skullSize) / 2
            local offsetY = avatarY + (avatarSize - skullSize) / 2
            surface.DrawTexturedRect(offsetX, offsetY, skullSize, skullSize)
        elseif IsValid(self.LeftAvatar) then
            self.LeftAvatar:SetVisible(true)
        end
    end
end

function PANEL:CreateRightPanel(player)
    local isPlayer = IsValid(player) and player:IsPlayer()

    self.RightPanel = self.background:Add("Panel")
    self.RightPanel:SetWide(240)
    self.RightPanel:Dock(RIGHT)
    self.RightPanel:DockMargin(0, 140, 40, 140)
    self.RightPanel.Alpha = 0
    self.RightPanel.Paint = function(pnl, w, h)
        local aX, aY = pnl:LocalToScreen()

        BSHADOWS.BeginShadow()
        XeninUI:DrawRoundedBox(6, aX, aY, w, h, COL_PANEL)
        BSHADOWS.EndShadow(1, 2, 2, 255, 0, 0)

        if pnl.Alpha > 0 then
            draw.RoundedBox(6, 0, 0, w, h, Tint(pnl, "TintColor", 255, 255, 255, pnl.Alpha * 0.1))
        end
    end
    self.RightPanel.Think = function(pnl)
        if self.currentPlayer == self.tbl.challenger then
            pnl.Alpha = math.min(100, pnl.Alpha + FrameTime() * 400)
        else
            pnl.Alpha = math.max(0, pnl.Alpha - FrameTime() * 400)
        end
    end

    self.RightAvatar = self.RightPanel:Add("XeninUI.Avatar")
    self.RightAvatar:SetVertices(90)
    if isPlayer then
        self.RightAvatar:SetPlayer(player, 128)
    end
    self.RightAvatar:Dock(TOP)
    self.RightAvatar:DockMargin(30, 25, 30, 10)
    self.RightAvatar:SetTall(180)

    self.RightName = self.RightPanel:Add("DLabel")
    self.RightName:SetFont("RussianRoulette.Game.Name")
    self.RightName:SetTextColor(color_white)
    self.RightName:SetContentAlignment(5)
    self.RightName:SetText(isPlayer and player:Nick() or "Unknown")
    self.RightName:Dock(TOP)
    self.RightName:DockMargin(10, 0, 10, 10)

    self.RightLivesPanel = self.RightPanel:Add("Panel")
    self.RightLivesPanel:Dock(TOP)
    self.RightLivesPanel:SetTall(45)
    self.RightLivesPanel:DockMargin(10, 5, 10, 15)
    self.RightLivesPanel.Paint = function(pnl, w, h)
        self:DrawHearts(pnl, w, h, self.challengerLives)
    end

    self.RightPanel.PaintOver = function(pnl, w, h)
        if self.rightSkullAlpha > 0 then
            if IsValid(self.RightAvatar) then
                self.RightAvatar:SetVisible(false)
            end
            surface.SetMaterial(self.skullMat)
            surface.SetDrawColor(255, 255, 255, self.rightSkullAlpha)
            local avatarSize = 180
            local avatarX = 30
            local avatarY = 25
            local skullSize = avatarSize * 0.8
            local offsetX = avatarX + (avatarSize - skullSize) / 2
            local offsetY = avatarY + (avatarSize - skullSize) / 2
            surface.DrawTexturedRect(offsetX, offsetY, skullSize, skullSize)
        elseif IsValid(self.RightAvatar) then
            self.RightAvatar:SetVisible(true)
        end
    end
end

function PANEL:CreateGunModel()
    self.GunModel = self.background:Add("DModelPanel")
    self.GunModel:SetSize(400, 300)
    self.GunModel:SetModel("models/weapons/w_357.mdl")
    self.GunModel:SetMouseInputEnabled(false)

    self.GunModel:SetCamPos(Vector(0, 45, 3))
    self.GunModel:SetLookAt(Vector(0, 0, 0))
    self.GunModel:SetFOV(38)
    self.GunModel:SetAmbientLight(Color(120, 120, 120))
    self.GunModel:SetDirectionalLight(BOX_TOP, Color(220, 220, 220))
    self.GunModel:SetDirectionalLight(BOX_FRONT, Color(180, 180, 180))

    local ent = self.GunModel:GetEntity()
    if IsValid(ent) then
        ent:SetAngles(Angle(0, 90, 0))
    end

    self.GunModel.LayoutEntity = function(pnl, ent)
        if not IsValid(ent) then return end

        local diff = self.targetGunAngle - self.gunAngle
        if math.abs(diff) > 0.1 then
            self.gunAngle = self.gunAngle + diff * FrameTime() * 6
        else
            self.gunAngle = self.targetGunAngle
        end

        local recoilOffset = math.sin(self.recoilAmount * math.pi) * 20
        local pitch = recoilOffset - 5
        ent:SetAngles(Angle(pitch, self.gunAngle, 0))

        self.recoilAmount = math.max(0, self.recoilAmount - FrameTime() * 4)
    end
end

function PANEL:CreateChamberDisplay()
    self.ChamberPanel = self.background:Add("Panel")
    self.ChamberPanel:SetSize(160, 180)
    self.ChamberPanel.Paint = function(pnl, w, h)
        self:DrawCylinder(pnl, w, h)
    end
end

function PANEL:DrawCylinder(pnl, w, h)
    local aX, aY = pnl:LocalToScreen()
    local centerX, centerY = w/2, h/2 + 10
    local radius = 55

    BSHADOWS.BeginShadow()
    XeninUI:DrawRoundedBox(6, aX, aY, w, h, COL_CYLINDER)
    BSHADOWS.EndShadow(1, 2, 2, 200, 0, 0)

    local geo = self.cylinderGeo
    if not geo or geo.w ~= w or geo.h ~= h then
        local arrowY = centerY - radius - 20
        geo = {
            w = w, h = h,
            outer = Place(Poly(33), RING32, centerX, centerY, radius + 8),
            inner = Place(Poly(33), RING32, centerX, centerY, radius),
            chambers = {}, holes = {}, bullets = {},
            arrow = {
                { x = centerX - 8, y = arrowY - 8, u = 0, v = 0 },
                { x = centerX + 8, y = arrowY - 8, u = 0, v = 0 },
                { x = centerX, y = arrowY + 6, u = 0, v = 0 }
            }
        }
        for i = 1, 6 do
            geo.chambers[i], geo.holes[i], geo.bullets[i] = Poly(21), Poly(17), Poly(13)
        end
        self.cylinderGeo = geo
    end

    surface.SetDrawColor(60, 60, 60, 255)
    draw.NoTexture()
    surface.DrawPoly(geo.outer)

    surface.SetDrawColor(40, 40, 40, 255)
    surface.DrawPoly(geo.inner)

    local rotationRad = math.rad(self.cylinderRotation)
    local topChamber = 1
    local smallestY = math.huge

    for i = 1, 6 do
        local baseAngle = math.rad((i - 1) * 60 - 90 - 3)
        local rotatedAngle = baseAngle - rotationRad
        local x = centerX + math.cos(rotatedAngle) * (radius * 0.6)
        local y = centerY + math.sin(rotatedAngle) * (radius * 0.6)

        if y < smallestY then
            smallestY = y
            topChamber = i
        end

        surface.SetDrawColor(self.chambers[i] and COL_LOADED or COL_EMPTY)
        draw.NoTexture()
        surface.DrawPoly(Place(geo.chambers[i], RING20, x, y, 15))

        if not self.chambers[i] then
            surface.SetDrawColor(30, 30, 30, 255)
            surface.DrawPoly(Place(geo.holes[i], RING16, x, y, 8))

            surface.SetDrawColor(184, 115, 51, 255)
            surface.DrawPoly(Place(geo.bullets[i], RING12, x, y, 5))
        end
    end

    self.actualTopChamber = topChamber

    surface.SetDrawColor(220, 20, 60, 200)
    draw.NoTexture()
    surface.DrawPoly(geo.arrow)
end

function PANEL:DrawHearts(pnl, w, h, lives)
    local maxLives = self.maxLives or 3
    local spacing = w / (maxLives + 1)
    local hearts = pnl.hearts
    if not hearts then
        hearts = {}
        pnl.hearts = hearts
    end
    for i = 1, maxLives do
        local x = spacing * i
        local scale = 1.1
        local pulse = 0

        if i == lives and lives > 0 then
            pulse = math.sin(CurTime() * 2) * 0.1
        end

        scale = scale + pulse

        if i <= lives then
            surface.SetDrawColor(220, 20, 60, 255)
        else
            surface.SetDrawColor(60, 60, 60, 100)
        end

        draw.NoTexture()
        local heart = hearts[i]
        if not heart then
            heart = Poly(21)
            hearts[i] = heart
        end
        local cy = h/2
        for j = 1, 21 do
            local v, p = heart[j], HEART[j]
            v.x, v.y = x + scale * p[1], cy - scale * p[2]
        end
        surface.DrawPoly(heart)
    end
end

function PANEL:CreateCenterContent(money, currency)
    self.Money = self.background:Add("DPanel")
    self.Money:Dock(TOP)
    self.Money:DockMargin(100, 50, 100, 0)
    self.Money:SetTall(50)
    currency = currency or RussianRoulette:GetCurrencyIfNil()
    local curr = RussianRoulette:GetCurrency(currency)
    if (currency == "Credits") then
        self.Money.Text = curr:Format(math.floor(money * (1 - UnifiedGambling.Credits.Config.PvPRake)))
    else
        self.Money.Text = curr:Format(money - money * RussianRoulette.Config.ServerTax)
    end
    self.Money.Paint = function(pnl, w, h)
        local aX, aY = pnl:LocalToScreen()

        BSHADOWS.BeginShadow()
        XeninUI:DrawRoundedBox(6, aX, aY, w, h, COL_MONEY_BG)
        BSHADOWS.EndShadow(1, 2, 2, 150, 0, 0)

        XeninUI:DrawShadowText(pnl.Text, "RussianRoulette.Game.Money", w / 2, h / 2, COL_MONEY, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, 125)
    end

    self.StatusText = self.background:Add("DLabel")
    self.StatusText:SetFont("RussianRoulette.Game.Status")
    self.StatusText:SetTextColor(Color(220, 20, 60))
    self.StatusText:SetContentAlignment(5)
    self.StatusText:SetText("")
    self.StatusText:Dock(TOP)
    self.StatusText:DockMargin(30, 5, 30, 0)
    self.StatusText:SetTall(45)

    self.TurnIndicator = self.background:Add("DLabel")
    self.TurnIndicator:SetFont("RussianRoulette.Game.Turn")
    self.TurnIndicator:SetTextColor(Color(255, 255, 255))
    self.TurnIndicator:SetContentAlignment(5)
    self.TurnIndicator:SetText("")
    self.TurnIndicator:Dock(TOP)
    self.TurnIndicator:DockMargin(30, 0, 30, 0)
    self.TurnIndicator:SetTall(30)
    self.TurnIndicator.Think = function(pnl)
        if self.showTimer then
            local timeLeft = math.max(0, 30 - (CurTime() - self.turnStartTime))
            pnl:SetTextColor(timeLeft > 10 and COL_TURN or COL_TURN_LOW)

            local sec = math.ceil(timeLeft)
            if self.isMyTurn and sec >= 1 and sec <= 3 and sec ~= pnl.LastTickSecond then
                pnl.LastTickSecond = sec
                PlayBlip(100 + (3 - sec) * 10, 0.4)
            end

            if pnl.TextSecond ~= sec or pnl.TextMine ~= self.isMyTurn then
                pnl.TextSecond, pnl.TextMine = sec, self.isMyTurn
                local turnText = self.isMyTurn and
                    RussianRoulette.i18n:get("ui.games.game.yourTurn", nil, "YOUR TURN") or
                    RussianRoulette.i18n:get("ui.games.game.opponentTurn", nil, "OPPONENT'S TURN")
                pnl.TurnText = turnText .. " - " .. string.format("%d", sec)
            end

            if pnl:GetText() ~= pnl.TurnText then pnl:SetText(pnl.TurnText) end
        end
    end
end

function PANEL:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)

    local bgW = self.background:GetWide()
    local bgH = self.background:GetTall()

    if IsValid(self.GunModel) then
        self.GunModel:SetPos(bgW/2 - 200, bgH/2 - 100)
    end

    if IsValid(self.ChamberPanel) then
        self.ChamberPanel:SetPos(bgW/2 - 80, bgH - 210)
    end

    if IsValid(self.PullTriggerBtn) then
        self.PullTriggerBtn:SetPos(bgW/2 - 80, 250)
    end
end

function PANEL:HandleGameUpdate(type, data)
    if not data then return end

    if self.IdleTimerName then
        self:ArmIdleClose()
    end

    if type == "turn" then
        local player = data.player
        if not player then return end

        self.gameId = data.gameId or self.gameId
        local chamber = data.chamber or 1
        self.currentPlayer = player
        self.currentChamber = self.actualTopChamber or 1
        self.turnStartTime = CurTime()
        self.showTimer = true
        if IsValid(self.TurnIndicator) then
            self.TurnIndicator.LastTickSecond = nil
        end

        if player == self.tbl.author then
            self.targetGunAngle = 0
        else
            self.targetGunAngle = 180
        end

        if player == LocalPlayer() then
            self.isMyTurn = true
            self.TurnIndicator:SetTextColor(Color(220, 20, 60))

            self.PullTriggerBtn:SetVisible(true)
        else
            self.isMyTurn = false
            self.TurnIndicator:SetTextColor(Color(255, 255, 255))

            self.PullTriggerBtn:SetVisible(false)
        end

        self.StatusText:SetText(RussianRoulette.i18n:get("ui.games.game.waitingTrigger", nil, "Waiting..."))
        self.StatusText:SetTextColor(Color(220, 20, 60))

    elseif type == "shot" then
        local player = data.player
        if not player then return end

        local hit = data.hit

        self.PullTriggerBtn:SetVisible(false)
        self.isMyTurn = false
        self.showTimer = false
        self.TurnIndicator:SetText("")

        if self.actualTopChamber and self.actualTopChamber > 0 and self.actualTopChamber <= 6 then
            self.chambers[self.actualTopChamber] = true
        end

        if hit then
            self.StatusText:SetText(RussianRoulette.i18n:get("ui.games.game.hit", nil, "BANG!"))
            self.StatusText:SetTextColor(Color(255, 0, 0))
            if not cvCasinoMute:GetBool() then UnifiedGambling.Audio.PlaySound("weapons/357/357_fire2.wav") end

            self.muzzleFlash = 1
            self.recoilAmount = 1
            self.chamberFireAnimation = 1

            util.ScreenShake(EntGetPos(LocalPlayer()), 5, 5, 0.5, 100)

            if player == self.tbl.author then
                self.authorLives = math.max(0, self.authorLives - 1)
                self.leftSkullAlpha = 255
            else
                self.challengerLives = math.max(0, self.challengerLives - 1)
                self.rightSkullAlpha = 255
            end

            if self.authorLives > 0 and self.challengerLives > 0 then
                timer.Simple(1, function()
                    if IsValid(self) then
                        for i = 1, 6 do
                            self.chambers[i] = false
                        end
                        self.currentChamber = 1
                        self:SpinChamber()
                    end
                end)
            end
        else
            self.StatusText:SetText(RussianRoulette.i18n:get("ui.games.game.safe", nil, "CLICK! Safe..."))
            self.StatusText:SetTextColor(COL_WIN)
            if not cvCasinoMute:GetBool() then UnifiedGambling.Audio.PlaySound("weapons/357/357_reload1.wav") end

            self.targetCylinderRotation = self.cylinderRotation + 60
        end

    elseif type == "backedout" then
        local backedOutPlayer = data.backedOutPlayer
        local winner = data.winner

        self.PullTriggerBtn:SetVisible(false)
        self.showTimer = false
        self.TurnIndicator:SetText("")

        local ply = LocalPlayer()
        if backedOutPlayer == ply then
            self.StatusText:SetText(RussianRoulette.i18n:get("ui.games.game.backedOut", nil, "YOU BACKED OUT!"))
            self.StatusText:SetTextColor(COL_LOSS)
        elseif winner == ply then
            self.StatusText:SetText(RussianRoulette.i18n:get("ui.games.game.opponentBackedOut", nil, "OPPONENT BACKED OUT!"))
            self.StatusText:SetTextColor(COL_WIN)
            PlayWin()
        end

        timer.Simple(5, function()
            if IsValid(self) then
                self:Remove()
            end
        end)

    elseif type == "winner" then
        local winner = data.winner
        local ply = LocalPlayer()

        self.PullTriggerBtn:SetVisible(false)
        self.showTimer = false
        self.TurnIndicator:SetText("")

        if (IsValid(winner) and winner == ply) or (data.winnerSid64 and IsValid(ply) and data.winnerSid64 == ply:SteamID64()) then
            self.StatusText:SetText(RussianRoulette.i18n:get("ui.games.game.winner", nil, "WINNER!"))
            self.StatusText:SetTextColor(COL_WIN)
            PlayWin()
        else
            self.StatusText:SetText(RussianRoulette.i18n:get("ui.games.game.loser", nil, "DEFEATED"))
            self.StatusText:SetTextColor(COL_LOSS)
        end

        timer.Simple(5, function()
            if IsValid(self) then
                self:Remove()
            end
        end)
    end
end

function PANEL:StartGame()
    self.gameStarted = true
    self:SpinChamber()
end

function PANEL:SpinChamber()
    if not self.gameStarted then return end

    self.bulletChamber = math.random(1, 6)
    self.currentChamber = 1

    if not cvCasinoMute:GetBool() then UnifiedGambling.Audio.PlaySound("weapons/357/357_spin1.wav") end

    self.isSpinning = true
    local randomChamberOffset = math.random(0, 5) * 60
    self.targetCylinderRotation = self.cylinderRotation + (360 * 3) + randomChamberOffset

    timer.Simple(2, function()
        if IsValid(self) then
            self.isSpinning = false
        end
    end)
end

function PANEL:Think()
    if self.isSpinning then
        local diff = self.targetCylinderRotation - self.cylinderRotation
        if math.abs(diff) > 0.1 then
            local speed = math.max(200, math.abs(diff) * 2)
            self.cylinderRotation = self.cylinderRotation + (diff > 0 and 1 or -1) * speed * FrameTime()
        else
            self.cylinderRotation = self.targetCylinderRotation
        end
    else
        local diff = self.targetCylinderRotation - self.cylinderRotation
        if math.abs(diff) > 0.1 then
            self.cylinderRotation = self.cylinderRotation + diff * FrameTime() * 8
        else
            self.cylinderRotation = self.targetCylinderRotation
        end
    end

    self.chamberFireAnimation = math.max(0, self.chamberFireAnimation - FrameTime() * 3)
    self.muzzleFlash = math.max(0, self.muzzleFlash - FrameTime() * 4)
    self.leftSkullAlpha = math.max(0, self.leftSkullAlpha - FrameTime() * 150)
    self.rightSkullAlpha = math.max(0, self.rightSkullAlpha - FrameTime() * 150)
end

function PANEL:OnRemove()
    timer.Remove(self.StartTimerName or "RussianRoulette.Starting")
    if self.IdleTimerName then
        timer.Remove(self.IdleTimerName)
    end
    if RussianRoulette.ActiveGameUI == self then
        RussianRoulette.ActiveGameUI = nil
    end

    for _, v in ipairs(vgui.GetWorldPanel():GetChildren()) do
        if v ~= self and v.ClassName == "RussianRoulette.Game" and IsValid(v) then
            return
        end
    end

    if RussianRoulette.HiddenUnifiedGambling then
        RussianRoulette.HiddenUnifiedGambling = false
        if UnifiedGambling and IsValid(UnifiedGambling.Frame) then
            UnifiedGambling.Frame:SetVisible(true)
            UnifiedGambling.Frame:MakePopup()
        end
    end

    if RussianRoulette.HiddenStandaloneMenu then
        RussianRoulette.HiddenStandaloneMenu = false
        if IsValid(RussianRoulette.Frame) then
            RussianRoulette.Frame:SetVisible(true)
            RussianRoulette.Frame:MakePopup()
        end
    end
end

vgui.Register("RussianRoulette.Game", PANEL, "XeninUI.Popup")

net.Receive("RussianRoulette.GameUpdate", function()
    local id = net.ReadUInt(24)
    local type = net.ReadString()
    local data = {gameId = id}

    if type == "turn" then
        data.player = net.ReadEntity()
        data.chamber = net.ReadUInt(8)
    elseif type == "shot" then
        data.player = net.ReadEntity()
        data.hit = net.ReadBool()
    elseif type == "backedout" then
        data.backedOutPlayer = net.ReadEntity()
        data.winner = net.ReadEntity()
        data.winnings = net.ReadUInt(32)
    elseif type == "winner" then
        data.winner = net.ReadEntity()
        data.winnings = net.ReadUInt(32)
    elseif type == "settled" then
        if net.ReadBool() then
            data.winner = net.ReadEntity()
        else
            data.winnerSid64 = net.ReadString()
        end
        data.winnings = net.ReadDouble()
        type = "winner"
    end

    hook.Run("RussianRoulette.GameUpdate", id, type, data)

    for k, v in pairs(vgui.GetWorldPanel():GetChildren()) do
        if v.ClassName == "RussianRoulette.Game" and v.gameId == id then
            v:HandleGameUpdate(type, data)
        end
    end
end)

