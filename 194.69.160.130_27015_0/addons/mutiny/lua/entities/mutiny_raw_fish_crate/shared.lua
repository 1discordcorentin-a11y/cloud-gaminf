-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_raw_fish_crate/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Raw Fish Salvage"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.DoNotDuplicate = true
ENT.DisableDuplicator = true
ENT.RenderGroup = RENDERGROUP_BOTH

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

