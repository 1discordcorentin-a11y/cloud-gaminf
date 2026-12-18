-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_furnace.lua
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local FrameTime = FrameTime
local Lerp = Lerp
local math = math
local surface = surface
local draw = draw
local render = render

local UI = BRS_SCRAPUI
if not UI then return end
local C = UI.Colors
local S = UI.Scale
local jf = UI.Font

local FIRE_BED = "ambient/fire/fire_med_loop1.wav"
local FIRE_POPS = {
    "ambient/fire/mtov_flame2.wav",
    "ambient/fire/gascan_ignite1.wav",
}
local matSmoke = Material("particle/smokesprites_0001")

local T_IGNITE = 0.45
local T_SKIN0, T_SKIN1 = 1.4, 3.6
local T_WHITE0 = 2.0
local T_REVEAL = 4.6
local REVEAL_TIME = 1.4
local COLLAPSE_TIME = 0.75
local SHOW_TIME = 0.3
local TIMEOUT = 8
local FLAME_CAP, SMOKE_CAP, SPARK_CAP = 48, 24, 90

local rest = {
    ambient = Color(70, 70, 70),
    top = Color(215, 215, 215),
    front = Color(170, 170, 170),
    right = Color(90, 90, 90),
    left = Color(40, 40, 40),
}

local hot = {
    ambient = Color(255, 120, 40),
    top = Color(255, 205, 130),
    front = Color(255, 160, 80),
    right = Color(210, 90, 40),
    left = Color(120, 40, 20),
}

local flashIgnite = Color(255, 150, 60, 60)
local flashBurst = Color(255, 170, 80, 110)

local rarityOrder = {
    Royal = 14, Ethereal = 13, Anniversary = 12, Spooky = 11, Summer = 10, Festive = 9,
    Candy = 8, Mythical = 7, Glitched = 6, Legendary = 5, Epic = 4, Rare = 3, Uncommon = 2, Common = 1,
}

local function smooth(t)
    t = math.Clamp(t, 0, 1)
    return t * t * (3 - 2 * t)
end

local function easeOut(t)
    t = math.Clamp(t, 0, 1)
    local inv = 1 - t
    return 1 - inv * inv * inv
end

local function easeIn(t)
    t = math.Clamp(t, 0, 1)
    return t * t
end

local function Mix(out, a, b, f)
    out.r = a.r + (b.r - a.r) * f
    out.g = a.g + (b.g - a.g) * f
    out.b = a.b + (b.b - a.b) * f
end

local function HeatModel(mp, glow, white, alpha)
    local L = mp.Lights
    Mix(L.ambient, rest.ambient, hot.ambient, glow)
    Mix(L.top, rest.top, hot.top, glow)
    Mix(L.front, rest.front, hot.front, glow)
    Mix(L.right, rest.right, hot.right, glow)
    Mix(L.left, rest.left, hot.left, glow)
    local wg = white * glow
    local k = 1 + 1.1 * wg
    for _, col in pairs(L) do
        col.r, col.g, col.b = col.r * k, col.g * k, col.b * k
    end
    local t = mp.Tint
    t.r = 255
    t.g = 255 - 60 * glow + 45 * wg
    t.b = 255 - 130 * glow + 100 * wg
    t.a = math.Round(255 * math.Clamp(alpha, 0, 1))
end

local function SparkColor(f)
    if f > 0.6 then
        local q = (f - 0.6) / 0.4
        return 255, 170 + 70 * q, 60 + 120 * q, 255
    elseif f > 0.25 then
        local q = (f - 0.25) / 0.35
        return 255, 90 + 80 * q, 10 + 50 * q, 255
    end
    local q = f / 0.25
    return 140 + 115 * q, 30 + 60 * q, 0, 255 * math.min(1, f * 4)
end

