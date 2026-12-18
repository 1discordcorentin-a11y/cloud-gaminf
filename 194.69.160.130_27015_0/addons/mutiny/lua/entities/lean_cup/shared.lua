-- oink.industries
-- lua source: addons/mutiny/lua/entities/lean_cup/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.Category = "Lean-Production"
ENT.PrintName = "Lean Cup"
ENT.Spawnable = true

function ENT:SetupDataTables()

	self:NetworkVar("Bool",0,"liquid")
end
