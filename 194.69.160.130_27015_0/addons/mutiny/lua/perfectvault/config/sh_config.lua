-- oink.industries
-- lua source: addons/mutiny/lua/perfectvault/config/sh_config.lua

perfectVault.Config.PrefixColor = Color(155, 0, 0)
perfectVault.Config.Prefix = "[MUTINY Vault]"

perfectVault.Config.Font = "Calibri"

perfectVault.Config.AccessGroups = {}
perfectVault.Config.AccessGroups["superadmin"] = true

perfectVault.Config.ButtonToThrowBag = 17

perfectVault.Config.ButtonToThrowBagString = "G"

perfectVault.Config.MaxBagCarry = 6

perfectVault.Config.MoneybagWalkSpeed = 120
perfectVault.Config.MoneybagRunSpeed = 200

perfectVault.Config.DropBagsOnDeath = true

perfectVault.Config.DermaLevelMin = 0.05
perfectVault.Config.DermaLevelMax = 0.2

perfectVault.Config.DermaBarSpeed = 1.5

perfectVault.Config.DermaSounds = true

perfectVault.Config.DermaSoundsDir = "plats/hall_elev_door.wav"

perfectVault.Config.AlarmSound = "ambient/alarms/alarm1.wav"

perfectVault.Config.ButtonToMaskOn = 18

perfectVault.Config.ButtonToMaskOnString = "H"

perfectVault.Config.ButtonToMaskDrop = 20

perfectVault.Config.ButtonToMaskDropString = "J"

perfectVault.Config.LoseMaskOnDeath = true

perfectVault.Config.HalloweenModels = true

perfectVault.Config.AllowAnyoneToRob = true

hook.Add("loadCustomDarkRPItems", "pvault_load_jobs", function()

    perfectVault.Config.Government = {}
    perfectVault.Config.Government[TEAM_POLICE] = true
    perfectVault.Config.Government[TEAM_CHIEF] = true
    perfectVault.Config.Government[TEAM_SWATM] = true
    perfectVault.Config.Government[TEAM_SWATS] = true
    perfectVault.Config.Government[TEAM_MAYORB] = true
    perfectVault.Config.Government[TEAM_SWATL] = true
    perfectVault.Config.Government[TEAM_JEDI] = true
    perfectVault.Config.Government[TEAM_OFFICER] = true
    perfectVault.Config.Government[TEAM_SWAT] = true
    perfectVault.Config.Government[TEAM_JUG] = true
    perfectVault.Config.Government[TEAM_MAYOR] = true
    perfectVault.Config.Government[TEAM_TSF_B] = true
    perfectVault.Config.Government[TEAM_TSF_C] = true
    perfectVault.Config.Government[TEAM_TSF_O] = true
    perfectVault.Config.Government[TEAM_BANKER] = true
    perfectVault.Config.Government[TEAM_BANKGUARD] = true

    perfectVault.Config.Criminals = {}

end)