local function TendPuffs(list, ft, rise)
    for i = #list, 1, -1 do
        local m = list[i]
        m.life = m.life - ft
        if m.life <= 0 then
            list[i] = list[#list]
            list[#list] = nil
        else
            local k = math.exp(-m.drag * ft)
            m.vx = m.vx * k
            m.vy = m.vy * k - rise * ft
            m.x = m.x + m.vx * ft
            m.y = m.y + m.vy * ft
            m.rot = m.rot + m.rotSpd * ft
        end
    end
end

local function DrawPuffs(list, isFire)
    if #list == 0 then return end
    surface.SetMaterial(matSmoke)
    for i = 1, #list do
        local m = list[i]
        local p = 1 - m.life / m.max
        local age = m.max - m.life
        if isFire then
            local sz = m.size * (1 + (1 - (1 - p) ^ 2) * m.grow)
            local r, g, b
            if p < 0.25 then
                local q = p / 0.25
                r, g, b = 255, 214 - q * 60, 120 - q * 72
            elseif p < 0.6 then
                local q = (p - 0.25) / 0.35
                r, g, b = 255 - q * 70, 154 - q * 90, 48 - q * 24
            else
                local q = (p - 0.6) / 0.4
                r, g, b = 185 - q * 135, 64 - q * 28, 24 + q * 6
            end
            surface.SetDrawColor(r, g, b, math.min(1, age / 0.03) * (1 - p) ^ 1.7 * 235)
            surface.DrawTexturedRectRotated(m.x, m.y, sz * 2, sz * 2, m.rot)
        else
            local sz = m.size * (1 + p * m.grow)
            local g = 46 + m.shade * 16 + p * 24
            surface.SetDrawColor(g, g, g + 4, math.min(1, age / 0.2) * (1 - p) ^ 1.5 * 120)
            surface.DrawTexturedRectRotated(m.x, m.y, sz * 2, sz * 2, m.rot)
        end
    end
end

local function CollectSkinnedWeapons()
    local ply = LocalPlayer()
    if not IsValid(ply) then return {} end
    local inv = ply:GetUnboxingInventory()
    local invData = ply:GetUnboxingInventoryData()
    local out = {}
    for key, amount in pairs(inv) do
        if amount < 1 then continue end
        if string.StartWith(key, "RENTED_") or string.StartWith(key, "STORAGE_") then continue end
        local entry = invData[key]
        if not entry or not entry.Skin or not entry.Skin.material then continue end
        local config, _, ctype = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(key)
        if not config then continue end
        out[#out + 1] = {
            key = key,
            config = config,
            ctype = ctype,
            amount = amount,
            skin = entry.Skin,
            rarity = config.Rarity,
            name = config.Name or "Gun",
        }
    end
    table.sort(out, function(a, b)
        local ra, rb = rarityOrder[a.rarity] or 0, rarityOrder[b.rarity] or 0
        if ra ~= rb then return ra > rb end
        return a.name < b.name
    end)
    return out
end

local PANEL = {}

function PANEL:Init()
    self.state = "idle"
    self.guns = {}
    self.flames, self.smoke, self.sparks = {}, {}, {}
    self.accFlame, self.accSmoke, self.accSpark = 0, 0, 0
    self.glow, self.white, self.skinFade, self.rattle = 0, 0, 0, 0
    self.drop, self.sink, self.roll, self.fade = 0, 0, 0, 0
    self.jx, self.jy = 0, 0
    self.tShow = 0
    self.tPhase = 0
    self.selected = nil
    self.pendingKey = nil
    self.result = nil
    self.built = false
    BRS_FURNACE_PANEL = self
end

function PANEL:Paint(w, h)
end

function PANEL:FillPanel()
    self:Clear()
    self:DockPadding(S(16), S(14), S(16), S(16))

    UI.Header(self, "The Furnace", "Burns the skin off a gun", false)

    local catalogue, detail, list = UI.Split(self)
    self.list = list
    self:BuildDetail(detail)

    self.built = true
    self:BuildList()
    self:Select(self.guns[1])
end

function PANEL:Busy()
    return self.state == "burning" or self.state == "revealing"
end

function PANEL:OnSwitchedTo()
    if not self.built then
        self:FillPanel()
        return
    end
    if self:Busy() then return end
    self:BuildList()
    self:Select(self:Find(self.selected and self.selected.key) or self.guns[1])
end

function PANEL:Find(key)
    if not key then return nil end
    for _, data in ipairs(self.guns) do
        if data.key == key then return data end
    end
    return nil
end

function PANEL:BuildList()
    local list = self.list
    if not IsValid(list) then return end
    list:Clear()

    self.guns = CollectSkinnedWeapons()
    local guns = self.guns

    UI.Section(list, "Skinned guns", function()
        return #guns .. (#guns == 1 and " gun" or " guns")
    end):DockMargin(0, 0, S(6), S(4))

    if #guns == 0 then
        UI.Empty(list, "No skinned guns", "Spray a skin on a gun and it shows up here")
        return
    end

    local iconX, iconW, iconH = S(6), S(72), S(40)

    for _, data in ipairs(guns) do
        local row = UI.Row(list, S(56), {
            selectedFn = function() return self.selected ~= nil and self.selected.key == data.key end,
            disabledFn = function() return self:Busy() end,
            onClick = function() self:Select(data) end
        })
        row:DockMargin(0, 0, S(6), S(6))

        row.PaintContent = function(s, w, h, P, sel, dis)
            local cy = P + h / 2
            local right = w - S(12)
            local skinName = UI.Fit(data.skin.name or "Skin", jf(14), S(150))
            surface.SetFont(jf(14))
            local sw = surface.GetTextSize(skinName)
            draw.SimpleText(skinName, jf(14), right, cy, dis and C.Faint or C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            right = right - sw - S(12)

            local textX = iconX + iconW + S(10)
            draw.SimpleText(UI.Fit(data.name, jf(16), math.max(S(60), right - textX - S(6))), jf(16), textX, cy, dis and C.Muted or (sel and C.Text or C.Body), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        UI.GateIcon(row, list, function(r)
            return UI.ModelIcon(r, data.config.Model, data.skin.material)
        end, iconX, (S(56) - iconH) / 2, iconW, iconH)
    end
end

function PANEL:BuildDetail(detail)
    self.stage = UI.StagePanel(detail, function(s, w, h)
        self:PaintStage(s, w, h)
    end, function(s, w, h)
        self:LayoutStage(s, w, h)
    end)
    self.stage.PaintOver = function(s, w, h)
        self:PaintStageFront(s, w, h)
    end

    local buyBar = vgui.Create("Panel", detail)
    buyBar:Dock(BOTTOM)
    buyBar:SetTall(S(40))

    self.cta = UI.Button(buyBar, "Pick a gun", "disabled", function()
        self:OnCTAClicked()
    end)
    self.cta:Dock(FILL)

    local info = vgui.Create("Panel", detail)
    info:Dock(FILL)
    info:DockMargin(0, 0, 0, S(12))
    info.Paint = function(s, w, h)
        local sel = self.selected
        if not sel then
            draw.SimpleText(#self.guns == 0 and "Nothing to burn" or "Pick a gun from the list", jf(16), w / 2, h / 2, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end

        local pad = S(4)
        local y = 0

        draw.SimpleText(UI.Fit(sel.name, jf(22), w - pad * 2), jf(22), pad, y, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        y = y + S(28)

        draw.SimpleText(sel.rarity or "", jf(14), pad, y, UI.RarityColor(sel.rarity), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        y = y + S(24)

        local res = self.state == "result" and self.result or nil
        if res then
            local text = res.destroyed and "Lost in the fire" or "Skin burned off, the gun made it"
            draw.SimpleText(text, jf(14), pad, y, res.destroyed and C.Red or C.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        else
            draw.SimpleText(UI.Fit("Wearing " .. (sel.skin.name or "a skin"), jf(14), w - pad * 2), jf(14), pad, y, C.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        local py = h - S(78)
        local vy = py + S(36)
        UI.Kicker(pad, py, "Price", C.Muted, false)
        draw.SimpleText("Free", jf(24), pad, vy, C.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        UI.Kicker(w - pad, py, "Risk", C.Muted, true)
        UI.Num("1 in 4", jf(24), w - pad, vy, C.Red, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        draw.SimpleText("1 in 4 guns do not come back out", jf(14), pad, h, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end
end

function PANEL:ClearEffects()
    table.Empty(self.flames)
    table.Empty(self.smoke)
    table.Empty(self.sparks)
    self.accFlame, self.accSmoke, self.accSpark = 0, 0, 0
    self.flash = nil
end

function PANEL:Select(data)
    if self:Busy() then return end
    self:StopFire()
    self:ClearEffects()
    self.selected = data
    self.state = data and "armed" or "idle"
    self.result = nil
    self.pendingKey = nil
    self.lit = false
    self.clank = false
    self.glow, self.white, self.skinFade, self.rattle = 0, 0, 0, 0
    self.drop, self.sink, self.roll, self.fade = 0, 0, 0, 0
    self.jx, self.jy = 0, 0
    self.tShow = CurTime()
    self:BuildGuns(data)
    if IsValid(self.stage) then self.stage:InvalidateLayout(true) end
    self:UpdateCTA()
end

function PANEL:BuildGuns(data)
    self:RemoveGuns()
    if not data or not IsValid(self.stage) then return end
    local model = data.config.Model or "error.mdl"

    local bare = vgui.Create("DModelPanel", self.stage)
    UI.Model(bare, model, {spin = 18})

    local skin = vgui.Create("DModelPanel", self.stage)
    UI.Model(skin, model, {follow = bare})
    if SH_EASYSKINS and IsValid(skin.Entity) and data.skin and data.skin.material then
        SH_EASYSKINS.ApplySkinToModel(skin.Entity, data.skin.material)
    end

    self.gunBare = bare
    self.gunSkin = skin
    self:PlaceGuns(CurTime())
end

function PANEL:RemoveGuns()
    if IsValid(self.gunBare) then self.gunBare:Remove() end
    if IsValid(self.gunSkin) then self.gunSkin:Remove() end
    self.gunBare, self.gunSkin = nil, nil
end

function PANEL:OnCTAClicked()
    if self.state == "armed" then
        self:Confirm()
    elseif self.state == "result" then
        self.state = "idle"
        self:BuildList()
        self:Select(self.guns[1])
    end
end

function PANEL:Confirm()
    local sel = self.selected
    if self.state ~= "armed" or not sel then return end

    UI.Confirm({
        title = "The Furnace",
        name = sel.name,
        left = {"Skin", sel.skin.name or "Skin", C.AccentSoft},
        right = {"Risk", "1 in 4", C.Red},
        line = function()
            return "A lost gun is gone for good"
        end,
        confirm = "Burn it",
        kind = "heat",
        onConfirm = function()
            if IsValid(self) then self:Begin() end
        end
    })
end

function PANEL:Begin()
    if self.state ~= "armed" or not self.selected then return end
    self.state = "burning"
    self.tPhase = CurTime()
    self.pendingKey = self.selected.key
    self.result = nil
    self.lit = false
    self.clank = false
    self.skinFade = 0
    self:ClearEffects()
    self:UpdateCTA()
    surface.PlaySound("physics/metal/metal_box_impact_soft2.wav")

    net.Start("BRS.Net.FurnaceIgnite")
        net.WriteString(self.selected.key)
    net.SendToServer()
end

function PANEL:Ignite()
    self.lit = true
    UI.Flash(self, flashIgnite, 0.12)
    local ply = LocalPlayer()
    if IsValid(ply) then
        ply:EmitSound("ambient/fire/gascan_ignite1.wav", 72, math.random(96, 106), 0.55)
        if self.fireSound then self.fireSound:Stop() end
        self.fireSound = CreateSound(ply, FIRE_BED)
        if self.fireSound then
            self.fireSound:Play()
            self.fireSound:ChangeVolume(0.45, 0.5)
        end
        self.fireOn = true
    end
    self.tNextPop = CurTime() + 0.4
    self.tNextBed = CurTime() + 1
    self:SpawnFlame(10)
end

function PANEL:StopFire()
    self.fireOn = false
    if self.fireSound then
        self.fireSound:Stop()
        self.fireSound = nil
    end
end

function PANEL:Crackle(now)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if self.fireSound and now >= (self.tNextBed or 0) then
        self.tNextBed = now + math.Rand(1.4, 2.4)
        self.fireSound:ChangePitch(math.random(92, 112), 0.5)
    end
    if now >= (self.tNextPop or 0) then
        self.tNextPop = now + math.Rand(0.5, 1.0)
        ply:EmitSound(FIRE_POPS[math.random(#FIRE_POPS)], 60, math.random(86, 120), 0.3)
    end
end

function PANEL:UpdateCTA()
    local b = self.cta
    if not IsValid(b) then return end
    if self.state == "armed" then
        b:SetLabel("Burn the skin off")
        b:SetKind("heat")
    elseif self:Busy() then
        b:SetLabel("Burning")
        b:SetKind("disabled")
    elseif self.state == "result" then
        b:SetLabel("Done")
        b:SetKind("primary")
    else
        b:SetLabel(#self.guns == 0 and "Nothing to burn" or "Pick a gun")
        b:SetKind("disabled")
    end
end

function PANEL:SpawnFlame(n)
    local g = self.gunRect
    if not g then return end
    local rad = math.max(S(24), g.h * 0.17)
    for _ = 1, n do
        if #self.flames >= FLAME_CAP then return end
        local life = math.Rand(0.28, 0.5)
        self.flames[#self.flames + 1] = {
            x = g.x + g.w * math.Rand(0.14, 0.86),
            y = g.floorY - math.Rand(0, S(8)),
            vx = math.Rand(-S(34), S(34)),
            vy = -math.Rand(S(90), S(240)),
            drag = math.Rand(2.4, 4.0),
            size = rad * math.Rand(0.3, 0.55),
            grow = math.Rand(1.2, 2.0),
            rot = math.Rand(0, 360),
            rotSpd = math.Rand(-90, 90),
            life = life,
            max = life,
        }
    end
end

function PANEL:SpawnSmoke(n, low)
    local g = self.gunRect
    if not g then return end
    local rad = math.max(S(24), g.h * 0.2)
    for _ = 1, n do
        if #self.smoke >= SMOKE_CAP then return end
        local life = math.Rand(1.4, 2.4)
        self.smoke[#self.smoke + 1] = {
            x = g.x + g.w * math.Rand(0.3, 0.7),
            y = low and (g.floorY - S(6)) or (g.y + g.h * 0.4),
            vx = math.Rand(-S(26), S(26)),
            vy = -math.Rand(S(40), S(90)),
            drag = math.Rand(1.2, 2.0),
            size = rad * math.Rand(0.45, 0.9),
            grow = math.Rand(1.0, 2.0),
            rot = math.Rand(0, 360),
            rotSpd = math.Rand(-40, 40),
            life = life,
            max = life,
            shade = math.Rand(0, 1),
        }
    end
end

function PANEL:SpawnSpark(n, burst)
    local g = self.gunRect
    if not g then return end
    for _ = 1, n do
        local x = g.x + g.w * math.Rand(0.14, 0.86)
        local y = g.floorY - math.Rand(0, S(10))
        if burst then
            UI.Spark(self.sparks, SPARK_CAP, x, y, math.Rand(-S(260), S(260)), -math.Rand(S(140), S(420)), math.Rand(0.5, 1.0))
        else
            UI.Spark(self.sparks, SPARK_CAP, x, y, math.Rand(-S(60), S(60)), -math.Rand(S(150), S(330)), math.Rand(0.4, 0.8))
        end
    end
end

function PANEL:Emit(ft, flameRate, smokeRate, sparkRate)
    self.accFlame = self.accFlame + flameRate * ft
    while self.accFlame >= 1 do
        self.accFlame = self.accFlame - 1
        self:SpawnFlame(1)
    end
    self.accSmoke = self.accSmoke + smokeRate * ft
    while self.accSmoke >= 1 do
        self.accSmoke = self.accSmoke - 1
        self:SpawnSmoke(1, flameRate <= 0)
    end
    self.accSpark = self.accSpark + sparkRate * ft
    while self.accSpark >= 1 do
        self.accSpark = self.accSpark - 1
        self:SpawnSpark(1, false)
    end
end

function PANEL:TendEffects(ft)
    TendPuffs(self.flames, ft, S(60))
    TendPuffs(self.smoke, ft, S(30))
    UI.TendSparks(self.sparks, ft, S(420), 1.2)
end

function PANEL:Reveal(now)
    local res = self.result
    if not res then return end
    self.state = "revealing"
    self.tReveal = now
    local gun = (self.selected and self.selected.name) or "gun"

    if res.destroyed then
        UI.Flash(self, flashBurst, 0.16)
        self:SpawnSpark(30, true)
        self:SpawnFlame(14)
        self:SpawnSmoke(6, true)
        surface.PlaySound("physics/metal/metal_barrel_impact_hard6.wav")
        surface.PlaySound("ambient/fire/mtov_flame2.wav")
        BRICKS_SERVER.Func.CreateTopNotification("The Furnace claimed your " .. gun .. ".", 5, C.Red)
    else
        self.skinFade = 1
        surface.PlaySound("doors/door_metal_thin_open1.wav")
        BRICKS_SERVER.Func.CreateTopNotification("Burned the " .. (res.skinName or "skin") .. " skin off your " .. gun .. ".", 5, C.Green)
    end

    if self.fireSound then
        self.fireSound:ChangeVolume(0, 0.4)
    end
    self:UpdateCTA()
end

function PANEL:Abort(message)
    self:StopFire()
    self:ClearEffects()
    self.state = "armed"
    self.result = nil
    self.pendingKey = nil
    self.lit = false
    self:BuildList()
    self:Select(self:Find(self.selected and self.selected.key) or self.guns[1])
    if message then
        BRICKS_SERVER.Func.CreateTopNotification(message, 4, C.Red)
    end
end

function PANEL:Think()
    if not self.built then return end

    if not self:IsVisible() or (IsValid(BRS_SCRAP_MENU) and not BRS_SCRAP_MENU:IsVisible()) then
        if self.fireOn then self:StopFire() end
        return
    end

    local now = CurTime()
    local ft = math.min(FrameTime(), 0.05)
    local st = self.state

    if st == "burning" then
        local el = now - self.tPhase
        self.drop = easeOut(el / 0.45)
        if not self.lit and el >= T_IGNITE then
            self:Ignite()
        end
        if self.lit then
            local burn = el - T_IGNITE
            self.glow = Lerp(ft * 2.2, self.glow, 1)
            self.white = math.Clamp((el - T_WHITE0) / (T_REVEAL - T_WHITE0), 0, 1)
            self.skinFade = smooth((el - T_SKIN0) / (T_SKIN1 - T_SKIN0))
            self.rattle = math.Clamp((el - 2.6) / 1.4, 0, 1)
            local ramp = math.min(1, burn / 2)
            self:Emit(ft, 12 + 30 * ramp, 2 + 4 * ramp, 5 + 18 * ramp)
            self:Crackle(now)
        end
        if el >= T_REVEAL then
            if self.result then
                self:Reveal(now)
            elseif el > T_REVEAL + TIMEOUT then
                self:Abort("Nothing happened. Try again.")
            end
        end
    elseif st == "revealing" then
        local el = now - self.tReveal
        local res = self.result
        self.rattle = 0
        self.white = Lerp(ft * 4, self.white, 0)
        self.glow = Lerp(ft * (res.destroyed and 1.3 or 0.9), self.glow, 0)
        if res.destroyed then
            local c = easeIn(el / COLLAPSE_TIME)
            self.roll = 32 * c
            self.sink = S(34) * c
            self.fade = c
            if el < 1.2 then self:Emit(ft, 0, 5, 0) end
        else
            if el < 1.0 then self:Emit(ft, 0, 3, 0) end
            if not self.clank and el >= 0.8 then
                self.clank = true
                surface.PlaySound("physics/metal/metal_solid_impact_hard5.wav")
            end
        end
        if self.fireSound and el >= 0.5 then
            self:StopFire()
        end
        if el >= REVEAL_TIME then
            self.state = "result"
            self:UpdateCTA()
        end
    elseif st == "result" then
        self.glow = Lerp(ft * 2, self.glow, 0)
        self.white = 0
    else
        self.glow = Lerp(ft * 6, self.glow, 0)
        self.white = 0
    end

    self:TendEffects(ft)
    self:PlaceGuns(now)
end

function PANEL:PlaceGuns(now)
    local g = self.gunRect
    if not g then return end
    local entry = easeOut((now - self.tShow) / SHOW_TIME)
    local oy = (entry - 1) * S(14) + self.drop * S(8) + self.sink
    local alpha = entry * (1 - self.fade)

    if self.rattle > 0 then
        if now - (self.tJit or 0) > 0.03 then
            self.tJit = now
            self.jx = math.Rand(-1, 1) * S(1.6) * self.rattle
            self.jy = math.Rand(-1, 1) * S(1.2) * self.rattle
        end
    else
        self.jx, self.jy = 0, 0
    end

    local x = g.x + math.Round(self.jx)
    local y = g.y + math.Round(oy + self.jy)

    local bare, skin = self.gunBare, self.gunSkin
    if IsValid(bare) then
        bare.Roll = self.roll
        bare:SetPos(x, y)
        bare:SetSize(g.w, g.h)
        bare:SetVisible(alpha > 0.01)
        HeatModel(bare, self.glow, self.white, alpha)
    end
    if IsValid(skin) then
        local a = alpha * (1 - self.skinFade)
        skin:SetPos(x, y)
        skin:SetSize(g.w, g.h)
        skin:SetVisible(a > 0.01)
        HeatModel(skin, self.glow, self.white, a)
    end
end

function PANEL:LayoutStage(s, w, h)
    local floorY = UI.StageFloor(h)
    local g = self.gunRect or {}
    g.h = math.floor(floorY - S(16))
    g.w = math.floor(math.min(w - S(40), g.h * 2.1))
    g.x = math.floor((w - g.w) * 0.5)
    g.y = math.floor(floorY + g.h * 0.03 + S(2) - g.h)
    g.floorY = floorY
    self.gunRect = g
    self:PlaceGuns(CurTime())
end

function PANEL:PaintStage(s, w, h)
    UI.Stage(0, 0, w, h)
end

function PANEL:PaintStageFront(s, w, h)
    if #self.smoke + #self.flames + #self.sparks > 0 then
        local sx, sy = s:LocalToScreen(0, 0)
        render.SetScissorRect(sx, sy, sx + w, sy + h, true)
        DrawPuffs(self.smoke, false)
        DrawPuffs(self.flames, true)
        UI.DrawSparks(self.sparks, SparkColor)
        render.SetScissorRect(0, 0, 0, 0, false)
    end
    UI.DrawFlash(self, w, h)
end

function PANEL:OnRemove()
    self:StopFire()
    if BRS_FURNACE_PANEL == self then BRS_FURNACE_PANEL = nil end
end

vgui.Register("bricks_server_unboxingmenu_furnace", PANEL, "DPanel")

net.Receive("BRS.Net.FurnaceResult", function()
    local key = net.ReadString()
    local destroyed = net.ReadBool()
    local skinName = net.ReadString()
    local deny = net.ReadBool()

    local p = BRS_FURNACE_PANEL
    if not IsValid(p) then return end
    if p.pendingKey ~= key then return end
    if p.state ~= "burning" then return end
    if deny then
        p:Abort()
        return
    end
    p.result = { destroyed = destroyed, skinName = skinName }
end)

hook.Add("BRS.Hooks.InventoryDataUpdated", "BRS.Furnace.RefreshPicker", function()
    local p = BRS_FURNACE_PANEL
    if not IsValid(p) or not p.built then return end
    p:BuildList()
    if p.state == "armed" or p.state == "idle" then
        local keep = p:Find(p.selected and p.selected.key)
        if keep and keep.skin.material == p.selected.skin.material then
            p.selected = keep
        else
            p:Select(keep or p.guns[1])
        end
    end
end)

