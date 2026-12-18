-- oink.industries
-- lua source: addons/mutiny/lua/weapons/mutiny_mining_pickaxe/shared.lua
if SERVER then
	SWEP.Weight				= 5
	SWEP.AutoSwitchTo		= true
	SWEP.AutoSwitchFrom		= true
	AddCSLuaFile( "shared.lua" )
end

if CLIENT then
	SWEP.PrintName			= "MUTINY Pickaxe"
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
SWEP.Instructions 			= "Left Click: Mine walls, Right Click: Swing, Reload: Flex pickaxe"
SWEP.Category 				= "MUTINY Mining"

SWEP.UseHands				= true
SWEP.ViewModelFOV			= 85

SWEP.ViewModel 				= "models/craphead_scripts/mining/craphead_c_miningpickaxe.mdl"
SWEP.WorldModel				= "models/craphead_scripts/mining/craphead_w_miningpickaxe.mdl"

SWEP.Spawnable				= true
SWEP.AdminSpawnable			= true

SWEP.Primary.Range			= 120
SWEP.Primary.Recoil			= 4.6
SWEP.Primary.Damage			= 100
SWEP.Primary.Cone			= 0.005
SWEP.Primary.NumShots		= 1

SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= -1
SWEP.Primary.Automatic		= false
SWEP.Primary.Ammo			= "none"

SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= false
SWEP.Secondary.Ammo			= "none"

function SWEP:SetupDataTables()
	self:NetworkVar( "Float", 0, "NextIdle" )
end

function SWEP:Initialize()
	self:SetWeaponHoldType( "pistol" )

	self:SetNextIdle( 0 )

	self.SwingSound = CreateSound( self, "weapons/iceaxe/iceaxe_swing1.wav" )
	self.SwingSound:SetSoundLevel( MUTINY_Mining.Config.WeaponSoundLevel )

	self.HitSound = CreateSound( self, "physics/metal/metal_computer_impact_bullet2.wav" )
	self.HitSound:SetSoundLevel( MUTINY_Mining.Config.WeaponSoundLevel )

    return true
end

function SWEP:Deploy()
	local ply = self:GetOwner()
	local cur_time = CurTime()

	self:SendWeaponAnim( ACT_VM_DRAW )
	self:SetNextIdle( cur_time + self:SequenceDuration() )

	self:SetNextPrimaryFire( cur_time + self:SequenceDuration() )
	self:SetNextSecondaryFire( cur_time + self:SequenceDuration() )

	local skin = 0

	if ply and ply.MUTINY_Mining_Experience then
		if ply:MUTINY_Mining_GetLevel() >= MUTINY_Mining.Config.PickaxeSkinLevels[ "Diamond" ] then
			ply.MUTINY_Mining_PickaxeSkin = "Diamond"
			skin = 2
		elseif ply:MUTINY_Mining_GetLevel() >= MUTINY_Mining.Config.PickaxeSkinLevels[ "Gold" ] then
			ply.MUTINY_Mining_PickaxeSkin = "Gold"
			skin = 1
		end
	end

	local vm = ply:GetViewModel()
	vm:SetSkin( skin )
	self:SetSkin( skin )

	return true
end

function SWEP:Holster( wep )
	if not IsFirstTimePredicted() then return end

	if self.SwingSound then
		self.SwingSound:Stop()
	end
	if self.HitSound then
		self.HitSound:Stop()
	end

	return true
end

function SWEP:PrimaryAttack()
	local ply = self:GetOwner()
	local cur_time = CurTime()

	if CLIENT then return end

	if ply.MUTINY_Mining_MinigameActive then return end

	if not MUTINY_Mining.IsInMiningZone( ply:GetPos() ) then
		ply:ChatPrint(MutinyChat.Format("Mining",  "You must be inside the mining zone to mine!" ))
		return
	end

	local trace = ply:GetEyeTrace()

	self:SetNextPrimaryFire( cur_time + 1 )
	self:SetNextSecondaryFire( cur_time + 1 )

	self:SendWeaponAnim( ACT_VM_PRIMARYATTACK_1 )
	self:SetNextIdle( cur_time + self:SequenceDuration() )
	if self.SwingSound then self.SwingSound:Stop() end
	self.SwingSound:Play()

	if MUTINY_Mining.IsMinableSurface( trace ) then
		if trace.HitPos:DistToSqr( ply:GetShootPos() ) > MUTINY_Mining.Config.DistanceToRockMining then
			return
		end
		if self.HitSound then self.HitSound:Stop() end
		self.HitSound:Play()
		MUTINY_Mining.StartMinigame( ply )
	elseif IsValid( trace.Entity ) then
		local target = trace.Entity
		if target:GetClass() == "mutiny_mining_rock" then
			if not target:GetIsDead() then
				if self.HitSound then self.HitSound:Stop() end
				self.HitSound:Play()
				MUTINY_Mining.StartMinigame( ply )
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
	local ply = self:GetOwner()
	local cur_time = CurTime()

	if CLIENT then return end

	self:SetNextPrimaryFire( cur_time + 1.5 )
	self:SetNextSecondaryFire( cur_time + 3 )

	self:SendWeaponAnim( ACT_VM_SECONDARYATTACK )
	self:SetNextIdle( CurTime() + self:SequenceDuration() )
end

function SWEP:Reload()
	local ply = self:GetOwner()
	local cur_time = CurTime()

	if CLIENT then return end

	self:SetNextPrimaryFire( cur_time + 1.5 )
	self:SetNextSecondaryFire( cur_time + 3 )

	if ( self.CurDelay or 0 ) > cur_time then
		return
	end

	self.CurDelay = cur_time + 5

	self:SendWeaponAnim( ACT_VM_RELEASE )
end

function SWEP:Think()
	if self:GetNextIdle() ~= 0 and self:GetNextIdle() < CurTime() then
		self:SendWeaponAnim( ACT_VM_FIDGET )
		self:SetNextIdle( 0 )

		if self.SwingSound then
			self.SwingSound:Stop()
		end
		if self.HitSound then
			self.HitSound:Stop()
		end
	end
end

function SWEP:DoDrawCrosshair( x, y )
	local size = 16

	surface.SetDrawColor( color_white )
	surface.SetMaterial( MUTINY_Mining.Materials.CrosshairIcon )
	surface.DrawTexturedRect( x - 8, y - 8, size, size )
	return true
end

