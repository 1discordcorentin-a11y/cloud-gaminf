-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_sh_detector/shared.lua
SWEP.Category = "SH Weapons"
SWEP.Spawnable = true
SWEP.UseHands = true
SWEP.HoldType = "slam"
SWEP.Slot = 5

SWEP.ViewModel = "models/weapons/cstrike/c_knife_t.mdl"
SWEP.ViewModelFOV = 50
SWEP.WorldModel = "models/weapons/w_c4.mdl"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Ammo = "none"
SWEP.Primary.Automatic = false

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Automatic = false

SWEP.EntitiesToDetect = {
	["sprinter_bronze_printer"] = true,
	["sprinter_diamond_printer"] = true,
	["bricks_server_gangprinter"] = true,
	["sprinter_mint_printer"] = true,
	["sprinter_obsidian_printer"] = true,
	["sprinter_platinum_printer"] = true,
	["sprinter_plutonium_printer"] = true,
	["sprinter_rack"] = true,
	["sprinter_silver_printer"] = true,
	["zgo2_lamp"] = true,
	["zgo2_generator"] = true,
	["zmlab2_machine_filler"] = true,
	["zmlab2_machine_filter"] = true,
	["zmlab2_machine_frezzer"] = true,
	["zmlab2_machine_ventilation"] = true,
	["cocaine_stove"] = true,
	["cocaine_extractor"] = true,
	["cocaine_drying_rack"] = true,
}

SWEP.DetectRange = 3000

SWEP.RefreshRate = 0.25

SWEP.PlaySounds = true

SWEP.UseBattery = true

SWEP.BatteryLength = 120

SWEP.BatteryRegenRate = 0.5

SWEP.DrawPulseCircle = true

SWEP.DrawDistance = true

SWEP.PlayBeepSound = true

SWEP.BeepSoundInfo = {
	snd = Sound("npc/turret_floor/ping.wav"),
	pitch = 100,
	volume = 1
}

SWEP.EmitLight = true

SWEP.LightIntensity = 1

SWEP.LightDistance = 1

function SWEP:Initialize()
	self:SetDeploySpeed(1)
	self:SetHoldType("slam")
	self:SetBattery(self.BatteryLength)

	if (SERVER) then
		hook.Add("Think", self, function(self)
			if (IsValid(self)) then
				self:RegenBatteryThink()
			end
		end)
	else
		self:BaseInitialize()
	end
end

function SWEP:SetupDataTables()
	self:NetworkVar("Float", 0, "Battery")
end

function SWEP:OnRemove()
	if (CLIENT) then
		if (IsValid(self.m_DetectorPanel)) then
			self.m_DetectorPanel:Remove()
			self.m_DetectorPanel = nil
		end

		self:BaseOnRemove()
	else
		hook.Remove("Think", self)
	end
end

function SWEP:Deploy()
	if (self.PlaySounds and SERVER) then
		self.Owner:EmitSound("items/nvg_on.wav")
	end
	if CLIENT then

        self.VElements = table.FullCopy(self.VElements)
        self.WElements = table.FullCopy(self.WElements)
        self.ViewModelBoneMods = table.FullCopy(self.ViewModelBoneMods)

        self.CreatedModels = {}

        self:CreateModels(self.VElements)
        self:CreateModels(self.WElements)

        if IsValid(self.Owner) then
            local vm = self.Owner:GetViewModel()
            if IsValid(vm) then
                self:ResetBonePositions(vm)

                if (self.ShowViewModel == nil or self.ShowViewModel) then
                    vm:SetColor(Color(255, 255, 255, 255))
                else

                    vm:SetColor(Color(255, 255, 255, 1))

                    vm:SetMaterial("Debug/hsv")
                end
            end
        end

    end
end

function SWEP:Holster()
	if (self.PlaySounds and SERVER) then
		self.Owner:EmitSound("items/nvg_off.wav")
	end

	return self.BaseClass.Holster(self)
end

function SWEP:PrimaryAttack()
end

function SWEP:SecondaryAttack()
end

function SWEP:OutOfBattery()
	return self.UseBattery and self:GetBattery() <= 0
end
