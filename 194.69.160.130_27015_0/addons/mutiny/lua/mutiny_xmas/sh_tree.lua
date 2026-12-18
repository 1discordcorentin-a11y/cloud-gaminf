-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_tree.lua
local X = MutinyXmas

X.Tree = X.Tree or {}

local T = X.Tree

function T.Cfg()
    return X.Config.Tree
end

function T.Total()
    return GetGlobalInt("MutinyXmas.TreeTotal", 0)
end

function T.Reached()
    return GetGlobalInt("MutinyXmas.TreeTier", 0)
end

function T.WeekIndex(day)
    for i, week in ipairs(T.Cfg().Weeks) do
        if day >= week.from and day <= week.sunday then return i, week end
    end
end

function T.WeekTotal()
    return GetGlobalInt("MutinyXmas.TreeWeek", 0)
end

function T.NextTier()
    local reached = T.Reached()
    local tiers = T.Cfg().Tiers

    return tiers[reached + 1], reached + 1
end

local ENT = {}
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Town Tree"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.RenderGroup = RENDERGROUP_BOTH

if SERVER then
    function ENT:Initialize()
        local cfg = T.Cfg()
        local model = util.IsValidModel(cfg.Model) and cfg.Model or cfg.FallbackModel

        self:SetModel(model)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetSolid(SOLID_BBOX)

        local mins, maxs = self:OBBMins(), self:OBBMaxs()
        local trunk = math.min(maxs.x - mins.x, maxs.y - mins.y) * 0.18
        self:SetCollisionBounds(Vector(-trunk, -trunk, mins.z), Vector(trunk, trunk, maxs.z * 0.6))
        self:SetUseType(SIMPLE_USE)
    end

    function ENT:Use(activator)
        if IsValid(activator) and activator:IsPlayer() then
            net.Start(X.Net.Menu)
            net.WriteString("tree")
            net.Send(activator)
        end
    end

    function ENT:OnTakeDamage()
        return 0
    end

    function ENT:UpdateTransmitState()
        return TRANSMIT_PVS
    end
end

scripted_ents.Register(ENT, "mutiny_xmas_tree")

