-- oink.industries
-- lua source: addons/mutiny/lua/entities/abt_npc/shared.lua
ENT.Type = "ai"
ENT.Base = "base_ai"

ENT.PrintName = "Ammo Salesman NPC"
ENT.Author = "Threebow"
ENT.Category = "Additional Bullet Types"

ENT.AutomaticFrameAdvance = true

ENT.Spawnable = true
ENT.AdminSpawnable = true

ABT.NPCDistance = 300 * 300

function ENT:PhysicsCollide() end
function ENT:PhysicsUpdate() end

function ENT:SetupDataTables()
	self:NetworkVar("Vector", 0, "SavedPos")
	self:NetworkVar("Angle", 0,"SavedAng")
end

function ENT:HasDeviated()
	local ang1 = self:GetSavedAng()
	local ang2 = self:GetAngles()

	return self:GetSavedPos():DistToSqr(self:GetPos()) > 0.01
		|| math.abs(ang1.y - ang2.y) > 0.05
		|| math.abs(ang1.p - ang2.p) > 0.05
		|| math.abs(ang1.r - ang2.r) > 0.05
end
