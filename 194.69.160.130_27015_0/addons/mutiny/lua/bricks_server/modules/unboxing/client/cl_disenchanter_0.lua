-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_disenchanter.lua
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

local T_BOLTS = 0.6
local T_EXTRACT = 3.0
local COLLAPSE_TIME = 0.45
local RISE_AT = T_EXTRACT + 0.15
local RISE_TIME = 0.8
local T_DONE = 4.4
local TIMEOUT = 8
local SHOW_TIME = 0.3
local SPARK_CAP = 90
local BOLT_CAP = 8

local rest = {
    ambient = Color(70, 70, 70),
    top = Color(215, 215, 215),
    front = Color(170, 170, 170),
    right = Color(90, 90, 90),
    left = Color(40, 40, 40),
}

local gemTint = Color(255, 255, 255)
local nameCol = Color(255, 255, 255, 255)
local rarityCol = Color(255, 255, 255, 255)

local ZAPS = {}
for i = 1, 9 do ZAPS[i] = "ambient/energy/zap" .. i .. ".wav" end

local rarityOrder = {
    Royal = 14, Ethereal = 13, Anniversary = 12, Spooky = 11, Summer = 10, Festive = 9,
    Candy = 8, Mythical = 7, Glitched = 6, Legendary = 5, Epic = 4, Rare = 3, Uncommon = 2, Common = 1,
}

local function Cost()
    return (BRS_CRYSTALS and BRS_CRYSTALS.DisenchantCost) or 500
end

local function Scrap()
    return BRS_PLAYER_SCRAP or 0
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

local function CrystalSparkColor(cc)
    return function(f)
        local w = math.max(0, f - 0.5) * 1.4
        return cc.r + (255 - cc.r) * w, cc.g + (255 - cc.g) * w, cc.b + (255 - cc.b) * w, 255 * math.min(1, f * 3)
    end
end

