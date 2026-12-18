-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_csgo_awp_asiimov.lua
local texLens, texArcLL, texArcLR, texArcUL, texArcUR, texBlack
if CLIENT then
SWEP.WepSelectIcon = surface.GetTextureID( "csgo/sprites/awp_asiimov" )
SWEP.DrawWeaponInfoBox	= false
SWEP.BounceWeaponIcon = false
killicon.Add( "weapon_csgo_awp_asiimov", "csgo/sprites/awp_asiimov", Color( 255, 255, 255, 255 ) )
texLens = surface.GetTextureID( "csgo/overlays/scope_lens" )
texArcLL = surface.GetTextureID( "csgo/sprites/scope_arc_ll" )
texArcLR = surface.GetTextureID( "csgo/sprites/scope_arc_lr" )
texArcUL = surface.GetTextureID( "csgo/sprites/scope_arc_ul" )
texArcUR = surface.GetTextureID( "csgo/sprites/scope_arc_ur" )
texBlack = surface.GetTextureID( "csgo/effects/black" )
end

SWEP.PrintName = "AWP Asiimov"
SWEP.Category = "Counter-Strike: Global Offensive"
SWEP.Spawnable= true
SWEP.AdminSpawnable= true
SWEP.AdminOnly = false

SWEP.ViewModelFOV = 65
SWEP.ViewModel = "models/csgo/weapons/v_snip_awp_asiimov.mdl"
SWEP.WorldModel = "models/csgo/weapons/w_snip_awp_asiimov.mdl"
SWEP.ViewModelFlip = false

SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Weight = 30
SWEP.Slot = 2
SWEP.SlotPos = 0

SWEP.UseHands = true
SWEP.HoldType = "ar2"
SWEP.FiresUnderwater = true
SWEP.DrawCrosshair = false
SWEP.DrawAmmo = true
SWEP.CSMuzzleFlashes = 1
SWEP.Base = "weapon_base"

SWEP.Scope = 0
SWEP.Reloading = 0
SWEP.ReloadingTime = 2
SWEP.ReloadingTimer = CurTime()
SWEP.Idle = 0
SWEP.IdleTimer = CurTime()
SWEP.Recoil = 0
SWEP.RecoilX = 0
SWEP.RecoilY = 0
SWEP.WalkSpeed = 160
SWEP.RunSpeed = 240

SWEP.Primary.Sound = Sound( "Weapon_CSGO_AWP.Single" )
SWEP.Primary.ClipSize = 10
SWEP.Primary.DefaultClip = 40
SWEP.Primary.MaxAmmo = 30
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "SniperRound"
SWEP.Primary.Damage = 115
SWEP.Primary.TakeAmmo = 1
SWEP.Primary.NumberofShots = 1
SWEP.Primary.Spread = 0.0002
SWEP.Primary.SpreadMin = 0.0002
SWEP.Primary.SpreadMax = 0.0808
SWEP.Primary.SpreadKick = 0.0808
SWEP.Primary.SpreadMove = 0.0808
SWEP.Primary.SpreadAir = 0.546
SWEP.Primary.SpreadRecoveryTime = 1.84539
SWEP.Primary.SpreadRecoveryTimer = CurTime()
SWEP.Primary.Delay = 1.5
SWEP.Primary.Force = 1
SWEP.Primary.RPM = 1
SWEP.Primary.KickUp = 1
SWEP.Primary.KickDown = 1
SWEP.Primary.KickHorizontal = 1

SWEP.Secondary.Sound = Sound( "Weapon_CSGO_AWP.Zoom" )
SWEP.Secondary.ClipSize = 0
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Delay = 0.25

function SWEP:Initialize()
self:SetWeaponHoldType( self.HoldType )
self.Idle = 0
self.IdleTimer = CurTime() + 1
end

function SWEP:DrawHUD()
local a = tonumber( self.Weapon:GetNWString( "ScopeAlpha", 0 ) ) or 0
if a <= 0 then return end
local x = ScrW() / 2
local y = ScrH() / 2
surface.SetDrawColor( 255, 255, 255, a )
surface.SetTexture( texLens )
surface.DrawTexturedRect( x - ScrH() / 2, y - ScrH() / 2, ScrH(), ScrH() )
surface.SetTexture( texArcLL )
surface.DrawTexturedRect( x - ScrH() / 2, y - 0, ScrH() / 2, ScrH() / 2 )
surface.SetTexture( texArcLR )
surface.DrawTexturedRect( x - 0, y - 0, ScrH() / 2, ScrH() / 2 )
surface.SetTexture( texArcUL )
surface.DrawTexturedRect( x - ScrH() / 2, y - ScrH() / 2, ScrH() / 2, ScrH() / 2 )
surface.SetTexture( texArcUR )
surface.DrawTexturedRect( x - 0, y - ScrH() / 2, ScrH() / 2, ScrH() / 2 )
surface.SetTexture( texBlack )
surface.DrawTexturedRect( x - ScrW() / 2, y - ScrH() / 2, ScrW() / 2 - ScrH() / 2, ScrH() )
surface.SetTexture( texBlack )
surface.DrawTexturedRect( x - -ScrH() / 2, y - ScrH() / 2, ScrW() / 2 - ScrH() / 2, ScrH() )
surface.SetDrawColor( 0, 0, 0, a )
surface.DrawLine( x - ScrH(), y, x + ScrH(), y )
surface.DrawLine( x, y - ScrH(), x, y + ScrH() )
end

