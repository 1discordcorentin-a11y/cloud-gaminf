-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_cooked_fish/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Cooked Fish Cargo"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.DisableDuplicator = true
ENT.DoNotDuplicate = true

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "FishCount")
    self:NetworkVar("Int", 1, "FishValue")
end

