-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_minion/shared.lua

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.AutomaticFrameAdvance = true
ENT.Model = "models/zerochain/props_pumpkinnight/zpn_pumpkin01.mdl"
ENT.Spawnable = true
ENT.AdminSpawnable = false
ENT.PrintName = "Minion"
ENT.Category = "Zeros PumpkinNight"
ENT.RenderGroup = RENDERGROUP_OPAQUE

function ENT:SetupDataTables()
	self:NetworkVar("Entity", 0, "PlayerTarget")
	self:NetworkVar("Int", 0, "MonsterHealth")
	self:NetworkVar("Int", 1, "MonsterMaxHealth")
	self:NetworkVar("Bool", 0, "Orbiting")

	if SERVER then
		self:SetMonsterMaxHealth(0)
		self:SetOrbiting(false)
	end
end

