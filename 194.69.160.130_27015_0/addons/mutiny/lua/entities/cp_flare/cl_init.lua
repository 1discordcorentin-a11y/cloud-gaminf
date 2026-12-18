-- oink.industries
-- lua source: addons/mutiny/lua/entities/cp_flare/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
  self.Created = CurTime()
end

function ENT:Draw()
  self:DrawModel()

end

function ENT:Think()

  if (self:IsStill() and self.Created < (CurTime() - 0.1)) then
   self:DoSmoke()
  end

  self:SetNextClientThink(CurTime() + 0.03)
end

function ENT:DoSmoke()
  local pos = EntGetPos(self)
  local emitter = ParticleEmitter(pos)

  local col = CarePackage.Config.SmokeColor or XeninUI.Theme.Red
  local part = emitter:Add("particle/particle_smokegrenade", pos)
  if (part) then
    part:SetDieTime(3)
    part:SetStartAlpha(255)
    part:SetEndAlpha(100)
    part:SetStartSize(2)
    part:SetEndSize(65)
    part:SetCollide(true)
    part:SetBounce(5)
    part:SetGravity(Vector(math.Rand(-10, 10), math.Rand(-10, 10), math.Rand(10, 40)))
    part:SetColor(col.r, col.g, col.b)
    part:SetVelocity(VectorRand() * 1)
  end

  emitter:Finish()
end

