-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_csgo_molotov.lua
if CLIENT then
SWEP.WepSelectIcon = surface.GetTextureID( "csgo/econ/weapons/base_weapons/weapon_molotov" )
SWEP.DrawWeaponInfoBox	= false
SWEP.BounceWeaponIcon = false
killicon.Add( "weapon_csgo_molotov", "csgo/econ/weapons/base_weapons/weapon_molotov", Color( 255, 255, 255, 255 ) )
killicon.Add( "csgo_molotov_projectile", "csgo/econ/weapons/base_weapons/weapon_molotov", Color( 255, 255, 255, 255 ) )
end

SWEP.PrintName = "Molotov"
SWEP.Category = "Counter-Strike: Global Offensive"
SWEP.Spawnable= true
SWEP.AdminSpawnable= true
SWEP.AdminOnly = false

SWEP.ViewModelFOV = 60
SWEP.ViewModel = "models/csgo/weapons/v_eq_molotov.mdl"
SWEP.WorldModel = "models/csgo/weapons/w_eq_molotov.mdl"
SWEP.ViewModelFlip = false
SWEP.BobScale = 0.4
SWEP.SwayScale = 0.75

SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Weight = 2
SWEP.Slot = 4
SWEP.SlotPos = 0

SWEP.UseHands = false
SWEP.HoldType = "grenade"
SWEP.FiresUnderwater = true
SWEP.DrawCrosshair = false
SWEP.DrawAmmo = true
SWEP.CSMuzzleFlashes = 1
SWEP.Base = "weapon_base"

SWEP.Throw = 0
SWEP.ThrowTimer = CurTime()
SWEP.Idle = 0
SWEP.IdleTimer = CurTime()

SWEP.Speed = 196
SWEP.CrosshairDistance = 24

SWEP.Primary.Sound = Sound( "CSGO_MolotovGrenade.Throw" )
SWEP.Primary.ClipSize = 0
SWEP.Primary.DefaultClip = 0
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Primary.Spread = 0.001
SWEP.Primary.SpreadMin = 0.001
SWEP.Primary.SpreadMax = 0.044240002
SWEP.Primary.SpreadKick = 0.022120001
SWEP.Primary.SpreadMove = 0.04
SWEP.Primary.SpreadAir = 0.044240002
SWEP.Primary.SpreadTimer = CurTime()
SWEP.Primary.SpreadTime = 0.345388
SWEP.Primary.Delay = 0.5
SWEP.Primary.Force = 750

SWEP.Secondary.Sound = Sound( "CSGO_Molotov.Throw" )
SWEP.Secondary.ClipSize = 0
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Force = 375

function SWEP:Initialize()
self:SetWeaponHoldType( self.HoldType )
self.Idle = 0
self.IdleTimer = CurTime() + 0.5
end

function SWEP:DrawHUD()
local dist1 = self.Primary.Spread / self.Primary.SpreadMax * self.CrosshairDistance + 4
local dist2 = self.Primary.Spread / self.Primary.SpreadMax * self.CrosshairDistance + 12
surface.SetDrawColor( GetConVar( "csgo_crosshair_red" ):GetInt(), GetConVar( "csgo_crosshair_green" ):GetInt(), GetConVar( "csgo_crosshair_blue" ):GetInt(), GetConVar( "csgo_crosshair_alpha" ):GetInt() )
surface.DrawLine( ScrW() / 2 - dist1, ScrH() / 2, ScrW() / 2 - dist2, ScrH() / 2 )
surface.DrawLine( ScrW() / 2 + dist1, ScrH() / 2, ScrW() / 2 + dist2, ScrH() / 2 )
surface.DrawLine( ScrW() / 2, ScrH() / 2 - dist1, ScrW() / 2, ScrH() / 2 - dist2 )
surface.DrawLine( ScrW() / 2, ScrH() / 2 + dist1, ScrW() / 2, ScrH() / 2 + dist2 )
surface.DrawLine( ScrW() / 2 - dist1, ScrH() / 2 + 1, ScrW() / 2 - dist2, ScrH() / 2 + 1 )
surface.DrawLine( ScrW() / 2 + dist1, ScrH() / 2 + 1, ScrW() / 2 + dist2, ScrH() / 2 + 1 )
surface.DrawLine( ScrW() / 2 + 1, ScrH() / 2 - dist1, ScrW() / 2 + 1, ScrH() / 2 - dist2 )
surface.DrawLine( ScrW() / 2 + 1, ScrH() / 2 + dist1, ScrW() / 2 + 1, ScrH() / 2 + dist2 )
end

