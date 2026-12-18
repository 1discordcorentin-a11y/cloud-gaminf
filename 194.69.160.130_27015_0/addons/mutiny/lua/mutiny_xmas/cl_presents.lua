-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_presents.lua
local X = MutinyXmas

X.PresentClient = X.PresentClient or {}

local C = X.PresentClient
C.chimneys = {}
C.presents = {}
C.nextScan = 0
C.nextChip = 0
C.left = C.left or 0
C.flashAt = -1
C.flashIndex = 0

local UP = Vector(0, 0, 1)
local CHIP = "xmas_present"
local METRES = 0.01905
local SMOKE = "particle/particle_smokegrenade"
local FLAKE = "particle/snow"
local MUTED = Color(166, 171, 176)
local SHADOW = Color(0, 0, 0, 190)
local EDGE = Color(13, 13, 13, 220)
local DIM = Color(150, 150, 156)
local TAKEN = Color(255, 240, 214)

local chip = { text = "", color = Color(214, 64, 69), icon = "bricks_server/unboxing_rewards.png" }

local function Cfg()
    return X.Config.Presents
end

local function Hidden()
    return MutinyBackrooms ~= nil and MutinyBackrooms.Client ~= nil and MutinyBackrooms.Client.inside == true
end

local function Metres(units)
    return math.max(0, math.floor(units * METRES + 0.5)) .. "m"
end

local function Capital(text)
    return (string.gsub(text or "", "^%l", string.upper))
end

local function Scan(now)
    if now < C.nextScan then return end
    C.nextScan = now + 0.5

    local cfg = Cfg()
    C.chimneys = ents.FindByClass(cfg.Chimney.Class)
    C.presents = ents.FindByClass(cfg.Class)
end

local function Floor(c)
    return c:GetPos() + UP * math.min(c:OBBMins().z, 0)
end

