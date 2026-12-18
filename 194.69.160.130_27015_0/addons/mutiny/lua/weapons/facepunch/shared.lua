-- oink.industries
-- lua source: addons/mutiny/lua/weapons/facepunch/shared.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local FrameTime = FrameTime
local Lerp = Lerp

local PlyIsPlayer = EntMeta.IsPlayer
local PlyGetNWFloat = EntMeta.GetNWFloat
local PlySetNWFloat = EntMeta.SetNWFloat
local PlyKeyDown = PlyMeta.KeyDown
local PlyGetViewModel = PlyMeta.GetViewModel
local PlyLookupBone = PlyMeta.LookupBone
local PlyManipulateBoneAngles = PlyMeta.ManipulateBoneAngles
local PlyViewPunch = PlyMeta.ViewPunch

if CLIENT then
SWEP.DrawWeaponInfoBox	= false
SWEP.BounceWeaponIcon = false
end
SWEP.Base = "leafy_base"

SWEP.AdminSpawnable = true

SWEP.AutoSwitchTo = false
SWEP.Slot = 4
SWEP.PrintName = "Facepunch"
SWEP.Spawnable = true
SWEP.AutoSwitchFrom = false
SWEP.Weight = 5
SWEP.DrawCrosshair = false
SWEP.CustomCrosshair = false
SWEP.CrossColor = Color( 0, 255, 0, 150 )
SWEP.Category = "Handies"
SWEP.SlotPos = 2
SWEP.DrawAmmo = false
SWEP.Instructions = "Left click to punch youself in the face!"
SWEP.HoldType = "normal"
SWEP.ViewModelFOV = 113
SWEP.ViewModelFlip = false
SWEP.ViewModel = "models/weapons/c_smg1.mdl"
SWEP.WorldModel = "models/weapons/c_pistol.mdl"
SWEP.UseHands = true
SWEP.ShowViewModel = false
SWEP.ShowWorldModel = false
SWEP.LaserSight = 0
SWEP.Dissolve = 1

SWEP.IronsightTime = 0.1
SWEP.DisableMuzzle = 1
SWEP.ViewModelBoneMods = {
	["ValveBiped.base"] = { scale = Vector(0.009, 0.009, 0.009), pos = Vector(0, 0, 0), angle = Angle(0, 0, 0) },
	["ValveBiped.Bip01_R_UpperArm"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(3.332, -25.556, -10) },
	["ValveBiped.Bip01_R_Forearm"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(5.556, -1.111, 87.777) },
	["ValveBiped.Bip01_L_UpperArm"] = { scale = Vector(1, 1, 1), pos = Vector(-30, -30, -30), angle = Angle(0, 0, 0) },
	["ValveBiped.Bip01"] = { scale = Vector(0.009, 0.009, 0.009), pos = Vector(0, 0, 0), angle = Angle(0, 0, 0) },
	["ValveBiped.Bip01_R_Hand"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(23.333, -25.556, -21.112) },
	["ValveBiped.Bip01_R_Finger1"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(-25, -60, 0) },
	["ValveBiped.Bip01_R_Finger11"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(0, -60, 0) },
	["ValveBiped.Bip01_R_Finger12"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(0, 25, 0) },
}

SWEP.IronSightsPos = Vector(-0, -7, 1.629)
SWEP.IronSightsAng = Vector(-1, 0, 0)

SWEP.PrimarySound = Sound("weapons/ar1/ar1_dist2.wav")

SWEP.Primary.Damage = 20
SWEP.Primary.TakeAmmo = 1
SWEP.Primary.ClipSize = -1
SWEP.Primary.Ammo = "ar2"
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Spread = 15
SWEP.Primary.Cone = 0.3
SWEP.IronCone = 0.1
SWEP.DefaultCone = 0.3
SWEP.Primary.NumberofShots = 1
SWEP.Primary.Automatic = false
SWEP.Primary.Recoil = 1.2
SWEP.Primary.Delay = 0.1
SWEP.Primary.Force = 3
SWEP.Tracer = 10
SWEP.CustomTracerName = "blu_pulse_tracer"
SWEP.ShotEffect = "blupulse_light"

SWEP.IronFOV = 70

