-- oink.industries
-- lua source: addons/mutiny/lua/entities/bp_chemical_acet2/shared.lua
ENT.Type = "anim"
ENT.Base = "bp_base"

ENT.PrintName = "Acetone"
ENT.Spawnable = true
ENT.Category = "Blue's Pharmaceuticals"

ENT.RenderGroup = RENDERGROUP_BOTH

ENT.ChemicalID = 8

function ENT:SetupDataTables()
	self:NetworkVar("Int", 0, "LiquidAmount")
end
