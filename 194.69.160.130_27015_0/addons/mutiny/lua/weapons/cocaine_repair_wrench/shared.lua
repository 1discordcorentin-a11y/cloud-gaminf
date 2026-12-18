-- oink.industries
-- lua source: addons/mutiny/lua/weapons/cocaine_repair_wrench/shared.lua


if SERVER then
	AddCSLuaFile( "shared.lua" )
end

if CLIENT then
	SWEP.PrintName			= "Repair Wrench (Cocaine Factory)"
	SWEP.Slot = 2
	SWEP.SlotPos = 1
	SWEP.DrawAmmo			= false
	SWEP.DrawCrosshair		= false
end

SWEP.Author = "Crap-Head"
SWEP.Instructions = "Left Click: Use repair wrench while aiming at a cocaine entity."

SWEP.ViewModelFOV	= 65
SWEP.ViewModel		= "models/craphead_scripts/the_cocaine_factory/wrench/c_wrench.mdl"
SWEP.WorldModel		= "models/craphead_scripts/the_cocaine_factory/wrench/w_wrench.mdl" 

SWEP.Spawnable = true
SWEP.AdminOnly = true
SWEP.Category = "Crap-Head Scripts"

SWEP.UseHands 			= true
SWEP.ViewModelFlip      = false
SWEP.AnimPrefix  		= "stunstick"

SWEP.Primary.Range			= 90
SWEP.Primary.Recoil			= 4.6
SWEP.Primary.Damage			= 2
SWEP.Primary.Cone			= 0.02
SWEP.Primary.NumShots		= 1

SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= -1
SWEP.Primary.Automatic		= false	
SWEP.Primary.Ammo			= "none"

SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= false
SWEP.Secondary.Ammo			= "none"

function SWEP:Initialize()
	self:SetWeaponHoldType( "melee" )
	self:SendWeaponAnim( ACT_VM_DRAW )
end 

function SWEP:Deploy()
	return true
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire( CurTime() + 1 )
	self:SetNextSecondaryFire( CurTime() + 1 )
	
	local ply = self:GetOwner()
	
 	local trace = util.GetPlayerTrace( ply )
 	local tr = util.TraceLine( trace )
	local ent = tr.Entity
	
	self:EmitSound( "weapons/stunstick/stunstick_swing1.wav", 100, math.random( 90, 120 ) )
	self:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
	ply:SetAnimation( PLAYER_ATTACK1 )

	if ( ply:GetPos() - tr.HitPos ):Length() < self.Primary.Range then
		ply:ViewPunch( Angle( math.random( -2, 2 ) * self.Primary.Recoil, math.random( -2, 2 ) * self.Primary.Recoil, 0 ) )
		
		if tr.HitNonWorld then
			if SERVER then
				if MCocaine.Config.HealableCocaineEntityList[ ent:GetClass() ] then
					if ent:GetClass() == "cocaine_stove" then
						if ent:Health() < MCocaine.Config.StoveHealth then
							ent:SetHealth( math.Clamp( ent:Health() + math.random( 10, 20 ), 0, MCocaine.Config.StoveHealth )  )
						else
							DarkRP.notify( ply, 1, 5, "Your stove has reached its maximum health!" )
							return
						end
					elseif ent:GetClass() == "cocaine_extractor" then
						if ent:Health() < MCocaine.Config.ExtractorHealth then
							ent:SetHealth( math.Clamp( ent:Health() + math.random( 10, 20 ), 0, MCocaine.Config.ExtractorHealth )  )
						else
							DarkRP.notify( ply, 1, 5, "Your cocaine extractor has reached its maximum health!" )
							return
						end
					elseif ent:GetClass() == "cocaine_drying_rack" then
						if ent:Health() < MCocaine.Config.DryingRackHealth then
							ent:SetHealth( math.Clamp( ent:Health() + math.random( 10, 20 ), 0, MCocaine.Config.DryingRackHealth )  )
						else
							DarkRP.notify( ply, 1, 5, "Your drying rack has reached its maximum health!" )
							return
						end
					end
					
					DarkRP.notify( ply, 1, 5, "Entity has been healed." )
				elseif ent:IsPlayer() then
					ent:TakeDamage( math.random( 12, 16 ), ply ) 
					ent:SetVelocity( ply:GetAngles():Forward() * 50 + ply:GetAngles():Up() * 10 )
				end
			end

			if MCocaine.Config.HealableCocaineEntityList[ ent:GetClass() ] then
				self:EmitSound( "physics/metal/metal_canister_impact_hard".. math.random( 1, 3 ) ..".wav", 100, math.random( 95, 110 ) )
			elseif tr.Entity:IsPlayer() then
				self:EmitSound( "physics/body/body_medium_impact_hard1.wav", 100, math.random( 95, 110 ) )
			end
		else
			self:EmitSound( "physics/body/body_medium_impact_hard1.wav", 100, math.random(95,110) )
		end
	end
end

function SWEP:SecondaryAttack()
	self:PrimaryAttack()
end
