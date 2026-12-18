-- oink.industries
-- lua source: addons/mutiny/lua/weapons/mutiny_mining_jackhammer/shared.lua
if SERVER then
	SWEP.Weight				= 5
	SWEP.AutoSwitchTo		= true
	SWEP.AutoSwitchFrom		= true
	AddCSLuaFile( "shared.lua" )
end

if CLIENT then
	SWEP.PrintName			= "MUTINY Jackhammer"
	SWEP.Author				= "MUTINY"
	SWEP.Slot				= 2
	SWEP.SlotPos			= 1
	SWEP.DrawAmmo			= false
	SWEP.DrawWeaponInfoBox	= false
	SWEP.BounceWeaponIcon   = false
	SWEP.SwayScale			= 1.0
	SWEP.BobScale			= 1.0
end

SWEP.Author					= "MUTINY"
SWEP.Instructions 			= "Left Click: Mine rocks"
SWEP.Category 				= "MUTINY Mining"

SWEP.UseHands				= true
SWEP.ViewModelFOV			= 70

SWEP.ViewModel 				= "models/craphead_scripts/mining/c_jackhammer.mdl"
SWEP.WorldModel				= "models/craphead_scripts/mining/w_jackhammer.mdl"

SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true

SWEP.Primary.Range			= 120
SWEP.Primary.Recoil			= 4.6
SWEP.Primary.Damage			= 100
SWEP.Primary.Cone			= 0.005
SWEP.Primary.NumShots		= 1

SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= -1
SWEP.Primary.Automatic		= true
SWEP.Primary.Ammo			= "none"

SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= true
SWEP.Secondary.Ammo			= "none"

function SWEP:SetupDataTables()
	self:NetworkVar( "Float", 0, "Temperature" )

	self:NetworkVar( "Bool", 0, "IsMining" )
	self:NetworkVar( "Bool", 1, "IsOverheated" )

	self:NetworkVar( "Float" , 1, "NextIdle" )
end

function SWEP:Initialize()
	self:SetWeaponHoldType( "smg" )
	self:SetNextIdle( 0 )

	self:SetIsMining( false )
	self:SetIsOverheated( false )

	self.MiningSound = CreateSound( self, "craphead_scripts/ch_mining/weapons/jackhammer_loop.wav" )
	self.MiningSound:SetSoundLevel( MUTINY_Mining.Config.WeaponSoundLevel )

    return true
end

function SWEP:Deploy()
	local cur_time = CurTime()
	local ply = self:GetOwner()

	self:SendWeaponAnim( ACT_VM_DRAW )
	self:SetNextIdle( cur_time + self:SequenceDuration() )

	self:SetTemperature( ply.MUTINY_Mining_JackhammerTemperature or 0 )

	self:SetNextPrimaryFire( cur_time + self:SequenceDuration() )
	self:SetNextSecondaryFire( cur_time + self:SequenceDuration() )

	return true
end

function SWEP:Holster( wep )
	if not IsFirstTimePredicted() then return end

	if self.MiningSound then
		self.MiningSound:Stop()
	end

	return true
end

function SWEP:PrimaryAttack()
	local ply = self:GetOwner()
	local trace = ply:GetEyeTrace()
	local target = trace.Entity
	local cur_time = CurTime()

	if self:GetIsOverheated() then
		return
	end

	self:SetIsMining( true )
	self:SetTemperature( self:GetTemperature() + MUTINY_Mining.Config.IncreaseTemperaturePerHit )

	ply.MUTINY_Mining_JackhammerTemperature = self:GetTemperature()

    if CLIENT then return end

	self:SetNextPrimaryFire( cur_time + 1 )
	self:SetNextSecondaryFire( cur_time + 1 )

	self:SendWeaponAnim( ACT_VM_PRIMARYATTACK )

	self.MiningSound:Play()

	if not IsValid( self ) or not IsValid( ply ) then
		return
	end

	if MUTINY_Mining.IsMinableSurface( trace ) then
		if trace.HitPos:DistToSqr( ply:GetShootPos() ) > MUTINY_Mining.Config.DistanceToRockMining then
			return
		end
		MUTINY_Mining.MineWall( ply )
	elseif IsValid( target ) then
		if target:GetClass() == "mutiny_mining_rock" then
			if not target:GetIsDead() then
				MUTINY_Mining.MineWall( ply )
			end
		elseif target:IsPlayer() or target:IsNPC() then
			self:EmitSound( "physics/flesh/flesh_impact_hard" .. math.random( 1, 6 ) .. ".wav" )
			target:TakeDamage( math.random( 2, 4 ), ply, self )
		elseif target:GetClass() == "func_breakable_surf" then
			target:Fire( "Shatter" )
		end
	end
end

function SWEP:SecondaryAttack()
	return false
end

function SWEP:Think()
	local ply = self:GetOwner()

	if self:GetNextIdle() ~= 0 and self:GetNextIdle() < CurTime() then
		self:SendWeaponAnim( ACT_VM_IDLE )
		self:SetNextIdle( 0 )
	end

	if CLIENT then
		local temp = self:GetTemperature()
		if temp ~= (self._lastTemp or -1) then
			self._lastTemp = temp
			local vm = ply:GetViewModel()
			if IsValid(vm) then
				vm:SetPoseParameter( "arrow", temp )
				vm:InvalidateBoneCache()
			end
		end
	end

	if self:GetTemperature() >= 100 and not self:GetIsOverheated() then
		self:SendWeaponAnim( ACT_VM_IDLE )
		self:SetNextIdle( 0 )

		self:SetIsMining( false )
		self:SetIsOverheated( true )

		if self.MiningSound then
			self.MiningSound:Stop()
		end
	end

	if self:GetIsMining() then
		if not ply:KeyDown( IN_ATTACK ) then
			self:SendWeaponAnim( ACT_VM_IDLE )
			self:SetIsMining( false )

			if self.MiningSound then
				self.MiningSound:Stop()
			end
		end
	else
		self:SetTemperature( math.Clamp( self:GetTemperature() - ( ply.MUTINY_Mining_JackhammerCooling or 0 ), 0, 100 ) )

		ply.MUTINY_Mining_JackhammerTemperature = self:GetTemperature()

		if self:GetTemperature() <= MUTINY_Mining.Config.RegainAfterOverheatingTemperature then
			self:SetIsOverheated( false )
		end

		self:NextThink( CurTime() + 2 )
		return true
	end
end

function SWEP:DoDrawCrosshair( x, y )
	local size = 16

	surface.SetDrawColor( color_white )
	surface.SetMaterial( MUTINY_Mining.Materials.CrosshairIcon )
	surface.DrawTexturedRect( x - 8, y - 8, size, size )
	return true
end
