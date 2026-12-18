-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_snowball.lua
MutinyXmas = MutinyXmas or {}

local X = MutinyXmas

X.Snowball = X.Snowball or {}

local S = X.Snowball

local CFG = {
    Weapon = "weapon_mutiny_snowball",
    Projectile = "mutiny_xmas_snowball",
    Pile = "mutiny_xmas_snowpile",
    Net = "MutinyXmas.Snowball",

    Max = 10,
    Speed = 1250,
    Pitch = 2,
    LobSpeed = 720,
    LobPitch = 14,
    Inherit = 0.35,
    Delay = 0.55,
    Gravity = 560,
    Life = 3,
    Hull = 3,
    EntityCeiling = 7600,

    BallModel = "models/hunter/misc/sphere025x025.mdl",
    BallScale = 0.55,
    HandScale = 0.42,
    PileModel = "models/hunter/misc/sphere075x075.mdl",
    Texture = "nature/snowfloor002a",

    Slow = 0.65,
    SlowTime = 1.5,
    SlowEase = 0.4,
    SlowChain = 3,
    SlowImmune = 3,
    PayCooldown = 300,

    Piles = {
        Count = 12,
        Max = 18,
        Melt = 1800,
        MinGap = 260,
        Radius = { 160, 720 },
        Refill = 10,
        UseCooldown = 1,
        UseDistance = 160,
        Anchors = {
            Vector(2400, 600, -150),
            Vector(880, -496, -150),
            Vector(1000, -1600, -150),
            Vector(-2000, -1200, -150),
            Vector(-300, 4000, -150),
        },
    },

    Brawl = {
        Every = 9000,
        Jitter = 1800,
        FirstDelay = 3600,
        Retry = 300,
        MinPlayers = 6,
        Duration = 480,
        Radius = 700,
        Height = 320,
        Crowd = 2200,
        RefillEvery = 1,
        VictimCooldown = 1,
        PerVictimCap = 12,
        MinHits = 3,
        MinRun = 60,
        Priority = 75,
        Arenas = {
            { id = "park", name = "Park", center = Vector(2400, 900, -150) },
            { id = "square", name = "Town Square", center = Vector(-2000, -1200, -150) },
        },
        Rewards = {
            { kind = "currency", amount = 60, tracked = true },
            { kind = "currency", amount = 40, tracked = true },
            { kind = "currency", amount = 25, tracked = true },
        },
    },
}

X.Config = X.Config or {}
X.Config.Snowball = CFG
S.Config = CFG

S.SLOW_UNTIL = "MutinyXmas.SlowUntil"
S.SLOW_MUL = "MutinyXmas.SlowMul"

function S.Ordinal(n)
    n = math.floor(tonumber(n) or 0)
    local tens = n % 100

    if tens >= 11 and tens <= 13 then return n .. "th" end

    local last = n % 10
    if last == 1 then return n .. "st" end
    if last == 2 then return n .. "nd" end
    if last == 3 then return n .. "rd" end

    return n .. "th"
end

function S.FlightPos(origin, vel, t)
    t = math.max(t or 0, 0)

    local pos = origin + vel * t
    pos.z = pos.z - 0.5 * CFG.Gravity * t * t

    return pos
end

local UP = Vector(0, 0, 16384)
local skyTrace = { mask = MASK_SOLID_BRUSHONLY }

function S.OpenSky(pos)
    if X.Outdoors then
        local ok, out = pcall(X.Outdoors, pos)
        if ok and out ~= nil then return out == true end
    end

    skyTrace.start = pos + Vector(0, 0, 8)
    skyTrace.endpos = pos + UP

    local tr = util.TraceLine(skyTrace)

    return tr.HitSky and not tr.StartSolid
end

local function InCompetition(ply)
    return ply.MutinyCompActive or ply.isInArena or ply.tarenainfo or ply.tarena_restorePending
        or (MutinyComp and MutinyComp.IsInTeam and MutinyComp.IsInTeam(ply))
        or (MGM and MGM.IsParticipant and MGM.IsParticipant(ply))
end

local function InBackrooms(ply)
    local B = MutinyBackrooms
    if not B then return false end

    if SERVER and B.Runs and B.Runs[ply:SteamID64() or ""] then return true end
    if CLIENT and ply == LocalPlayer() and B.Client and B.Client.inside then return true end

    if B.InBounds and B.Config and B.Config.Areas then
        local ok, inside = pcall(B.InBounds, ply:GetPos())
        if ok and inside then return true end
    end

    return false
end

function S.Blocked(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return true end
    if InCompetition(ply) then return true end

    return InBackrooms(ply)
end

function S.InRingPos(pos, center, pad)
    if not pos or not center then return false end
    if math.abs(pos.z - center.z) > CFG.Brawl.Height then return false end

    local dx, dy = pos.x - center.x, pos.y - center.y
    local r = CFG.Brawl.Radius + (pad or 0)

    return dx * dx + dy * dy <= r * r
end

hook.Add("SetupMove", "MutinyXmas.SnowballSlow", function(ply, mv)
    local untilAt = ply:GetNW2Float(S.SLOW_UNTIL, 0)
    if untilAt <= 0 then return end

    local left = untilAt - CurTime()
    if left <= 0 then return end

    local mul = ply:GetNW2Float(S.SLOW_MUL, 1)
    if mul >= 1 then return end

    local ease = math.Clamp(left / CFG.SlowEase, 0, 1)
    local m = 1 - (1 - mul) * ease

    mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * m)
    mv:SetMaxSpeed(mv:GetMaxSpeed() * m)
end)

if CLIENT then
    local snowMat

    function S.Material()
        if not snowMat then
            snowMat = CreateMaterial("mty_xmas_snow_v1", "VertexLitGeneric", {
                ["$basetexture"] = CFG.Texture,
                ["$color2"] = "[1.05 1.07 1.1]",
                ["$halflambert"] = "1",
            })
        end

        return snowMat
    end
end

