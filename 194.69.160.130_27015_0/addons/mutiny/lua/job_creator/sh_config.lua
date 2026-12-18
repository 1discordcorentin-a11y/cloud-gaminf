-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/sh_config.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local sql_SQLStr = sql.SQLStr
local string_Explode = string.Explode
local tonumber = tonumber
local util_Compress = util.Compress
local util_Decompress = util.Decompress
local util_TableToJSON = util.TableToJSON
local util_JSONToTable = util.JSONToTable
local net_Start = net.Start
local net_WriteUInt = net.WriteUInt
local net_WriteData = net.WriteData
local net_Send = net.Send
local net_Broadcast = net.Broadcast

JobCreator = JobCreator or {}

JobCreator.InactivityDays = 30
JobCreator.InactivityTimeout = 30 * 24 * 60 * 60

function JobCreator.SafeSteamID(str)
    if not str then return "" end
    local tbl = string_Explode("", str)
    local newstr = ""
    for k, v in ipairs(tbl) do
        if tonumber(v) then
            newstr = newstr .. v
        end
    end
    return newstr
end

function JobCreator.SendCompressed(networkString, data, target)
    local json = util_TableToJSON(data)
    local compressed = util_Compress(json)
    net_Start(networkString)
    net_WriteUInt(#compressed, 32)
    net_WriteData(compressed, #compressed)
    if target then
        net_Send(target)
    else
        net_Broadcast()
    end
end

function JobCreator.SQLQuery(query)
    local result = sql.Query(query)
    if result == false then
        ErrorNoHalt("[JobCreator] SQL Error: " .. sql.LastError() .. "\nQuery: " .. query .. "\n")
        return nil
    end
    return result
end

JobCreator.MaxOwnedJobs = 10
JobCreator.MaxSharedJobs = 25
JobCreator.BaseJobCost = 130
JobCreator.PricePerMB = 0
JobCreator.MaxModelMB = 100
JobCreator.FreeModelMB = 25
JobCreator.PricePerExtraMB = 10
JobCreator.NPCModel = "models/gman_high.mdl"

JobCreator.DefaultJob = TEAM_CITIZEN
JobCreator.AdminRanks = {
    ["superadmin"] = true,
}

JobCreator.EditCooldown = 30

JobCreator.EditCooldownImmune = {
    ["superadmin"] = true,
}

JobCreator.MaxPeople = 5
JobCreator.PeopleMultiplier = 0
JobCreator.PeopleCostAfter = 30

JobCreator.MinCharacterName = 3
JobCreator.MaxCharacterName = 20
JobCreator.MaxDescriptionLength = 100

JobCreator.MaxSalary = 200
JobCreator.PricePerSalary = 0

JobCreator.MaxExtraHealth = 10
JobCreator.PricePerHealth = 3

JobCreator.MaxExtraArmor = 75
JobCreator.PricePerArmor = 1

JobCreator.MaxWeapons = 5
JobCreator.Weapons = {
    ["Specials"] = {
        {
            Name = "Rocket Boots",
            Class = "rocketboots",
            Model = "models/Items/combine_rifle_ammo01.mdl",
            Price = 250,
            ID = "0",
        },
        {
            Name = "Light Saber",
            Class = "weapon_lightsaber",
            Model = "models/lego/lego star wars/lightsaber.mdl",
            Price = 50,
            ID = "1",
        },
        {
            Name = "Healing Magic",
            Class = "zen_healing_m",
            Model = "models/props_lab/bindergreen.mdl",
            Price = 50,
            ID = "2",
        },
        {
            Name = "Damascus Sword",
            Class = "m9k_damascus",
            Model = "models/weapons/w_damascus_sword.mdl",
            Price = 10,
            ID = "3",
        },
        {
            Name = "Spider Man SWEP",
            Class = "spiderman's_swepalt2",
            Model = "models/weapons/w_pistol.mdl",
            Price = 20,
            ID = "4",
        },
        {
            Name = "M202",
            Class = "m9k_m202",
            Model = "models/weapons/v_m202.mdl",
            Price = 60,
            ID = "5",
        },
        {
            Name = "Drilldo",
            Class = "drilldo",
            Model = "models/jaanus/w_drilldo.mdl",
            Price = 40,
            ID = "8",
        },
        {
            Name = "Deployable Shield",
            Class = "deployable_shield",
            Model = "models/bshields/dshield.mdl",
            Price = 40,
            ID = "10",
        },

        {
            Name = "Pipe",
            Class = "weapon_hl2pipe",
            Model = "models/props_canal/mattpipe.mdl",
            Price = 40,
            ID = "11",
        },

    },
    ["Shotguns"] = {
        {
            Name = "DB Shotgun",
            Class = "m9k_dbarrel",
            Model = "models/weapons/w_double_barrel_shotgun.mdl",
            Price = 10,
            ID = "6",
        },
    },
    ["Pistols"] = {
        {
            Name = "M29 Satan",
            Class = "m9k_m29satan",
            Model = "models/weapons/w_m29_satan.mdl",
            Price = 10,
            ID = "7",
        },
    }
}

JobCreator.ExtraButtons = {
    {
        Name = "Weed Grower",
        EntityConflict = true,
        Price = 100,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("WeedGrower", true)
        end,
        ID = "WeedGrower",
    },

    {
        Name = "Casino (Machines)",
        Price = 100,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("Casino", true)
        end,
        ID = "Casino",
    },
    {
        Name = "Casino (Tables)",
        Price = 150,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("CasinoTables", true)
        end,
        ID = "CasinoTables",
    },
    {
        Name = "Casino (Computer)",
        Price = 150,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("CasinoComputer", true)
        end,
        ID = "CasinoComputer",
    },
    {
        Name = "Casino (Web Slots)",
        Price = 500,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("CasinoCabinet", true)
        end,
        ID = "CasinoCabinet",
    },
      {
        Name = "Casino (Chess/Checker)",
        Price = 100,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("CasinoChess", true)
        end,
        ID = "CasinoChess",
    },
       {
        Name = "Casino (Poker)",
        Price = 100,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("CasinoTablesPoker", true)
        end,
        ID = "CasinoPoker",
    },
    {
        Name = "Criminal",
        Price = 50,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("Criminal", true)
        end,
        ID = "Criminal",
    },
    {
        Name = "Freerunner",
        Price = 50,
        BothJobs = true,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("Freerunner", true)
        end,
        ID = "MasterFreerunner",
    },
    {
        Name = "Kidnapper",
        Price = 50,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("Kidnapper", true)
        end,
        ID = "Kidnapper",
    },
    {
        Name = "Hitman",
        Price = 50,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("Hitman", true)
        end,
        ID = "Hitman",
    },
    {
        Name = "Scammer",
        EntityConflict = true,
        Price = 200,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("Scammer", true)
        end,
        ID = "Scammer",
    },
    {
        Name = "Cyber Defender",
        Price = 200,
        PoliceOnly = true,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("CyberDefender", true)
        end,
        ID = "CyberDefender",
    },
    {
        Name = "Fisherman",
        EntityConflict = true,
        Price = 200,
        BothJobs = true,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("Fisherman", true)
        end,
        ID = "Fisherman",
    },
    {
        Name = "Meth Cook",
        EntityConflict = true,
        Price = 100,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("Meth", true)
        end,
        ID = "Meth",
    },
    {
        Name = "Fireworks Maker",
        EntityConflict = true,
        Price = 100,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("Fireworks", true)
        end,
        ID = "Fireworks",
    },
     {
        Name = "Trashman",
        Price = 100,
        BothJobs = true,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("Trashman", true)
        end,
        ID = "Trashman",
    },
    {
        Name = "City Worker",
        EntityConflict = true,
        Price = 100,
        BothJobs = true,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("CityWorker", true)
        end,
        ID = "CityWorker",
    },
    {
        Name = "Mine Worker",
        Price = 250,
        OnCreated = function(jobid, teamint, jobname)
            if not jobname then return end
            if MUTINY_Mining and MUTINY_Mining.Config and MUTINY_Mining.Config.MiningTeams then
                MUTINY_Mining.Config.MiningTeams[jobname] = true
            end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("MineWorker", true)
        end,
        ID = "MineWorker",
    },
    {
        Name = "Crypto Miner",
        EntityConflict = true,
        Price = 250,
        OnCreated = function(jobid, teamint, jobname)
            if CLIENT then return end
        end,
        OnSpawn = function(ply)
            if CLIENT then return end
            ply:setDarkRPVar("CryptoMiner", true)
        end,
        ID = "CryptoMiner",
    },
}

JobCreator.MaxPoliceWeapons = 15

JobCreator.PoliceWeapons = {
    ["Police Equipment"] = {
        {
            Name = "Taser",
            Class = "stungun",
            Model = "models/freeman/w_taser_x26.mdl",
            Price = 50,
            ID = "p_taser",
        },
        {
            Name = "Battering Ram",
            Class = "door_ram",
            Model = "models/weapons/w_crowbar.mdl",
            Price = 50,
            ID = "p_ram",
        },
        {
            Name = "Heavy Shield",
            Class = "heavy_shield",
            Model = "models/bshields/hshield.mdl",
            Price = 50,
            ID = "p_shield",
        },
        {
            Name = "Breaching Charge",
            Class = "weapon_sh_doorcharge",
            Model = "models/weapons/w_c4.mdl",
            Price = 100,
            ID = "p_breach",
        },
        {
            Name = "Illegal Product Sniffer",
            Class = "zgo2_sniffer",
            Model = "models/weapons/w_pistol.mdl",
            Price = 50,
            ID = "p_sniffer",
        },
        {
            Name = "Detector",
            Class = "weapon_sh_detector",
            Model = "models/weapons/w_c4.mdl",
            Price = 100,
            ID = "p_detector",
        },
        {
            Name = "Stun Stick",
            Class = "stunstick",
            Model = "models/weapons/w_stunbaton.mdl",
            Price = 25,
            ID = "p_stunstick",
        },
    },
    ["Specials"] = {
        {
            Name = "Rocket Boots",
            Class = "rocketboots",
            Model = "models/Items/combine_rifle_ammo01.mdl",
            Price = 250,
            ID = "p_rocketboots",
        },
        {
            Name = "Light Saber",
            Class = "weapon_lightsaber",
            Model = "models/lego/lego star wars/lightsaber.mdl",
            Price = 50,
            ID = "p_lightsaber",
        },
        {
            Name = "Healing Magic",
            Class = "zen_healing_m",
            Model = "models/props_lab/bindergreen.mdl",
            Price = 50,
            ID = "p_healing",
        },
        {
            Name = "Damascus Sword",
            Class = "m9k_damascus",
            Model = "models/weapons/w_damascus_sword.mdl",
            Price = 10,
            ID = "p_damascus",
        },
        {
            Name = "Spider Man SWEP",
            Class = "spiderman's_swepalt2",
            Model = "models/weapons/w_pistol.mdl",
            Price = 20,
            ID = "p_spiderman",
        },
        {
            Name = "M202",
            Class = "m9k_m202",
            Model = "models/weapons/v_m202.mdl",
            Price = 60,
            ID = "p_m202",
        },
        {
            Name = "Drilldo",
            Class = "drilldo",
            Model = "models/jaanus/w_drilldo.mdl",
            Price = 40,
            ID = "p_drilldo",
        },
        {
            Name = "Deployable Shield",
            Class = "deployable_shield",
            Model = "models/bshields/dshield.mdl",
            Price = 40,
            ID = "p_deployshield",
        },
        {
            Name = "Pipe",
            Class = "weapon_hl2pipe",
            Model = "models/props_canal/mattpipe.mdl",
            Price = 40,
            ID = "p_pipe",
        },
    },
}

JobCreator.PoliceDefaultWeapons = {"weapon_cuff_police", "arrest_stick", "unarrest_stick", "weaponchecker", "weapon_seize", "stungun"}