function SWEP:GetViewModelPosition( pos, ang )
if CLIENT then
pos = pos + ang:Forward() * GetConVar( "csgo_vm_y" ):GetInt() + ang:Right() * GetConVar( "csgo_vm_x" ):GetInt() + ang:Up() * GetConVar( "csgo_vm_z" ):GetInt()
return pos
end
end

function SWEP:Deploy()
self:SetWeaponHoldType( self.HoldType )
self.Weapon:SendWeaponAnim( ACT_VM_DRAW )
self:SetNextPrimaryFire( CurTime() + self.Owner:GetViewModel():SequenceDuration() )
self:SetNextSecondaryFire( CurTime() + self.Owner:GetViewModel():SequenceDuration() )
self.Throw = 0
self.ThrowTimer = CurTime()
self.Idle = 0
self.IdleTimer = CurTime() + self.Owner:GetViewModel():SequenceDuration()
return true
end

function SWEP:Holster()
if SERVER then
self.Owner:StopSound( "CSGO_Molotov.IdleLoop" )
end
self.ThrowTimer = CurTime()
self.Idle = 0
self.IdleTimer = CurTime()
if self.Throw == 3 then
if SERVER then
self.Owner:DropWeapon( self.Weapon )
self.Weapon:Remove()
end
end
return true
end

function SWEP:PrimaryAttack()
if !( self.Throw == 0 ) then return end
if SERVER then
self.Owner:EmitSound( "CSGO_Molotov.IdleLoop" )
end
self.Weapon:SendWeaponAnim( ACT_VM_PULLPIN )
self:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
self:SetNextSecondaryFire( CurTime() + self.Primary.Delay )
self.Throw = 1
self.ThrowTimer = CurTime() + self.Primary.Delay
self.Idle = 2
end

function SWEP:ShootEffects()
self.Owner:SetAnimation( PLAYER_ATTACK1 )
end

function SWEP:SecondaryAttack()
if !( self.Throw == 0 ) then return end
if SERVER then
self.Owner:EmitSound( "CSGO_Molotov.IdleLoop" )
end
self.Weapon:SendWeaponAnim( ACT_VM_PULLPIN )
self:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
self:SetNextSecondaryFire( CurTime() + self.Primary.Delay )
self.Throw = 2
self.ThrowTimer = CurTime() + self.Primary.Delay
self.Idle = 2
end

function SWEP:Reload()
end

function SWEP:IdleAnimation()
if self.Idle == 0 then
self.Idle = 1
end
if SERVER and self.Idle == 1 then
self.Weapon:SendWeaponAnim( ACT_VM_IDLE )
end
self.IdleTimer = CurTime() + self.Owner:GetViewModel():SequenceDuration()
end

