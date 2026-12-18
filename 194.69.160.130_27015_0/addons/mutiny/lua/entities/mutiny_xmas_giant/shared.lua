-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_giant/shared.lua
ENT.Base = "base_nextbot"
ENT.Type = "nextbot"
ENT.PrintName = "Frost Giant"
ENT.Author = "MUTINY"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.PhysgunDisabled = true
ENT.m_tblToolsAllowed = {}
ENT.DisableDuplicator = true
ENT.DoNotDuplicate = true

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "Phase")
    self:NetworkVar("Float", 0, "Armour")
    self:NetworkVar("Float", 1, "Shell")
    self:NetworkVar("Float", 2, "Born")
    self:NetworkVar("Float", 3, "StrideCycle")
    self:NetworkVar("Float", 4, "StrideWeight")
    self:NetworkVar("Float", 5, "StrideAt")
    self:NetworkVar("Float", 6, "StrideRate")
    self:NetworkVar("Bool", 0, "Moving")
end

function ENT:GiantCfg()
    local G = MutinyXmas and MutinyXmas.Giant

    return G and G.Cfg and G.Cfg() or nil
end

function ENT:FaceYaw()
    local cfg = self:GiantCfg()

    return cfg and cfg.FaceYaw or 180
end

function ENT:FaceAngle()
    return Angle(0, self:GetAngles().y + self:FaceYaw(), 0)
end

function ENT:FaceDir()
    return self:FaceAngle():Forward()
end

function ENT:MouthPos()
    local bone = self:LookupBone("mouth_top_jnt")

    if bone and bone >= 0 then
        local pos = self:GetBonePosition(bone)
        if pos and pos:DistToSqr(self:GetPos()) > 400 then return pos end
    end

    return self:GetPos() + self:FaceDir() * 60 + Vector(0, 0, 245)
end