local function Mine(lp)
    local list = {}

    for _, ent in ipairs(C.presents) do
        if IsValid(ent) and ent:GetCarrier() == lp then list[#list + 1] = ent end
    end

    table.sort(list, function(a, b) return a:GetSlot() < b:GetSlot() end)

    return list
end

local function Usable(ent, c)
    return ent:GetPickupPos():Distance(Floor(c)) >= Cfg().MinDistance
end

local function Deliverable(list, c)
    for _, ent in ipairs(list) do
        if Usable(ent, c) then return ent end
    end
end

local function ChipText(lp, list)
    local best
    local pos = lp:GetPos()

    for _, c in ipairs(C.chimneys) do
        if IsValid(c) and Deliverable(list, c) then
            local d = pos:Distance(Floor(c))
            if not best or d < best then best = d end
        end
    end

    if not best then return "Find a chimney" end

    return "Chimney " .. Metres(best)
end

local function UpdateChip(lp, now)
    if now < C.nextChip then return end
    C.nextChip = now + 0.25

    if not MutinyEvent or not MutinyEvent.SetChip then return end

    local list = IsValid(lp) and not Hidden() and lp:GetNW2Int("MutinyXmas.Carry", 0) > 0 and Mine(lp) or nil
    local ent = list and list[1]

    if not IsValid(ent) then
        if MutinyEvent.CustomChips and MutinyEvent.CustomChips[CHIP] then MutinyEvent.RemoveChip(CHIP) end
        return
    end

    chip.text = ChipText(lp, list)
    chip.color = X.PresentTier(ent:GetTier()).color

    if not MutinyEvent.CustomChips or MutinyEvent.CustomChips[CHIP] ~= chip then
        MutinyEvent.SetChip(CHIP, chip)
    end
end

local function Diamond(x, y, r, col)
    draw.NoTexture()

    surface.SetDrawColor(EDGE.r, EDGE.g, EDGE.b, EDGE.a * (col.a / 255))
    surface.DrawPoly({
        { x = x, y = y - r - 2, u = 0, v = 0 },
        { x = x + r + 2, y = y, u = 0, v = 0 },
        { x = x, y = y + r + 2, u = 0, v = 0 },
        { x = x - r - 2, y = y, u = 0, v = 0 },
    })

    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    surface.DrawPoly({
        { x = x, y = y - r, u = 0, v = 0 },
        { x = x + r, y = y, u = 0, v = 0 },
        { x = x, y = y + r, u = 0, v = 0 },
        { x = x - r, y = y, u = 0, v = 0 },
    })
end

local function Label(text, font, x, y, col, alpha)
    draw.SimpleText(text, font, x + 1, y + 1, MutinyHUD.Fade(SHADOW, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    draw.SimpleText(text, font, x, y, MutinyHUD.Fade(col, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end

local function Marker(pos, col, text, sub, alpha, ss)
    local scr = pos:ToScreen()
    if not scr.visible then return end

    local x, y = math.Round(scr.x), math.Round(scr.y)
    local r = math.Round(7 * ss)

    Diamond(x, y, r, MutinyHUD.Fade(col, alpha))

    local font = MutinyHUD.Font(15, ss)
    Label(text, font, x, y + r + math.Round(4 * ss), color_white, alpha)

    if sub then
        Label(sub, MutinyHUD.Font(13, ss), x, y + r + math.Round(21 * ss), MUTED, alpha)
    end
end

local function DrawChimneys(lp, ss)
    local list = Mine(lp)
    local ent = list[1]
    if not IsValid(ent) then return end

    local eye = lp:EyePos()

    for _, c in ipairs(C.chimneys) do
        if IsValid(c) then
            local top = c:GetPos() + UP * (c:OBBMaxs().z + 40)
            local dist = Metres(eye:Distance(top))

            local gift = Deliverable(list, c)
            if gift then
                Marker(top, X.PresentTier(gift:GetTier()).color, "Chimney " .. dist, nil, 1, ss)
            else
                Marker(top, DIM, "Chimney " .. dist, "Too close", 0.45, ss)
            end
        end
    end
end

local function DrawGold(lp, ss)
    if not X.Events or not X.Events.goldpresent then return end

    local gold

    for _, ent in ipairs(C.presents) do
        if IsValid(ent) and ent:GetTier() == 3 then
            gold = ent
            break
        end
    end

    if not IsValid(gold) then return end

    local carrier = gold:GetCarrier()
    if carrier == lp then return end

    local pos

    if IsValid(carrier) then
        if carrier:IsDormant() then return end
        pos = carrier:GetPos() + UP * 92
    else
        if gold:IsDormant() then return end
        pos = gold:GetPos() + UP * 34
    end

    local col = X.PresentTier(3).color
    local text = "Gold present " .. Metres(lp:EyePos():Distance(pos))

    Marker(pos, col, text, IsValid(carrier) and carrier:Nick() or nil, 1, ss)
end

hook.Add("HUDPaint", "MutinyXmas.Presents", function()
    if Hidden() then return end

    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    if not MutinyHUD or not MutinyHUD.Font then return end

    local ss = ScrH() / 1080

    if C.bellUntil and C.bellUntil > CurTime() then
        local spot, left = C.bellSpot, C.bellUntil - CurTime()
        local pos = spot + UP * 32
        local projected = pos:ToScreen()
        local col = X.Config.Colors.Gold
        if projected.visible and projected.x > 24 and projected.x < ScrW()-24 and projected.y > 24 and projected.y < ScrH()-60 then
            Marker(pos, col, "Loose present", Metres(lp:GetPos():Distance(spot)), math.Clamp(left, 0, 1), ss)
        else
            local turn = math.AngleDifference((spot - lp:EyePos()):Angle().y, lp:EyeAngles().y)
            local hint = turn > 0 and "<  Loose present" or "Loose present  >"
            Label(hint, MutinyHUD.Font(16, ss), ScrW() * 0.5, ScrH() * 0.40, col, math.Clamp(left, 0, 1))
        end
    end
    if not lp:Alive() then return end
    if lp:GetNW2Int("MutinyXmas.Carry", 0) > 0 then DrawChimneys(lp, ss) end

    DrawGold(lp, ss)
end)

local function Puff(pos, col, dark)
    local emitter = ParticleEmitter(pos, false)
    if not emitter then return end

    for _ = 1, dark and 14 or 10 do
        local p = emitter:Add(SMOKE, pos + Vector(math.Rand(-8, 8), math.Rand(-8, 8), math.Rand(0, 6)))
        if p then
            local dir = Angle(0, math.Rand(0, 360), 0):Forward()
            p:SetVelocity(dir * math.Rand(30, 80) + UP * math.Rand(dark and 60 or 10, dark and 120 or 40))
            p:SetAirResistance(90)
            p:SetDieTime(math.Rand(0.9, dark and 2.2 or 1.4))
            p:SetStartAlpha(dark and 150 or 120)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(5, 9))
            p:SetEndSize(math.Rand(22, dark and 44 or 30))
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-1, 1))
            if dark then p:SetColor(70, 70, 74) else p:SetColor(236, 242, 248) end
            p:SetLighting(false)
        end
    end

    for _ = 1, 12 do
        local p = emitter:Add(FLAKE, pos + UP * 6)
        if p then
            p:SetVelocity(VectorRand() * 70 + UP * 90)
            p:SetGravity(Vector(0, 0, -200))
            p:SetDieTime(math.Rand(0.8, 1.4))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(1.8)
            p:SetEndSize(0.6)
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-3, 3))
            p:SetColor(col.r, col.g, col.b)
            p:SetLighting(false)
        end
    end

    emitter:Finish()
