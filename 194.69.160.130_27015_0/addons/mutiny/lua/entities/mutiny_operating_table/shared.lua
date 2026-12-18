-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_operating_table/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Operating Table"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.DoNotDuplicate = true
ENT.DisableDuplicator = true
ENT.RenderGroup = RENDERGROUP_OPAQUE

function ENT:SetupDataTables()
    self:NetworkVar("Entity", 0, "owning_ent")
    self:NetworkVar("Entity", 1, "Patient")
    self:NetworkVar("Entity", 2, "Body")
    self:NetworkVar("Entity", 3, "Rescuer")
    self:NetworkVar("String", 0, "PatientName")
    self:NetworkVar("String", 1, "Working")
    self:NetworkVar("Float", 0, "ReleaseAt")
    self:NetworkVar("Float", 1, "DeathAt")
    self:NetworkVar("Float", 2, "DecayEnd")
    self:NetworkVar("Float", 3, "RescueEnd")
    self:NetworkVar("Int", 0, "Phase")
    self:NetworkVar("Int", 1, "Taken")
    self:NetworkVar("Int", 2, "Lost")
    self:NetworkVar("Int", 3, "Blood")
    self:NetworkVar("Int", 4, "TableHealth")
end

function ENT:GetIgnoreInventory()
    return true
end

function ENT:PlayerUse()
    return true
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

