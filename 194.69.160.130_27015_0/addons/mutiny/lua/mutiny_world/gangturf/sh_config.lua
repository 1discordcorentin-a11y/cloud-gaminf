-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/gangturf/sh_config.lua
GANGTURF = GANGTURF or {}
GANGTURF.Config = GANGTURF.Config or {}

GANGTURF.Config.Cooldown = 10
GANGTURF.Config.Duration = 300
GANGTURF.Config.JoinWindow = 30
GANGTURF.Config.MinGangsOnline = 2

GANGTURF.Config.Scoring = {
    PointsPerSecond = 1,
    PointsPerKill = 10
}

GANGTURF.Config.Rewards = {
    Money = 83333,
    XP = 600,
    Interval = 300,
    WinnerMoney = 500000,
    WinnerXP = 10000
}

GANGTURF.Config.Colors = {
    Ally = Color(0, 255, 0, 200),
    Enemy = Color(255, 0, 0, 200),
    Neutral = Color(255, 255, 0, 200),
    Zone = Color(100, 100, 255, 100),
    ZoneContested = Color(255, 165, 0, 100)
}

GANGTURF.Config.Territories = {
    ["rp_downtown_tits_v2"] = {
        [1] = {
            id = 1,
            name = "Town Square",
            pos = Vector(-1904, -1569, 73),
            minZ = -304,
            maxZ = 304,
            points = {
                Vector(-1075, -2392, 0),
                Vector(-1090, -769, 0),
                Vector(-2053, -778, 0),
                Vector(-2057, -447, 0),
                Vector(-2210, -446, 0),
                Vector(-2213, -130, 0),
                Vector(-2096, -129, 0),
                Vector(-2095, 1, 0),
                Vector(-2435, 4, 0),
                Vector(-2442, -791, 0),
                Vector(-2936, -787, 0),
                Vector(-2907, -2422, 0)
            },
            color = Color(244, 67, 54)
        },
        [2] = {
            id = 2,
            name = "Industrial",
            pos = Vector(-4712, 2812, 20),
            minZ = -304,
            maxZ = 343,
            points = {
                Vector(-5137, 1134, 0),
                Vector(-2442, 1148, 0),
                Vector(-2452, 1636, 0),
                Vector(-3295, 1632, 0),
                Vector(-3308, 4174, 0),
                Vector(-3959, 4158, 0),
                Vector(-3963, 4039, 0),
                Vector(-4695, 4035, 0),
                Vector(-4699, 4177, 0),
                Vector(-5621, 4178, 0),
                Vector(-5613, 3780, 0),
                Vector(-5420, 3772, 0),
                Vector(-5551, 3755, 0),
                Vector(-5544, 3029, 0),
                Vector(-5429, 3024, 0),
                Vector(-5557, 3004, 0),
                Vector(-5095, 2632, 0),
                Vector(-4992, 2629, 0),
                Vector(-4990, 2607, 0),
                Vector(-5082, 2610, 0),
                Vector(-5091, 1634, 0),
                Vector(-4999, 1638, 0),
                Vector(-5014, 1558, 0),
                Vector(-5144, 1499, 0)
            },
            color = Color(244, 67, 54)
        },
        [3] = {
            id = 3,
            name = "Car Park",
            pos = Vector(3804, 3826, 0),
            minZ = -304,
            maxZ = 304,
            points = {
                Vector(2336, 2521, 0),
                Vector(4605, 2538, 0),
                Vector(4586, 3796, 0),
                Vector(5081, 3815, 0),
                Vector(5055, 4139, 0),
                Vector(4602, 4139, 0),
                Vector(4602, 4206, 0),
                Vector(3544, 4284, 0),
                Vector(2552, 4284, 0),
                Vector(2550, 4201, 0),
                Vector(2326, 4160, 0)
            },
            color = Color(244, 67, 54)
        },
        [4] = {
            id = 4,
            name = "Badlands",
            pos = Vector(2057, 7390, 23),
            minZ = -296,
            maxZ = 341,
            points = {
                Vector(-4, 7530, 0),
                Vector(2395, 7555, 0),
                Vector(2394, 8367, 0),
                Vector(2859, 8369, 0),
                Vector(2858, 7606, 0),
                Vector(2495, 7604, 0),
                Vector(2499, 7571, 0),
                Vector(2524, 7486, 0),
                Vector(2528, 5902, 0),
                Vector(22, 5913, 0)
            },
            color = Color(244, 67, 54)
        },
        [5] = {
            id = 5,
            name = "Park",
            pos = Vector(2373, 966, 5),
            minZ = -300,
            maxZ = 310,
            points = {
                Vector(1841, 1321, 0),
                Vector(1824, 955, 0),
                Vector(1988, 961, 0),
                Vector(1990, 389, 0),
                Vector(2396, 386, 0),
                Vector(2398, 187, 0),
                Vector(3659, 188, 0),
                Vector(3662, 1972, 0),
                Vector(1988, 1972, 0),
                Vector(1988, 1330, 0)
            },
            color = Color(244, 67, 54)
        },
        [6] = {
            id = 6,
            name = "Beach",
            pos = Vector(4147, -2826, -101),
            minZ = -508,
            maxZ = 305,
            points = {
                Vector(2395, -528, 0),
                Vector(2380, -1139, 0),
                Vector(2385, -3289, 0),
                Vector(2669, -3345, 0),
                Vector(2630, -3990, 0),
                Vector(2742, -4123, 0),
                Vector(2958, -4336, 0),
                Vector(3799, -4328, 0),
                Vector(4082, -4474, 0),
                Vector(4707, -4418, 0),
                Vector(7736, -4385, 0),
                Vector(7664, -1558, 0),
                Vector(6458, -1112, 0),
                Vector(5144, -691, 0),
                Vector(4459, -673, 0)
            },
            color = Color(244, 67, 54)
        },
        [7] = {
            id = 7,
            name = "Suburbs",
            pos = Vector(-2674, -5737, 20),
            minZ = -300,
            maxZ = 339,
            points = {
                Vector(528, -4348, 0),
                Vector(-1218, -4287, 0),
                Vector(-1253, -4291, 0),
                Vector(-1253, -4240, 0),
                Vector(-2231, -4239, 0),
                Vector(-2330, -4354, 0),
                Vector(-2949, -4357, 0),
                Vector(-3942, -4418, 0),
                Vector(-3968, -4631, 0),
                Vector(-4601, -4641, 0),
                Vector(-4605, -7281, 0),
                Vector(-3942, -7277, 0),
                Vector(-3944, -7409, 0),
                Vector(-3628, -7467, 0),
                Vector(-3618, -8096, 0),
                Vector(-3075, -8092, 0),
                Vector(563, -8096, 0)
            },
            color = Color(244, 67, 54)
        }
    },
    ["rp_downtown_tits_v2_xmas"] = {
        [1] = {
            id = 1,
            name = "Town Square",
            pos = Vector(-1904, -1569, 73),
            minZ = -304,
            maxZ = 304,
            points = {
                Vector(-1075, -2392, 0),
                Vector(-1090, -769, 0),
                Vector(-2053, -778, 0),
                Vector(-2057, -447, 0),
                Vector(-2210, -446, 0),
                Vector(-2213, -130, 0),
                Vector(-2096, -129, 0),
                Vector(-2095, 1, 0),
                Vector(-2435, 4, 0),
                Vector(-2442, -791, 0),
                Vector(-2936, -787, 0),
                Vector(-2907, -2422, 0)
            },
            color = Color(244, 67, 54)
        },
        [2] = {
            id = 2,
            name = "Industrial",
            pos = Vector(-4712, 2812, 20),
            minZ = -304,
            maxZ = 343,
            points = {
                Vector(-5137, 1134, 0),
                Vector(-2442, 1148, 0),
                Vector(-2452, 1636, 0),
                Vector(-3295, 1632, 0),
                Vector(-3308, 4174, 0),
                Vector(-3959, 4158, 0),
                Vector(-3963, 4039, 0),
                Vector(-4695, 4035, 0),
                Vector(-4699, 4177, 0),
                Vector(-5621, 4178, 0),
                Vector(-5613, 3780, 0),
                Vector(-5420, 3772, 0),
                Vector(-5551, 3755, 0),
                Vector(-5544, 3029, 0),
                Vector(-5429, 3024, 0),
                Vector(-5557, 3004, 0),
                Vector(-5095, 2632, 0),
                Vector(-4992, 2629, 0),
                Vector(-4990, 2607, 0),
                Vector(-5082, 2610, 0),
                Vector(-5091, 1634, 0),
                Vector(-4999, 1638, 0),
                Vector(-5014, 1558, 0),
                Vector(-5144, 1499, 0)
            },
            color = Color(244, 67, 54)
        },
        [3] = {
            id = 3,
            name = "Car Park",
            pos = Vector(3804, 3826, 0),
            minZ = -304,
            maxZ = 304,
            points = {
                Vector(2336, 2521, 0),
                Vector(4605, 2538, 0),
                Vector(4586, 3796, 0),
                Vector(5081, 3815, 0),
                Vector(5055, 4139, 0),
                Vector(4602, 4139, 0),
                Vector(4602, 4206, 0),
                Vector(3544, 4284, 0),
                Vector(2552, 4284, 0),
                Vector(2550, 4201, 0),
                Vector(2326, 4160, 0)
            },
            color = Color(244, 67, 54)
        },
        [4] = {
            id = 4,
            name = "Badlands",
            pos = Vector(2057, 7390, 23),
            minZ = -296,
            maxZ = 341,
            points = {
                Vector(-4, 7530, 0),
                Vector(2395, 7555, 0),
                Vector(2394, 8367, 0),
                Vector(2859, 8369, 0),
                Vector(2858, 7606, 0),
                Vector(2495, 7604, 0),
                Vector(2499, 7571, 0),
                Vector(2524, 7486, 0),
                Vector(2528, 5902, 0),
                Vector(22, 5913, 0)
            },
            color = Color(244, 67, 54)
        },
        [5] = {
            id = 5,
            name = "Park",
            pos = Vector(2373, 966, 5),
            minZ = -300,
            maxZ = 310,
            points = {
                Vector(1841, 1321, 0),
                Vector(1824, 955, 0),
                Vector(1988, 961, 0),
                Vector(1990, 389, 0),
                Vector(2396, 386, 0),
                Vector(2398, 187, 0),
                Vector(3659, 188, 0),
                Vector(3662, 1972, 0),
                Vector(1988, 1972, 0),
                Vector(1988, 1330, 0)
            },
            color = Color(244, 67, 54)
        },
        [6] = {
            id = 6,
            name = "Beach",
            pos = Vector(4147, -2826, -101),
            minZ = -508,
            maxZ = 305,
            points = {
                Vector(2395, -528, 0),
                Vector(2380, -1139, 0),
                Vector(2385, -3289, 0),
                Vector(2669, -3345, 0),
                Vector(2630, -3990, 0),
                Vector(2742, -4123, 0),
                Vector(2958, -4336, 0),
                Vector(3799, -4328, 0),
                Vector(4082, -4474, 0),
                Vector(4707, -4418, 0),
                Vector(7736, -4385, 0),
                Vector(7664, -1558, 0),
                Vector(6458, -1112, 0),
                Vector(5144, -691, 0),
                Vector(4459, -673, 0)
            },
            color = Color(244, 67, 54)
        },
        [7] = {
            id = 7,
            name = "Suburbs",
            pos = Vector(-2674, -5737, 20),
            minZ = -300,
            maxZ = 339,
            points = {
                Vector(528, -4348, 0),
                Vector(-1218, -4287, 0),
                Vector(-1253, -4291, 0),
                Vector(-1253, -4240, 0),
                Vector(-2231, -4239, 0),
                Vector(-2330, -4354, 0),
                Vector(-2949, -4357, 0),
                Vector(-3942, -4418, 0),
                Vector(-3968, -4631, 0),
                Vector(-4601, -4641, 0),
                Vector(-4605, -7281, 0),
                Vector(-3942, -7277, 0),
                Vector(-3944, -7409, 0),
                Vector(-3628, -7467, 0),
                Vector(-3618, -8096, 0),
                Vector(-3075, -8092, 0),
                Vector(563, -8096, 0)
            },
            color = Color(244, 67, 54)
        }
    }
}

function GANGTURF:GetMapTerritories()
    return self.Config.Territories["rp_downtown_tits_v2"] or {}
end

function GANGTURF:GetTerritory(id)
    local territories = self:GetMapTerritories()
    return territories[id]
end

function GANGTURF:IsInTerritory(pos, territory)
    if not territory then return false end

    if pos.z < territory.minZ or pos.z > territory.maxZ then
        return false
    end

    return self:PointInPolygon(pos.x, pos.y, territory.points)
end

function GANGTURF:PointInPolygon(x, y, points)
    if not points or #points < 3 then return false end

    local inside = false
    local j = #points

    for i = 1, #points do
        local xi, yi = points[i].x, points[i].y
        local xj, yj = points[j].x, points[j].y

        if ((yi > y) ~= (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi) + xi) then
            inside = not inside
        end

        j = i
    end

    return inside
end

function GANGTURF:IsPlayerInBuilding(ply)
    if not IsValid(ply) then return false end

    local tr = util.TraceLine({
        start = ply:GetPos() + Vector(0, 0, 50),
        endpos = ply:GetPos() + Vector(0, 0, 10000),
        filter = ply
    })

    return not tr.HitSky
end