end

local function Chime(pos, pitch, volume)
    local chimes = Cfg().Sounds.Chimes
    sound.Play(chimes[math.random(#chimes)], pos, 70, pitch, volume)
end

local function Bells()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local chimes = Cfg().Sounds.Chimes

    for burst = 0, 3 do
        for k = 1, 2 do
            timer.Simple(burst * 0.55 + k * 0.12, function()
                local ply = LocalPlayer()
                if not IsValid(ply) then return end

                ply:EmitSound(chimes[math.random(#chimes)], 0, math.random(135, 160), 0.45, CHAN_STATIC)
            end)
        end
    end
end

local FX = {}

FX[X.PresentFX.Deliver] = function(pos, tier)
    local col = X.PresentTier(tier).color

    Puff(pos, col, true)
    Chime(pos, math.random(110, 125), 0.8)

    timer.Simple(0.25, function() Chime(pos, math.random(125, 140), 0.6) end)

    if tier == 3 then
        timer.Simple(0.5, function() Chime(pos, math.random(140, 155), 0.6) end)
    end
end

FX[X.PresentFX.Bells] = function()
    Bells()
end

FX[X.PresentFX.Expire] = function(pos, tier)
    Puff(pos, X.PresentTier(tier).color, false)

    local s = Cfg().Sounds
    sound.Play(string.format(s.Break, math.random(1, s.BreakCount)), pos, 65, math.random(95, 110), 0.7)
end

FX[X.PresentFX.Knock] = function(pos, tier)
    Puff(pos, X.PresentTier(tier).color, false)

    local s = Cfg().Sounds
    sound.Play(string.format(s.Land, math.random(1, s.LandCount)), pos, 68, math.random(90, 105), 0.8)
end

FX[X.PresentFX.CourierBell] = function(pos)
    C.bellSpot, C.bellUntil = pos, CurTime() + 8
    surface.PlaySound("buttons/bell1.wav")
end

net.Receive(X.Net.Present, function()
    local kind = net.ReadUInt(3)
    local pos = net.ReadVector()
    local tier = net.ReadUInt(2)

    local fn = FX[kind]
    if not fn then return end

    local lp = LocalPlayer()
    if kind ~= X.PresentFX.Bells and (not IsValid(lp) or lp:GetPos():DistToSqr(pos) > 4000 * 4000) then return end

    fn(pos, tier)
end)

local function Pips(w, h, ss, accent, left, total)
    if total <= 0 then return end

    left = math.Clamp(left, 0, total)

    if left < C.left then
        C.flashAt = RealTime()
        C.flashIndex = left + 1
    end

    C.left = left

    local pad = math.Round(22 * ss)
    local gap = math.max(1, math.Round(3 * ss))
    local inner = w - pad * 2
    local pipW = (inner - gap * (total - 1)) / total
    local pipH = math.Round(12 * ss)
    local y = math.Round(h * 0.70)

    if pipW < 1 then return end

    local flash = 0
    if C.flashAt > 0 then
        flash = 1 - math.Clamp((RealTime() - C.flashAt) / 0.45, 0, 1)
        if flash <= 0 then C.flashAt = -1 end
    end

    for i = 1, total do
        local x = pad + (i - 1) * (pipW + gap)
        local col

        if i <= left then
            col = accent
        elseif i == C.flashIndex and flash > 0 then
            col = MutinyHUD.Fade(TAKEN, flash)
        else
            col = MutinyHUD.Fade(accent, 0.16)
        end

        surface.SetDrawColor(col)
        surface.DrawRect(math.Round(x), y, math.max(1, math.Round(pipW)), pipH)
    end
end

local function DropPaint(self, w, h)
    local ev = X.Events and X.Events.giftdrop
    if not ev then return end

    local s = ScrH() / 1080
    local accent = X.Color(ev.accent ~= "" and ev.accent or "Gold")
    local now = CurTime()
    local left = math.max(0, ev.finish - now)
    local frac = ev.finish > ev.start and math.Clamp(left / (ev.finish - ev.start), 0, 1) or 1

    MutinyHUD.EventPlate(self, w, h, accent, { ss = s, frac = frac })

    local pad = math.Round(22 * s)
    local gap = math.Round(24 * s)
    local titleFont = MutinyHUD.Font(22, s)
    local lineFont = MutinyHUD.Font(15, s)
    local clockFont = MutinyHUD.Font(28, s)
    local clock = X.Clock(left)

    surface.SetFont(clockFont)
    local clockW = surface.GetTextSize(clock)

    local right = ""
    local lp = LocalPlayer()
    if ev.pos and IsValid(lp) then right = Metres(lp:GetPos():Distance(ev.pos)) .. " away" end

    surface.SetFont(lineFont)
    local rightW = right ~= "" and surface.GetTextSize(right) or 0

    local title = MutinyHUD.TrimTo(ev.title, titleFont, w - pad * 2 - clockW - gap)
    local line = MutinyHUD.TrimTo(Capital(ev.line), lineFont, w - pad * 2 - rightW - gap)

    draw.SimpleText(title, titleFont, pad, h * 0.26, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(clock, clockFont, w - pad, h * 0.26, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    draw.SimpleText(line, lineFont, pad, h * 0.52, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    if right ~= "" then
        draw.SimpleText(right, lineFont, w - pad, h * 0.52, MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    Pips(w, h, s, accent, ev.value, ev.goal)
end

local function GoldPaint(self, w, h)
    local ev = X.Events and X.Events.goldpresent
    if not ev then return end

    local s = ScrH() / 1080
    local accent = X.Color(ev.accent ~= "" and ev.accent or "Gold")

    MutinyHUD.EventPlate(self, w, h, accent, { ss = s, frac = 1 })

    local pad = math.Round(22 * s)
    local gap = math.Round(24 * s)
    local titleFont = MutinyHUD.Font(22, s)
    local lineFont = MutinyHUD.Font(15, s)

    local right = ""
    local lp = LocalPlayer()

    if IsValid(lp) then
        for _, ent in ipairs(C.presents) do
            if IsValid(ent) and ent:GetTier() == 3 then
                local carrier = ent:GetCarrier()

                if carrier == lp then
                    right = "You have it"
                elseif IsValid(carrier) then
                    right = Metres(lp:GetPos():Distance(carrier:GetPos())) .. " away"
                else
                    right = Metres(lp:GetPos():Distance(ent:GetPos())) .. " away"
                end

                break
            end
        end
    end

    surface.SetFont(lineFont)
    local rightW = right ~= "" and surface.GetTextSize(right) or 0

    local line = MutinyHUD.TrimTo(Capital(ev.line), lineFont, w - pad * 2 - rightW - gap)

    draw.SimpleText(ev.title, titleFont, pad, h * 0.32, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(line, lineFont, pad, h * 0.64, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    if right ~= "" then
        draw.SimpleText(right, lineFont, w - pad, h * 0.64, MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

hook.Add("Think", "MutinyXmas.Presents", function()
    local now = RealTime()
    local lp = LocalPlayer()

    Scan(now)
    UpdateChip(lp, now)

    local banners = X.EventBanners
    if not banners then return end

    local drop = banners.giftdrop
    if IsValid(drop) and drop.Paint ~= DropPaint then
        drop.Paint = DropPaint
        drop:SetTall(math.Round(100 * ScrH() / 1080))

        local ev = X.Events and X.Events.giftdrop
        C.left = ev and ev.value or 0
        C.flashAt = -1
    end

    local gold = banners.goldpresent
    if IsValid(gold) and gold.Paint ~= GoldPaint then gold.Paint = GoldPaint end
end)

