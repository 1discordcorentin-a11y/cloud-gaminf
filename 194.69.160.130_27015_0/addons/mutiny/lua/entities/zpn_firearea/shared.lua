-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_firearea/shared.lua

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.AutomaticFrameAdvance = true
ENT.Model = "models/zerochain/props_pumpkinnight/zpn_pumpkin01.mdl"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.PrintName = "Firearea"
ENT.Category = "Zeros PumpkinNight"
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

function ENT:SetupDataTables()
	self:NetworkVar("Bool", 0, "BossHazard")
	self:NetworkVar("Int", 0, "AreaRadius")
end