function SWEP:AdjustMouseSensitivity()
return self.Weapon:GetNWString( "MouseSensitivity", 1 )
end

function SWEP:Deploy()
self:SetWeaponHoldType( self.HoldType )
self.Weapon:SendWeaponAnim( ACT_VM_DRAW )
self:SetNextPrimaryFire( CurTime() + self.Owner:GetViewModel():SequenceDuration() )
self:SetNextSecondaryFire( CurTime() + self.Owner:GetViewModel():SequenceDuration() )
self.Scope = 0
self.Reloading = 0
self.ReloadingTimer = CurTime()
self.Idle = 0
self.IdleTimer = CurTime() + self.Owner:GetViewModel():SequenceDuration()
self.Recoil = 0
self.RecoilX = 0
self.RecoilY = 0
self.Weapon:SetNWString( "MouseSensitivity", 1 )
self.Weapon:SetNWString( "ScopeAlpha", 0 )
self.Owner:DrawViewModel( true )
return true
end

function SWEP:Holster()
self.Scope = 0
self.Reloading = 0
self.ReloadingTimer = CurTime()
self.Idle = 0
self.IdleTimer = CurTime()
self.Recoil = 0
self.RecoilX = 0
self.RecoilY = 0
self.Owner:SetFOV( 0, 0 )
self.Weapon:SetNWString( "MouseSensitivity", 1 )
self.Weapon:SetNWString( "ScopeAlpha", 0 )
self.Owner:DrawViewModel( true )
return true
end

function SWEP:PrimaryAttack()
if self.Reloading == 1 then return end
if self.Weapon:Clip1() <= 0 and self.Weapon:Ammo1() <= 0 then
self.Weapon:EmitSound( "Default.ClipEmpty_Rifle" )
self:SetNextPrimaryFire( CurTime() + 0.15 )
end
if self.FiresUnderwater == false and self.Owner:WaterLevel() == 3 then
self.Weapon:EmitSound( "Default.ClipEmpty_Rifle" )
self:SetNextPrimaryFire( CurTime() + 0.15 )
end
if self.Weapon:Clip1() <= 0 then
self:Reload()
end
if self.Weapon:Clip1() <= 0 then return end
if self.FiresUnderwater == false and self.Owner:WaterLevel() == 3 then return end
local bullet = {}
bullet.Num = self.Primary.NumberofShots
bullet.Src = self.Owner:GetShootPos()
bullet.Dir = self.Owner:GetAimVector()
bullet.Spread = Vector( 1 * self.Primary.Spread, 1 * self.Primary.Spread, 0 )
bullet.Tracer = 1
bullet.Force = self.Primary.Force
bullet.Damage = self.Primary.Damage
bullet.AmmoType = self.Primary.Ammo
self.Owner:FireBullets( bullet )
self:EmitSound( self.Primary.Sound )
self.Owner:MuzzleFlash()
self.Recoil = 1
self.RecoilX = 2.5
self.RecoilY = math.Rand( -1, 1 )
self.Owner:SetEyeAngles( self.Owner:EyeAngles() + Angle( -self.RecoilX, self.RecoilY, 0 ) )
if !( self.Scope == 0 ) then
if self.Primary.Spread < self.Primary.SpreadMax then
self.Primary.Spread = self.Primary.Spread + self.Primary.SpreadKick
end
self.Primary.SpreadRecoveryTimer = CurTime() + self.Primary.SpreadRecoveryTime
end
self:TakePrimaryAmmo( self.Primary.TakeAmmo )
self.Weapon:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
self.Owner:SetAnimation( PLAYER_ATTACK1 )
self:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
self:SetNextSecondaryFire( CurTime() + self.Primary.Delay )
self.Scope = 0
self.Idle = 0
self.IdleTimer = CurTime() + self.Owner:GetViewModel():SequenceDuration()
self.Owner:SetFOV( 0, 0.1 )
self.Weapon:SetNWString( "MouseSensitivity", 1 )
self.Weapon:SetNWString( "ScopeAlpha", 0 )
self.Owner:DrawViewModel( true )
end

