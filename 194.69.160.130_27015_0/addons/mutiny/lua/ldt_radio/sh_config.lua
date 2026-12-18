-- oink.industries
-- lua source: addons/mutiny/lua/ldt_radio/sh_config.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

LDT_Radio = LDT_Radio or {}
LDT_Radio.Config = LDT_Radio.Config or {}

LDT_Radio.Config.DisableCommand = "disableradios"
LDT_Radio.Config.EnableCommand = "enableradios"

LDT_Radio.Config.Language = "en"

LDT_Radio.Config.AdminRanks = {
    ["superadmin"] = true,
    ["admin"] = true
}

LDT_Radio.Config.DisableParticles = false

LDT_Radio.Config.RadioMusicDistance = 250000

LDT_Radio.Config.DisableCarRadio = false

LDT_Radio.Config.TurnOffCarRadioOnVehicleLeave = false

LDT_Radio.Config.OpenCarRadioButton = KEY_T

LDT_Radio.Config.RadiosURL = "https://gist.githubusercontent.com/Lukyspore/eeb4d00d16b037c01241d0fba9e4994f/raw/c498ba0a8579d4b874c223ea257276e4a3364cf7/sh_radios.json"

LDT_Radio.Config.Red = Color(255, 63, 5)
LDT_Radio.Config.White = Color(255,255,255)
LDT_Radio.Config.Grey = Color(47, 54, 64)
LDT_Radio.Config.GreySecond = Color(53, 59, 72)
LDT_Radio.Config.GreyThird = Color(53, 59, 72,100)
LDT_Radio.Config.Yellow = Color(254, 211, 48)
LDT_Radio.Config.Blue = Color(0, 151, 230)

