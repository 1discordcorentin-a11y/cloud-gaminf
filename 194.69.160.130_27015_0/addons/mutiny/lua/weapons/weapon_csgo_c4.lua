-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_csgo_c4.lua
if CLIENT then
SWEP.WepSelectIcon = surface.GetTextureID( "csgo/econ/weapons/base_weapons/weapon_c4" )
SWEP.DrawWeaponInfoBox	= false
SWEP.BounceWeaponIcon = false
killicon.Add( "weapon_csgo_c4", "csgo/econ/weapons/base_weapons/weapon_c4", Color( 255, 255, 255, 255 ) )
killicon.Add( "csgo_planted_c4", "csgo/econ/weapons/base_weapons/weapon_c4", Color( 255, 255, 255, 255 ) )
end

SWEP.PrintName = "C4 Explosive"
SWEP.Category = "Counter-Strike: Global Offensive"
SWEP.Spawnable= true
SWEP.AdminSpawnable= true
SWEP.AdminOnly = false

SWEP.ViewModelFOV = 60
SWEP.ViewModel = "models/csgo/weapons/v_ied.mdl"
SWEP.WorldModel = "models/csgo/weapons/w_ied.mdl"
SWEP.ViewModelFlip = false
SWEP.BobScale = 0.4
SWEP.SwayScale = 0.75

SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Weight = 0
SWEP.Slot = 5
SWEP.SlotPos = 0

SWEP.UseHands = false
SWEP.HoldType = "slam"
SWEP.FiresUnderwater = true
SWEP.DrawCrosshair = false
SWEP.DrawAmmo = true
SWEP.CSMuzzleFlashes = 1
SWEP.Base = "weapon_base"

SWEP.Plant = 0
SWEP.PlantTimer = CurTime()
SWEP.Idle = 0
SWEP.IdleTimer = CurTime()

SWEP.Speed = 200
SWEP.CrosshairDistance = 24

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
SWEP.Primary.Delay = 2.5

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
self.Plant = 0
self.PlantTimer = CurTime()
self.Idle = 0
self.IdleTimer = CurTime() + self.Owner:GetViewModel():SequenceDuration()
return true
end

function SWEP:Holster()
self.Plant = 0
self.PlantTimer = CurTime()
self.Idle = 0
self.IdleTimer = CurTime()
self.Owner:SetJumpPower( 200 )
return true
end

function SWEP:IsOnBombSite()
if not MutinyComp or not MutinyComp.BombSites then return true end
if not MutinyComp.MatchActive then return true end

local pos = self.Owner:GetPos()
for _, site in ipairs(MutinyComp.BombSites) do
	local dist = pos:Distance(site.pos)
	if dist <= (site.radius or 150) then
		return true, site
	end
end
return false, nil
end

function SWEP:PrimaryAttack()
if !( self.Plant == 0 ) || !self.Owner:IsOnGround() then return end

if SERVER and MutinyComp and MutinyComp.MatchActive then
	local onSite, site = self:IsOnBombSite()
	if not onSite then
		if MutinyComp.SendToPlayer then
			MutinyComp.SendToPlayer(self.Owner, "{red You must be on a bomb site to plant!}")
		end
		return
	end
	if MutinyComp.State and MutinyComp.State.bombPlanted then
		return
	end
	if MutinyComp.GetPlayerTeam and MutinyComp.GetPlayerTeam(self.Owner) ~= "attackers" then
		return
	end
end

self.Weapon:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
self:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
self:SetNextSecondaryFire( CurTime() + self.Primary.Delay )
self.Plant = 1
self.PlantTimer = CurTime() + self.Primary.Delay
self.Idle = 2
self.Owner:SetWalkSpeed( 1 )
self.Owner:SetRunSpeed( 1 )
self.Owner:SetJumpPower( 0 )
end

function SWEP:ShootEffects()
self.Owner:SetAnimation( PLAYER_ATTACK1 )
end

function SWEP:SecondaryAttack()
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
if self.Plant == 1 and self.PlantTimer <= CurTime() then
self.Weapon:SendWeaponAnim( ACT_VM_SECONDARYATTACK )
self.Plant = 2
self.PlantTimer = CurTime() + 0.27
end
if !( self.Plant == 0 ) and ( !self.Owner:KeyDown( IN_ATTACK ) || !self.Owner:IsOnGround() ) then
self:SetNextPrimaryFire( CurTime() + 0.1 )
self:SetNextSecondaryFire( CurTime() + 0.1 )
self.Plant = 0
self.PlantTimer = CurTime()
self.Idle = 0
self.IdleTimer = CurTime()
self.Owner:SetJumpPower( 200 )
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
if self.Plant == 2 and self.PlantTimer <= CurTime() then
if SERVER then
local entity = ents.Create( "csgo_planted_c4" )
entity:SetOwner( self.Owner )
if IsValid( entity ) then
entity:SetPos( self.Owner:GetPos() )
entity:SetAngles( Angle( 0, 0, 0 ) )
entity:Spawn()
end
end
self:ShootEffects()
self.Plant = 3
self.PlantTimer = CurTime()
self.Idle = 2
self.Owner:SetJumpPower( 200 )
if SERVER then
self.Owner:DropWeapon( self.Weapon )
self.Weapon:Remove()
end
end
end

