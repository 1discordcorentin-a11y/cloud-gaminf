-- oink.industries
-- lua source: addons/mutiny/lua/entities/elite_safety_box/shared.lua

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.RenderGroup = RENDERGROUP_BOTH

ENT.PrintName = "Gun Safety Box"
ENT.Author = "Arion Studios - Threebow"
ENT.Spawnable = false
ENT.Category = "Elite Gun Shelves"

function ENT:SetupDataTables()
	self:NetworkVar("String", 0, "WeaponClass")
	self:NetworkVar("Entity", 0, "OwningPlayer")
end