function SWEP:SecondaryAttack()
if self.Scope == 0 then
self:EmitSound( self.Secondary.Sound )
self:SetNextSecondaryFire( CurTime() + self.Secondary.Delay )
self.Scope = 1
self.Owner:SetFOV( self.Owner:GetFOV() / 3.5, 0.1 )
self.Weapon:SetNWString( "MouseSensitivity", 0.4 )
self.Weapon:SetNWString( "ScopeAlpha", 255 )
self.Owner:DrawViewModel( false )
else
if self.Scope == 1 then
self:EmitSound( self.Secondary.Sound )
self:SetNextSecondaryFire( CurTime() + self.Secondary.Delay )
self.Scope = 2
self.Owner:SetFOV( self.Owner:GetFOV() / 4, 0.1 )
self.Weapon:SetNWString( "MouseSensitivity", 0.1 )
self.Weapon:SetNWString( "ScopeAlpha", 255 )
self.Owner:DrawViewModel( false )
else
if self.Scope == 2 then
self:EmitSound( self.Secondary.Sound )
self:SetNextSecondaryFire( CurTime() + self.Secondary.Delay )
self.Scope = 0
self.Owner:SetFOV( 0, 0.1 )
self.Weapon:SetNWString( "MouseSensitivity", 1 )
self.Weapon:SetNWString( "ScopeAlpha", 0 )
self.Owner:DrawViewModel( true )
end
end
end
end

function SWEP:Reload()
if self.Reloading == 0 and self.Weapon:Clip1() < self.Primary.ClipSize and self.Weapon:Ammo1() > 0 then
self.Weapon:SendWeaponAnim( ACT_VM_RELOAD )
self.Owner:SetAnimation( PLAYER_RELOAD )
self:SetNextPrimaryFire( CurTime() + self.Owner:GetViewModel():SequenceDuration() )
self:SetNextSecondaryFire( CurTime() + self.Owner:GetViewModel():SequenceDuration() )
self.Scope = 0
self.Reloading = 1
self.ReloadingTimer = CurTime() + self.ReloadingTime
self.Idle = 0
self.IdleTimer = CurTime() + self.Owner:GetViewModel():SequenceDuration()
self.Owner:SetFOV( 0, 0 )
self.Weapon:SetNWString( "MouseSensitivity", 1 )
self.Weapon:SetNWString( "ScopeAlpha", 0 )
self.Owner:DrawViewModel( true )
end
end

function SWEP:Think()
if self.Recoil == 1 then
if self.RecoilX > 0 then
self.RecoilX = self.RecoilX - 0.25
self.Owner:SetEyeAngles( self.Owner:EyeAngles() + Angle( 0.25, 0, 0 ) )
end
if self.RecoilY > 0 then
self.RecoilY = self.RecoilY - 0.1
self.Owner:SetEyeAngles( self.Owner:EyeAngles() + Angle( 0, -0.1, 0 ) )
end
if self.RecoilY < 0 then
self.RecoilY = self.RecoilY + 0.1
self.Owner:SetEyeAngles( self.Owner:EyeAngles() + Angle( 0, 0.1, 0 ) )
end
end
if self.Recoil == 1 and self.RecoilX <= 0 then
self.Recoil = 0
end
if self.Recoil == 1 and self.RecoilY == 0 then
self.Recoil = 0
end
if self.Scope == 0 then
if self.Owner:IsOnGround() then
self.Primary.Spread = self.Primary.SpreadMax
end
if !self.Owner:IsOnGround() then
self.Primary.Spread = self.Primary.SpreadAir
end
end
if !( self.Scope == 0 ) then
if self.Owner:IsOnGround() and self.Owner:GetVelocity():Length() <= 100 and self.Primary.SpreadRecoveryTimer <= CurTime() then
self.Primary.Spread = self.Primary.SpreadMin
end
if self.Owner:IsOnGround() and self.Owner:GetVelocity():Length() <= 100 and self.Primary.Spread > self.Primary.SpreadMax then
self.Primary.Spread = self.Primary.SpreadMax
end
if self.Owner:IsOnGround() and self.Owner:GetVelocity():Length() > 100 then
self.Primary.Spread = self.Primary.SpreadMove
end
if !self.Owner:IsOnGround() then
self.Primary.Spread = self.Primary.SpreadAir
end
end
if self.Reloading == 1 and self.ReloadingTimer <= CurTime() then
if self.Weapon:Ammo1() > ( self.Primary.ClipSize - self.Weapon:Clip1() ) then
self.Owner:SetAmmo( self.Weapon:Ammo1() - self.Primary.ClipSize + self.Weapon:Clip1(), self.Primary.Ammo )
self.Weapon:SetClip1( self.Primary.ClipSize )
end
if ( self.Weapon:Ammo1() - self.Primary.ClipSize + self.Weapon:Clip1() ) + self.Weapon:Clip1() < self.Primary.ClipSize then
self.Weapon:SetClip1( self.Weapon:Clip1() + self.Weapon:Ammo1() )
self.Owner:SetAmmo( 0, self.Primary.Ammo )
end
self.Reloading = 0
end
if self.Idle == 0 and self.IdleTimer < CurTime() then
if SERVER then
self.Weapon:SendWeaponAnim( ACT_VM_IDLE )
end
self.Idle = 1
end
if self.Weapon:Ammo1() > self.Primary.MaxAmmo then
self.Owner:SetAmmo( self.Primary.MaxAmmo, self.Primary.Ammo )
end
end
