-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_giant_breakwater.lua
local G = MutinyXmas.Giant
local B = {}
G.Breakwater = B

function B.Gap(index, turn)
    return (index - 1 - turn) % 10 < 3
end

function B.Front(ac, length, age)
    local t = math.Clamp((age - ac.Windup) / ac.Sweep, 0, 1)
    local slide = t * t * (3 - 2 * t)
    return length + (ac.Core - length) * slide
end

function B.HeightAt(ray, radius, step)
    local f = math.Clamp(radius / step, 0, #ray)
    local i = math.floor(f)
    return Lerp(f - i, ray[i] or 0, ray[i + 1] or ray[i] or 0) * 2
end

function B.Sector(profile, ac, index)
    local right = profile.rays[index % ac.Sectors + 1]
    local left = profile.rays[index]
    if #left >= 2 and #right >= 2 then return left, right end
end

function G.WriteBreakwaterProfile(profile)
    net.WriteUInt(profile.turn, 4)
    for _, ray in ipairs(profile.rays) do
        net.WriteUInt(#ray, 3)
        for _, height in ipairs(ray) do net.WriteInt(height, 9) end
    end
end

function G.ReadBreakwaterProfile()
    local profile = {turn = net.ReadUInt(4), rays = {}}
    for i = 1, G.Cfg().Breakwater.Sectors do
        local ray = {}
        for j = 1, net.ReadUInt(3) do ray[j] = net.ReadInt(9) end
        profile.rays[i] = ray
    end
    return profile
end

