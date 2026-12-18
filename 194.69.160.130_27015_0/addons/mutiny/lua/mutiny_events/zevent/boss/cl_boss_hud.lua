-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/boss/cl_boss_hud.lua

if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local RealTime = RealTime
local FrameTime = FrameTime
local ipairs = ipairs
local istable = istable
local math = math
local draw = draw
local surface = surface
local net = net
local ents = ents
local hook = hook
local string = string
local vgui = vgui

zpn = zpn or {}
zpn.Boss = zpn.Boss or {}
zpn.Boss.Client = zpn.Boss.Client or { mine = 0 }

local S = zpn.Boss.Client
S.superDamage = S.superDamage or setmetatable({}, {__mode = "k"})

net.Receive("MutinySuperPumpkin.Mine", function()
    local boss = net.ReadEntity()
    local damage = net.ReadUInt(32)
    if IsValid(boss) then S.superDamage[boss] = damage end
end)

local MUTED = Color(166, 171, 176)
local SHIELD = Color(120, 198, 240)
local CHIP = Color(255, 232, 206)
local TRACK = Color(0, 0, 0, 150)
local NOTCH = Color(0, 0, 0, 190)

local tracked = nil
local nextScan = 0

hook.Remove("HUDPaint", "zpn_Boss_HUD")

if IsValid(S.banner) then
    MutinyHUD.BannerRelease(S.banner)
    S.banner:Remove()
    S.banner = nil
end

local DEFAULT_BANNER = { Priority = 60, Width = 560, Height = 116, Title = "Pumpkin Boss" }
local DEFAULT_ACCENT = Color(240, 130, 40)
local DEFAULT_PHASES = { "The Rising", "The Reaping", "Harvest Moon" }

local function Cfg()
    return zpn.config.Boss
end

local function Banner()
    local b = Cfg().Banner
    if istable(b) and b.Width and b.Height then return b end
    return DEFAULT_BANNER
end

local function Accent()
    local a = Cfg().Accent
    if istable(a) and a.r then return a end
    return DEFAULT_ACCENT
end

local function Phases()
    local p = Cfg().PhaseNames
    if istable(p) and #p > 0 then return p end
    return DEFAULT_PHASES
end

local function Suppressed()
    return MutinyBackrooms ~= nil and MutinyBackrooms.Client ~= nil and MutinyBackrooms.Client.inside == true
end

net.Receive("zpn_Boss_Mine", function()
    S.mine = net.ReadUInt(32)
end)

local function MaxHealth(Boss)
    local v = Boss:GetMonsterMaxHealth()
    if v ~= nil and v > 0 then return v end

    v = Cfg().Health
    if v ~= nil and v > 0 then return v end

    return 150000
end

local function MaxShield(Boss)
    local base = Cfg().HealShield
    if base == nil or base <= 0 then base = 25000 end

    local heal = Cfg().Heal
    local frac = (istable(heal) and heal.ShieldFrac) or 0.1

    return math.max(base, MaxHealth(Boss) * frac)
end

local hudBosses = {}

hook.Add("OnEntityCreated", "zpn_Boss_HUD.Track", function(ent)
    if IsValid(ent) and ent:GetClass() == "zpn_boss" then hudBosses[ent] = true end
end)
hook.Add("EntityRemoved", "zpn_Boss_HUD.Track", function(ent)
    hudBosses[ent] = nil
end)
for _, ent in ipairs(ents.FindByClass("zpn_boss")) do
    hudBosses[ent] = true
end

local function Track()
    if RealTime() < nextScan then return tracked end

    nextScan = RealTime() + 0.5
    tracked = nil

    local ply = LocalPlayer()
    if not IsValid(ply) then return nil end

    local origin = EntGetPos(ply)
    local best

    for ent in pairs(hudBosses) do
        if not IsValid(ent) then hudBosses[ent] = nil continue end
        if ent:GetActionState() == 4 then continue end
        if ent:GetMonsterHealth() <= 0 then continue end

        local dist = VecDistToSqr(origin, EntGetPos(ent))
        if best == nil or dist < best then
            best = dist
            tracked = ent
        end
    end

    return tracked
end

local function HuntActive()
    local event = MutinySuperPumpkin
    return GetGlobal2String("msp_phase", event and event.Phase or "") == "hunt"
end

