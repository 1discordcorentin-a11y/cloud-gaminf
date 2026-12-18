-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_minion/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Snow Minion"
ENT.Author = "MUTINY"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.PhysgunDisabled = true
ENT.m_tblToolsAllowed = {}
ENT.DisableDuplicator = true
ENT.DoNotDuplicate = true
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.AutomaticFrameAdvance = true

function ENT:SetupDataTables()
    self:NetworkVar("Float", 0, "Born")
    self:NetworkVar("Float", 1, "Windup")
    self:NetworkVar("Float", 2, "LastStrike")
    self:NetworkVar("Float", 3, "StaggerUntil")
    self:NetworkVar("Float", 4, "BraceUntil")
    self:NetworkVar("Int", 0, "FrostRole")
    self:NetworkVar("Vector", 0, "AttackPoint")
    self:NetworkVar("Vector", 1, "WingPoint")
    self:NetworkVar("Bool", 0, "Moving")
    self:NetworkVar("Bool", 1, "Guardian")
    self:NetworkVar("Bool", 2, "Linked")
    self:NetworkVar("Bool", 3, "SplitAttack")
    self:NetworkVar("Entity", 0, "WardenBoss")
end

function ENT:RoleData()
    local roles = MutinyXmas.Giant.MinionRoles
    return roles[self:GetFrostRole()] or roles[1]
end

function ENT:GiantCfg()
    local G = MutinyXmas and MutinyXmas.Giant

    return G and G.Cfg and G.Cfg() or nil
end

