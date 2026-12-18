-- oink.industries
-- lua source: addons/mutiny/lua/weapons/bobs_shotty_base/shared.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs

local PlyIsPlayer = EntMeta.IsPlayer
local PlyAlive = EntMeta.Alive
local PlyIsNPC = EntMeta.IsNPC
local PlyGetViewModel = PlyMeta.GetViewModel
local PlySetFOV = PlyMeta.SetFOV
local PlyKeyDown = PlyMeta.KeyDown
local PlyKeyPressed = PlyMeta.KeyPressed
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local PlyGetAmmoCount = PlyMeta.GetAmmoCount
local PlyRemoveAmmo = PlyMeta.RemoveAmmo
local PlySetAnimation = PlyMeta.SetAnimation
local PlyUniqueID = PlyMeta.UniqueID
local EntGetClass = EntMeta.GetClass

SWEP.Category				= ""
SWEP.Author				= "Generic Default, Worshipper, Clavus, and Bob"
SWEP.Contact				= ""
SWEP.Purpose				= ""
SWEP.Instructions				= ""
SWEP.Base 				= "bobs_gun_base"
SWEP.MuzzleAttachment			= "1"
SWEP.ShellEjectAttachment			= "2"
SWEP.DrawCrosshair			= true
SWEP.ViewModelFOV			= 65
SWEP.ViewModelFlip			= true

SWEP.Spawnable				= false
SWEP.AdminSpawnable			= false

SWEP.Primary.Sound 			= Sound("")
SWEP.Primary.RPM				= 0
SWEP.Primary.ClipSize			= 0
SWEP.Primary.DefaultClip			= 0
SWEP.Primary.KickUp			= 0
SWEP.Primary.KickDown			= 0
SWEP.Primary.KickHorizontal			= 0
SWEP.Primary.Automatic			= true
SWEP.Primary.Ammo			= "none"
SWEP.Primary.Reloading			= false

SWEP.Secondary.Ammo			= ""
SWEP.Secondary.IronFOV			= 0

SWEP.data 				= {}
SWEP.data.ironsights			= 1

SWEP.IronSightsPos = Vector (2.4537, 1.0923, 0.2696)
SWEP.IronSightsAng = Vector (0.0186, -0.0547, 0)

SWEP.ShotgunReloading		= false
SWEP.ShotgunFinish		= 0.5
SWEP.ShellTime		= 0.35
SWEP.InsertingShell	=		false

SWEP.NextReload	=	0

function SWEP:Think()
	if not IsValid(self) then return end
	if not IsValid(self.Owner) then return end
	if not self.Owner:IsPlayer() then return end
	if self.Owner.NextReload == nil then self.Owner.NextReload = CurTime() + 1 end
	local timerName = "ShotgunReload_" ..  self.Owner:UniqueID()

	if (self.Owner:KeyPressed(IN_ATTACK)) and (self.Weapon:GetNextPrimaryFire() <= CurTime()) and (timer.Exists(timerName)) and not (self.Owner:KeyDown(IN_SPEED)) then
		if self:CanPrimaryAttack() then

			timer.Destroy(timerName)
			self:PrimaryAttack()

		end
	end

	if self.InsertingShell == true and self.Owner:Alive() then
		vm = self.Owner:GetViewModel()
		vm:ResetSequence(vm:LookupSequence("after_reload"))
		vm:SetPlaybackRate(.01)
		self.InsertingShell = false
	end

	self:IronSight()

end

function SWEP:Deploy()
	if not IsValid(self) then return end
	if not IsValid(self.Owner) then return end
	if not self.Owner:IsPlayer() then return end

	self:SetHoldType(self.HoldType)

	local timerName = "ShotgunReload_" ..  self.Owner:UniqueID()
	if (timer.Exists(timerName)) then
		timer.Destroy(timerName)
	end

	self.Weapon:SendWeaponAnim(ACT_VM_DRAW)

	self.Weapon:SetNextPrimaryFire(CurTime() + .25)
	self.Weapon:SetNextSecondaryFire(CurTime() + .25)
	self.ActionDelay = (CurTime() + .25)

	if (SERVER) then
		self:SetIronsights(false)
	end

	self.Owner.NextReload = CurTime() + 1

	return true
end

function SWEP:Reload()

	if not IsValid(self) then return end
	if not IsValid(self.Owner) then return end
	if not self.Owner:IsPlayer() then return end

	local maxcap = self.Primary.ClipSize
	local spaceavail = self.Weapon:Clip1()
	local shellz = (maxcap) - (spaceavail) + 1

	if (timer.Exists("ShotgunReload_" ..  self.Owner:UniqueID())) or self.Owner.NextReload > CurTime() or maxcap == spaceavail then return end

	if self.Owner:IsPlayer() then

		if self.Weapon:GetNextPrimaryFire() <= (CurTime()+2) then
			self.Weapon:SetNextPrimaryFire(CurTime() + 2)
		end
		self.Weapon:SendWeaponAnim(ACT_SHOTGUN_RELOAD_START)
		self.Owner:SetAnimation( PLAYER_RELOAD )

		self.Owner.NextReload = CurTime() + 1

		if (SERVER) then
			self.Owner:SetFOV( 0, 0.15 )
			self:SetIronsights(false)
		end

		if SERVER and self.Owner:Alive() then
			local timerName = "ShotgunReload_" ..  self.Owner:UniqueID()
			timer.Create(timerName,
			(self.ShellTime + .05),
			shellz,
			function() if not IsValid(self) then return end
			if IsValid(self.Owner) and IsValid(self.Weapon) then
				if self.Owner:Alive() then
					self:InsertShell()
				end
			end end)
		end

	elseif self.Owner:IsNPC() then
		self.Weapon:DefaultReload(ACT_VM_RELOAD)
	end

end

function SWEP:InsertShell()

	if not IsValid(self) then return end
	if not IsValid(self.Owner) then return end
	if not self.Owner:IsPlayer() then return end

	local timerName = "ShotgunReload_" ..  self.Owner:UniqueID()
	if self.Owner:Alive() then
		local curwep = self.Owner:GetActiveWeapon()
		if curwep:GetClass() != self.Gun then
			timer.Destroy(timerName)
		return end

		if (self.Weapon:Clip1() >= self.Primary.ClipSize or self.Owner:GetAmmoCount(self.Primary.Ammo) <= 0) then

			self.Weapon:SendWeaponAnim(ACT_SHOTGUN_RELOAD_FINISH)
			timer.Destroy(timerName)
		elseif (self.Weapon:Clip1() <= self.Primary.ClipSize and self.Owner:GetAmmoCount(self.Primary.Ammo) >= 0) then
			self.InsertingShell = true
			timer.Simple( .05, function() self:ShellAnimCaller() end)
			self.Owner:RemoveAmmo(1, self.Primary.Ammo, false)
			self.Weapon:SetClip1(self.Weapon:Clip1() + 1)
		end
	else
		timer.Destroy(timerName)
	end

end

function SWEP:ShellAnimCaller()
	self.Weapon:SendWeaponAnim(ACT_VM_RELOAD)
end

