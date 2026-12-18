-- oink.industries
-- lua source: addons/mutiny/lua/entities/csgo_flashbang_projectile.lua
AddCSLuaFile()
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.Spawnable = false

function ENT:Draw()
self.Entity:DrawModel()
end

function ENT:Initialize()
if SERVER then
self.Entity:SetModel( "models/csgo/weapons/w_eq_flashbang_thrown.mdl" )
self.Entity:SetMoveType( MOVETYPE_VPHYSICS )
self.Entity:SetSolid( SOLID_VPHYSICS )
self.Entity:PhysicsInit( SOLID_VPHYSICS )
self.Entity:SetCollisionGroup( COLLISION_GROUP_WEAPON )
self.Entity:DrawShadow( true )
end
self.ExplodeTimer = CurTime() + 1.5
end

function ENT:Think()
if SERVER and self.ExplodeTimer <= CurTime() then
self.Entity:Remove()
end
end

function ENT:PhysicsCollide( data )
if SERVER and data.Speed > 150 then
self.Entity:EmitSound( "CSGO_Flashbang.Bounce" )
end
end

function ENT:OnRemove()
if CLIENT then
local light = DynamicLight( self:EntIndex() )
light.Pos = self:GetPos()
light.r = 255
light.g = 255
light.b = 255
light.Brightness = 5
light.Size = 512
light.Decay = 1000
light.DieTime = CurTime() + 0.1
end
if SERVER then
self.Entity:EmitSound( "CSGO_Flashbang.Explode" )
end
for k, pl in pairs( player.GetAll() ) do
if not SERVER then break end
if not MutinyComp or not MutinyComp.MatchActive then break end
if not MutinyComp.IsInTeam or not MutinyComp.IsInTeam(pl) then continue end
local team = MutinyComp.GetPlayerTeam(pl)
if team ~= "attackers" and team ~= "defenders" then continue end
local tracedata = {}
tracedata.start = self:GetPos()
tracedata.endpos = pl:GetShootPos()
tracedata.filter = {self, pl}
tracedata.mask = MASK_SOLID
local tr = util.TraceLine( tracedata )
if not tr.Hit or (tr.Entity and tr.Entity:IsPlayer()) then
local timer = 4096 / pl:GetShootPos():Distance( self:GetPos() )
if timer > 7 then
timer = 7
end
if timer < 1 then
timer = 0
end
pl:SetNWFloat( "FlashTimer", CurTime() + timer )
end
end
end

if CLIENT then
local EntMeta = FindMetaTable("Entity")
local PlyGetNWFloat = EntMeta.GetNWFloat
local LocalPlayer = LocalPlayer

function Flash()
if PlyGetNWFloat(LocalPlayer(), "FlashTimer") > CurTime() then
DrawMotionBlur( 0, 1 - ( CurTime() - PlyGetNWFloat(LocalPlayer(), "FlashTimer") + 7 ) / 7, 0 )
local alpha
if PlyGetNWFloat(LocalPlayer(), "FlashTimer") - CurTime() >= 7 then
alpha = 255
end
if PlyGetNWFloat(LocalPlayer(), "FlashTimer") - CurTime() < 7 then
alpha = ( 1 - ( CurTime() - PlyGetNWFloat(LocalPlayer(), "FlashTimer") + 7 ) / 7 ) * 255
end
surface.SetDrawColor( 255, 255, 255, math.Round( alpha ) )
surface.DrawRect( 0, 0, ScrW(), ScrH() )
end
end
hook.Add( "HUDPaint", "Flash", Flash )
end
