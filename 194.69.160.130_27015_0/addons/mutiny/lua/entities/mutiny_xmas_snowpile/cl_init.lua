-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_snowpile/cl_init.lua
include("shared.lua")

local DEBUG_WHITE = Material("models/debug/debugwhite")

local MOUNDS = {
    { Vector(0, 0, -1), Vector(1.7, 1.5, 0.58) },
    { Vector(17, 9, -1), Vector(1.0, 0.92, 0.5) },
    { Vector(-15, -11, -1), Vector(0.95, 1.05, 0.46) },
    { Vector(5, -17, -1), Vector(0.75, 0.7, 0.55) },
    { Vector(-8, 15, -1), Vector(0.7, 0.8, 0.42) },
}

local BALLS = {
    { Vector(-4, 3, 11.5), 0.6 },
    { Vector(3.5, 5.5, 11), 0.85 },
    { Vector(-0.5, 4, 16.5), 0.35 },
}

MutinyXmas = MutinyXmas or {}
MutinyXmas.SnowProps = MutinyXmas.SnowProps or {}

local props = MutinyXmas.SnowProps

local function Prop(key, model)
    local cs = props[key]
    if IsValid(cs) then return cs end

    cs = ClientsideModel(model, RENDERGROUP_OPAQUE)
    if not IsValid(cs) then return end

    cs:SetNoDraw(true)
    props[key] = cs

    return cs
end

local function SnowMaterial()
    local S = MutinyXmas.Snowball
    if S and S.Material then return S.Material() end

    return DEBUG_WHITE
end

local function Place(cs, pos, ang, scale)
    local m = Matrix()
    m:Translate(Vector(0, 0, -12))
    m:Scale(scale)

    cs:EnableMatrix("RenderMultiply", m)
    cs:SetPos(pos + Vector(0, 0, 12))
    cs:SetAngles(ang)
    cs:SetupBones()
    cs:DrawModel()
end

function ENT:Initialize()
    self:SetRenderBounds(Vector(-56, -56, -8), Vector(56, 56, 32))
end

function ENT:Draw()
    local cfg = self:Cfg()
    local mound = Prop("mound", cfg and cfg.PileModel or "models/hunter/misc/sphere075x075.mdl")
    if not mound then return end

    local seed = self:GetSeed()
    local thaw = self:Thaw()
    local s = 1 - 0.6 * thaw
    local sink = 1 - 0.35 * thaw
    local origin = self:GetPos()
    local yaw = seed % 360
    local ang = Angle(0, yaw, 0)

    render.MaterialOverride(SnowMaterial())

    for i, entry in ipairs(MOUNDS) do
        local size = entry[2]
        local wobble = 1 + ((seed * (i + 3)) % 17) / 100
        local pos = LocalToWorld(entry[1] * s, angle_zero, origin, ang)

        Place(mound, pos, Angle(0, yaw + i * 47, 0), Vector(size.x * s * wobble, size.y * s, size.z * s * sink))
    end

    local ball = Prop("ball", cfg and cfg.BallModel or "models/hunter/misc/sphere025x025.mdl")
    if ball then
        local bs = cfg and cfg.BallScale or 0.55
        local scale = Vector(bs, bs, bs)

        for _, entry in ipairs(BALLS) do
            if thaw < entry[2] then
                local offset = Vector(entry[1].x * s, entry[1].y * s, entry[1].z * s * sink)
                local pos = LocalToWorld(offset, angle_zero, origin, ang)

                Place(ball, pos, ang, scale)
            end
        end
    end

    render.MaterialOverride()
end

