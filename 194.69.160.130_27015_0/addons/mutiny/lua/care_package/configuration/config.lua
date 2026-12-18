-- oink.industries
-- lua source: addons/mutiny/lua/care_package/configuration/config.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

CarePackage.Config = CarePackage.Config or {}

CarePackage.Config.PlaneHeight = 3500

CarePackage.Config.PlaneSpeed = 650

CarePackage.Config.DropTime = 8

CarePackage.Config.KillOnImpact = true

CarePackage.Config.KillTickDelay = 0.1

CarePackage.Config.OpenTime = 10

CarePackage.Config.DespawnTime = 300

CarePackage.Config.DespawnTimeOpened = 60

CarePackage.Config.ItemsPerDrop = 3

CarePackage.Config.CommencingSeconds = 30

CarePackage.Config.SpawnTime = {
	PlayerBased = {

		Enabled = true,

		CapAt = 1
	},

	Min = 60,

	Max = 55
}

CarePackage.Config.Indicator = {

	Enabled = true,

	Radius = 10000,

	Color = ColorAlpha(XeninUI.Theme.Red, 150)
}

CarePackage.Config.OnetimeSkinLoot = false

CarePackage.Config.Model = "models/sterling/carepackage_crate.mdl"

CarePackage.Config.PlaneModel = "models/xqm/jetbody3_s5.mdl"

CarePackage.Config.PlaneAnimation  = false

CarePackage.Config.AngleAdjustment = Angle(0, 0, 0)

CarePackage.Config.SoundPath = "xenin/carepackage/plane.wav"

CarePackage.Config.SoundVolume = 1

CarePackage.Config.LootedMat = Material("xenin/carepackage/looted_english.png", "smooth")

CarePackage.Config.SmokeColor = Color(230, 58, 64)

CarePackage.Config.ThemeColor = Color(201, 176, 15)

CarePackage.Config.ThemeText = "{yellow MUTINY Airdrop |} "

CarePackage.Config.DefaultItemColor = Color(125, 125, 125)

CarePackage.Config.Language = "English"

CarePackage.Config.IsAdmin = function(ply)
	return ply:GetUserGroup() == "superadmin"
end

