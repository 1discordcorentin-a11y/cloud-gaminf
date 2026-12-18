-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_giant_minions.lua
local G = MutinyXmas.Giant

G.MinionRoles = {
    {name = "Powder Runner", health = 190, scale = 0.94, speed = 345, hover = 15,
        reach = 98, radius = 100, windup = 0.76, plant = 0.45, chill = 0.6, cooldown = 0, damage = 50, sound = "physics/glass/glass_impact_bullet3.wav"},
    {name = "Shard Lancer", health = 290, scale = 0.56, speed = 228, hover = 7,
        model = "models/zerochain/props_christmas/zpn_santaghost.mdl", reach = 775, radius = 32, windup = 1.16,
        cooldown = 3, damage = 54, sound = "ambient/levels/canals/windchime4.wav"},
    {name = "Bastion Warden", health = 650, scale = 2.2, speed = 200, hover = 4,
        model = "models/mutiny/polarbear.mdl",
        reach = 174, radius = 198, windup = 0.98, cooldown = 3.1, damage = 64, sound = "physics/metal/metal_barrel_impact_hard3.wav"},
    {name = "Bell Mortar", health = 365, scale = 1.16, speed = 182, hover = 27,
        model = "models/zerochain/props_christmas/zpn_presentbomb.mdl",
        reach = 1050, radius = 148, windup = 1.96, cooldown = 4.4, damage = 66, sound = "physics/cardboard/cardboard_box_impact_hard4.wav"},
}

local order = {1, 2, 3, 4, 1, 2, 1, 4, 3, 2}

function G.MinionRoleFor(serial)
    return order[((serial or 1) - 1) % #order + 1]
end

function G.MinionLob(start, goal, t)
    local p = LerpVector(t, start, goal)
    p.z = p.z + 4 * t * (1 - t) * math.Clamp(start:Distance(goal) * 0.24, 70, 225)
    return p
end

G.BellRound = {fuse = 2.8, flight = .88, radius = 176, recoilRadius = 255, stagger = 2.4, damage = 68}

if SERVER then
    function G.MinionFloor(feet, spot)
        local tr = util.TraceLine({start = feet + Vector(0,0,24), endpos = spot + Vector(0,0,24), mask = MASK_SOLID, filter = G.BlocksTrack})
        return tr.StartSolid and feet or tr.HitPos - Vector(0,0,24)
    end

    function G.ShatterPack(boss, origin, radius, duration, source)
        local now = CurTime()
        for _, mob in ipairs(G.minions or {}) do
            if mob ~= source and IsValid(mob) and mob.Giant == boss and not mob.Melting then
                local core = mob:GetPos() + Vector(0,0,16)
                if core:DistToSqr(origin) <= radius^2 and G.CombatSight(origin, core) then
                    mob.GlobeFrozenUntil = math.max(mob.GlobeFrozenUntil or 0, now + duration)
                    mob:SetStaggerUntil(mob.GlobeFrozenUntil)
                    mob:SetWindup(0)
                    mob:SetBraceUntil(0)
                    mob:SetMoving(false)
                    mob:SetLinked(false)
                    mob.FireAfter = math.max(mob.FireAfter or 0, mob.GlobeFrozenUntil + .25)
                end
            end
        end
    end
end

