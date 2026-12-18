-- oink.industries
-- lua source: addons/mutiny/lua/zerosyeastbeast/sh/zyb_config.lua
zyb = zyb or {}
zyb.f = zyb.f or {}
zyb.config = zyb.config or {}

zyb.config.Debug = false

zyb.config.Currency = "$"

zyb.config.LiquidUnit = "l"

zyb.config.HeatUnit = "c"

zyb.config.SelectedLanguage = "en"

zyb.config.AdminRanks = {"superadmin","owner","developer"}

zyb.config.Damageable = {
    ["zyb_fermbarrel"] = 100,
    ["zyb_distillery"] = 300,
    ["zyb_fuel"] = 25,
    ["zyb_jarpack"] = 50,
    ["zyb_paperbag"] = 25,
    ["zyb_sugar"] = 25,
    ["zyb_water"] = 25,
    ["zyb_yeast"] = 25,
    ["zyb_yeastgrinder"] = 100,
}

zyb.config.DropMoonshineOnDeath = true

zyb.config.YeastBlock = {
    Amount = 200,
}

zyb.config.Water = {
    Amount = 250,
}

zyb.config.Sugar = {
    Amount = 100,
}

zyb.config.Wood = {
    Amount = 100,
}

zyb.config.PaperBag = {
    Capacity = 200,
}

zyb.config.Grinder = {
    Interval = 1,
    GrindAmount = 15,
}

zyb.config.GrinderMotor = {
    Interval = 0.5,
}

zyb.config.FermBarrel = {
    YeastAmount = 400,
    WaterAmount = 500,
    SugarAmount = 200,
    ShakeCount = 5,
    FermentingTime = 120,
    YeastStew = 1500,

    DirtAmount = 100,
    CleanPerClick = 25,
}

zyb.config.Distillery = {
    YeastStewAmount = 3000,
    FuelAmount = 200,
    FuelUsage = 5,
    ProcessAmount = 15,
    BurnAmount = 3,
    DistillAmount = 0.7,
    PerfectHeatBoni = 1.5
}

zyb.config.Cooler = {
    CoolingSpeed = 2,
    YeastSteamAmount = 500,
    WaterAmount = 500,
    ProcessAmount = 10,
    CoolAmount = 0.5,
    WeakMoonshineStorage = 100,
    HeatPenalty = 0.2
}

zyb.config.Condenser = {
    ProcessSpeed = 2,
    WeakMoonshineStorage = 300,
    MoonshineStorage = 300,
    ProcessAmount = 10,
    CondenseAmount = 0.3
}

zyb.config.UpgradeStacking = true

zyb.config.UpgradeCleaning = true

zyb.config.Upgrades = {
    [1] = {
        u_name = "Basic Speed",
        u_desc = "Increases the speed a bit.",
        u_type = 1,
        u_amount = 0.1,
        u_color = Color(242,108,79),
        u_ranks = {},
        u_price = 1000,
    },
    [2] = {
        u_name = "VIP Speed",
        u_desc = "Increases the speed a lot.",
        u_type = 1,
        u_amount = 0.5,
        u_color = Color(188,54,63),
        u_ranks = {"superadmin","vip", "vip+","moderator", "administrator", "senior-moderator", "headadmin", "serverdirector", "mvp", "mvp+", "senioradmin", "t-moderator", "reserve-staff"},
        u_price = 5000,
    },
    [3] = {
        u_name = "Basic Production",
        u_desc = "Increases the produced moonshine a bit.",
        u_type = 2,
        u_amount = 0.1,
        u_color = Color(124,197,118),
        u_ranks = {},
        u_price = 1000,
    },
    [4] = {
        u_name = "VIP Production",
        u_desc = "Increases the produced moonshine a lot.",
        u_type = 2,
        u_amount = 0.5,
        u_color = Color(107,188,54),
        u_ranks = {"superadmin","vip", "vip+","moderator", "administrator", "t-moderator", "senior-moderator", "headadmin", "serverdirector", "mvp", "mvp+", "senioradmin", "reserve-staff"},
        u_price = 5000,
    },
}

zyb.config.Jar = {
    MoonshineAmount = 50,
    Health = 2,
    EffectDuration = 5,
}

zyb.config.ConstructionKit = {
    Data = {
        [1] = {
            class = "zyb_distillery_condenser",
            model = "models/zerochain/props_yeastbeast/yb_distillery_condenser.mdl",
        },
        [2] = {
            class = "zyb_distillery_cooler",
            model = "models/zerochain/props_yeastbeast/yb_distillery_cooler.mdl",
        }
    },
    AcceptKey = MOUSE_LEFT,
    CancelKey = MOUSE_RIGHT,
    BuildDistance = 500,
}

zyb.config.NPC = {
    Model = "models/Eli.mdl" ,
    Capabilities = true,
    MaxBuyRate = 110000,
    MinBuyRate = 70000,
    RefreshRate = 600,
}

zyb.config.MoonShine_Customer = {"Moonshine Distiller","Master Moonshine Distiller"}

zyb.config.VrondakisLevelSystem = false
zyb.config.Vrondakis = {}
zyb.config.Vrondakis["Producing"] = {XP = 25}
zyb.config.Vrondakis["Selling"] = {XP = 25}

