-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_present/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Christmas Present"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.RenderGroup = RENDERGROUP_OPAQUE

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "Tier")
    self:NetworkVar("Int", 1, "Slot")
    self:NetworkVar("Float", 0, "LandAt")
    self:NetworkVar("Float", 1, "FallTime")
    self:NetworkVar("Float", 2, "FallHeight")
    self:NetworkVar("Float", 3, "PickedAt")
    self:NetworkVar("Entity", 0, "Carrier")
    self:NetworkVar("Vector", 0, "PickupPos")
end

