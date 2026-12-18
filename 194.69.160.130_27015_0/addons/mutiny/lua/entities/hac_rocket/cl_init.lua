-- oink.industries
-- lua source: addons/mutiny/lua/entities/hac_rocket/cl_init.lua
include('shared.lua')
ENT.RenderGroup = RENDERGROUP_OPAQUE
language.Add("hac_rocket", "Ban Rocket")

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetOwner = EntMeta.GetOwner
local VecDistToSqr = VecMeta.DistToSqr
local PlyTeam = PlyMeta.Team
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	self.Emitter = ParticleEmitter(EntGetPos(self))
end

function ENT:OnRemove()
	if self.Emitter then
		self.Emitter:Finish()
	end
end

function ENT:Think()
	if not (self.Emitter and IsValid(EntGetOwner(self))) then return end
	local pos = EntGetPos(EntGetOwner(self))

	for i = 1, math.random(2, 4) do
		local particle = self.Emitter:Add("particles/smokey", pos + VectorRand() * 5)
		particle:SetVelocity(Vector(0, 0, 0))
		particle:SetDieTime(math.Rand(4.0, 6.0))
		particle:SetStartAlpha(100)
		particle:SetEndAlpha(0)
		particle:SetStartSize(math.Rand(5, 10))
		particle:SetEndSize(math.Rand(20, 60))
		local dark = math.random(50, 150)
		particle:SetColor(dark, dark, dark)
		particle:SetAirResistance(50)
		particle:SetGravity(Vector(0, 0, -50))
		local particle = self.Emitter:Add("effects/muzzleflash" .. math.random(1, 4), pos + VectorRand() * 5)
		particle:SetVelocity(Vector(0, 0, -100))
		particle:SetDieTime(math.Rand(1.0, 2.0))
		particle:SetStartAlpha(255)
		particle:SetEndAlpha(0)
		particle:SetStartSize(math.random(10, 20))
		particle:SetEndSize(1)
		particle:SetColor(math.Rand(150, 255), math.Rand(100, 150), 100)
		particle:SetAirResistance(50)
	end
end

function ENT:Draw()
end

