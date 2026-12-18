-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_fish_cooker/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Fish Smoker"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.DoNotDuplicate = true
ENT.DisableDuplicator = true
ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:SetupDataTables()
    self:NetworkVar("Entity", 0, "owning_ent")
    self:NetworkVar("String", 0, "CookingState")
    for index = 1, 3 do self:NetworkVar("String", index, "DisplayFishGroup" .. index) end
    self:NetworkVar("Bool", 0, "CookingPaused")
    self:NetworkVar("Float", 0, "CookingRemaining")
    self:NetworkVar("Float", 1, "CookingValue")
    self:NetworkVar("Float", 2, "CookerHealth")
    self:NetworkVar("Int", 0, "CookingCount")
end

function ENT:GetIgnoreInventory()
    return true
end

function ENT:PlayerUse()
    return true
end

function ENT:EntityDamage()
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