function SWEP:Think()
self.Owner:GetViewModel():SetBodygroup( 1, GetConVar( "csgo_vm_hands" ):GetInt() )
self.ViewModelFOV = GetConVar( "csgo_vm_fov" ):GetInt()
if self.Throw == 1 and self.ThrowTimer <= CurTime() and !self.Owner:KeyDown( IN_ATTACK ) then
if SERVER then
local entity = ents.Create( "csgo_molotov_projectile" )
entity:SetOwner( self.Owner )
if IsValid( entity ) then
entity:SetPos( self.Owner:GetShootPos() + self.Owner:EyeAngles():Forward() * 16 )
entity:SetAngles( self.Owner:EyeAngles() )
entity:Spawn()
entity:GetPhysicsObject():SetVelocity( self.Owner:GetAimVector() * self.Primary.Force + Vector( 0, 0, 200 ) )
entity:GetPhysicsObject():AddAngleVelocity( Vector( math.Rand( -750, 750 ), math.Rand( -750, 750 ), math.Rand( -750, 750 ) ) )
end
self.Owner:StopSound( "CSGO_Molotov.IdleLoop" )
end
self:EmitSound( self.Primary.Sound )
self:EmitSound( self.Secondary.Sound )
self.Weapon:SendWeaponAnim( ACT_VM_THROW )
self:ShootEffects()
self.Throw = 3
self.ThrowTimer = CurTime() + 0.33
self.Idle = 2
end
if self.Throw == 2 and self.ThrowTimer <= CurTime() and !self.Owner:KeyDown( IN_ATTACK2 ) then
if SERVER then
local entity = ents.Create( "csgo_molotov_projectile" )
entity:SetOwner( self.Owner )
if IsValid( entity ) then
entity:SetPos( self.Owner:GetShootPos() + self.Owner:EyeAngles():Forward() * 16 + self.Owner:EyeAngles():Up() * -12 )
entity:SetAngles( self.Owner:EyeAngles() )
entity:Spawn()
entity:GetPhysicsObject():SetVelocity( self.Owner:GetAimVector() * self.Secondary.Force + Vector( 0, 0, 200 ) )
entity:GetPhysicsObject():AddAngleVelocity( Vector( math.Rand( -500, 500 ), math.Rand( -500, 500 ), math.Rand( -500, 500 ) ) )
end
self.Owner:StopSound( "CSGO_Molotov.IdleLoop" )
end
self:EmitSound( self.Primary.Sound )
self:EmitSound( self.Secondary.Sound )
self.Weapon:SendWeaponAnim( ACT_VM_SECONDARYATTACK )
self:ShootEffects()
self.Throw = 3
self.ThrowTimer = CurTime() + 0.33
self.Idle = 2
end
if self.Owner:IsOnGround() then
if self.Owner:GetVelocity():Length() <= 100 then
if self.Primary.SpreadTimer <= CurTime() then
self.Primary.Spread = self.Primary.SpreadMin
end
if self.Primary.Spread > self.Primary.SpreadMin then
self.Primary.Spread = ( ( self.Primary.SpreadTimer - CurTime() ) / self.Primary.SpreadTime ) * self.Primary.Spread
end
end
if self.Owner:GetVelocity():Length() <= 100 and self.Primary.Spread > self.Primary.SpreadMax then
self.Primary.Spread = self.Primary.SpreadMax
end
if self.Owner:GetVelocity():Length() > 100 then
self.Primary.Spread = self.Primary.SpreadMove
self.Primary.SpreadTimer = CurTime() + self.Primary.SpreadTime
if self.Primary.Spread > self.Primary.SpreadMin then
self.Primary.Spread = ( ( self.Primary.SpreadTimer - CurTime() ) / self.Primary.SpreadTime ) * self.Primary.SpreadMove
end
end
end
if !self.Owner:IsOnGround() then
self.Primary.Spread = self.Primary.SpreadAir
self.Primary.SpreadTimer = CurTime() + self.Primary.SpreadTime
if self.Primary.Spread > self.Primary.SpreadMin then
self.Primary.Spread = ( ( self.Primary.SpreadTimer - CurTime() ) / self.Primary.SpreadTime ) * self.Primary.SpreadAir
end
end
if self.IdleTimer <= CurTime() then
self:IdleAnimation()
end
if self.Throw == 3 and self.ThrowTimer <= CurTime() then
if SERVER then
self.Owner:DropWeapon( self.Weapon )
self.Weapon:Remove()
end
end
end
