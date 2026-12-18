-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_giant_whitebreath.lua
local G = MutinyXmas.Giant

function G.BreathMouth(ent, age)
    local pose = G.Pose
    local matrices = pose and pose.Matrices(ent, "Whitebreath", age, 1)
    if matrices then
        return LerpVector(.38, matrices[7]:GetTranslation(), matrices[8]:GetTranslation())
    end
    return ent:MouthPos()
end

function G.BreathRay(cast, ac, age, mouth)
    local step = math.Clamp((age - ac.Windup) / (ac.Release - ac.Windup), 0, 1)
    local yaw = (cast.yaw or cast.dir:Angle().y) + ac.Arc * (1 - 2 * step * step * (3 - 2 * step))
    local aim = cast.tracks[1][2]
    local reach = math.max(100, (aim - cast.origin):Length2D())
    local at = cast.origin + Angle(0, yaw, 0):Forward() * reach
    at.z = aim.z
    local axis = (at - mouth):GetNormalized()
    local tr = util.TraceLine({start = mouth, endpos = mouth + axis * ac.Range, mask = MASK_SHOT,
        filter = G.BlocksTrack or function(e)
            if e:IsPlayer() or e:IsNPC() or e:IsNextBot() then return false end
            local class = e:GetClass()
            return class ~= "mutiny_xmas_giant_surface" and class ~= "mutiny_xmas_giant" and class ~= "mutiny_xmas_minion"
        end})
    return axis, tr.StartSolid and 0 or ac.Range * tr.Fraction, tr
end

function G.BreathWidth(distance)
    return 21 + distance * .10
end

