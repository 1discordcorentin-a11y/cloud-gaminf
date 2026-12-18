-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_ccslector/shared.lua

if SERVER then
    AddCSLuaFile("cl_init.lua")
    AddCSLuaFile("shared.lua")
 end

 SWEP.PrintName = "Model Selector"
 SWEP.Author = "Harry"
 SWEP.Instructions = "Left click to open the model selection screen"
 SWEP.Contact = ""
 SWEP.Purpose = ""

 SWEP.WorldModel = ""
 SWEP.ViewModelFOV = 62
 SWEP.ViewModelFlip = false
 SWEP.AnimPrefix = "rpg"

 SWEP.UseHands = true
 SWEP.Spawnable = true
 SWEP.AdminOnly = true
 SWEP.Category = "Harry"
 SWEP.Sound = "doors/door_latch3.wav"

 SWEP.Primary.Delay = 0.3
 SWEP.Primary.ClipSize = -1
 SWEP.Primary.DefaultClip = 0
 SWEP.Primary.Automatic = false
 SWEP.Primary.Ammo = ""

 SWEP.Secondary.Delay = 0.3
 SWEP.Secondary.ClipSize = -1
 SWEP.Secondary.DefaultClip = 0
 SWEP.Secondary.Automatic = false
 SWEP.Secondary.Ammo = ""

 acceptableModels = {
    "models/player/alyx.mdl",
    "models/player/barney.mdl",
    "models/player/p2_chell.mdl",
    "models/player/eli.mdl",
    "models/player/gman_high.mdl",
    "models/player/kleiner.mdl",
    "models/player/monk.mdl",
    "models/player/mossman.mdl",
    "models/player/mossman_arctic.mdl",
    "models/player/odessa.mdl",
    "models/player/magnusson.mdl",
    "models/player/corpse1.mdl",
    "models/player/skeleton.mdl",
    "models/player/charple.mdl",
    "models/player/arctic.mdl",
    "models/player/hostage/hostage_04.mdl",
    "models/player/guerilla.mdl",
    "models/player/leet.mdl",
    "models/player/phoenix.mdl",
    "models/player/group01/cookies114.mdl",
    "models/player/soldier_stripped.mdl",
    "models/player/zombie_classic.mdl",
    "models/player/zombie_fast.mdl",
    "models/player/zombie_soldier.mdl",
    "models/player/charple01.mdl",
    "models/player/charple02.mdl",
    "models/player/charple03.mdl",
    "models/player/charple04.mdl",
    "models/player/hostage/hostage_01.mdl",
    "models/player/hostage/hostage_02.mdl",
    "models/player/hostage/hostage_03.mdl",
    "models/player/group01/male_01.mdl",
    "models/player/group01/male_02.mdl",
    "models/player/group01/male_03.mdl",
    "models/player/group01/male_04.mdl",
    "models/player/group01/male_05.mdl",
    "models/player/group01/male_06.mdl",
    "models/player/group01/male_07.mdl",
    "models/player/group01/male_08.mdl",
    "models/player/group01/male_09.mdl",
    "models/player/group01/female_01.mdl",
    "models/player/group01/female_02.mdl",
    "models/player/group01/female_03.mdl",
    "models/player/group01/female_04.mdl",
    "models/player/group01/female_05.mdl",
    "models/player/group01/female_06.mdl",
    "models/player/group03/male_01.mdl",
    "models/player/group03/male_02.mdl",
    "models/player/group03/male_03.mdl",
    "models/player/group03/male_04.mdl",
    "models/player/group03/male_05.mdl",
    "models/player/group03/male_06.mdl",
    "models/player/group03/male_07.mdl",
    "models/player/group03/male_08.mdl",
    "models/player/group03/male_09.mdl",
    "models/player/group03/female_01.mdl",
    "models/player/group03/female_02.mdl",
    "models/player/group03/female_03.mdl",
    "models/player/group03/female_04.mdl",
    "models/player/group03/female_05.mdl",
    "models/player/group03/female_06.mdl",
 }

 function SWEP:Initialize()
    self:SetHoldType("normal")
 end

 function SWEP:PreDrawViewModel()
    return true
 end

 function SWEP:DrawWorldModel()
 end

 function SWEP:PrimaryAttack()
    if SERVER then
       net.Start("OpenModelSelectorMenu")
          net.WriteEntity(self.Owner)
       net.Send(self.Owner)
    end
 end

