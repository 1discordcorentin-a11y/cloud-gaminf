-- oink.industries
-- lua source: addons/mutiny/lua/autorun/cityworker_config.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

CITYWORKER = CITYWORKER or {}

CITYWORKER.Config = CITYWORKER.Config or {}

--[[
  /$$$$$$  /$$   /$$                     /$$      /$$                     /$$                          
 /$$__  $$|__/  | $$                    | $$  /$ | $$                    | $$                          
| $$  \__/ /$$ /$$$$$$   /$$   /$$      | $$ /$$$| $$  /$$$$$$   /$$$$$$ | $$   /$$  /$$$$$$   /$$$$$$ 
| $$      | $$|_  $$_/  | $$  | $$      | $$/$$ $$ $$ /$$__  $$ /$$__  $$| $$  /$$/ /$$__  $$ /$$__  $$
| $$      | $$  | $$    | $$  | $$      | $$$$_  $$$$| $$  \ $$| $$  \__/| $$$$$$/ | $$$$$$$$| $$  \__/
| $$    $$| $$  | $$ /$$| $$  | $$      | $$$/ \  $$$| $$  | $$| $$      | $$_  $$ | $$_____/| $$      
|  $$$$$$/| $$  |  $$$$/|  $$$$$$$      | $$/   \  $$|  $$$$$$/| $$      | $$ \  $$|  $$$$$$$| $$      
 \______/ |__/   \___/   \____  $$      |__/     \__/ \______/ |__/      |__/  \__/ \_______/|__/      
                         /$$  | $$                                                                     
                        |  $$$$$$/                                                                     
                         \______/                                                                      
                                
                                                v1.0.5
                                    By: Silhouhat (76561198072551027)
                                      Licensed to: 76561198117251209

--]]

CITYWORKER.Config.Time = 15

CITYWORKER.Config.Job = {
    name = "City Worker",

    color = Color( 20, 150, 20, 255 ),
    model = {
        "models/player/Group01/Female_01.mdl",
        "models/player/Group01/Female_02.mdl",
        "models/player/Group01/Female_03.mdl",
        "models/player/Group01/Female_04.mdl",
        "models/player/Group01/Female_06.mdl",
        "models/player/group01/male_01.mdl",
        "models/player/Group01/Male_02.mdl",
        "models/player/Group01/male_03.mdl",
        "models/player/Group01/Male_04.mdl",
        "models/player/Group01/Male_05.mdl",
        "models/player/Group01/Male_06.mdl",
        "models/player/Group01/Male_07.mdl",
        "models/player/Group01/Male_08.mdl",
        "models/player/Group01/Male_09.mdl"
    },
    description = "<center><b>The city worker's job is to go around and fix leaks, fire hydrants, rubble, and electrical problems around the city, and get paid doing it!</b><br/>Job Rules:<br/>Can Raid: &#10060;<br/>Can Mug: &#10060;<br/> Can Base: &#10060;</center>,",
    weapons = { "cityworker_pliers", "cityworker_shovel", "cityworker_wrench" },
    command = "cityworker",
    max = 6,
    salary = 75,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    candemote = false,
    category = "Citizens",
}

CITYWORKER.Config.Rubble = {}

CITYWORKER.Config.Rubble.Enabled = true

CITYWORKER.Config.Rubble.Models = {
    ["models/props_debris/concrete_debris128pile001a.mdl"] = { min = 20, max = 30 },
    ["models/props_debris/concrete_debris128pile001b.mdl"] = { min = 10, max = 15 },
    ["models/props_debris/concrete_floorpile01a.mdl"] = { min = 10, max = 20 },
    ["models/props_debris/concrete_cornerpile01a.mdl"] = { min = 10, max = 20 },
    ["models/props_debris/concrete_spawnplug001a.mdl"] = { min = 5, max = 10 },
    ["models/props_debris/plaster_ceilingpile001a.mdl"] = { min = 10, max = 15 },
}

CITYWORKER.Config.Rubble.Payout = 3000

CITYWORKER.Config.FireHydrant = {}

CITYWORKER.Config.FireHydrant.Enabled = true

CITYWORKER.Config.FireHydrant.Time = { min = 20, max = 30 }

CITYWORKER.Config.FireHydrant.Payout = 4000

CITYWORKER.Config.Leak = CITYWORKER.Config.Leak or {}

CITYWORKER.Config.Leak.Enabled = true

CITYWORKER.Config.Leak.Time = { min = 10, max = 30 }

CITYWORKER.Config.Leak.Payout = 2000

CITYWORKER.Config.Electric = CITYWORKER.Config.Electric or {}

CITYWORKER.Config.Electric.Enabled = true

CITYWORKER.Config.Electric.Time = { min = 20, max = 30 }

CITYWORKER.Config.Electric.Payout = 5000

CITYWORKER.Config.Language = {
    ["FireHydrant"]         = "Fixing fire hydrant...",
    ["Leak"]                = "Fixing leak..",
    ["Electric"]            = "Fixing electrical problem...",
    ["Rubble"]              = "Clearing rubble...",

    ["CANCEL"]              = "Press F2 to cancel the action.",
    ["PAYOUT"]              = "You've earned %s from your work!",
    ["CANCELLED"]           = "You've cancelled your action!",
    ["NEW_JOB"]             = "You have a new job to do!",
    ["NOT_CITY_WORKER"]     = "You are not a city worker!",
    ["JOB_WORKED"]          = "This job is already being worked!",
    ["ASSIGNED_ELSE"]       = "This job has been assigned to someone else!",
}

