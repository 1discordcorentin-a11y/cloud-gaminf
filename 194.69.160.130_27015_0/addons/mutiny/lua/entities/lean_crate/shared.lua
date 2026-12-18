-- oink.industries
-- lua source: addons/mutiny/lua/entities/lean_crate/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Lean Crate"
ENT.Category = "Lean-Production"
ENT.Spawnable = true

function ENT:SetupDataTables()

	self:NetworkVar("Int", 0, "holding")

	self:NetworkVar("Bool", 0, "full")

	self:NetworkVar("Entity", 0, "owning_ent")
end