local function HuntRows()
    local event = MutinySuperPumpkin
    local sites = event and event.Sites or {}
    local fallback = {"Main Street", "Car Park", "Beach"}
    local rows = {}
    for i = 1, 3 do
        local site = sites[i] or {}
        local row = {name = site.name or fallback[i], health = 0, shield = 0}
        if not site.dead then
            for boss in pairs(hudBosses) do
                if IsValid(boss) and boss:GetNW2Bool("MutinySuperPumpkin", false)
                    and not boss:GetNW2Bool("MutinyMegaPumpkin", false)
                    and boss:GetNW2String("MutinyPumpkinArea", "") == row.name then
                    row.health = math.Clamp(boss:GetMonsterHealth() / MaxHealth(boss), 0, 1)
                    if boss:GetActionState() == 3 then
                        row.shield = math.Clamp(boss:GetShield() / MaxShield(boss), 0, 1)
                    end
                    break
                end
            end
        end
        rows[i] = row
    end
    return rows
end

S.HuntHUDVersion = 2026102004
S.HuntRows = HuntRows

local function HuntPaint(panel, w, h, s)
    local accent = Accent()
    local pad = math.Round(22 * s)
    local inner = w - pad * 2
    MutinyHUD.EventPlate(panel, w, h, accent, {ss = s, frac = 0})
    draw.SimpleText("Super Pumpkin", MutinyHUD.Font(22, s), pad, 23 * s, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(GetGlobal2Int("msp_killed", 0) .. "/3", MutinyHUD.Font(15, s), w - pad, 23 * s, MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    for i, row in ipairs(HuntRows()) do
        local y = (52 + (i - 1) * 43) * s
        local col = row.health > 0 and color_white or MUTED
        draw.SimpleText(row.name, MutinyHUD.Font(15, s), pad, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(math.ceil(row.health * 100) .. "%", MutinyHUD.Font(15, s), w - pad, y, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        local barY, barH = math.Round(y + 13 * s), math.max(2, math.Round(9 * s))
        surface.SetDrawColor(TRACK)
        surface.DrawRect(pad, barY, inner, barH)
        surface.SetDrawColor(accent)
        surface.DrawRect(pad, barY, math.Round(inner * row.health), barH)
        if row.shield > 0 then
            surface.SetDrawColor(SHIELD)
            surface.DrawRect(pad, barY, math.Round(inner * row.shield), math.max(1, math.Round(3 * s)))
        end
    end
end

local function Phase(Boss)
    return math.Clamp(Boss:GetPhase() or 1, 1, #Phases())
end

local function Status(Boss)
    local state = Boss:GetActionState()

    if state == -1 then return "Rising from the ground" end
    if state == 3 then return "Shielded, break it to stop the heal" end

    return Phases()[Phase(Boss)]
end

local function Bar(Boss, w, h, ss, accent, health, shielded)
    local pad = math.Round(22 * ss)
    local inner = w - pad * 2
    local barH = math.Round(16 * ss)
    local y = math.Round(h * 0.46)

    surface.SetDrawColor(TRACK)
    surface.DrawRect(pad, y, inner, barH)

    if S.chip and S.chip > health then
        local from = math.Round(inner * health)
        local to = math.Round(inner * math.Clamp(S.chip, 0, 1))

        surface.SetDrawColor(MutinyHUD.Fade(CHIP, 0.7))
        surface.DrawRect(pad + from, y, to - from, barH)
    end

    local fill = math.Round(inner * health)

    if fill > 0 then
        surface.SetDrawColor(shielded and MutinyHUD.Fade(accent, 0.45) or accent)
        surface.DrawRect(pad, y, fill, barH)

        surface.SetDrawColor(255, 255, 255, 55)
        surface.DrawRect(pad + fill - math.max(1, math.Round(2 * ss)), y, math.max(1, math.Round(2 * ss)), barH)
    end

    if shielded then
        local shield = math.Clamp(Boss:GetShield() / MaxShield(Boss), 0, 1)
        local width = math.Round(inner * shield)

        if width > 0 then
            surface.SetDrawColor(MutinyHUD.Fade(SHIELD, 0.85))
            surface.DrawRect(pad, y, width, barH)

            surface.SetDrawColor(255, 255, 255, 70)
            surface.DrawRect(pad, y, width, math.max(1, math.Round(2 * ss)))
        end
    end

    local phases = Cfg().Phases
    local cuts = { (istable(phases) and phases.Phase3) or 0.4, (istable(phases) and phases.Phase2) or 0.7 }
    local notch = math.max(1, math.Round(2 * ss))

    for i = 1, #cuts do
        surface.SetDrawColor(NOTCH)
        surface.DrawRect(pad + math.Round(inner * cuts[i]) - notch, y, notch, barH)
    end
end

local function CreateBanner()
    if IsValid(S.banner) then return end

    local cfg = Banner()
    local ss = ScrH() / 1080

    local panel = vgui.Create("DPanel")
    local special = IsValid(tracked) and tracked:GetNW2Bool("MutinySuperPumpkin", false)
    panel:SetSize(cfg.Width * ss, (HuntActive() and 176 or special and 96 or cfg.Height) * ss)
    MutinyHUD.BannerSlot(panel, cfg.Priority or 60)
    panel:SetMouseInputEnabled(false)
    panel:SetAlpha(0)
    panel:AlphaTo(255, 0.5)

    S.banner = panel

    function panel:Paint(w, h)
        if HuntActive() then
            HuntPaint(self, w, h, ScrH() / 1080)
            return
        end
        local Boss = tracked
        if not IsValid(Boss) then return end

        local s = ScrH() / 1080
        local shielded = Boss:GetActionState() == 3
        local accent = Accent()
        local max = MaxHealth(Boss)
        local health = math.Clamp(Boss:GetMonsterHealth() / max, 0, 1)

        MutinyHUD.EventPlate(self, w, h, shielded and SHIELD or accent, { ss = s, frac = 0 })

        local pad = math.Round(22 * s)
        local lineFont = MutinyHUD.Font(15, s)

        local special = Boss:GetNW2Bool("MutinySuperPumpkin", false)
        local mega = Boss:GetNW2Bool("MutinyMegaPumpkin", false)
        local title = Banner().Title or "Pumpkin Boss"
        if special then
            title = mega and "Mega Pumpkin" or "Super Pumpkin"
        end
        local titleFont = MutinyHUD.Font(22, s)
        surface.SetFont(MutinyHUD.Font(28, s))
        local percentWidth = surface.GetTextSize("100%")
        title = MutinyHUD.TrimTo(title, titleFont, w - pad * 2 - percentWidth - 18 * s)
        draw.SimpleText(title, titleFont, pad, h * 0.22, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(math.ceil(health * 100) .. "%", MutinyHUD.Font(28, s), w - pad, h * 0.22, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        Bar(Boss, w, h, s, accent, health, shielded)

        local status = Status(Boss)
        if special then status = mega and (shielded and "Shielded" or "Town Square") or (GetGlobal2Int("msp_killed", 0) .. "/3") end
        local statusCol = MUTED

        if shielded then
            statusCol = SHIELD
        elseif Phase(Boss) >= 3 then
            statusCol = accent
        end

        draw.SimpleText(status, lineFont, pad, h * 0.82, statusCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local mine = "Damage it to share the candy"
        if S.mine > 0 then
            mine = "Your damage " .. string.Comma(S.mine) .. " (" .. math.max(1, math.floor(S.mine / max * 100)) .. "%)"
        end
        if special then
            mine = mega and "4x Candy" or ""
        end

        draw.SimpleText(mine, lineFont, w - pad, h * 0.82, S.mine > 0 and color_white or MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

local function RemoveBanner()
    local panel = S.banner
    if not IsValid(panel) then return end

    S.banner = nil

    panel:AlphaTo(0, 0.4, 0, function()
        if IsValid(panel) then
            MutinyHUD.BannerRelease(panel)
            panel:Remove()
        end
    end)
end

hook.Add("Think", "zpn_Boss_HUD", function()
    if MutinyHUD == nil then return end

    local Boss = Track()

    if not IsValid(Boss) then
        S.mine = 0
    end

    local hunt = HuntActive()
    if (not hunt and not IsValid(Boss)) or Suppressed() then
        if IsValid(S.banner) then
            RemoveBanner()
        end

        return
    end

    if hunt then
        if not IsValid(S.banner) then CreateBanner() end
        S.banner:SetTall(176 * ScrH() / 1080)
        return
    end

    local health = math.Clamp(Boss:GetMonsterHealth() / MaxHealth(Boss), 0, 1)
    if S.lastBoss ~= Boss then
        S.lastBoss = Boss
        S.chip = health
    end

    if not IsValid(S.banner) then
        S.chip = health
        CreateBanner()
    end
    S.banner:SetTall((Boss:GetNW2Bool("MutinySuperPumpkin", false) and 96 or Banner().Height) * ScrH() / 1080)

    if S.chip == nil or health >= S.chip or math.abs(health - S.chip) < 0.001 then
        S.chip = health
    else
        S.chip = Lerp(math.min(FrameTime() * 2.5, 1), S.chip, health)
    end
end)

