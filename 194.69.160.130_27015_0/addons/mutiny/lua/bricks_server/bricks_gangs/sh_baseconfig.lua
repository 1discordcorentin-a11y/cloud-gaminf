-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/bricks_gangs/sh_baseconfig.lua

BRICKS_SERVER.BASECONFIG.MODULES = BRICKS_SERVER.BASECONFIG.MODULES or {}
BRICKS_SERVER.BASECONFIG.MODULES["gangs"] = { true, {
    ["achievements"] = true,
    ["associations"] = true,
    ["leaderboards"] = true,
    ["printers"] = true,
    ["storage"] = true,
    ["territories"] = true
} }

BRICKS_SERVER.BASECONFIG.GANGS = {}
BRICKS_SERVER.BASECONFIG.GANGS["Max Level"] = 100
BRICKS_SERVER.BASECONFIG.GANGS["Original EXP Required"] = 100
BRICKS_SERVER.BASECONFIG.GANGS["EXP Required Increase"] = 1.25
BRICKS_SERVER.BASECONFIG.GANGS["Creation Fee"] = 5000
BRICKS_SERVER.BASECONFIG.GANGS["Minimum Deposit"] = 1000
BRICKS_SERVER.BASECONFIG.GANGS["Minimum Withdraw"] = 1000
BRICKS_SERVER.BASECONFIG.GANGS["Max Storage Item Stack"] = 10
BRICKS_SERVER.BASECONFIG.GANGS["Territory Capture Distance"] = 50000
BRICKS_SERVER.BASECONFIG.GANGS["Territory UnCapture Time"] = 25
BRICKS_SERVER.BASECONFIG.GANGS["Territory Capture Time"] = 35
BRICKS_SERVER.BASECONFIG.GANGS["Leaderboard Refresh Time"] = 300
BRICKS_SERVER.BASECONFIG.GANGS["Gang Display Limit"] = 10
BRICKS_SERVER.BASECONFIG.GANGS["Gang Friendly Fire"] = true
BRICKS_SERVER.BASECONFIG.GANGS["Disable Gang Chat"] = false
BRICKS_SERVER.BASECONFIG.GANGS["Gang Display Distance"] = 10000
BRICKS_SERVER.BASECONFIG.GANGS.Upgrades = {
    ["MaxMembers"] = {
        Name = "Max Members",
        Description = "Maximum allowed members.",
        Icon = "members_upgrade.png",
        Default = { 4 },
        Tiers = {
            [1] = { Price = 1000000, Level = 2, ReqInfo = { 8 } },
            [2] = { Price = 2500000, Level = 3, ReqInfo = { 16 } },
            [3] = { Price = 5000000, Level = 4, ReqInfo = { 24 } },
            [4] = { Price = 7500000, Level = 5, ReqInfo = { 32 } }
        }
    },
    ["MaxBalance"] = {
        Name = "Max Balance",
        Description = "Maximum allowed balance.",
        Icon = "balance.png",
        Default = { 999999999999 },
        Tiers = {}
    },
    ["StorageSlots"] = {
        Name = "Storage Slots",
        Description = "Amount of storage slots.",
        Icon = "storage_64.png",
        Default = { 10 },
        Tiers = {
            [1] = { Price = 50000, Level = 5, ReqInfo = { 20 } },
            [2] = { Price = 250000, Level = 20, ReqInfo = { 40 } },
            [3] = { Price = 1500000, Level = 50, ReqInfo = { 60 } }
        }
    },
    ["Health"] = {
        Name = "Increased Health",
        Description = "Gives extra health on spawn.",
        Icon = "health_upgrade.png",
        Default = { 0 },
        Tiers = {
            [1] = { Price = 2500, ReqInfo = { 10 } },
            [2] = { Price = 5000, ReqInfo = { 20 } },
            [3] = { Price = 12500, ReqInfo = { 30 } },
            [4] = { Price = 25000, ReqInfo = { 40 } },
            [5] = { Price = 25000000, ReqInfo = { 50 } },
            [6] = { Price = 125000000, ReqInfo = { 75 } }
        }
    },
    ["Armor"] = {
        Name = "Increased Armor",
        Description = "Gives extra armor on spawn.",
        Icon = "armor_upgrade.png",
        Default = { 0 },
        Tiers = {
            [1] = { Price = 250000, ReqInfo = { 10 } },
            [2] = { Price = 500000, ReqInfo = { 20 } },
            [3] = { Price = 1250000, ReqInfo = { 30 } },
            [4] = { Price = 2500000, ReqInfo = { 40 } },
            [5] = { Price = 5000000, ReqInfo = { 50 } },
            [6] = { Price = 5000000, ReqInfo = { 50 } },
            [7] = { Price = 6250000, ReqInfo = { 75 } },
            [8] = { Price = 7500000, ReqInfo = { 100 } },
            [9] = { Price = 250000000, ReqInfo = { 125 } },
            [10] = { Price = 500000000, ReqInfo = { 150 } }
        }
    },
    ["Salary"] = {
        Name = "Increased Salary",
        Description = "Gives a higher salary.",
        Icon = "salary_upgrade.png",
        Default = { 0 },
        Tiers = {
            [1] = { Price = 5000, Level = 5, ReqInfo = { 75 } },
            [2] = { Price = 10000, Level = 10, ReqInfo = { 150 } },
            [3] = { Price = 25000, Level = 20, ReqInfo = { 250 } },
            [4] = { Price = 25000, Level = 60, ReqInfo = { 500 } }
        }
    },
    ["Weapon_1"] = {
        Name = "Permanent AK47",
        Description = "All members spawn with an AK47!",
        Icon = "https://cdn.mty.gg/iDezZ62.png",
        Price = 5000,
        Type = "Weapon",
        ReqInfo = { "weapon_ak472" }
    },
    ["Weapon_2"] = {
        Name = "Permanent Sniper",
        Description = "All members spawn with a sniper!",
        Icon = "https://cdn.mty.gg/mPSQunx.png",
        Price = 15000,
        Type = "Weapon",
        ReqInfo = { "ls_sniper" }
    }
}