local FP_BONES = {
	{ "ValveBiped.Bip01_R_UpperArm", 20, -70, -35 },
	{ "ValveBiped.Bip01_R_Forearm", 0, -110, 0 },
	{ "ValveBiped.Bip01_R_Hand", 20, 20, 90 },
	{ "ValveBiped.Bip01_Head1", 0, -40, 0 },
	{ "ValveBiped.Bip01_R_Finger1", 20, -40, 0 },
	{ "ValveBiped.Bip01_R_Finger2", 8, -40, -25 },
	{ "ValveBiped.Bip01_R_Finger21", 20, -90, 0 },
	{ "ValveBiped.Bip01_R_Finger22", 20, -90, 0 },
	{ "ValveBiped.Bip01_R_Finger3", 0, -30, 0 },
	{ "ValveBiped.Bip01_R_Finger4", -10, -40, 0 },
	{ "ValveBiped.Bip01_R_Finger11", 0, -70, 0 },
	{ "ValveBiped.Bip01_R_Finger31", 0, -70, 0 },
	{ "ValveBiped.Bip01_R_Finger41", 0, -70, 0 },
	{ "ValveBiped.Bip01_R_Finger12", 0, -70, 0 },
	{ "ValveBiped.Bip01_R_Finger32", 0, -70, 0 },
	{ "ValveBiped.Bip01_R_Finger42", 0, -70, 0 },
}

function SWEP:DoBones()
local FT = FrameTime()

local ply = self.Owner
local ang1 = ply:GetNWFloat("ang1")

	if IsValid(ply) then
		self.ViewModelBoneMods["ValveBiped.Bip01_R_Forearm"].angle = Angle(10, -50*ang1, 40)
		self.ViewModelBoneMods["ValveBiped.Bip01_R_Forearm"].pos = Vector(1 , -0 +(0*ang1), 0)
		self.ViewModelBoneMods["ValveBiped.Bip01_R_UpperArm"].angle = Angle(0, -65*ang1, 0)
		self.ViewModelBoneMods["ValveBiped.Bip01_R_UpperArm"].pos = Vector(-8 , -16 +(15*ang1), -4)
		self.ViewModelBoneMods["ValveBiped.Bip01_R_Hand"].angle = Angle(15, -1*ang1, 15)
		self.ViewModelBoneMods["ValveBiped.Bip01_R_Finger1"].angle = Angle(-25, -60*ang1, 0)
		self.ViewModelBoneMods["ValveBiped.Bip01_R_Finger11"].angle = Angle(0, -60*ang1, 0)
		self.ViewModelBoneMods["ValveBiped.Bip01_R_Finger12"].angle = Angle(0, 25*ang1, 0)
	end
end

function SWEP:SecondThink()

local ply = self.Owner
if not IsValid(ply) then return end

local FT = FrameTime()
local ang1 = ply:GetNWFloat("ang1")

local target = ply:KeyDown(IN_ATTACK) and 1 or 0
local new = Lerp(FT*34, ang1, target)
if math.abs(target - new) < 0.005 then new = target end

if new == self._lastAng1 then return end
self._lastAng1 = new

ply:SetNWFloat("ang1", new)

	if SERVER then
		local ids = self._boneIDs
		if not ids or self._boneModel ~= ply:GetModel() then
			ids = {}
			for i = 1, #FP_BONES do
				ids[i] = ply:LookupBone(FP_BONES[i][1])
			end
			self._boneIDs = ids
			self._boneModel = ply:GetModel()
		end

		for i = 1, #FP_BONES do
			local bone = ids[i]
			if bone then
				local b = FP_BONES[i]
				ply:ManipulateBoneAngles( bone, Angle(b[2]*new, b[3]*new, b[4]*new) )
			end
		end
	end

end

function SWEP:Holster()
local ply = self.Owner
	if IsValid(ply) then

	if SERVER then
		self.ViewModelBoneMods["ValveBiped.Bip01_R_UpperArm"].angle = Angle(0, 0, 0)
		self.ViewModelBoneMods["ValveBiped.Bip01_L_UpperArm"].angle = Angle(0, 0, 0)

		self._lastAng1 = nil
		self:ResetPose(ply)
	end
	end

	if CLIENT and IsValid(self.Owner) and self.Owner:IsPlayer() then
		local vm = self.Owner:GetViewModel()
		if IsValid(vm) then
			self:ResetBonePositions(vm)
		end
	end

return true
end

function SWEP:PrimaryAttack()
self.Owner:ViewPunch( Angle( 4, 0, 0 ) )
end

function SWEP:Reload()

end

function SWEP:SecondaryAttack()

end

function SWEP:QuadsHere()
end

SWEP.VElements = {
}
SWEP.WElements = {
}
