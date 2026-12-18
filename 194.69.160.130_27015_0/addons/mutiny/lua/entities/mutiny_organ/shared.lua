-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_organ/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Organ"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.DoNotDuplicate = true
ENT.DisableDuplicator = true
ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "Organ")
    self:NetworkVar("Float", 0, "Quality")
    self:NetworkVar("Int", 0, "Value")
    self:NetworkVar("Int", 1, "Harvested")
end

function ENT:CanDrive()
    return false
end

function ENT:CanProperty()
    return false
end

function ENT:CanTool()
    return false
end

