-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_economy/bank/sh_area.lua
MutinyBank = MutinyBank or {}
MutinyBank.AreaMin = Vector(-4540.740234, -2217.567139, -270.380219)
MutinyBank.AreaMax = Vector(-3591.170654, -1067.912476, 223.829422)

function MutinyBank.InArea(pos)
    local lo, hi = MutinyBank.AreaMin, MutinyBank.AreaMax
    return pos.x >= lo.x and pos.x <= hi.x
        and pos.y >= lo.y and pos.y <= hi.y
        and pos.z >= lo.z and pos.z <= hi.z
end

