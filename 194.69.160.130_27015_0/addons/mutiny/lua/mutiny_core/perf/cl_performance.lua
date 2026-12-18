-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/perf/cl_performance.lua
local CurTime = CurTime
local IsValid = IsValid

local sabers = {}
local nextSaber = 0

local function TrackSaber(ent)
    if not IsValid(ent) then return end
    local class = ent:GetClass()
    if string.sub(class, 1, 17) == "weapon_lightsaber" then
        sabers[ent] = 1
    elseif string.sub(class, 1, 14) == "ent_lightsaber" then
        sabers[ent] = 2
    end
end

local function SaberThink()
    local now = CurTime()
    if now < nextSaber then return end
    nextSaber = now + 0.1

    local process = rb655_ProcessLightsaberEntity
    if not process then return end

    for ent, kind in pairs(sabers) do
        if not IsValid(ent) then
            sabers[ent] = nil
        elseif ent.GetBladeLength and ent:GetBladeLength() > 0 then
            if kind == 2 then
                process(ent)
            else
                local owner = ent:GetOwner()
                if IsValid(owner) and owner.GetActiveWeapon and owner:GetActiveWeapon() == ent then
                    process(ent)
                end
            end
        end
    end
end

local function InstallSaberFix()
    local think = hook.GetTable().Think
    if not think or not think.rb655_lightsaber_ugly_fixes then return end

    for _, ent in ipairs(ents.FindByClass("weapon_lightsaber*")) do TrackSaber(ent) end
    for _, ent in ipairs(ents.FindByClass("ent_lightsaber*")) do TrackSaber(ent) end

    hook.Add("OnEntityCreated", "MutinyPerformance_SaberTrack", TrackSaber)
    hook.Add("EntityRemoved", "MutinyPerformance_SaberTrack", function(ent)
        sabers[ent] = nil
    end)
    hook.Add("Think", "rb655_lightsaber_ugly_fixes", SaberThink)
end

InstallSaberFix()
hook.Add("InitPostEntity", "MutinyPerformance_SaberFix", InstallSaberFix)

local math_sin, math_cos, math_rad, math_floor = math.sin, math.cos, math.rad, math.floor
local arcOffsets = {}
local arcPolys = {}
local arcCached = 0

local function ArcPoly(count)
    local poly = arcPolys[count]
    if not poly then
        poly = {}
        for i = 1, count do poly[i] = { x = 0, y = 0 } end
        arcPolys[count] = poly
    end
    return poly
end

local function ArcOffsets(ang, p, radius, seg)
    if p ~= 90 then return end
    local byAng = arcOffsets[ang]
    if not byAng then
        byAng = {}
        arcOffsets[ang] = byAng
    end
    local byRad = byAng[radius]
    if not byRad then
        byRad = {}
        byAng[radius] = byRad
    end
    local offs = byRad[seg]
    if offs then return offs end
    if arcCached >= 4096 then return end
    offs = {}
    local n = 0
    for i = 0, seg do
        local a = math_rad((i / seg) * -p + ang)
        offs[n + 1] = math_sin(a) * radius
        offs[n + 2] = math_cos(a) * radius
        n = n + 2
    end
    byRad[seg] = offs
    arcCached = arcCached + 1
    return offs
end

local function DrawArc(self, x, y, ang, p, radius, color, seg)
    seg = seg or 80
    ang = (-ang) + 180
    local count = seg >= 0 and math_floor(seg) + 2 or 1
    local poly = ArcPoly(count)
    local v = poly[1]
    v.x, v.y = x, y
    local offs = ArcOffsets(ang, p, radius, seg)
    if offs then
        local j = 1
        for i = 2, count do
            v = poly[i]
            v.x, v.y = x + offs[j], y + offs[j + 1]
            j = j + 2
        end
    else
        local idx = 2
        for i = 0, seg do
            local a = math_rad((i / seg) * -p + ang)
            v = poly[idx]
            v.x, v.y = x + math_sin(a) * radius, y + math_cos(a) * radius
            idx = idx + 1
        end
    end
    surface.SetDrawColor(color)
    draw.NoTexture()
    surface.DrawPoly(poly)
end

local function InstallXeninArc()
    local x = rawget(_G, "XeninUI")
    if not istable(x) or not isfunction(x.DrawArc) then return end
    if x.DrawArc == DrawArc then return end
    local info = debug.getinfo(x.DrawArc, "S")
    local src = info and info.short_src or ""
    if not string.find(src, "xeninui/libs/essentials.lua", 1, true) and not string.find(src, "mutiny_core/perf/cl_performance.lua", 1, true) then return end
    x.DrawArc = DrawArc
end

InstallXeninArc()
hook.Add("XeninUI.Loaded", "MutinyPerformance_XeninArc", InstallXeninArc)
hook.Add("InitPostEntity", "MutinyPerformance_XeninArc", InstallXeninArc)

