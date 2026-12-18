-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_snowball/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Snowball"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.RenderGroup = RENDERGROUP_OPAQUE

local DEFAULT_GRAVITY = 560

function ENT:SetupDataTables()
    self:NetworkVar("Vector", 0, "LaunchPos")
    self:NetworkVar("Vector", 1, "LaunchVel")
    self:NetworkVar("Float", 0, "LaunchTime")
end

function ENT:Cfg()
    local S = MutinyXmas and MutinyXmas.Snowball

    return S and S.Config
end

function ENT:FlightPos(t)
    local cfg = self:Cfg()
    local g = cfg and cfg.Gravity or DEFAULT_GRAVITY

    t = math.max(t or 0, 0)

    local pos = self:GetLaunchPos() + self:GetLaunchVel() * t
    pos.z = pos.z - 0.5 * g * t * t

    return pos
end

