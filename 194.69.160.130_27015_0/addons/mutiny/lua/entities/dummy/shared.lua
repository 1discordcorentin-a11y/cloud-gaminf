-- oink.industries
-- lua source: addons/mutiny/lua/entities/dummy/shared.lua
ENT.Base = "base_ai"
ENT.Type = "ai"

ENT.PrintName = "Damage Dummy"
ENT.Category = "Harry's Entities"

ENT.Spawnable = true
ENT.AdminSpawnable = true
ENT.Author = "Harry"

function ENT:SetupDataTables()
    self:NetworkVar("Float", 0, "DamageReceived")
    self:NetworkVar("Float", 1, "DPS")
end
