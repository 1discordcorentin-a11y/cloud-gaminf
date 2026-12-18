-- oink.industries
-- lua source: addons/mutiny/lua/entities/csgo_decoy_projectile.lua
AddCSLuaFile()
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.Spawnable = false

function ENT:Draw()
self.Entity:DrawModel()
end

function ENT:Initialize()
if SERVER then
self.Entity:SetModel( "models/csgo/weapons/w_eq_decoy_thrown.mdl" )
self.Entity:SetMoveType( MOVETYPE_VPHYSICS )
self.Entity:SetSolid( SOLID_VPHYSICS )
self.Entity:PhysicsInit( SOLID_VPHYSICS )
self.Entity:SetCollisionGroup( COLLISION_GROUP_WEAPON )
self.Entity:DrawShadow( true )
end
self.Active = 0
self.ActiveTimer = CurTime() + 1.5
self.SoundTimer = CurTime()
self.ExplodeTimer = CurTime() + 15
end

function ENT:Think()
if self.ActiveTimer <= CurTime() and self.Entity:GetVelocity():Length() < 100 then
self.Active = 1
end
if self.Active == 0 then
self.ExplodeTimer = CurTime() + 15
end
if self.Active == 1 then
if self.SoundTimer <= CurTime() then
if SERVER then
EffectData():SetOrigin( self:GetPos() )
EffectData():SetMagnitude( 5 )
EffectData():SetScale( 1 )
EffectData():SetRadius( 0 )
util.Effect( "Sparks", EffectData() )
self.Entity:EmitSound( "Weapon_CSGO_Glock.Single" )
end
self.SoundTimer = CurTime() + math.Rand( 0.15, 1 )
end
if SERVER and self.ExplodeTimer <= CurTime() then
self.Entity:Remove()
end
end
end

function ENT:PhysicsCollide( data )
if SERVER and data.Speed > 150 then
self.Entity:EmitSound( "CSGO_Flashbang.Bounce" )
end
end

function ENT:OnRemove()
if SERVER then
local explode = ents.Create( "env_explosion" )
explode:SetOwner( self.Owner )
explode:SetPos( self:GetPos() )
explode:Spawn()
explode:Fire( "Explode", 0, 0 )
self.Entity:EmitSound( "CSGO_BaseGrenade.Explode" )
end
util.BlastDamage( self, self.Owner, self:GetPos(), 350, 5 )
end