local function CollectCrystalWeapons()
    local ply = LocalPlayer()
    if not IsValid(ply) or not BRS_CRYSTALS then return {} end
    local inv = ply:GetUnboxingInventory()
    local invData = ply:GetUnboxingInventoryData()
    local out = {}
    for key, amount in pairs(inv) do
        if amount < 1 then continue end
        if not string.StartWith(key, "BC_") then continue end
        local crystal = BRS_CRYSTALS.FromInstance(invData[key])
        if not crystal then continue end
        local config, _, ctype = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(key)
        if not config or config.Type ~= "BoosterCard" then continue end
        out[#out + 1] = {
            key = key,
            config = config,
            ctype = ctype,
            amount = amount,
            crystal = crystal,
            skin = invData[key] and invData[key].Skin or nil,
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
    self.sparks, self.bolts = {}, {}
    self.accSpark = 0
    self.tPhase = 0
    self.tShow = 0
    self.charge = 0
    self.rattle = 0
    self.jx, self.jy = 0, 0
    self.tNextZap = 0
    self.tNextBolt = 0
    self.extracted = false
    self.selected = nil
    self.pendingKey = nil
    self.result = nil
    self.crystalCol = nil
    self.built = false
    BRS_DISENCHANT_PANEL = self
end

function PANEL:Paint(w, h)
end

function PANEL:FillPanel()
    self:Clear()
    self:DockPadding(S(16), S(14), S(16), S(16))

    UI.Header(self, "The Disenchanter", "Pulls the crystal out of a gun. The gun is destroyed.", true)

    local catalogue, detail, list = UI.Split(self)
    self.list = list
    self:BuildDetail(detail)

    self.built = true
    self:BuildList()
    self:Select(self.guns[1])
end

function PANEL:OnSwitchedTo()
    if not self.built then
        self:FillPanel()
        return
    end
    if self.state == "working" then return end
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

    self.guns = CollectCrystalWeapons()
    local guns = self.guns

    UI.Section(list, "Crystal guns", function()
        return #guns .. (#guns == 1 and " gun" or " guns")
    end):DockMargin(0, 0, S(6), S(4))

    if #guns == 0 then
        UI.Empty(list, "No crystal guns", "Guns holding a crystal show up here")
        return
    end

    local iconX, iconW, iconH = S(6), S(72), S(40)

    for _, data in ipairs(guns) do
        local crystalName = BRS_CRYSTALS.GetName(data.crystal)
        local crystalColor = BRS_CRYSTALS.GetColor(data.crystal)
        local prefix = BRS_CRYSTALS.GetPrefix(data.crystal)

        local row = UI.Row(list, S(56), {
            selectedFn = function() return self.selected ~= nil and self.selected.key == data.key end,
            disabledFn = function() return self.state == "working" end,
            onClick = function() self:Select(data) end
        })
        row:DockMargin(0, 0, S(6), S(6))

        row.PaintContent = function(s, w, h, P, sel, dis)
            local cy = P + h / 2
            local right = w - S(12)
            local shownCrystal = UI.Fit(crystalName, jf(14), S(150))
            surface.SetFont(jf(14))
            local cw = surface.GetTextSize(shownCrystal)
            draw.SimpleText(shownCrystal, jf(14), right, cy, dis and C.Faint or crystalColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            right = right - cw - S(12)

            local textX = iconX + iconW + S(10)
            local nameMax = math.max(S(60), right - textX - S(6))
            if prefix ~= "" then
                surface.SetFont(jf(16))
                local pw = surface.GetTextSize(prefix .. " ")
                draw.SimpleText(prefix, jf(16), textX, cy, dis and C.Muted or crystalColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                textX = textX + pw
                nameMax = math.max(S(40), nameMax - pw)
            end
            draw.SimpleText(UI.Fit(data.name, jf(16), nameMax), jf(16), textX, cy, dis and C.Muted or (sel and C.Text or C.Body), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        UI.GateIcon(row, list, function(r)
            return UI.ModelIcon(r, data.config.Model, data.skin and data.skin.material or nil)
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
            draw.SimpleText(#self.guns == 0 and "Nothing to disenchant" or "Pick a gun from the list", jf(16), w / 2, h / 2, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end

        local pad = S(4)
        local y = 0
        local crystalName = BRS_CRYSTALS.GetName(sel.crystal)
        local crystalColor = BRS_CRYSTALS.GetColor(sel.crystal)

        draw.SimpleText(UI.Fit(BRS_CRYSTALS.DisplayName(sel.name, sel.crystal), jf(22), w - pad * 2), jf(22), pad, y, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        y = y + S(28)

        draw.SimpleText(sel.rarity or "", jf(14), pad, y, UI.RarityColor(sel.rarity), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        y = y + S(24)

        if self.state == "result" then
            draw.SimpleText("Crystal extracted, the gun is gone", jf(14), pad, y, C.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        else
            draw.SimpleText("Holds a " .. crystalName, jf(14), pad, y, C.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        local py = h - S(78)
        local vy = py + S(36)
        UI.Kicker(pad, py, "Price", C.Muted, false)
        UI.DrawScrap(pad, vy, string.Comma(Cost()), jf(24), C.Gold, false)

        UI.Kicker(w - pad, py, "You get", C.Muted, true)
        draw.SimpleText(UI.Fit(crystalName, jf(20), w * 0.5), jf(20), w - pad, vy, crystalColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        local have = Scrap()
        local left = have - Cost()
        local line
        if self.state == "result" then
            line = "You have " .. string.Comma(have) .. " scrap"
        elseif left >= 0 then
            line = "You have " .. string.Comma(have) .. " scrap, " .. string.Comma(left) .. " left after this"
        else
            line = "You have " .. string.Comma(have) .. " scrap, " .. string.Comma(-left) .. " short"
        end
        draw.SimpleText(UI.Fit(line, jf(14), w - pad * 2), jf(14), pad, h, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end
end

function PANEL:ClearEffects()
    table.Empty(self.sparks)
    table.Empty(self.bolts)
    self.accSpark = 0
    self.flash = nil
end

function PANEL:Select(data)
    if self.state == "working" then return end
    self:ClearEffects()
    self.selected = data
    self.state = data and "armed" or "idle"
    self.result = nil
    self.pendingKey = nil
    self.extracted = false
    self.charge = 0
    self.rattle = 0
    self.jx, self.jy = 0, 0
    self.tShow = CurTime()

    if IsValid(self.gun) then self.gun:Remove() end
    self.gun = nil
    self.crystalCol = nil
    self.lit = nil
    self.sparkColor = nil

    if data and IsValid(self.stage) then
        local cc = BRS_CRYSTALS.GetColor(data.crystal)
        self.crystalCol = cc
        self.sparkColor = CrystalSparkColor(cc)
        self.lit = {
            ambient = Color(cc.r * 0.8, cc.g * 0.8, cc.b * 0.8),
            top = Color((255 + cc.r) * 0.5, (255 + cc.g) * 0.5, (255 + cc.b) * 0.5),
            front = Color(cc.r, cc.g, cc.b),
            right = Color(cc.r * 0.5, cc.g * 0.5, cc.b * 0.5),
            left = Color(cc.r * 0.3, cc.g * 0.3, cc.b * 0.3),
        }

        local mp = vgui.Create("DModelPanel", self.stage)
        UI.Model(mp, data.config.Model or "error.mdl", {spin = 18})
        if SH_EASYSKINS and IsValid(mp.Entity) and data.skin and data.skin.material then
            SH_EASYSKINS.ApplySkinToModel(mp.Entity, data.skin.material)
        end
        self.gun = mp
    end

    if IsValid(self.stage) then self.stage:InvalidateLayout(true) end
    self:PlaceGun(CurTime())
    self:UpdateCTA()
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

    if Scrap() < Cost() then
        BRICKS_SERVER.Func.CreateTopNotification("You need " .. string.Comma(Cost()) .. " scrap to disenchant.", 3, C.Red)
        return
    end

    UI.Confirm({
        title = "The Disenchanter",
        name = BRS_CRYSTALS.DisplayName(sel.name, sel.crystal),
        left = {"Cost", string.Comma(Cost()), C.Gold},
        right = {"You get", BRS_CRYSTALS.GetName(sel.crystal), BRS_CRYSTALS.GetColor(sel.crystal)},
        line = function()
            local left = Scrap() - Cost()
            return "Scrap left after this", string.Comma(math.max(0, left)), left < 0 and C.Red or C.Body
        end,
        confirm = "Disenchant",
        kind = "primary",
        onConfirm = function()
            if IsValid(self) then self:Begin() end
        end
    })
end

function PANEL:Begin()
    if self.state ~= "armed" or not self.selected then return end
    local now = CurTime()
    self.state = "working"
    self.tPhase = now
    self.pendingKey = self.selected.key
    self.result = nil
    self.charge = 0
    self.extracted = false
    self.tNextZap = now + T_BOLTS
    self.tNextBolt = now + T_BOLTS
    self:ClearEffects()
    self:UpdateCTA()

    surface.PlaySound("ambient/machines/thumper_startup1.wav")

    net.Start("BRS.Net.Disenchant")
        net.WriteString(self.selected.key)
    net.SendToServer()
end

function PANEL:UpdateCTA()
    local b = self.cta
    if not IsValid(b) then return end
    if self.state == "armed" then
        local short = Cost() - Scrap()
        if short > 0 then
            b:SetLabel(string.Comma(short) .. " scrap short")
            b:SetKind("disabled")
        else
            b:SetLabel("Disenchant for " .. string.Comma(Cost()) .. " scrap")
            b:SetKind("primary")
        end
    elseif self.state == "working" then
        b:SetLabel("Disenchanting")
        b:SetKind("disabled")
    elseif self.state == "result" then
        b:SetLabel("Done")
        b:SetKind("primary")
    else
        b:SetLabel(#self.guns == 0 and "Nothing to disenchant" or "Pick a gun")
        b:SetKind("disabled")
    end
end

function PANEL:Finish()
    local res = self.result
    if res and res.ok then
        self.state = "result"
        if IsValid(self.gun) then self.gun:Remove() end
        self.gun = nil
        self:UpdateCTA()
        surface.PlaySound("items/suitchargeok1.wav")
        BRICKS_SERVER.Func.CreateTopNotification("Extracted a " .. BRS_CRYSTALS.GetName(res.crystal) .. " from your " .. (self.selected and self.selected.name or "gun") .. ".", 5, C.Green)
    else
        self:Abort()
    end
end

function PANEL:Abort(message)
    self:ClearEffects()
    self.state = "armed"
    self.result = nil
    self.pendingKey = nil
    self.charge = 0
    self.extracted = false
    self:BuildList()
    self:Select(self:Find(self.selected and self.selected.key) or self.guns[1])
    if message then
        BRICKS_SERVER.Func.CreateTopNotification(message, 4, C.Red)
    end
end

function PANEL:ChargeModel(mp, charge, alpha)
    local L = mp.Lights
    local lit = self.lit or rest
    Mix(L.ambient, rest.ambient, lit.ambient, charge)
    Mix(L.top, rest.top, lit.top, charge)
    Mix(L.front, rest.front, lit.front, charge)
    Mix(L.right, rest.right, lit.right, charge)
    Mix(L.left, rest.left, lit.left, charge)
    local k = 1 + 0.8 * charge * charge
    for _, col in pairs(L) do
        col.r, col.g, col.b = col.r * k, col.g * k, col.b * k
    end
    local t = mp.Tint
    local cc = self.crystalCol or C.Text
    t.r = 255 - (255 - cc.r) * 0.5 * charge
    t.g = 255 - (255 - cc.g) * 0.5 * charge
    t.b = 255 - (255 - cc.b) * 0.5 * charge
    t.a = math.Round(255 * math.Clamp(alpha, 0, 1))
end

function PANEL:SpawnSpark(n, burst)
    local L = self.lay
    if not L then return end
    for _ = 1, n do
        if burst then
            UI.Spark(self.sparks, SPARK_CAP, L.cx + math.Rand(-S(12), S(12)), L.floorY - math.Rand(0, S(8)), math.Rand(-S(280), S(280)), -math.Rand(S(120), S(400)), math.Rand(0.5, 1.0))
        else
            UI.Spark(self.sparks, SPARK_CAP, L.gunX + L.gunW * math.Rand(0.2, 0.8), L.gunY + L.gunH * math.Rand(0.3, 0.8), math.Rand(-S(40), S(40)), -math.Rand(S(50), S(140)), math.Rand(0.5, 0.9))
        end
    end
end

function PANEL:SpawnBolt(now)
    local L = self.lay
    if not L or #self.bolts >= BOLT_CAP then return end
    local a = math.Rand(0, math.pi * 2)
    local rx = L.w * 0.30
    local x0 = L.cx + math.cos(a) * rx
    local y0 = L.floorY + math.sin(a) * rx * 0.22
    local x1 = L.gunX + L.gunW * math.Rand(0.2, 0.8)
    local y1 = L.gunY + L.gunH * math.Rand(0.35, 0.85)
    local dx, dy = x1 - x0, y1 - y0
    local len = math.max(1, math.sqrt(dx * dx + dy * dy))
    local nx, ny = -dy / len, dx / len
    local n = 6
    local pts = {}
    for i = 0, n do
        local t = i / n
        local amp = math.sin(t * math.pi) * len * 0.16
        local off = math.Rand(-amp, amp)
        pts[#pts + 1] = {x0 + dx * t + nx * off, y0 + dy * t + ny * off}
    end
    self.bolts[#self.bolts + 1] = {pts = pts, born = now, life = math.Rand(0.07, 0.12)}
    for _ = 1, 3 do
        UI.Spark(self.sparks, SPARK_CAP, x1, y1, math.Rand(-S(120), S(120)), -math.Rand(S(40), S(180)), math.Rand(0.3, 0.6))
    end
end

function PANEL:DrawBolts(now)
    if #self.bolts == 0 then return end
    local cc = self.crystalCol or C.AccentSoft
    for i = #self.bolts, 1, -1 do
        local b = self.bolts[i]
        local f = 1 - (now - b.born) / b.life
        if f <= 0 then
            table.remove(self.bolts, i)
        else
            local a = 255 * f
            local pts = b.pts
            surface.SetDrawColor(cc.r, cc.g, cc.b, a)
            for j = 1, #pts - 1 do
                local p, q = pts[j], pts[j + 1]
                surface.DrawLine(p[1] + 1, p[2], q[1] + 1, q[2])
                surface.DrawLine(p[1] - 1, p[2], q[1] - 1, q[2])
                surface.DrawLine(p[1], p[2] + 1, q[1], q[2] + 1)
                surface.DrawLine(p[1], p[2] - 1, q[1], q[2] - 1)
            end
            surface.SetDrawColor(255, 255, 255, a)
            for j = 1, #pts - 1 do
                local p, q = pts[j], pts[j + 1]
                surface.DrawLine(p[1], p[2], q[1], q[2])
            end
        end
    end
end

function PANEL:PlaceGun(now)
    local L, mp = self.lay, self.gun
    if not L or not IsValid(mp) then return end

    local entry = easeOut((now - self.tShow) / SHOW_TIME)
    local sc, alpha, charge, spin = 1, entry, 0, 18
    if self.state == "working" then
        local el = now - self.tPhase
        charge = self.charge
        spin = 18 + 150 * charge
        if el >= T_EXTRACT then
            local cl = easeIn((el - T_EXTRACT) / COLLAPSE_TIME)
            sc = 1 - cl
            alpha = 1 - cl
            spin = 168 + 300 * cl
        end
    end

    if self.rattle > 0 then
        if now - (self.tJit or 0) > 0.03 then
            self.tJit = now
            self.jx = math.Rand(-1, 1) * S(1.6) * self.rattle
            self.jy = math.Rand(-1, 1) * S(1.2) * self.rattle
        end
    else
        self.jx, self.jy = 0, 0
    end

    local sw, sh = L.gunW * sc, L.gunH * sc
    local oy = (entry - 1) * S(14)
    mp:SetPos(math.floor(L.gunX + (L.gunW - sw) * 0.5 + self.jx), math.floor(L.gunY + (L.gunH - sh) + oy + self.jy))
    mp:SetSize(math.max(1, math.floor(sw)), math.max(1, math.floor(sh)))
    mp:SetVisible(sc > 0.03 and alpha > 0.01)
    mp.Spin = spin
    self:ChargeModel(mp, charge, alpha)
end

function PANEL:Think()
    if not self.built then return end

    if not self:IsVisible() or (IsValid(BRS_SCRAP_MENU) and not BRS_SCRAP_MENU:IsVisible()) then return end

    local now = CurTime()
    local ft = math.min(FrameTime(), 0.05)
    local st = self.state

    if st == "working" then
        local el = now - self.tPhase
        local t = math.Clamp(el / T_EXTRACT, 0, 1)
        self.charge = t * t
        self.rattle = math.Clamp((el - 2.1) / 0.9, 0, 1)

        if el >= T_BOLTS and el < T_EXTRACT then
            if now >= self.tNextBolt then
                local interval = Lerp(self.charge, 0.42, 0.09)
                self.tNextBolt = now + interval * math.Rand(0.7, 1.3)
                self:SpawnBolt(now)
            end
            if now >= self.tNextZap then
                self.tNextZap = now + 0.25
                local ply = LocalPlayer()
                if IsValid(ply) then
                    ply:EmitSound(ZAPS[math.random(#ZAPS)], 60, math.random(92, 118), 0.22)
                end
            end
            self.accSpark = self.accSpark + (2 + 12 * self.charge) * ft
            while self.accSpark >= 1 do
                self.accSpark = self.accSpark - 1
                self:SpawnSpark(1, false)
            end
        end

        if el >= T_EXTRACT and not self.extracted then
            self.extracted = true
            self.rattle = 0
            local cc = self.crystalCol or C.AccentSoft
            UI.Flash(self, Color(cc.r, cc.g, cc.b, 120), 0.14)
            self:SpawnSpark(28, true)
            table.Empty(self.bolts)
            surface.PlaySound("ambient/energy/whiteflash.wav")
        end
        if self.extracted then
            self.rattle = 0
        end

        if el >= T_DONE and self.result then
            self:Finish()
        elseif el > T_DONE + TIMEOUT then
            self:Abort("Nothing happened. Try again.")
        end
    elseif st == "result" then
        self.charge = Lerp(ft * 3, self.charge, 0)
    else
        self.charge = Lerp(ft * 6, self.charge, 0)
        if st == "armed" then
            local want = Cost() - Scrap() > 0
            if self._ctaShort ~= want then
                self._ctaShort = want
                self:UpdateCTA()
            end
        end
    end

    UI.TendSparks(self.sparks, ft, self.extracted and S(380) or -S(40), 1.0)
    self:PlaceGun(now)
end

function PANEL:Layout(w, h)
    local L = self.lay
    if L and L.w == w and L.h == h then return L end

    L = L or {}
    L.w, L.h = w, h
    L.floorY = UI.StageFloor(h)
    L.cx = w * 0.5
    L.size = math.floor(h * 0.30)
    L.nameY = L.floorY + S(16)

    L.gunH = math.floor(L.floorY - S(16))
    L.gunW = math.floor(math.min(w - S(40), L.gunH * 2.1))
    L.gunX = math.floor((w - L.gunW) * 0.5)
    L.gunY = math.floor(L.floorY + L.gunH * 0.03 + S(2) - L.gunH)

    self.lay = L
    return L
end

function PANEL:LayoutStage(s, w, h)
    self:Layout(w, h)
    self:PlaceGun(CurTime())
end

function PANEL:GemState(now)
    local st = self.state
    local key = self.selected and self.selected.crystal
    if self.result and self.result.ok and self.result.crystal then key = self.result.crystal end
    if not key then return nil end

    if st == "working" then
        local el = now - self.tPhase
        local t = (el - RISE_AT) / RISE_TIME
        if t <= 0 then return nil end
        local c = easeOut(t)
        return key, 255 * math.min(1, c * 1.6), c, 0.5 + 0.5 * c, 0
    elseif st == "result" then
        return key, 255, 1, 1, math.sin(now * 2.4) * S(3)
    end
    return nil
end

function PANEL:DrawCrystal(L, now)
    local key, alpha, lit, scale, bob = self:GemState(now)
    if not key then return end

    local size = L.size * scale
    local gxp = L.cx - size * 0.5
    local gyp = L.floorY - math.floor(size * 0.941) + bob

    local v = 150 + 105 * lit
    gemTint.r, gemTint.g, gemTint.b = v, v, v
    local art = BRS_CRYSTALS.GetArt(key)
    BRS_CRYSTALS.DrawArt(key, gxp, gyp, size, alpha, art and gemTint or nil)

    local name = BRS_CRYSTALS.GetName(key)
    local rarity = BRS_CRYSTALS.GetRarity(key)
    local nameAlpha = 255 * math.Clamp((lit - 0.5) * 2, 0, 1)
    if nameAlpha <= 0 then return end

    surface.SetFont(jf(16))
    local nw = surface.GetTextSize(name)
    surface.SetFont(jf(13))
    local rw = surface.GetTextSize(rarity)
    local total = nw + S(12) + rw
    local nx = L.cx - total * 0.5

    nameCol.a = nameAlpha
    draw.SimpleText(name, jf(16), nx, L.nameY, nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    local rar = BRS_CRYSTALS.GetRarityColor(key)
    rarityCol.r, rarityCol.g, rarityCol.b, rarityCol.a = rar.r, rar.g, rar.b, nameAlpha
    draw.SimpleText(rarity, jf(13), nx + nw + S(12), L.nameY + S(3), rarityCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

function PANEL:PaintStage(s, w, h)
    UI.Stage(0, 0, w, h)
end

function PANEL:PaintStageFront(s, w, h)
    local L = self:Layout(w, h)
    local now = CurTime()
    if #self.bolts + #self.sparks > 0 then
        local sx, sy = s:LocalToScreen(0, 0)
        render.SetScissorRect(sx, sy, sx + w, sy + h, true)
        self:DrawBolts(now)
        UI.DrawSparks(self.sparks, self.sparkColor or CrystalSparkColor(C.AccentSoft))
        render.SetScissorRect(0, 0, 0, 0, false)
    end
    self:DrawCrystal(L, now)
    UI.DrawFlash(self, w, h)
end

function PANEL:OnRemove()
    if BRS_DISENCHANT_PANEL == self then BRS_DISENCHANT_PANEL = nil end
end

vgui.Register("bricks_server_unboxingmenu_disenchanter", PANEL, "DPanel")

net.Receive("BRS.Net.DisenchantResult", function()
    local key = net.ReadString()
    local ok = net.ReadBool()
    local crystal = net.ReadString()

    local p = BRS_DISENCHANT_PANEL
    if not IsValid(p) then return end
    if p.pendingKey ~= key then return end
    if p.state ~= "working" then return end

    p.result = { ok = ok, crystal = crystal ~= "" and crystal or nil }
    if not ok then
        p:Finish()
    end
end)

hook.Add("BRS.Hooks.InventoryDataUpdated", "BRS.Disenchant.RefreshPicker", function()
    local p = BRS_DISENCHANT_PANEL
    if not IsValid(p) or not p.built then return end
    p:BuildList()
    if p.state == "armed" or p.state == "idle" then
        local keep = p:Find(p.selected and p.selected.key)
        if keep and keep.crystal == p.selected.crystal then
            p.selected = keep
        else
            p:Select(keep or p.guns[1])
        end
    end
end)

