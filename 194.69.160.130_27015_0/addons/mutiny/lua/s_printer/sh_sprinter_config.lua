-- oink.industries
-- lua source: addons/mutiny/lua/s_printer/sh_sprinter_config.lua
sPrinter = sPrinter or {}
sPrinter.config = sPrinter.config or {}
sPrinter.config.printers = sPrinter.config.printers or {}

sPrinter.config["language"] = "en"

sPrinter.config["prefix"] = "[Printer] "

sPrinter.config["logging_col"] = Color(200,0,0)

sPrinter.config["currency"] = "$"

sPrinter.config["drp_category"] = "Printers"

sPrinter.config["drp_category_color"] = Color(200,0,0)

sPrinter.config["drp_sortorder"] = 0

sPrinter.config["hack_speed"] = 6

sPrinter.config["punish_exploit"] = true

sPrinter.config["hack_words"] = {
    ["HACKING"] = true,
    ["L33T"] = true,
    ["1337"] = true,
    ["LULZ"] = true
}

sPrinter.config["max_printer_bag"] = {
    ["default"] = 3,
    ["vip"] = 4,
    ["reserve-staff"] = 4,
    ["t-moderator"] = 4,
    ["vip+"] = 5,
    ["mvp"] = 6,
    ["mvp+"] = 6,
    ["moderator"] = 5,
    ["admin"] = 5,
    ["headadmin"] = 5,
    ["serverdirector"] = 5,
    ["senior-moderator"] = 5,
    ["superadmin"] = 5
}

sPrinter.config["rack_repair_price"] = 12000

sPrinter.config["DarkRPFireSystem_Spawn_Flame_On_Explode"] = false

sPrinter.config["disable_topscreen_in_rack"] = true

sPrinter.config["maxdistance"] = 8000

sPrinter.config["maxdrawdistance"] = 30000

sPrinter.config["logo"] = {
    ["sprinter_base"] = {
        enabled = true,
        id = "mfWOxfI",
        size = {w = 420, h = 420},
        pos = Vector(-13.135, 19.546, 4.8),
        ang = Angle(0,0,0)
    },
    ["sprinter_rack"] = {
        enabled = true,
        id = "mfWOxfI",
        size = {w = 420, h = 420},
        pos = Vector(-3, -10.7, 44.187),
        ang = Angle(0,0,90)
    },
}

sPrinter.config["soundradius"] = 60

sPrinter.config["damageradius"] = {20,50}

