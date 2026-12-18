-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/pumpkin/cl_super.lua
if SERVER then return end

MutinySuperPumpkin = MutinySuperPumpkin or {}
local E = MutinySuperPumpkin
local PREFIX = "MutinySuperPumpkin."
E.Version = 2026102001
E.Phase = E.Phase or "idle"
E.Sites = E.Sites or {}
E.Killed = E.Killed or 0
E.NoAdvanceNotice = true
E.MinimalHUD = true

local EMBER = Color(240, 130, 40)
local BONE = Color(244, 232, 212)
local MUTED = Color(180, 167, 151)
local DARK = Color(22, 14, 11)
local ROMAN = {"I", "II", "III"}
local GLOW = MutinyPumpkin.GLOW
local circle = {}
for i = 0, 48 do
    local angle = i / 48 * math.pi * 2
    circle[i + 1] = {x = math.cos(angle), y = math.sin(angle)}
end

local function Phase()
    local replicated = GetGlobal2String("msp_phase", "")
    return E.Phase ~= "idle" and E.Phase or replicated
end

local function IsMega()
    local phase = Phase()
    return phase == "mega_intro" or phase == "mega"
end

local function Decorate(S)
    local phase = Phase()
    if phase ~= "hunt_intro" and phase ~= "hunt" and phase ~= "mega_intro" and phase ~= "mega" then return end
    S.superPumpkin = true
    S.mega = IsMega()
    S.title = S.mega and "MEGA PUMPKIN" or "SUPER PUMPKIN"
    S.risen = ""
    S.where = S.mega and "Town Square" or ""
    S.lines = {}
end

hook.Add("MutinyPumpkin.Begin", PREFIX .. "Intro", Decorate)
if MutinyPumpkin and MutinyPumpkin.S then Decorate(MutinyPumpkin.S) end

net.Receive(PREFIX .. "State", function()
    local previous = E.Phase
    E.Phase = net.ReadString()
    E.Killed = net.ReadUInt(2)
    E.IntroAt = net.ReadFloat()
    E.Sites = {}
    for i = 1, net.ReadUInt(3) do
        E.Sites[i] = {pos = net.ReadVector(), name = net.ReadString(), dead = net.ReadBool()}
    end
    if MutinyPumpkin and MutinyPumpkin.S then Decorate(MutinyPumpkin.S) end
    if E.Phase == "complete" and previous ~= "complete" then E.CompleteAt = CurTime() end
end)

local function Hidden()
    return not MutinyHUD or (MutinyHUD.Hidden and MutinyHUD.Hidden()) or (MutinyPumpkin and MutinyPumpkin.Suppressed())
end

local function Seal(x, y, radius, index, a, complete, scale)
    surface.SetDrawColor(DARK.r, DARK.g, DARK.b, 180 * a)
    draw.NoTexture()
    local poly = {}
    for i, point in ipairs(circle) do
        poly[i] = {x = x + point.x * radius, y = y + point.y * radius}
    end
    surface.DrawPoly(poly)
    local col = complete and BONE or EMBER
    surface.SetDrawColor(col.r, col.g, col.b, 150 * a)
    for i = 1, #poly - 1 do surface.DrawLine(poly[i].x, poly[i].y, poly[i + 1].x, poly[i + 1].y) end
    draw.SimpleText(ROMAN[index], MutinyPumpkin.Face("Jolly Lodger", 54), x, y, Color(col.r, col.g, col.b, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    surface.SetDrawColor(col.r, col.g, col.b, 200 * a)
    surface.DrawRect(x - 14 * scale, y + radius + 9 * scale, 28 * scale, math.max(1, 2 * scale))
end

hook.Add("HUDPaint", PREFIX .. "Seals", function()
    local MP = MutinyPumpkin
    local S = MP and MP.S
    if not S or not S.superPumpkin or Hidden() then return end
    local t = CurTime() - S.t0
    if t < 1 or t > 28 then return end
    local a = MP.Smooth(1, 4, t) * (1 - MP.Smooth(23, 28, t))
    local scale = math.min(ScrH() / 1080, ScrW() / 1280)
    local cx, cy = ScrW() * 0.5, ScrH() * 0.24
    local gap = 112 * scale
    surface.SetMaterial(GLOW)
    surface.SetDrawColor(255, 100, 20, 35 * a)
    surface.DrawTexturedRect(cx - 260 * scale, cy - 75 * scale, 520 * scale, 150 * scale)
    for i = 1, 3 do
        local x = cx + (i - 2) * gap
        Seal(x, cy, 34 * scale, i, a, S.mega, scale)
        if i < 3 then
            surface.SetDrawColor(EMBER.r, EMBER.g, EMBER.b, 70 * a)
            surface.DrawLine(x + 42 * scale, cy, x + gap - 42 * scale, cy)
        end
    end
end)

local panel = E.Panel
if IsValid(panel) then MutinyHUD.BannerRelease(panel) panel:Remove() end
E.Panel = nil

hook.Remove("Think", PREFIX .. "Card")

hook.Add("HUDPaint", PREFIX .. "Waypoints", function()
    if Hidden() or Phase() ~= "hunt" then return end
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local s = math.min(ScrH() / 1080, ScrW() / 1280)
    for i, site in ipairs(E.Sites) do
        if not site.dead then
            local screen = (site.pos + Vector(0, 0, 420)):ToScreen()
            if screen.visible and screen.x > 80 * s and screen.x < ScrW() - 80 * s and screen.y > 160 * s and screen.y < ScrH() - 120 * s then
                draw.SimpleTextOutlined(site.name, MutinyHUD.Font(18, s), screen.x, screen.y, BONE, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, DARK)
            end
        end
    end
end)

