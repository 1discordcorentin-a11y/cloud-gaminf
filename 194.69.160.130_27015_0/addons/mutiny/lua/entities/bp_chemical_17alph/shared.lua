-- oink.industries
-- lua source: addons/mutiny/lua/entities/bp_chemical_17alph/shared.lua
ENT.Type = "anim"
ENT.Base = "bp_base"

ENT.PrintName = "17 Alpha-Methyltestosterone"
ENT.Spawnable = true
ENT.Category = "Blue's Pharmaceuticals"

ENT.RenderGroup = RENDERGROUP_BOTH

ENT.ChemicalID = 7

function ENT:SetupDataTables()
	self:NetworkVar("Int", 0, "LiquidAmount")
end
