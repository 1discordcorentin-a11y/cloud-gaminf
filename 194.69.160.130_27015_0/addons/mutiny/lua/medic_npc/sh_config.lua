-- oink.industries
-- lua source: addons/mutiny/lua/medic_npc/sh_config.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

MedicNPC = MedicNPC || {};
MedicNPC.Config = MedicNPC.Config || {};
MedicNPC.Config.Sound = MedicNPC.Config.Sound || {};
MedicNPC.Config.Menu = MedicNPC.Config.Menu || {};
MedicNPC.Config.Lang = MedicNPC.Config.Lang || {};

MedicNPC.Config.Model = "models/Kleiner.mdl";

MedicNPC.Config.MaxHealth = 100;
MedicNPC.Config.MaxArmour = 10;

MedicNPC.Config.HealthIncrement = 5;
MedicNPC.Config.ArmourIncrement = 1;

MedicNPC.Config.HealthCost = 500;
MedicNPC.Config.ArmourCost = 8000;

MedicNPC.Config.Sound.CantAfford = {
	"vo/k_lab/kl_fiddlesticks.wav",
	"vo/k_lab/kl_ohdear.wav"
};

MedicNPC.Config.Sound.LowHealth = {
	"vo/k_lab/kl_mygoodness01.wav"
};

MedicNPC.Config.Sound.NPCBuySound = {
	"vo/k_lab/kl_excellent.wav",
	"vo/k_lab/kl_diditwork.wav",
	"vo/k_lab/kl_fewmoments01.wav"
};

MedicNPC.Config.Sound.NPCBuySoundChance = 0.5;

MedicNPC.Config.Sound.HealthBought = {
	"items/smallmedkit1.wav"
};

MedicNPC.Config.Sound.ArmourBought = {
	"items/battery_pickup.wav"
};

MedicNPC.Config.Menu.EnableBlur = true;

MedicNPC.Config.Menu.MainBG = Color( 45, 45, 45, 255 );
MedicNPC.Config.Menu.TitleBG = Color( 20, 20, 20, 120 );
MedicNPC.Config.Menu.MainOutline = Color( 255, 255, 255, 7 );

MedicNPC.Config.Menu.HealthBG = Color( 150, 50, 50, 100 );
MedicNPC.Config.Menu.ArmourBG = Color( 50, 60, 150, 100 );
MedicNPC.Config.Menu.HealthOutline = Color( 0, 0, 0, 120 );
MedicNPC.Config.Menu.ArmourOutline = Color( 0, 0, 0, 120 );
MedicNPC.Config.Menu.HealthSliderBG = Color( 10, 10, 10, 110 );
MedicNPC.Config.Menu.ArmourSliderBG = Color( 10, 10, 10, 110 );
MedicNPC.Config.Menu.HealthNotches = Color( 255, 255, 255, 120 );
MedicNPC.Config.Menu.ArmourNotches = Color( 255, 255, 255, 120 );
MedicNPC.Config.Menu.HealthSliderOutline = Color( 0, 0, 0, 85 );
MedicNPC.Config.Menu.ArmourSliderOutline = Color( 0, 0, 0, 85 );
MedicNPC.Config.Menu.HealthButton = Color( 10, 10, 10, 140 );
MedicNPC.Config.Menu.ArmourButton = Color( 10, 10, 10, 140 );
MedicNPC.Config.Menu.HealthButtonOutline = Color( 0, 0, 0, 60 );
MedicNPC.Config.Menu.ArmourButtonOutline = Color( 0, 0, 0, 60 );
MedicNPC.Config.Menu.TitleColor = Color( 255, 255, 255, 190 );
MedicNPC.Config.Menu.TextColor = Color( 255, 255, 255, 180 );

MedicNPC.Config.DonatorHealths = {
	[150] = function( ply )
		local ranks = {
			"vip",
		}
		return table.HasValue( ranks, ply:GetUserGroup() )
	end,
	[200] = function( ply )
		local ranks = {
			"elitevip",
		}
		return table.HasValue( ranks, ply:GetUserGroup() ) or ply:IsAdmin()
	end,
}

MedicNPC.Config.DonatorArmours = {
	[150] = function( ply )
		local ranks = {
			"vip",
		}
		return table.HasValue( ranks, ply:GetUserGroup() )
	end,
	[200] = function( ply )
		local ranks = {
			"elitevip",
		}
		return table.HasValue( ranks, ply:GetUserGroup() ) or ply:IsAdmin()
	end,
}

MedicNPC.Config.Lang["3D2D_Title"] = "Medic NPC";
MedicNPC.Config.Lang["Menu_Title"] = "Medic NPC";
MedicNPC.Config.Lang["Health"] = "Health";
MedicNPC.Config.Lang["Armour"] = "Armour";
MedicNPC.Config.Lang["Purchase"] = "Purchase";

MedicNPC.Config.Lang["Bought_Health"] = "You bought %s health for %s!";
MedicNPC.Config.Lang["Bought_Armour"] = "You bought %s armour for %s!";
MedicNPC.Config.Lang["Cant_Afford"] = "You cannot afford this!";

MedicNPC.Config.Lang["Must_Be_Superadmin"] = "You must be superadmin to do that!";
MedicNPC.Config.Lang["Must_Be_Admin"] = "You must be admin to do that!";
MedicNPC.Config.Lang["Must_Be_Looking_At_NPC"] = "You must be looking at a medic NPC!";

MedicNPC.Config.Lang["Successfully_Saved"] = "NPC successfully saved!";
MedicNPC.Config.Lang["Successfully_Removed"] = "NPC successfully removed!";
MedicNPC.Config.Lang["Successfully_Reloaded"] = "NPC successfully reloaded!";