sPrinter.config["blastdamage"] = {30,80}
hook.Add("loadCustomDarkRPItems", "sP:LoadEnts", function()
    sPrinter.config["reward_teams"] = {

    }

    sPrinter.config["rack"] = {
        ["body_color"] = Color(112,112,112),
        ["price"] = 20000,
        ["allowed"] = {},
        ["max"] = 2,
        ["godmode"] = false,
        ["water_affect"] = 2,

    }

    sPrinter.config.printers["Bronze Printer"] = {
        bodycolor = Color(176,141,87),
        clockspeed = 3.4,
        baseincome = 55,
        maxstorage = 200000,
        sortorder = 1,
        batteryconsumption = .3,
        rechargeprice = 2000,
        repairprice = 2000,
        water_affect = 1,
        reward = .4,
        dmgresistance = 1,
        price = 40000,
        max = 2,
        upgrades = {
            [1] = {upgrade = "overclocking", baseprice = 1000, max = 10, icon = Material("sprinter/overclock.png", "smooth")},
            [2] = {upgrade = "noisereduction", baseprice = 750, max = 5, icon = Material("sprinter/noise.png", "smooth")},
            [3] = {upgrade = "dmgresistance", baseprice = 700, max = 5, icon = Material("sprinter/shield.png", "smooth")},
            [4] = {upgrade = "notifications", baseprice = 500, max = 1, icon = Material("sprinter/bell.png", "smooth")}
        }
    }

    sPrinter.config.printers["Silver Printer"] = {
        bodycolor = Color(192,192,192),
        clockspeed = 3.7,
        baseincome = 65,
        maxstorage = 400000,
        sortorder = 2,
        batteryconsumption = .28,
        rechargeprice = 3000,
        repairprice = 2000,
        water_affect = 1,
        reward = .4,
        dmgresistance = .9,
        price = 50000,
        max = 2,
        upgrades = {
           [1] = {upgrade = "overclocking", baseprice = 1000, max = 10, icon = Material("sprinter/overclock.png", "smooth")},
            [2] = {upgrade = "noisereduction", baseprice = 750, max = 5, icon = Material("sprinter/noise.png", "smooth")},
            [3] = {upgrade = "dmgresistance", baseprice = 700, max = 5, icon = Material("sprinter/shield.png", "smooth")},
            [4] = {upgrade = "notifications", baseprice = 500, max = 1, icon = Material("sprinter/bell.png", "smooth")}
        }
    }

    sPrinter.config.printers["Diamond Printer"] = {
        bodycolor = Color(185,242,255),
        clockspeed = 4.1,
        baseincome = 70,
        maxstorage = 600000,
        sortorder = 3,
        batteryconsumption = .26,
        rechargeprice = 4000,
        repairprice = 2000,
        water_affect = 1,
        reward = .4,
        dmgresistance = .8,
        price = 70000,
        max = 2,
        upgrades = {
         [1] = {upgrade = "overclocking", baseprice = 1000, max = 10, icon = Material("sprinter/overclock.png", "smooth")},
            [2] = {upgrade = "noisereduction", baseprice = 750, max = 5, icon = Material("sprinter/noise.png", "smooth")},
            [3] = {upgrade = "dmgresistance", baseprice = 700, max = 5, icon = Material("sprinter/shield.png", "smooth")},
            [4] = {upgrade = "notifications", baseprice = 500, max = 1, icon = Material("sprinter/bell.png", "smooth")}
        }
    }

    sPrinter.config.printers["Platinum Printer"] = {
        bodycolor = Color(229,228,226),
        clockspeed = 4.6,
        baseincome = 75,
        maxstorage = 800000,

        batteryconsumption = .26,
        rechargeprice = 5000,
        repairprice = 2000,
        water_affect = 1,
        reward = .4,
        dmgresistance = .8,
        price = 120000,
        usergroup = {
            ["vip"] = true,
            ["reserve-staff"] = true,
            ["t-moderator"] = true,
            ["vip+"] = true,
            ["mvp"] = true,
            ["mvp+"] = true,
            ["moderator"] = true,
            ["administrator"] = true,
            ["headadmin"] = true,
            ["serverdirector"] = true,
            ["superadmin"] = true,
            ["senioradmin"] = true,
            ["senior-moderator"] = true,
        },
        failmsg = "You need VIP rank to purchase this printer!",
        max = 1,
        upgrades = {
            [1] = {upgrade = "overclocking", baseprice = 1250, max = 10, usergroup = {["vip"] = true, ["*"] = true}, icon = Material("sprinter/overclock.png", "smooth")},
            [2] = {upgrade = "noisereduction", baseprice = 950, max = 8, icon = Material("sprinter/noise.png", "smooth")},
            [3] = {upgrade = "dmgresistance", baseprice = 700, max = 5, icon = Material("sprinter/shield.png", "smooth")},
            [4] = {upgrade = "notifications", baseprice = 500, max = 1, icon = Material("sprinter/bell.png", "smooth")}
        }
    }

 sPrinter.config.printers["Obsidian Printer"] = {
        bodycolor = Color(91,73,101,0),
        clockspeed = 5.4,
        baseincome = 85,
        maxstorage = 800000,

        batteryconsumption = .26,
        rechargeprice = 5000,
        repairprice = 2000,
        water_affect = 1,
        reward = .4,
        dmgresistance = .8,
        price = 150000,
        usergroup = {
            ["vip+"] = true,
            ["mvp"] = true,
            ["mvp+"] = true,
            ["reserve-staff"] = true,
            ["t-moderator"] = true,
            ["moderator"] = true,
            ["administrator"] = true,
            ["headadmin"] = true,
            ["serverdirector"] = true,
            ["senior-moderator"] = true,
            ["superadmin"] = true,
            ["senioradmin"] = true,
        },
        failmsg = "You need VIP+ rank to purchase this printer!",
        max = 1,
        upgrades = {
            [1] = {upgrade = "overclocking", baseprice = 1500, max = 10, usergroup = {["vip"] = true, ["*"] = true}, icon = Material("sprinter/overclock.png", "smooth")},
            [2] = {upgrade = "noisereduction", baseprice = 1110, max = 8, icon = Material("sprinter/noise.png", "smooth")},
            [3] = {upgrade = "dmgresistance", baseprice = 700, max = 5, icon = Material("sprinter/shield.png", "smooth")},
            [4] = {upgrade = "notifications", baseprice = 500, max = 1, icon = Material("sprinter/bell.png", "smooth")}
        }
    }

sPrinter.config.printers["Plutonium Printer"] = {
        bodycolor = Color(144,238,144,0),
        clockspeed = 5.4,
        baseincome = 90,
        maxstorage = 1000000,

        batteryconsumption = .27,
        rechargeprice = 5000,
        repairprice = 2000,
        water_affect = 1,
        reward = .4,
        dmgresistance = .8,
        price = 200000,
        usergroup = {
           ["mvp"] = true,
           ["mvp+"] = true,
           ["reserve-staff"] = true,
           ["t-moderator"] = true,
           ["moderator"] = true,
           ["administrator"] = true,
           ["headadmin"] = true,
           ["serverdirector"] = true,
           ["senior-moderator"] = true,
           ["superadmin"] = true,
           ["senioradmin"] = true,
        },
        failmsg = "You need MVP rank to purchase this printer!",
        max = 1,
        upgrades = {
            [1] = {upgrade = "overclocking", baseprice = 1250, max = 10, usergroup = {["vip"] = true, ["*"] = true}, icon = Material("sprinter/overclock.png", "smooth")},
            [2] = {upgrade = "noisereduction", baseprice = 1000, max = 8, icon = Material("sprinter/noise.png", "smooth")},
            [3] = {upgrade = "dmgresistance", baseprice = 700, max = 5, icon = Material("sprinter/shield.png", "smooth")},
            [4] = {upgrade = "notifications", baseprice = 500, max = 1, icon = Material("sprinter/bell.png", "smooth")}
        }
    }
sPrinter.config.printers["Mint Printer"] = {
        bodycolor = Color(54,238,144,0),
        clockspeed = 6.4,
        baseincome = 75,
        maxstorage = 1000000,

        batteryconsumption = .27,
        rechargeprice = 5000,
        repairprice = 2000,
        allowed = {TEAM_BANKER},
        water_affect = 1,
        reward = .4,
        dmgresistance = .8,
        price = 250000,
              failmsg = "You need MVP rank to purchase this printer!",
        max = 2,
        upgrades = {
            [1] = {upgrade = "overclocking", baseprice = 1250, max = 10, usergroup = {["vip"] = true, ["*"] = true}, icon = Material("sprinter/overclock.png", "smooth")},
            [2] = {upgrade = "noisereduction", baseprice = 1000, max = 8, icon = Material("sprinter/noise.png", "smooth")},
            [3] = {upgrade = "dmgresistance", baseprice = 700, max = 5, icon = Material("sprinter/shield.png", "smooth")},
            [4] = {upgrade = "notifications", baseprice = 500, max = 1, icon = Material("sprinter/bell.png", "smooth")}
        }
    }

    sPrinter.loadDarkRPContent()
end)
