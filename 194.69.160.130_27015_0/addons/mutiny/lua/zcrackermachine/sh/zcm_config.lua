-- oink.industries
-- lua source: addons/mutiny/lua/zcrackermachine/sh/zcm_config.lua
zcm = zcm or {}
zcm.f = zcm.f or {}
zcm.config = zcm.config or {}

zcm.config.Debug = false

zcm.config.Currency = "$"

zcm.config.SelectedLanguage = "en"

zcm.config.AdminRanks = {
    ["superadmin"] = true,
    ["owner"] = true
}

zcm.config.Jobs = {
    [TEAM_ZCM_FIREWORKMAKER] = true,
}

zcm.config.CPPI = true

zcm.config.Damageable = {
    ["zcm_palette"] = 50,
    ["zcm_box"] = 50,
    ["zcm_crackermachine"] = 150,
    ["zcm_paperroll"] = 25,
    ["zcm_blackpowder"] = 25,
    ["zcm_firecracker"] = 25,
}

zcm.config.Pallet = {

    Count = 36
}

zcm.config.CrackerMachine = {

    Paper_Cap = 400,

    BlackPowder_Cap = 200,

    PaperRoll_Cap = 25,

    Usage_BlackPowder = 25,

    Usage_Paper = 10,

    Upgrades = {

        Ranks = {

        },

        Count = 10,

        Cost = 20000,

        Cooldown = 120,

        AutoUpgrade_Count = 16,

        Paper_Cap_Upgrade = 25,

        BlackPowder_Cap_Upgrade = 25,
    },
}

zcm.config.BlackPowder = {

    Amount = 100,

    Damage = 0,
}

zcm.config.Paper = {

    Amount = 400,
}

zcm.config.FireCracker = {

    CrackerCount = 15,
}

zcm.config.NPC = {

    Model = "models/odessa.mdl",

    Capabilities = true,

    MaxBuyRate = 115,
    MinBuyRate = 75,

    RefreshRate = 600,

    SellPrice = {
        ["Default"] =  26500,
        ["vip"] = 28500,
        ["vip+"] = 32500,
 ["mvp"] = 32500,
 ["mvp+"] = 32500,
    },
}

zcm.config.Player = {

    ResetFirework_OnDeath = false,

    DropFirework_OnDeath = true,
}