BRICKS_SERVER.BASECONFIG.GANGS.Achievements = {
    [1] = {
        Name = "Growing Gang",
        Description = "Reach a member count of 4.",
        Icon = "members_upgrade.png",
        Category = "Members",
        Type = "Members",
        ReqInfo = { 4 },
        Rewards = { ["GangExperience"] = { 500 } }
    },
    [2] = {
        Name = "Established Crew",
        Description = "Reach a member count of 8.",
        Icon = "members_upgrade.png",
        Category = "Members",
        Type = "Members",
        ReqInfo = { 8 },
        Rewards = { ["GangExperience"] = { 1000 } }
    },
    [3] = {
        Name = "Rising Power",
        Description = "Reach a member count of 16.",
        Icon = "members_upgrade.png",
        Category = "Members",
        Type = "Members",
        ReqInfo = { 16 },
        Rewards = { ["GangExperience"] = { 2500 } }
    },
    [4] = {
        Name = "Criminal Empire",
        Description = "Reach a member count of 24.",
        Icon = "members_upgrade.png",
        Category = "Members",
        Type = "Members",
        ReqInfo = { 24 },
        Rewards = { ["GangExperience"] = { 5000 } }
    },
    [5] = {
        Name = "Syndicate",
        Description = "Reach a member count of 32.",
        Icon = "members_upgrade.png",
        Category = "Members",
        Type = "Members",
        ReqInfo = { 32 },
        Rewards = { ["GangExperience"] = { 10000 } }
    },
    [6] = {
        Name = "Pocket Change",
        Description = "Reach a gang balance of $100,000.",
        Icon = "balance.png",
        Category = "Wealth",
        Type = "Balance",
        ReqInfo = { 100000 },
        Rewards = { ["GangExperience"] = { 250 } }
    },
    [7] = {
        Name = "Getting Started",
        Description = "Reach a gang balance of $500,000.",
        Icon = "balance.png",
        Category = "Wealth",
        Type = "Balance",
        ReqInfo = { 500000 },
        Rewards = { ["GangExperience"] = { 500 } }
    },
    [8] = {
        Name = "Millionaires",
        Description = "Reach a gang balance of $1,000,000.",
        Icon = "balance.png",
        Category = "Wealth",
        Type = "Balance",
        ReqInfo = { 1000000 },
        Rewards = { ["GangExperience"] = { 1000 } }
    },
    [9] = {
        Name = "Multi-Millionaires",
        Description = "Reach a gang balance of $5,000,000.",
        Icon = "balance.png",
        Category = "Wealth",
        Type = "Balance",
        ReqInfo = { 5000000 },
        Rewards = { ["GangExperience"] = { 2500 } }
    },
    [10] = {
        Name = "Fat Stacks",
        Description = "Reach a gang balance of $10,000,000.",
        Icon = "balance.png",
        Category = "Wealth",
        Type = "Balance",
        ReqInfo = { 10000000 },
        Rewards = { ["GangExperience"] = { 5000 } }
    },
    [11] = {
        Name = "Mega Rich",
        Description = "Reach a gang balance of $50,000,000.",
        Icon = "balance.png",
        Category = "Wealth",
        Type = "Balance",
        ReqInfo = { 50000000 },
        Rewards = { ["GangExperience"] = { 10000 } }
    },
    [12] = {
        Name = "Billionaire Status",
        Description = "Reach a gang balance of $100,000,000.",
        Icon = "balance.png",
        Category = "Wealth",
        Type = "Balance",
        ReqInfo = { 100000000 },
        Rewards = { ["GangExperience"] = { 25000 } }
    },
    [13] = {
        Name = "Stashing Goods",
        Description = "Have at least 10 items in storage.",
        Icon = "inventory_64.png",
        Category = "Storage",
        Type = "Storage",
        ReqInfo = { 10 },
        Rewards = { ["GangExperience"] = { 500 } }
    },
    [14] = {
        Name = "Warehouse",
        Description = "Have at least 25 items in storage.",
        Icon = "inventory_64.png",
        Category = "Storage",
        Type = "Storage",
        ReqInfo = { 25 },
        Rewards = { ["GangExperience"] = { 1000 } }
    },
    [15] = {
        Name = "Stockpile",
        Description = "Have at least 50 items in storage.",
        Icon = "inventory_64.png",
        Category = "Storage",
        Type = "Storage",
        ReqInfo = { 50 },
        Rewards = { ["GangExperience"] = { 2500 } }
    },
    [16] = {
        Name = "Rookie Gang",
        Description = "Reach gang level 5.",
        Icon = "levelling.png",
        Category = "Leveling",
        Type = "Level",
        ReqInfo = { 5 },
        Rewards = { ["GangExperience"] = { 250 } }
    },
    [17] = {
        Name = "Established",
        Description = "Reach gang level 10.",
        Icon = "levelling.png",
        Category = "Leveling",
        Type = "Level",
        ReqInfo = { 10 },
        Rewards = { ["GangExperience"] = { 500 } }
    },
    [18] = {
        Name = "Respected",
        Description = "Reach gang level 25.",
        Icon = "levelling.png",
        Category = "Leveling",
        Type = "Level",
        ReqInfo = { 25 },
        Rewards = { ["GangExperience"] = { 1500 } }
    },
    [19] = {
        Name = "Feared",
        Description = "Reach gang level 40.",
        Icon = "levelling.png",
        Category = "Leveling",
        Type = "Level",
        ReqInfo = { 40 },
        Rewards = { ["GangExperience"] = { 3000 } }
    },
    [20] = {
        Name = "Legendary",
        Description = "Reach gang level 50.",
        Icon = "levelling.png",
        Category = "Leveling",
        Type = "Level",
        ReqInfo = { 50 },
        Rewards = { ["GangExperience"] = { 5000 } }
    },
    [21] = {
        Name = "Untouchable",
        Description = "Reach gang level 75.",
        Icon = "levelling.png",
        Category = "Leveling",
        Type = "Level",
        ReqInfo = { 75 },
        Rewards = { ["GangExperience"] = { 10000 } }
    },
    [22] = {
        Name = "Apex Predators",
        Description = "Reach gang level 100.",
        Icon = "levelling.png",
        Category = "Leveling",
        Type = "Level",
        ReqInfo = { 100 },
        Rewards = { ["GangExperience"] = { 25000 } }
    },
    [23] = {
        Name = "First Claim",
        Description = "Hold turf for 1 hour total.",
        Icon = "flag.png",
        Category = "Turf Control",
        Type = "TerritoryTime",
        ReqInfo = { 3600 },
        Rewards = { ["GangExperience"] = { 500 } }
    },
    [24] = {
        Name = "Turf Warriors",
        Description = "Hold turf for 10 hours total.",
        Icon = "flag.png",
        Category = "Turf Control",
        Type = "TerritoryTime",
        ReqInfo = { 36000 },
        Rewards = { ["GangExperience"] = { 2000 } }
    },
    [25] = {
        Name = "Territory Control",
        Description = "Hold turf for 35 hours total.",
        Icon = "flag.png",
        Category = "Turf Control",
        Type = "TerritoryTime",
        ReqInfo = { 126000 },
        Rewards = { ["GangExperience"] = { 5000 } }
    },
    [26] = {
        Name = "Street Kings",
        Description = "Hold turf for 100 hours total.",
        Icon = "flag.png",
        Category = "Turf Control",
        Type = "TerritoryTime",
        ReqInfo = { 360000 },
        Rewards = { ["GangExperience"] = { 10000 } }
    },
    [27] = {
        Name = "Turf Lords",
        Description = "Hold turf for 250 hours total.",
        Icon = "flag.png",
        Category = "Turf Control",
        Type = "TerritoryTime",
        ReqInfo = { 900000 },
        Rewards = { ["GangExperience"] = { 20000 } }
    },
    [28] = {
        Name = "Neighborhood Watch",
        Description = "Hold turf for 500 hours total.",
        Icon = "flag.png",
        Category = "Turf Control",
        Type = "TerritoryTime",
        ReqInfo = { 1800000 },
        Rewards = { ["GangExperience"] = { 50000 } }
    },
    [29] = {
        Name = "City Dominance",
        Description = "Hold turf for 1,000 hours total.",
        Icon = "flag.png",
        Category = "Turf Control",
        Type = "TerritoryTime",
        ReqInfo = { 3600000 },
        Rewards = { ["GangExperience"] = { 100000 } }
    },
    [30] = {
        Name = "Absolute Control",
        Description = "Hold turf for 2,500 hours total.",
        Icon = "flag.png",
        Category = "Turf Control",
        Type = "TerritoryTime",
        ReqInfo = { 9000000 },
        Rewards = { ["GangExperience"] = { 250000 } }
    }
}

