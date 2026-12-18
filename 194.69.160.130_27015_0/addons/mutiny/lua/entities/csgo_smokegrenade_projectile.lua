-- oink.industries
-- lua source: addons/mutiny/lua/entities/csgo_smokegrenade_projectile.lua
AddCSLuaFile()
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.Spawnable = false

function ENT:Draw()
self.Entity:DrawModel()
end

function ENT:Initialize()
if SERVER then
self.Entity:SetModel( "models/csgo/weapons/w_eq_smokegrenade_thrown.mdl" )
self.Entity:SetMoveType( MOVETYPE_VPHYSICS )
self.Entity:SetSolid( SOLID_VPHYSICS )
self.Entity:PhysicsInit( SOLID_VPHYSICS )
self.Entity:SetCollisionGroup( COLLISION_GROUP_WEAPON )
self.Entity:DrawShadow( true )
end
self.Active = 0
self.ActiveTimer = CurTime() + 1.5
self.Smoke = 0
self.SmokeTimer = CurTime() + 20
end

function ENT:Think()
if self.ActiveTimer <= CurTime() and self.Entity:GetVelocity():Length() < 100 then
self.Active = 1
end
if self.Active == 0 then
self.SmokeTimer = CurTime() + 20
end
if self.Active == 1 then
if self.Smoke == 0 then
if SERVER then
self.Entity:EmitSound( "CSGO_BaseSmokeEffect.Sound" )
end
self.Smoke = 1
self.SmokeTimer = CurTime() + 20
end
if self.SmokeTimer > CurTime() then
EffectData():SetOrigin( self:GetPos() )
util.Effect( "env_csgo_particlesmokegrenade", EffectData() )
else
if SERVER then
self.Entity:Remove()
end
end
end
end

function ENT:PhysicsCollide( data )
if SERVER and data.Speed > 150 then
self.Entity:EmitSound( "CSGO_SmokeGrenade.Bounce" )
end
end
