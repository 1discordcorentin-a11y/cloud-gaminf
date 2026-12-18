-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_blizzard.lua
local X = MutinyXmas

local CFG = {
    Every = 10800,
    Jitter = 1800,
    FirstDelay = 3600,
    Retry = 300,
    MinPlayers = 8,
    Duration = 3600,
    LongDuration = 7200,
    Long = {
        { day = 24, hour = 21 },
        { day = 25, hour = 19 },
    },
    ReserveLead = 600,
    PeakAt = 0.9,
    PeakEnd = 42 / 60,
    PeakProgress = 0.57,
    TaskAt = 0.5,
    TaskEvery = 5,
    OutdoorBonus = 0.5,
    BannerEvery = 3,
    TestSeconds = 300,
    Banner = {
        Title = "Whiteout",
        Accent = "Frost",
        Priority = 80,
        Building = "Storm building",
        Falling = "Presents are falling outside",
        Easing = "Storm easing",
    },
    Wind = {
        Loop = "ambient/wind/wasteland_wind.wav",
        High = "ambient/wind/wind1.wav",
        Gusts = { "ambient/wind/windgust.wav", "ambient/wind/windgust_strong.wav", "ambient/wind/wind_moan1.wav" },
        Volume = 0.42,
        HighVolume = 0.22,
        HighFrom = 0.55,
        Indoor = 0.3,
        Pitch = { 88, 108 },
        GustFrom = 0.6,
        GustGap = { 9, 22 },
        GustVolume = 0.35,
    },
}

X.Config.Blizzard = CFG

local SKY = Vector(0, 0, 16384)
local LIFT = Vector(0, 0, 4)

function X.StormWindow()
    return GetGlobalFloat("MutinySnow.Start", 0), GetGlobalFloat("MutinySnow.End", 0)
end

function X.StormActive()
    local s, e = X.StormWindow()

    return e > s and e > CurTime()
end

function X.StormProgress()
    local s, e = X.StormWindow()
    local now = CurTime()
    if e <= s or now >= e then return 0 end

    return math.Clamp((now - s) / (e - s), 0, 1)
end

function X.StormLeft()
    local s, e = X.StormWindow()
    if e <= s then return 0 end

    return math.max(0, e - CurTime())
end

function X.StormIntensity()
    if not X.StormActive() then return 0 end

    local snow = MutinySnow
    if not snow or not isfunction(snow.Intensity) then return 0 end

    return math.Clamp(snow.Intensity(X.StormProgress()) or 0, 0, 1)
end

local function SkyFilter(ent)
    if ent:IsPlayer() or ent:IsNPC() then return false end

    local class = ent:GetClass()

    return class ~= "mutiny_xmas_present" and class ~= "mutiny_xmas_chimney"
end

local skyTrace = { mask = MASK_SOLID, filter = SkyFilter }
local cache, cached = {}, 0

function X.Outdoors(pos, exact)
    if not isvector(pos) then return false end

    local now = CurTime()
    local key

    if not exact then
        key = math.floor(pos.x / 48) .. ":" .. math.floor(pos.y / 48) .. ":" .. math.floor(pos.z / 48)

        local hit = cache[key]
        if hit and hit[2] > now then return hit[1] end
    end

    skyTrace.start = pos + LIFT
    skyTrace.endpos = pos + SKY

    local tr = util.TraceLine(skyTrace)
    local open = tr.HitSky == true and not tr.StartSolid

    if key then
        if not cache[key] then cached = cached + 1 end
        if cached > 4096 then
            cache, cached = {}, 1
        end

        cache[key] = { open, now + 10 }
    end

    return open
end

function X.PlayerOutdoors(ply)
    if not IsValid(ply) then return false end

    local now = CurTime()
    if (ply.MutinyXmasOutAt or 0) > now then return ply.MutinyXmasOut == true end

    ply.MutinyXmasOutAt = now + 2
    ply.MutinyXmasOut = X.Outdoors(ply:EyePos(), true)

    return ply.MutinyXmasOut
end

function X.StormMultiplier(intensity)
    return 1 + CFG.OutdoorBonus * math.Clamp(intensity or X.StormIntensity(), 0, 1)
end