BRICKS_SERVER.BASECONFIG.GANGS.Leaderboards = {
    [1] = {
        Name = "Most Experience",
        Type = "Experience",
        Color = Color( 22, 160, 133 )
    },
    [2] = {
        Name = "Most Members",
        Type = "Members",
        Color = Color( 41, 128, 185 )
    },
    [3] = {
        Name = "Highest Balance",
        Type = "Balance",
        Color = Color( 39, 174, 96 )
    },
    [4] = {
        Name = "Most Items",
        Type = "StorageItems",
        Color = Color( 231, 76, 60 )
    },
    [5] = {
        Name = "Turf Time",
        Type = "TerritoryControl",
        Color = Color( 155, 89, 182 )
    }
}

BRICKS_SERVER.BASECONFIG.GANGS.Territories = {
    [1] = {
        Name = "Car Park",
        Color = Color( 102, 0, 0 ),
        RewardTime = 300,
        Rewards = { ["GangBalance"] = { 15000 }, ["GangExperience"] = { 500 } }
    },
    [2] = {
        Name = "Outlands",
        Color = Color( 255, 0, 255 ),
        RewardTime = 300,
        Rewards = { ["GangBalance"] = { 20000 }, ["GangExperience"] = { 700 } }
    },
    [3] = {
        Name = "Outback",
        Color = Color( 204, 119, 34 ),
        RewardTime = 300,
        Rewards = { ["GangBalance"] = { 35000 }, ["GangExperience"] = { 1100 } }
    },
    [4] = {
        Name = "Beach",
        Color = Color( 61, 61, 61 ),
        RewardTime = 300,
        Rewards = { ["GangBalance"] = { 25000 }, ["GangExperience"] = { 850 } }
    },
    [5] = {
        Name = "Suburbs",
        Color = Color( 70, 187, 201 ),
        RewardTime = 300,
        Rewards = { ["GangBalance"] = { 22500 }, ["GangExperience"] = { 700 } }
    },
    [6] = {
        Name = "Park",
        Color = Color( 255, 0, 0 ),
        RewardTime = 300,
        Rewards = { ["GangBalance"] = { 30000 }, ["GangExperience"] = { 1000 } }
    },
    [7] = {
        Name = "Neighbourhood",
        Color = Color( 185, 43, 111 ),
        RewardTime = 300,
        Rewards = { ["GangBalance"] = { 40000 }, ["GangExperience"] = { 1350 } }
    },
    [8] = {
        Name = "Industrial",
        Color = Color( 253, 140, 140 ),
        RewardTime = 300,
        Rewards = { ["GangBalance"] = { 50000 }, ["GangExperience"] = { 1700 } }
    },
    [9] = {
        Name = "Main Street",
        Color = Color( 201, 70, 70 ),
        RewardTime = 300,
        Rewards = { ["GangBalance"] = { 75000 }, ["GangExperience"] = { 2500 } }
    },
    [10] = {
        Name = "Ocean",
        Color = Color( 0, 119, 190 ),
        RewardTime = 300,
        Rewards = { ["GangBalance"] = { 45000 }, ["GangExperience"] = { 1500 } }
    }
}

if( BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.GANGS and BRICKS_SERVER.CONFIG.GANGS.Territories ) then
    for k, v in pairs( BRICKS_SERVER.BASECONFIG.GANGS.Territories ) do
        BRICKS_SERVER.CONFIG.GANGS.Territories[k] = table.Copy( v )
    end
end

BRICKS_SERVER.BASECONFIG.GANGPRINTERS = {}
BRICKS_SERVER.BASECONFIG.GANGPRINTERS["Income Update Time"] = 10
BRICKS_SERVER.BASECONFIG.GANGPRINTERS["Base Printer Health"] = 100
BRICKS_SERVER.BASECONFIG.GANGPRINTERS.Printers = {
    [1] = {
        Name = "Tier 1 Gang Printer",
        Price = 250000,
        ServerPrices = { 1000, 1500, 2500, 4000, 6500, 8000 },
        ServerAmount = 1.2,
        ServerHeat = 6,
        MaxHeat = 59,
        BaseHeat = 21,
        ServerTime = 2
    },
    [2] = {
        Name = "Tier 2 Gang Printer",
        Price = 500000,
        ServerPrices = { 1000, 1500, 2500, 4000, 6500, 8000 },
        ServerAmount = 1.3,
        ServerHeat = 15,
        MaxHeat = 120,
        BaseHeat = 20,
        ServerTime = 1.95
    },
    [3] = {
        Name = "Tier 3 Gang Printer",
        Price = 1000000,
        ServerPrices = { 1000, 1500, 2500, 4000, 6500, 8000 },
        ServerAmount = 1.4,
        ServerHeat = 32,
        MaxHeat = 180,
        BaseHeat = 20,
        ServerTime = 1.9
    }
}
BRICKS_SERVER.BASECONFIG.GANGPRINTERS.Upgrades = {
    ["Health"] = {
        Name = "PRINTER HEALTH",
        Tiers = {
            [1] = {
                Price = 1000,
                ReqInfo = { 10 }
            },
            [2] = {
                Price = 2500,
                ReqInfo = { 25 }
            },
            [3] = {
                Price = 3500,
                ReqInfo = { 50 }
            },
            [4] = {
                Price = 4500,
                ReqInfo = { 75 }
            },
            [5] = {
                Price = 5000,
                ReqInfo = { 90 }
            },
            [6] = {
                Price = 7500,
                ReqInfo = { 100 }
            },
        }
    },
    ["RGB"] = {
        Name = "RGB LEDS",
        Price = 2500
    }
}
BRICKS_SERVER.BASECONFIG.GANGPRINTERS.ServerUpgrades = {
    ["Cooling"] = {
        Name = "Cooling",
        Tiers = {
            [1] = {
                Price = 1000,
                ReqInfo = { 10 }
            },
            [2] = {
                Price = 2500,
                Level = 5,
                ReqInfo = { 25 }
            }
        }
    },
    ["Speed"] = {
        Name = "Speed",
        Tiers = {
            [1] = {
                Price = 1000,
                ReqInfo = { 10 }
            },
            [2] = {
                Price = 2500,
                Level = 5,
                ReqInfo = { 25 }
            },
            [3] = {
                Price = 2500,
                Level = 5,
                ReqInfo = { 35 }
            },
            [4] = {
                Price = 5000,
                Level = 5,
                ReqInfo = { 40 }
            },
            [5] = {
                Price = 7500,
                Level = 5,
                ReqInfo = { 50 }
            },
            [6] = {
                Price = 10000,
                Level = 5,
                ReqInfo = { 75 }
            }
        }
    },
    ["Amount"] = {
        Name = "Amount",
        Tiers = {
            [1] = {
                Price = 1000,
                ReqInfo = { 10 }
            },
            [2] = {
                Price = 2500,
                Level = 5,
                ReqInfo = { 25 }
            },
            [3] = {
                Price = 5000,
                Level = 5,
                ReqInfo = { 50 }
            },
            [4] = {
                Price = 8500,
                Level = 5,
                ReqInfo = { 75 }
            }
        }
    }
}

BRICKS_SERVER.BASECONFIG.NPCS = BRICKS_SERVER.BASECONFIG.NPCS or {}
table.insert( BRICKS_SERVER.BASECONFIG.NPCS, {
    Name = "Gang",
    Type = "Gang"
} )
