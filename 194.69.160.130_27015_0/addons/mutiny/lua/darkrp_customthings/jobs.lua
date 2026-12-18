-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_customthings/jobs.lua
local ipairs = ipairs

local vipGroups = {
    ["vip"] = true,
    ["vip+"] = true,
    ["mvp"] = true,
    ["mvp+"] = true,
    ["reserve-staff"] = true,
    ["t-moderator"] = true,
    ["moderator"] = true,
    ["senior-moderator"] = true,
    ["administrator"] = true,
    ["headadmin"] = true,
    ["serverdirector"] = true,
    ["senioradmin"] = true,
    ["superadmin"] = true
}

local vip2Groups = {
    ["mvp"] = true,
    ["mvp+"] = true,
    ["vip+"] = true,
    ["reserve-staff"] = true,
    ["t-moderator"] = true,
    ["moderator"] = true,
    ["senior-moderator"] = true,
    ["administrator"] = true,
    ["headadmin"] = true,
    ["serverdirector"] = true,
    ["senioradmin"] = true,
    ["superadmin"] = true
}

local vip3Groups = {
    ["mvp"] = true,
    ["mvp+"] = true,
    ["reserve-staff"] = true,
    ["t-moderator"] = true,
    ["moderator"] = true,
    ["senior-moderator"] = true,
    ["administrator"] = true,
    ["headadmin"] = true,
    ["serverdirector"] = true,
    ["senioradmin"] = true,
    ["superadmin"] = true
}

local staffGroups = {
    ["reserve-staff"] = true,
    ["t-moderator"] = true,
    ["moderator"] = true,
    ["senior-moderator"] = true,
    ["administrator"] = true,
    ["headadmin"] = true,
    ["serverdirector"] = true,
    ["senioradmin"] = true,
    ["superadmin"] = true
}

TEAM_SEWER = DarkRP.createJob("Sewer Dweller", {
    color = Color(0, 130, 10, 255),
    model = "models/player/zombie_fast.mdl",
    description = [[<center><b>You lurk in the sewers waiting for any prey that may enter.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)<br/>Sewer Dwellers are KOS to all players and can KOS all players. They may only go above ground during a purge.</center>]],
    weapons = {},
    command = "sewer",
    max = 10,
	admin = 0,
    isHTML = true,
    salary = 40,
    rank = "",
    vote = false,
    hasLicense = false,
    category = "Citizens", PlayerSpawn = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1.5, GAMEMODE.Config.runspeed * 1.5) end,
    PlayerDeath = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1, GAMEMODE.Config.runspeed * 1) end,
	PlayerLoadout = function(ply)
        ply.GivingGooseWep = true
        ply:SetArmor(150)
        ply:SetHealth(150)
        ply:SetMaxHealth(150)
        ply:Give("swep_am_monster")
        ply:Give("weapon_hl2pipe")
        ply:Give("weapon_hl2brokenbottle")
        ply:Give("m9k_harpoon")
        ply.GivingGooseWep = false
    end,
    PlayerCanPickupWeapon = function(ply)
        if not ply.GivingGooseWep then return false end
    end,
})

TEAM_LEAN = DarkRP.createJob("Lean Producer", {
    color = Color(157, 0, 214, 255),
    model = {
        "models/player/hostage/hostage_01.mdl",
        "models/player/hostage/hostage_04.mdl"
    },
    description = [[<center><b>Make some lean and / or sell it to a buyer / player for some temporary speed boosts</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {},
    command = "leanproducer",
    max = 4,
    salary = 25,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    candemote = true,
    category = "Criminals"
})

TEAM_COCAINE = DarkRP.createJob("Cocaine Cook", {
    color = Color(230, 238, 242, 255),
    model = {
        "models/player/group03/male_07.mdl",
        "models/player/group03/male_09.mdl",
        "models/player/hostage/hostage_04.mdl"
    },
    description = [[<center><span style='color:rgb(255,105,180);'><b>VIP+</b></span><br/><b>Run the cocaine factory. Buy your equipment, work the full chain from leaf to packed product, then sell closed boxes to Tyrone Johnson for serious money.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {},
    command = "cocainecook",
    max = 4,
    salary = 45,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    candemote = true,
    category = "Criminals",
    customCheck = function(ply)
        return vip2Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "This job is for VIP+ members and above.",
})

TEAM_NUCLEAR = DarkRP.createJob("Nuclear Engineer", {
    color = Color(95, 200, 95, 255),
    model = {"models/player/riot.mdl"},
    description = [[<center><b>Operate an RBMK nuclear reactor for profit. Buy fuel, run the core hot to sell the power, and pray you never lose control. A meltdown destroys everything you and your gang own.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {},
    command = "nuclearengineer",
    max = 15,
    salary = 45,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    candemote = true,
    category = "Citizens",
    customCheck = function(ply)
        return ply:GetNWBool("MNadalUnlocked", false)
    end,
    CustomCheckFailMsg = "Find Nuclear Nadal and pass his safety test to earn your engineer license.",
})

if CLIENT and RPExtraTeams[TEAM_NUCLEAR] then
    RPExtraTeams[TEAM_NUCLEAR].__isCustomXeninJob = true
end

TEAM_WINEMAKER = DarkRP.createJob("Wine Maker", {
    color = Color(158, 38, 228, 255),
    model = {
        "models/player/odessa.mdl",
        "models/player/group01/female_02.mdl"
    },
    description = [[<center><b>Run your own vineyard. Harvest grapes, press them, ferment the must in barrels, fill bottles from the tank, then sell your wine to the merchant for a steady fortune.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {},
    command = "winemaker",
    max = 6,
    salary = 45,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    candemote = true,
    category = "Citizens",
})

TEAM_HOTEL = DarkRP.createJob("Hotel Owner", {
    color = Color(100, 250, 100, 255),
    model = {"models/player/mossman.mdl"},
    description = [[<center><b>This job will require you to run the hotel. Set a price for your rooms and see about hiring staff to help you.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {},
    command = "hotelowner",
    max = 1,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Citizens",
})

TEAM_CASINO = DarkRP.createJob("Casino Owner", {
    color = Color(100, 250, 100, 255),
    model = {"models/player/hostage/hostage_02.mdl"},
    description = [[<center><b>Build the ultimate Gambling paradise!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {},
    command = "casinoowner",
    max = 2,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Citizens",
})

TEAM_JEDI = DarkRP.createJob("Jedi", {
    color = Color(173, 216, 230, 255),
    model = {"models/kaiido/mace_windu.mdl",
"models/player/luke_skywalker.mdl",
"models/tfa/comm/gg/pm_sw_yoda.mdl"},
description = [[<center><span style='color:rgb(255,105,180);'><b>VIP+</span><br/>You are a master of the force! Fight the evil in downtown with your Jedi Powers & Lightsaber!</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)</center>]],
    weapons = {"weapon_lightsaber", "arrest_stick", "unarrest_stick", "weapon_cuff_police", "stungun", "weaponchecker", "weapon_seize"},
    command = "jedi",
    max = 2,
    salary = 10000,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Government",
    customCheck = function(ply)
        return vip2Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "You must be VIP+ to access this job (!donate)"
})

TEAM_KIDNAP = DarkRP.createJob("Kidnapper", {
    color = Color(0, 146, 0, 255),
    model = {"models/player/player_simon_henriksson.mdl"},
    description = [[<center><span style='color: rgb(230,230,250);'><b>VIP</span><br/>You are always lurking, waiting for your next victim! You are able to capture a player and hold them hostage for no longer than 10 minutes.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {"weapon_kidnapper", "weapon_cuff_elastic", "m9k_hk45"},
    command = "kidnapper",
    max = 2,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Criminals",
    customCheck = function(ply)
        return vipGroups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP Job (!donate)"
})

TEAM_BANKER = DarkRP.createJob("Banker", {
    color = Color(160, 100, 100, 255),
    model = {"models/player/gman_high.mdl"},
    description = [[<center><i>Protect the bank at all costs.</i></center><br/><center>You may accept player valuables in order to store for a fee.</i></center><br/><center>You may only base with <code style='color: rgb(123, 175, 237)'>Bank Security</code>.&#9989</center><br/><center><b>Elected only.</b> Speak to the <code style='color: rgb(96, 186, 255)'>Bank Board Clerk</code> to stand for election.</center>]],
    weapons = {"weaponchecker", "stunstick"},
    command = "banker",
    max = 1,
    isHTML = true,
    banker = true,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    vote = false,
    hasLicense = false,
    category = "Citizens",
})

TEAM_FIGHTCLUB = DarkRP.createJob("Fight Club Manager", {
    color = Color(165, 42, 42, 255),
    model = {"models/player/guerilla.mdl"},
    description = [[<center><b>Create and manage a fight club, hire fighters & put on amazing shows for your guests</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {},
    command = "fightclub",
    max = 1,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Citizens",
})

TEAM_PURGEGUY = DarkRP.createJob("Purge Guy", {
    color = Color(255, 100, 100, 255),
    model = {
        "models/player/guard_pack/guard_09.mdl",
    },
    description = [[]],
    weapons = {},
    command = "purgeguy",
    max = 1,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    vote = false,
    hasLicense = false,
    category = "Custom Jobs",
 customCheck = function(ply)
        return CLIENT or table.HasValue({"STEAM_0:0:49918783"}, ply:SteamID())
    end,
    CustomCheckFailMsg = "This is a Custom Job. Buy one @ mutinynetwork.com/donate",
})

TEAM_STREETPERF = DarkRP.createJob("Street Performer", {
    color = Color(160, 100, 100, 255),
    model = {"models/player/corpse1.mdl"},
    description = [[<center><b>Play the Piano, dance or sing - keep the public entertained at all cost!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)</center>]],
    weapons = {},
    command = "streetperf",
    max = 4,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Citizens",
})

TEAM_SECURITY = DarkRP.createJob("Security Guard", {
    color = Color(255, 100, 100, 255),
    model = {
        "models/player/guard_pack/guard_09.mdl",
        "models/player/guard_pack/guard_02.mdl",
        "models/player/guard_pack/guard_05.mdl",
        "models/player/guard_pack/guard_03.mdl"
    },
    description = [[<center><b>You can be hired to protect someone's property from intruders or damage. Make sure to keep close surveillance on who enters the building.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)</center>]],
    weapons = {"m9k_usp", "stungun", "weapon_cuff_police"},
    command = "security",
    max = 5,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Citizens",
})

TEAM_FREERUNNER = DarkRP.createJob("Freerunner", {
    color = Color(244, 89, 66, 255),
    model = {"models/player/p2_chell.mdl"},
    description = [[<center><span style='color: rgb(230,230,250);'><b>VIP</span><br/>Run, jump, slide. Use your parkouring abilities and speed boost to steal some stuff</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {"climb_swep2", "bkeypads_cracker", "lockpick"},
    command = "freerunner",
    max = 2,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Criminals",
    PlayerSpawn = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1.333, GAMEMODE.Config.runspeed * 1.333) end,
    PlayerDeath = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1, GAMEMODE.Config.runspeed * 1) end,
    customCheck = function(ply)
        return vipGroups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP+ Job (!donate)"
})

TEAM_THIEF = DarkRP.createJob("Thief", {
    color = Color(0, 0, 0, 255),
    model = {"models/player/group01/cookies114.mdl"},
    description = [[<center><b>Take what doesn't belong to you. Use stealth or force to break into bases and take what you can.</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {"lockpick", "bkeypads_cracker", "swep_pickpocket"},
    command = "thief",
    max = 20,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Criminals",
})

TEAM_MTHIEF = DarkRP.createJob("Master Thief", {
    color = Color(0, 0, 0, 255),
    model = {"models/player/terrorist/terrorist.mdl"},
    description = [[<center><span style='color: rgb(230,230,250);'><b>VIP</span><br/>You've mastered the art of being a thief. You can gain access to bases faster and know exactly what you're doing.</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {"pro_lockpick", "bkeypads_cracker", "swep_pickpocket"},
    command = "masterthief",
    max = 10,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Criminals",
    customCheck = function(ply)
        return vipGroups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP Job (!donate)"
})

TEAM_HITMAN = DarkRP.createJob("Hitman", {
    color = Color(0, 140, 0, 255),
    model = {"models/player/leet.mdl"},
    description = [[<center><b>People can pay you to kill someone. Make sure to keep a low profile because if you're caught you could end up in prison.</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No) <br/>You may, however, break into a base for the sole person of killing your target</center>]],
    weapons = {"lockpick", "bkeypads_cracker"},
    command = "hitman",
    max = 4,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    vote = false,
    isHTML = true,
    hasLicense = false,
    category = "Criminals",
})

TEAM_TERRORIST = DarkRP.createJob("Osama Bin Laden", {
    color = Color(165, 42, 42, 255),
    model = {"models/code_gs/osama/osamaplayer.mdl"},
    description = [[<center><span style='color:rgb(255,105,180);'><b>VIP+</span><br/>You are a Saudi Son - with US Funded Weapons spread your revolution across downtown!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No) <br/></center>]],
    weapons = {"m9k_ak47", "weapon_suicidebomber", "m9k_suicide_bomb"},
    command = "terroristq",
    max = 1,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Criminals",
    customCheck = function(ply)
        return vip2Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP+ Job (!donate)"

})

TEAM_TERRORISTM = DarkRP.createJob("Taliban Member", {
    color = Color(165, 42, 42, 255),
    model = {"models/player/phoenix.mdl", "models/player/guerilla.mdl"},
description = [[<center><span style='color:rgb(255,105,180);'><b>VIP+</span><br/>You are a follower of Osama Bin Laden. Use your weapons and spread your revolution across downtown!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)<br/> </center>]],
    weapons = {"m9k_ak47", "m9k_suicide_bomb"},
    command = "terroristm",
    max = 2,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Criminals",
    customCheck = function(ply)
        return vip2Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP+ Job (!donate)"
})

TEAM_NINJA = DarkRP.createJob("Ninja", {
    color = Color(144, 238, 144, 255),
    model = {"models/player/ninjuerilla.mdl"},
    description = [[<center><span style='color:rgb(255,105,180);'><b>VIP+</span><br/>With a heritage dating all the way back to ancient Japan - the Ninja climbs in the shadows.</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)<br/></center>]],
    weapons = {"m9k_val", "pro_lockpick", "spiderman's_swepalt2", "m9k_damascus", "swep_pickpocket", "bkeypads_cracker"},
    command = "ninja",
    max = 3,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    vote = false,
    isHTML = true,
    hasLicense = false,
    category = "Criminals",
    customCheck = function(ply)
        return vip2Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP+ Job (!donate)"
})

TEAM_SPY = DarkRP.createJob("Spy", {
    color = Color(144, 238, 144, 255),
    model = {"models/player/spyplayer/spy.mdl"},
    description = [[<center><span style='color: rgb(138,43,226);'><b>MVP</span><br/>Assist the Government in tracking down dangerous criminals with your Disguise abilities!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)<br/></center>]],
    weapons = {"bkeypads_cracker", "pro_lockpick", "m9k_colt1911", "stungun", "weapon_cuff_police", "arrest_stick", "unarrest_stick", "swep_disguise_briefcase", "stunstick", "weaponchecker", "weapon_seize"},
    command = "spy",
    max = 2,
    salary = 12500,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Government",
    customCheck = function(ply)
        return vip3Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "MVP Job (!donate)"
})

TEAM_ADVANCEDHITMAN = DarkRP.createJob("Advanced Hitman", {
    color = Color(0, 140, 0, 255),
    model = {"models/player/hitman_absolution_47_classic.mdl"},
    description = [[<center><span style='color: rgb(230,230,250);'><b>VIP</span><br/>You've mastered being a hitman, you work best alone and always have a sniper at the ready. People can pay you to kill someone. Make sure to keep a low profile because if you're caught you could end up in prison.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)<br/></center>]],
    weapons = {"m9k_m24", "m9k_usp", "pro_lockpick", "bkeypads_cracker", "swep_disguise_briefcase"},
    command = "advancedhitman",
    max = 2,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Criminals",
    customCheck = function(ply)
        return vipGroups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP Job (!donate)"
})

TEAM_GANG = DarkRP.createJob("Mafia Member", {
    color = Color(50, 50, 50, 255),
    model = {
        "models/humans/mafia/male_02.mdl",
        "models/humans/mafia/male_03.mdl",
        "models/humans/mafia/male_04.mdl",
        "models/humans/mafia/male_05.mdl",
        "models/humans/mafia/male_06.mdl",
        "models/humans/mafia/male_07.mdl",
    },
    description = [[<center><b>A violent criminal who will do anything for cash. Being part of a gang can make you a target for the police so make sure not to get caught.</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)<br/></center>]],
    weapons = {"lockpick", "m9k_ragingbull"},
    command = "gangster",
    max = 10,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Gangsters",
})

TEAM_TSF_O = DarkRP.createJob("TSF Operative", {
    color = Color(255, 180, 51),
    model = "models/player/riot.mdl",
    description = [[<center><span style='color: rgb(230,230,250);'><b>VIP</span><br/>TSF are highly trained and a highly skilled quick reaction force. They tackle High Level organised crime around Downtown.</b></center>]],
    weapons = {
        "deployable_shield",
        "weapon_cuff_police",
        "stungun",
        "zgo2_sniffer",
        "m9k_scar",
        "arrest_stick",
        "door_ram",
        "weaponchecker",
        "med_kit",
"unarrest_stick",
"weapon_sh_doorcharge",
"weapon_sh_detector",
"stunstick",
"weapon_seize"
    },
    command = "tsf_o",
    max = 1,
    salary = 13500,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = true,
    category = "TSF",
    customCheck = function(ply)
        return vipGroups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP Job (!donate)",
    canDemote = false,
    PlayerSpawn = function(ply)
        ply:SetHealth(100)
        ply:SetMaxHealth(100)
        ply:SetArmor(75)
        ply:SetMaxArmor(75)
    end,
})

TEAM_SITH = DarkRP.createJob("Sith", {
    color = Color(191, 64, 191, 255),
    model = "models/grealms/characters/kyloren/kyloren.mdl",
    description = [[<center><span style='color:rgb(255,105,180);'><b>VIP+</span><br/>	You have mastered the Dark Side of the force, You fight with hatred and anguish... Fight against the Jedi and cause havoc amongst the city.</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)<br/></center>]],
    weapons = {"weapon_lightsaber", "pro_lockpick", "bkeypads_cracker"},
    command = "sith",
    max = 2,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    vote = false,
    isHTML = true,
    hasLicense = false,
    category = "Criminals",
    customCheck = function(ply)
        return vip2Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP+ Job (!donate)"
})

TEAM_TSF_C = DarkRP.createJob("TSF Commander", {
    color = Color(255, 180, 51),
    model = "models/player/combine_super_soldier.mdl",
    description = [[<center><span style='color: rgb(138,43,226);'><b>MVP</span><br/> TSF are highly trained and a highly skilled quick reaction force. They tackle High Level organised crime around Downtown.</b></center>]],
    weapons = {
        "heavy_shield",
        "weapon_cuff_police",
        "stungun",
        "m9k_mp5sd",
        "m9k_m4a1",
        "arrest_stick",
        "unarrest_stick",
        "door_ram",
        "weaponchecker",
        "med_kit",
        "zgo2_sniffer",
"weapon_sh_doorcharge",
"m9k_dbarrel",
"weapon_sh_detector",
"stunstick",
"weapon_seize"
    },
    command = "tsf_c",
    max = 1,
    salary = 21000,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = true,
    category = "TSF",
    customCheck = function(ply)
        return vip3Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "MVP Job (!donate)",
    canDemote = false,
       PlayerSpawn = function(ply)
        ply:SetHealth(100)
        ply:SetMaxHealth(100)
        ply:SetArmor(125)
        ply:SetMaxArmor(125)
    end,
})

TEAM_TSF_B = DarkRP.createJob("TSF Breacher", {
    color = Color(255, 180, 51),
    model = "models/player/combine_soldier.mdl",
    description = [[<center><span style='color:rgb(255,105,180);'><b>VIP+</span><br/>TSF are highly trained and a highly skilled quick reaction force. They tackle High Level organised crime around Downtown.</b></center>]],
    weapons = {
        "heavy_shield",
        "weapon_cuff_police",
        "stungun",
        "m9k_mp5sd",
        "unarrest_stick",
        "arrest_stick",
        "door_ram",
        "zgo2_sniffer",
        "weaponchecker",
           "m9k_usas",
"weapon_sh_doorcharge",
"weapon_sh_detector",
"stunstick",
"weapon_seize"},
    command = "tsf_b",
    max = 1,
    salary = 18500,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = true,
    category = "TSF",
    customCheck = function(ply)
        return vip2Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP+ Job (!donate)",
    canDemote = false,
    PlayerSpawn = function(ply)
         ply:SetHealth(100)
        ply:SetMaxHealth(100)
        ply:SetArmor(100)
        ply:SetMaxArmor(100)
    end,
})

TEAM_SWAT = DarkRP.createJob("SWAT", {
    color = Color(50, 50, 255, 255),
    model = {
        "models/gta5/player/swatpm.mdl",},
description = [[<center><b>Help the cops with these criminals.</b></center>]],
    weapons = {"arrest_stick", "unarrest_stick", "m9k_usp", "riot_shield", "stunstick", "door_ram", "weapon_cuff_police", "m9k_mp5", "stungun", "zgo2_sniffer", "weaponchecker", "weapon_seize"},
    command = "swat",
    max = 6,
    isHTML = true,
    salary = 14500,
    admin = 0,
    vote = false,
    hasLicense = true,
    category = "Government",
customCheck = function(ply) return ply:sam_get_play_time() >= 2*3600 end,
CustomCheckFailMsg = "Requires: 2 Hours play time",
    PlayerSpawn = function(ply)
        ply:SetMaxHealth(100)
        ply:SetHealth(100)
        ply:SetArmor(100)
		GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1.05, GAMEMODE.Config.runspeed * 1.05)
    end,
})

TEAM_SWATL = DarkRP.createJob("SWAT Leader", {
    color = Color(50, 50, 255, 255),
    model = {"models/gta5/player/swatpm.mdl"},
    description = [[<center><span style='color:rgb(255,105,180);'><b>VIP+</span><br/>Lead the Swat team and kill them criminals.</b></center>]],
    weapons = {"arrest_stick", "unarrest_stick", "m9k_m92beretta", "stunstick", "door_ram", "heavy_shield", "weapon_cuff_police", "m9k_acr", "stungun", "zgo2_sniffer", "weaponchecker", "weapon_seize"},
    command = "swatleader",
    max = 1,
    salary = 16000,
    admin = 0,
    vote = false,
    hasLicense = true,
    isHTML = true,
    category = "Government",
    customCheck = function(ply)
        return vip2Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP+ Job (!donate)",
    PlayerSpawn = function(ply)
        ply:SetMaxHealth(100)
        ply:SetHealth(100)
        ply:SetArmor(120)
		GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1.05, GAMEMODE.Config.runspeed * 1.05)
    end,
   PlayerDeath = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1, GAMEMODE.Config.runspeed * 1) end,
})

TEAM_SWATM = DarkRP.createJob("SWAT Medic", {
    color = Color(50, 50, 255, 255),
    model = {
	"models/gta5/player/swatpm.mdl",},
    description = [[<center><span style='color: rgb(230,230,250);'><b>VIP</span><br/>Support your SWAT Members as a medic, Make sure they dont die.</b></center>]],
    weapons = {"arrest_stick", "unarrest_stick", "m9k_m92beretta", "stunstick", "door_ram", "weapon_cuff_police", "m9k_mp5", "med_kit", "stungun", "zgo2_sniffer", "weaponchecker", "riot_shield", "weapon_armorkit", "weapon_seize"},
    command = "swatmedic",
    max = 2,
    salary = 14500,
    admin = 0,
    vote = false,
    hasLicense = true,
    isHTML = true,
    category = "Government",
    customCheck = function(ply)
        return vipGroups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP Job (!donate)",
    PlayerSpawn = function(ply)
        ply:SetMaxHealth(100)
        ply:SetHealth(100)
        ply:SetArmor(120)
		GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1.05, GAMEMODE.Config.runspeed * 1.05)
    end,
     PlayerDeath = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1, GAMEMODE.Config.runspeed * 1) end,
})

TEAM_SWATS = DarkRP.createJob("SWAT Sniper", {
    color = Color(50, 50, 255, 255),
    model = {"models/gta5/player/swatpm.mdl",
	},
    description = [[<center><span style='color: rgb(230,230,250);'><b>VIP</span><br/>Get on that building and take down them criminals.</b></center>]],
    weapons = {"arrest_stick", "unarrest_stick", "m9k_deagle", "stunstick", "door_ram", "m9k_m24", "stungun", "zgo2_sniffer", "weaponchecker", "weapon_cuff_police", "weapon_seize"},
    command = "swatsniper",
    max = 4,
    salary = 14500,
    admin = 0,
    vote = false,
    hasLicense = true,
    isHTML = true,
    category = "Government",
    customCheck = function(ply)
        return vipGroups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP Job (!donate)",
    PlayerSpawn = function(ply)
        ply:SetMaxHealth(100)
        ply:SetHealth(100)
        ply:SetArmor(120)
		GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1.05, GAMEMODE.Config.runspeed * 1.05)
    end,
    PlayerDeath = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1, GAMEMODE.Config.runspeed * 1) end,
})

TEAM_JUG = DarkRP.createJob("Big Boss", {
    color = Color(50, 50, 255, 255),
    model = {"models/player/big_boss.mdl"},
    description = [[<center><span style='color:rgb(255,105,180);'><b>VIP+</span><br/>You're a walking tank and are very powerful. You have a lot more armour and can take a beating.</b></center>]],
    weapons = {"arrest_stick", "unarrest_stick", "m9k_deagle", "stunstick", "door_ram", "m9k_m249lmg", "weapon_cuff_police", "stungun", "zgo2_sniffer", "weaponchecker", "weapon_seize"},
    command = "juggernaut",
    max = 1,
    salary = 21000,
    admin = 0,
    vote = false,
    isHTML = true,
    hasLicense = true,
    category = "Government",
    customCheck = function(ply)
        return vip2Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP+ Job (!donate)",
    PlayerSpawn = function(ply)
        ply:SetMaxHealth(150)
        ply:SetHealth(100)
        ply:SetArmor(100)
		GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1.05, GAMEMODE.Config.runspeed * 1.05)
    end,
    PlayerDeath = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1, GAMEMODE.Config.runspeed * 1) end,
})

TEAM_CITIZEN = DarkRP.createJob("Citizen", {
    color = Color(20, 150, 20, 255),
    model = {
        "models/player/group01/male_01.mdl",
        "models/player/Group01/Male_02.mdl",
        "models/player/Group01/male_03.mdl",
        "models/player/Group01/Female_01.mdl",
        "models/player/Group01/Female_02.mdl",
        "models/player/Group01/Female_03.mdl",
    },
    description = [[<center><b>The Citizen is the most basic level of society you can hold besides being a hobo. You have no specific role in city life.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)</center>]],
    weapons = {},
    command = "citizen",
    max = 0,
    salary = 15,
    admin = 0,
    vote = false,
    hasLicense = false,
    isHTML = true,
    candemote = false,
    category = "Citizens",
})

TEAM_PHARMACIST = DarkRP.createJob("Pharmacist", {
    color = Color(173, 216, 230, 255),
    model = {
        "models/player/kleiner.mdl"
    },
    description = [[<center><b>You are the local Pharmacist, create drugs and sell them for profit!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {"pocket"},
    command = "pharmacist",
    max = 4,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    candemote = false,
    category = "Citizens",
})

TEAM_OFFICER = DarkRP.createJob("Police Officer", {
    color = Color(0, 0, 255, 255),
    model = {
        "models/gta5/player/citycoppm.mdl",},
    description = [[<center><b>Handcuff players to arrest them.You advert RFA (Reason For Arrest) after arresting someone. Use /wanted <name> to make someone wanted by police.Use /warrant <name> to initiate a police raid.</b></center>]],
    weapons = {"arrest_stick", "unarrest_stick", "m9k_m92beretta", "stunstick", "door_ram", "weapon_cuff_police", "stungun", "zgo2_sniffer", "weaponchecker", "weapon_seize"},
    command = "police",
    max = 10,
    salary = 12000,
    admin = 0,
    vote = false,
    isHTML = true,
    hasLicense = true,
    ammo = {
        ["pistol"] = 60,
    },
    category = "Government",
customCheck = function(ply) return ply:sam_get_play_time() >= 1*3600 end,
CustomCheckFailMsg = "Requires: 1 Hour play time",
    PlayerSpawn = function(ply)
        ply:SetMaxHealth(100)
        ply:SetHealth(100)
        ply:SetArmor(50)
        GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1.05, GAMEMODE.Config.runspeed * 1.05)
    end,
    PlayerDeath = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1, GAMEMODE.Config.runspeed * 1) end,

})

TEAM_MOB = DarkRP.createJob("Mafia Leader", {
    color = Color(25, 25, 25, 255),
    model = {"models/vito.mdl"},
    description = [[<center><b>The Mob boss is the boss of the criminals in the city. With his power he coordinates the gangsters and forms an efficient crime organization. He has the ability to break into houses by using a lockpick. The Mob boss posesses the ability to unarrest you.</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)<br/></center>]],
    weapons = {"lockpick", "unarrest_stick", "m9k_thompson"},
    command = "mobboss",
    max = 1,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Gangsters",
})

TEAM_BLOOD = DarkRP.createJob("Bloodz Member", {
    color = Color(255, 0, 0, 255),
    model = {"models/player/bloodz/slow_2.mdl", "models/player/bloodz/slow_3.mdl"},
    description = [[<center><b>You are a member of the Bloodz Gang, the Cripz are your enemies.</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)<br/></center>]],
    weapons = {"m9k_hk45"},
    command = "bloodz",
    max = 10,
    admin = 0,
    salary = 180,
    rank = "",
    vote = false,
    isHTML = true,
    hasLicense = false,
    category = "Gangsters",
    PlayerLoadout = function(ply)
        ply:SetArmor(20)
    end
})

TEAM_BLOODLEADER = DarkRP.createJob("Bloodz Leader", {
    color = Color(255, 0, 0, 255),
    model = "models/player/bloodz/slow_1.mdl",
    description = [[<center><b>You are the leader of the Bloodz Gang, the Cripz are your enemies.</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)<br/></center>]],
    weapons = {"m9k_tec9", "m9k_uzi", "unarrest_stick", "lockpick"},
    command = "bloodzleader",
    max = 1,
    admin = 0,
    salary = 380,
    rank = "",
    vote = false,
    isHTML = true,
    hasLicense = false,
    category = "Gangsters",
    PlayerLoadout = function(ply)
        ply:SetArmor(40)
    end
})

TEAM_CRIP = DarkRP.createJob("Cripz Member", {
    color = Color(173, 216, 230, 255),
    model = {"models/player/cripz/slow_3.mdl", "models/player/cripz/slow_1.mdl"},
    description = [[<center><b>You are a member of the Cripz Gang, the Bloodz are your enemies.</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)<br/></center>]],
    weapons = {"m9k_hk45"},
    command = "cripz",
    max = 10,
    admin = 0,
    salary = 180,
    rank = "",
    vote = false,
    isHTML = true,
    hasLicense = false,
    category = "Gangsters",
    PlayerLoadout = function(ply)
        ply:SetArmor(20)
    end
})

TEAM_CRIPLEADER = DarkRP.createJob("Cripz Leader", {
    color = Color(173, 216, 230, 255),
    model = "models/player/cripz/slow_2.mdl",
    description = [[<center><b>You are the leader of the Cripz Gang, the Bloodz are your enemies.</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)<br/></center>]],
    weapons = {"m9k_tec9", "m9k_uzi", "unarrest_stick", "lockpick"},
    command = "cripzleader",
    max = 1,
    admin = 0,
    salary = 380,
    rank = "",
    vote = false,
    isHTML = true,
    hasLicense = false,
    category = "Gangsters",
    PlayerLoadout = function(ply)
        ply:SetArmor(40)
    end
})

TEAM_GUN = DarkRP.createJob("Gun Dealer", {
    color = Color(255, 140, 0, 255),
    model = {"models/player/monk.mdl"},
    description = [[<center><b>You must sell guns, You may not self supply, You cannot base with criminals</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)<br/></center>]],
    weapons = {},
    command = "gundealer",
    max = 5,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = true,
    category = "Citizens",
 })

TEAM_BMD = DarkRP.createJob("Black Market Dealer", {
    color = Color(255, 140, 0, 255),
    model = {"models/player/guerilla.mdl"},
description = [[<center><b><span style='color: rgb(230,230,250);'><b>VIP</span><br/>Set up a black market shop and sell your weapons to people. Make sure you have a gun license before selling as you could get arrested.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)<br/></center>]],
    weapons = {},
    command = "bmd",
    max = 3,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    vote = false,
    isHTML = true,
    hasLicense = true,
    category = "Criminals",
    customCheck = function(ply)
        return vipGroups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP Job (!donate)"
})

TEAM_MEDIC = DarkRP.createJob("Medic", {
    color = Color(47, 79, 79, 255),
    model = {
        "models/player/Group03m/female_02.mdl",
        "models/player/Group03m/male_04.mdl",
        "models/player/Group03m/male_01.mdl"
        },
    description = [[<center><b>With your medical knowledge you work to restore players to full health. Do not base with criminals (the bad), You may open up a shop.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)<br/></center>]],
    weapons = {"med_kit", "weapon_armorkit"},
    command = "medic",
    max = 3,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    vote = false,
    isHTML = true,
    hasLicense = false,

    category = "Citizens",
})

TEAM_CHIEF = DarkRP.createJob("Police Chief", {
    color = Color(0, 0, 255, 255),
    model = {"models/gta5/player/armoredcitycoppm.mdl"},
    description = [[<center><b>Lead the police force to great success.</b></center>]],
    weapons = {"arrest_stick", "unarrest_stick", "m9k_mossberg590", "m9k_deagle", "stunstick", "door_ram", "weapon_cuff_police", "riot_shield", "stungun", "zgo2_sniffer", "weaponchecker", "weapon_seize"},
    command = "chief",
    max = 1,
    salary = 15000,
    admin = 0,
    vote = false,
    hasLicense = true,
    isHTML = true,
    chief = true,
    ammo = {
        ["pistol"] = 60,
    },
    category = "Government",
customCheck = function(ply) return ply:sam_get_play_time() >= 2*3600 end,
CustomCheckFailMsg = "Requires: 2 Hours play time",
    PlayerSpawn = function(ply)
        ply:SetMaxHealth(100)
        ply:SetHealth(100)
        ply:SetArmor(100)
        GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1.05, GAMEMODE.Config.runspeed * 1.05)
    end,
    PlayerDeath = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1, GAMEMODE.Config.runspeed * 1) end,
})

TEAM_MAYOR = DarkRP.createJob("Mayor", {
    color = Color(150, 20, 20, 255),
    model = {"models/player/breen.mdl"},
    description = [[<center><b>The Mayor of the city creates laws to govern the city.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)<br/>If you are the mayor you may create and accept warrants. Type /wanted <name>  to warrant a player. Type /lockdown initiate a lockdown of the city. Everyone must be inside during a lockdown. The cops patrol the area./unlockdown to end a lockdown You may not directly enforce the law, that's what your police are for </center>]],
    weapons = {"unarrest_stick", "weaponchecker", "riot_shield", "arrest_stick", "weapon_cuff_police", "weapon_seize"},
    command = "mayor",
    max = 1,
    salary = 8000,
    admin = 0,
    vote = true,
    hasLicense = true,
    isHTML = true,
    mayor = true,
    category = "Government",
    canDemote = false,
    PlayerSpawn = function(ply)
        ply:SetArmor(25)
    end,
})

TEAM_MAYORW = DarkRP.createJob("Mayor's Wife", {
    color = Color(150, 20, 20, 255),
    model = {"models/player/mossman_arctic.mdl"},
    description = [[<center><b>Your husband is the Mayor! Use your over him to influence the cities politics.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)<br/></center>]],
    weapons = {"heavy_shield", "weapon_seize"},
    command = "mayorwife",
    max = 1,
    salary = 4000,
    admin = 0,
    vote = false,
    hasLicense = true,
    isHTML = true,
    category = "Government",
    PlayerSpawn = function(ply)
        ply:SetArmor(25)
    end,
})

TEAM_MAYORB = DarkRP.createJob("Mayors Bodyguard", {
    color = Color(150, 20, 20, 255),
    model = {"models/player/barney.mdl"},
    description = [[<center><b>	You may not counter a raid unless you are doing so to protect the mayor (like PD raid while mayor is inside)</b></center>]],
    weapons = {"m9k_mp5sd", "weaponchecker", "med_kit", "weapon_seize"},
    command = "mayorbodyguard",
    max = 2,
    salary = 10000,
    admin = 0,
    vote = false,
    isHTML = true,
    hasLicense = true,
    category = "Government",
customCheck = function(ply) return ply:sam_get_play_time() >= 3*3600 end,
CustomCheckFailMsg = "Requires: 3 Hours play time",

})

TEAM_HOBO = DarkRP.createJob("Hobo", {
    color = Color(80, 45, 0, 255),
    model = {"models/jessev92/player/l4d/m9-hunter.mdl"},
    description = [[<center>The lowest member of society. Everybody laughs at you. You have no home. Beg for your food and money. Make your own wooden home somewhere in a corner or outside someone else's door, You may build on sidewalks, not on streets, You may not block off any NPCs or entrances.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)<br/></center>]],
    weapons = {"weapon_bugbait", "weapon_hl2brokenbottle", "weapon_hl2pipe"},
    command = "hobo",
    max = 0,
    salary = 0,
    admin = 0,
    vote = false,
    isHTML = true,
    hasLicense = false,
    candemote = false,
    hobo = true,
    category = "Citizens"
})

TEAM_HOBOKING = DarkRP.createJob("Hobo King", {
    color = Color(80, 45, 0, 255),
    model = {"models/player/charple.mdl"},
    description = [[<center><span style='color:rgb(255,105,180);'><b>VIP</span><br/>The lowest member of society. Everybody laughs at you. You have no home. Beg for your food and money. Make your own wooden home somewhere in a corner or outside someone else's door. You may build on sidewalks, not on streets. You may not block off any NPCs or entrances.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)<br/></center>]],
    weapons = {"weapon_bugbait", "weapon_hl2brokenbottle", "weapon_hl2pipe", "weapon_angryhobo", "weapon_hl2pan", "weapon_hl2pot", "weapon_hl2shovel", "weapon_hl2hook", "weapon_hl2bottle"},
    command = "hoboking",
    max = 0,
    salary = 0,
    admin = 0,
    vote = false,
    isHTML = true,
    hasLicense = false,
    candemote = false,
    hobo = true,
    category = "Citizens",
    customCheck = function(ply)
        return vipGroups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "VIP Job (!donate)"
})

if not DarkRP.disabledDefaults["modules"]["hungermod"] then
    TEAM_COOK = DarkRP.createJob("Cook", {
        color = Color(238, 99, 99, 255),
        model = {"models/player/mossman.mdl"},
        description = [[As a cook, it is your responsibility to feed the other members of your city.
            You can spawn a microwave and sell the food you make:
            /buymicrowave]],
        weapons = {},
        command = "cook",
        max = 2,
        salary = 45,
        admin = 0,
        vote = false,
        hasLicense = false,
        cook = true
    })
end

TEAM_STAFFONDUTY = DarkRP.createJob("Staff on Duty", {
    color = Color(255, 255, 255, 255),
    model = {"models/player/combine_super_soldier.mdl"},
    description = [[ Staff only job. ]],
    weapons = {"unarrest_stick", "weapon_adminmedkit", "god_keypad_cracker", "weapon_fists", "pro_lockpick_update", "weapon_medkit"},
    command = "staffonduty2",
    max = 0,
    salary = 69,
    admin = 0,
    vote = false,
    hasLicense = true,
    candemote = false,
    category = "Other",
    customCheck = function(ply)
        return staffGroups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "Staff Only",
	sortOrder = 10000,
    PlayerSpawn = function(ply)
        ply:SetMaxHealth(100)
        ply:SetHealth(100)
        ply:SetArmor(100)
    end,

    CustomCheckFailMsg = "This is a Staff only job!",
})

TEAM_JUGGA = DarkRP.createJob("Thief Juggernaut", {
    color = Color(0, 0, 0, 255),
    model = "models/mw2guy/riot/juggernaut.mdl",
    description = [[<center><span style='color: rgb(138,43,226);'><b>MVP</span><br/>The ultimate counter to the Police Big Boss. Use your heavy armour to take down the cops and rule Downtown with an iron fist!</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {"m9k_m249lmg","pro_lockpick","bkeypads_cracker", "swep_pickpocket"},
    command = "jugg",
    max = 3,
	admin = 0,
    salary = 150,
    rank = "vip++",
    vote = false,
    isHTML = true,
    hasLicense = false,
    category = "Criminals",
    customCheck = function(ply)
        return vip3Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "MVP Job (!donate)",
    PlayerLoadout = function(ply)
            ply:SetArmor(75)
    end
})
TEAM_MERC = DarkRP.createJob("Mercenary", {
    color = Color(0, 0, 0, 255),
    model = "models/splintercell/svm/mercenary.mdl",
    description = [[<center><span style='color: rgb(138,43,226);'><b>MVP</span><br/>Mercanaries can be hired like Security Guards but instead to commit crime. They Must be hired to: <br/>- Raid <br/>- Mug<br/>- Defend<br/>or any other illegal activity!</b><br/>Job Rules:<br/>Can Raid: &#9989; (Must be hired)<br/>Can Mug: &#9989; (Must be hired)<br/> Can Base: &#9989; (Must be hired)</center>]],
    weapons = {"med_kit","weaponchecker","m9k_ak47", "pro_lockpick", "bkeypads_cracker"},
    command = "merc",
    max = 4,
	admin = 0,
    salary = 100,
    rank = "vip++",
    vote = false,
    isHTML = true,
    hasLicense = false,
    category = "Criminals",
    customCheck = function(ply)
        return vip3Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "MVP Job (!donate)",
    PlayerLoadout = function(ply)
            ply:SetArmor(100)
    end
})

TEAM_MFREERUNNER = DarkRP.createJob("Master Freerunner", {
    color = Color(0, 0, 0, 255),
    model = "models/player/alyx.mdl",
    description = [[<center><span style='color: rgb(138,43,226);'><b>MVP</span><br/>A Master Freerunner has been running for years. They know the ins and outs of downtown and every quick getaway method!</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {"pro_lockpick","bkeypads_cracker","m9k_usp", "climb_swep2"},
    command = "masterfree",
    max = 4,
	admin = 0,
    salary = 100,
    rank = "vip++",
    vote = false,
    isHTML = true,
    hasLicense = false,
    customCheck = function(ply)
        return vip3Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "MVP Job (!donate)",
    category = "Criminals",	PlayerSpawn = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1.5, GAMEMODE.Config.runspeed * 1.5) end,
    PlayerDeath = function(ply) GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1, GAMEMODE.Config.runspeed * 1) end,
    PlayerLoadout = function(ply)
            ply:SetArmor(25)
    end
})
TEAM_HEAVYGUN = DarkRP.createJob("Heavy Gun Dealer", {
    color = Color(0, 0, 0, 255),
    model = "models/player/magnusson.mdl",
    description = [[<center><span style='color: rgb(138,43,226);'><b>MVP</span><br/>Being in the criminal underworld for a long time has built you some strong connections. You have the biggest and the baddest guns in all of Downtown. Sell them and get rich from the choas!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {"m9k_deagle"},
    command = "heavy",
    max = 4,
	admin = 0,
    salary = 100,
    isHTML = true,
    rank = "vip++",
    vote = false,
    hasLicense = true,
    category = "Citizens",
    customCheck = function(ply)
        return vip3Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "MVP Job (!donate)"
})

TEAM_EVENTJOB = DarkRP.createJob("Event Job Blue", {
    color = Color(0, 100, 255, 255),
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
    description = [[Used for events!]],
    weapons = {},
    command = "eventjob",
    max = 0,
    salary = 0,
    admin = 0,
    vote = false,
    medic = true,
    hasLicense = false,
    candemote = false,
    category = "Events",
    customCheck = function(ply) return false end,
    CustomCheckFailMsg = "Retired. Events now use the gamemaker system."
})

TEAM_CIG = DarkRP.createJob("Cigarette Crafter", {
    color = Color(173, 216, 230, 255),
    model = "models/player/arctic.mdl",
    description = [[<center><b>You craft deadly smoking sticks and sell them to the youth!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {},
    command = "cig",
    max = 8,
	admin = 0,
    salary = 50,
    isHTML = true,
    rank = "",
    vote = false,
    hasLicense = false,
    category = "Citizens",
    PlayerLoadout = function(ply)
        ply:SetArmor(40)
    end
})

TEAM_DRUGDEALER = DarkRP.createJob("Drug Dealer", {
    color = Color(157, 0, 214, 255),
    model = {
        "models/player/phoenix.mdl"
    },
    description = [[<center><b>Sell drugs that give various boosts and effects to the citizens of downtown!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {},
    command = "drugdealer",
    max = 4,
    isHTML = true,
    salary = 25,
    admin = 0,
    vote = false,
    hasLicense = false,
    candemote = true,
    category = "Criminals"
})

TEAM_CINEMA = DarkRP.createJob("Cinema Owner", {
    color = Color(155, 35, 32, 255),
    model = {
        "models/player/gman_high.mdl",
    },
    description = [[<center><b>Sell tickets to your Cinema next to the Downtown PD! (Be sure to follow the rules on playing explicit or otherwise offensive content)</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes) (In the Cinema only)</center>]],
    weapons = {},
    command = "cinemaowner",
    max = 2,
    salary = 100,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = true,
    candemote = false,
    category = "Citizens"
})

TEAM_JESUS = DarkRP.createJob("Jesus", {
    color = Color(155, 35, 32, 255),
    model = {
        "models/player/jesus/jesus.mdl",
    },
    description = [[<center><span style='color: rgb(138,43,226);'><b>MVP</span><br/>>Spread the knowledge of christianity</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {"pro_lockpick", "bkeypads_cracker", "swep_pickpocket", "zen_healing_m"},
    command = "jesus",
    max = 1,
    salary = 100,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = true,
    candemote = false,
    category = "Independent",
    customCheck = function(ply)
        return vip3Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "MVP Job (!donate)"

})

TEAM_FISHERMAN = DarkRP.createJob("Fisherman", {
    color = Color(81, 191, 255, 255),
    model = {
        "models/player/odessa.mdl",
    },
    description = [[<center><span style='color: rgb(138,43,226);'><b>MVP</span><br/>The waters of downtown are teeming with fish, it's your job to catch them!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {"weapon_fishing_rod"},
    command = "fisherman",
    max = 5,
    salary = 100,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = true,
    candemote = false,
    category = "Citizens",
    customCheck = function(ply)
        return vip3Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "MVP Job (!donate)"

})

    TEAM_COOLRANCH = DarkRP.createJob("Cool Ranch Doritos", {
        color = Color(0, 178, 255),
        model = {
            "models/player/coolranch.mdl",
        },
        description = [[<center><span style='color: rgb(230,230,250);'><b>VIP+</span><br/>I Love Cool Ranch!</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)</center>]],
        weapons = {"pro_lockpick", "bkeypads_cracker", "swep_pickpocket"},
        command = "coolranch",
        max = 1,
        salary = 100,
        admin = 0,
        isHTML = true,
        vote = false,
        hasLicense = true,
        candemote = false,
        category = "Independent",
        customCheck = function(ply)
            return vip2Groups[ply:GetUserGroup()]
        end,
        CustomCheckFailMsg = "VIP+ Job (!donate)"

    })

    TEAM_HEATWAVE = DarkRP.createJob("Chilli Heatwave Doritos", {
        color = Color(255, 0, 0),
        model = {
            "models/player/heatwave.mdl",
        },
        description = [[<center><span style='color: rgb(230,230,250);'><b>VIP+</span><br/>I Love Heatwave Doritos!</b><br/>Job Rules:<br/>Can Raid: &#9989; (Yes)<br/>Can Mug: &#9989; (Yes)<br/> Can Base: &#9989; (Yes)</center>]],
        weapons = {"pro_lockpick", "bkeypads_cracker", "swep_pickpocket"},
        command = "heatwave",
        max = 1,
        salary = 100,
        admin = 0,
        isHTML = true,
        vote = false,
        hasLicense = true,
        candemote = false,
        category = "Independent",
        customCheck = function(ply)
            return vip2Groups[ply:GetUserGroup()]
        end,
        CustomCheckFailMsg = "VIP+ Job (!donate)"

})

TEAM_BANKGUARD = DarkRP.createJob("Bank Security", {
    color = Color(255, 100, 100, 255),
    model = {
        "models/player/guard_pack/guard_09.mdl",
        "models/player/guard_pack/guard_02.mdl",
        "models/player/guard_pack/guard_05.mdl",
        "models/player/guard_pack/guard_03.mdl"
    },
    description = [[<center><b>You protect the bank only. You are automatically given fees from printers stored in the bank depending on what the banker sets.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)</center>]],
    weapons = {"m9k_usp", "stungun", "weapon_cuff_police", "stunstick", "weaponchecker", "weapon_seize"},
    command = "securitybank",
    max = 5,
    salary = GAMEMODE.Config.normalsalary,
    admin = 0,
    isHTML = true,
    vote = false,
    hasLicense = false,
    category = "Citizens",
    customCheck = function(ply)
        return false
    end,
    CustomCheckFailMsg = "Request invite from the Banker!"
})

TEAM_EVENTJOBB = DarkRP.createJob("Event Job Red", {
    color = Color(255, 40, 40, 255),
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
    description = [[Used for events!]],
    weapons = {},
    command = "eventjobb",
    max = 0,
    salary = 0,
    admin = 0,
    vote = false,
    medic = true,
    hasLicense = false,
    candemote = false,
    category = "Events",
    customCheck = function(ply) return false end,
    CustomCheckFailMsg = "Retired. Events now use the gamemaker system."
})

TEAM_CITIZEN = TEAM_CITIZEN  or -1
TEAM_POLICE  = TEAM_POLICE   or -1
TEAM_GANG    = TEAM_GANG     or -1
TEAM_MOB     = TEAM_MOB      or -1
TEAM_GUN     = TEAM_GUN      or -1
TEAM_MEDIC   = TEAM_MEDIC    or -1
TEAM_CHIEF   = TEAM_CHIEF    or -1
TEAM_MAYOR   = TEAM_MAYOR    or -1
TEAM_MAYORW = TEAM_MAYORW    or -1
TEAM_HOBO    = TEAM_HOBO     or -1
TEAM_COOK    = TEAM_COOK     or -1

AddDoorGroup("Cops and Mayor only", TEAM_CHIEF, TEAM_OFFICER, TEAM_MAYOR, TEAM_TSF_C, TEAM_TSF_B, TEAM_TSF_O, TEAM_MAYORW)
AddDoorGroup("Gundealer only", TEAM_GUN)

DarkRP.createAgenda("Mafia agenda", TEAM_MOB, {TEAM_GANG})
DarkRP.createAgenda("Police agenda", {TEAM_MAYOR, TEAM_CHIEF}, {TEAM_OFFICER, TEAM_SWAT, TEAM_MAYOR, TEAM_JEDI, TEAM_SWATL, TEAM_SWATM, TEAM_SWATS, TEAM_JUG, TEAM_MAYORB,TEAM_TSF_C, TEAM_TSF_B, TEAM_TSF_O, TEAM_SPY})

DarkRP.createGroupChat(function(ply) return ply:isCP() end)
DarkRP.createGroupChat(TEAM_MOB, TEAM_GANG)
DarkRP.createGroupChat(function(listener, ply) return not ply or ply:Team() == listener:Team() end)

GAMEMODE.DefaultTeam = TEAM_CITIZEN

DarkRP.createDemoteGroup("Cops", {TEAM_OFFICER, TEAM_CHIEF})
DarkRP.createDemoteGroup("Gangsters", {TEAM_GANG, TEAM_MOB})

DarkRP.createCategory{
    name = "Citizens",
    categorises = "jobs",
    startExpanded = true,
    color = Color(0, 107, 0, 255),
    canSee = fp{fn.Id, true},
    sortOrder = 100,
}

DarkRP.createCategory{
    name = "Government",
    categorises = "jobs",
    startExpanded = true,
    color = Color(25, 25, 170, 255),
    canSee = fp{fn.Id, true},
    sortOrder = 103,
}

DarkRP.createCategory{
    name = "Cyber Criminals",
    categorises = "jobs",
    startExpanded = true,
    color = Color(173, 216, 230, 255),
    canSee = fp{fn.Id, true},
    sortOrder = 103,
}

DarkRP.createCategory{
    name = "Criminals",
    categorises = "jobs",
    startExpanded = true,
    color = Color(75, 75, 75, 255),
    canSee = fp{fn.Id, true},
    sortOrder = 101,
}

DarkRP.createCategory{
    name = "Other",
    categorises = "jobs",
    startExpanded = true,
    color = Color(0, 107, 0, 255),
    canSee = fp{fn.Id, true},
    sortOrder = 254,
}

DarkRP.createCategory{
    name = "TSF",
    categorises = "jobs",
    startExpanded = true,
    color = Color(255, 180, 51),
    canSee = function(ply) return ply:Team() == TEAM_STAFFONDUTY end,
    sortOrder = 104,
}

DarkRP.createCategory{
	name = "VIP++",
	categorises = "jobs",
	startExpanded = false,
	color = Color(255, 0, 0),
	canSee = function(ply) return true end,
	sortOrder = 2550,
 }

GAMEMODE.DefaultTeam = TEAM_CITIZEN

GAMEMODE.CivilProtection = {
    [TEAM_CHIEF] = true,
    [TEAM_MAYOR] = true,
    [TEAM_SWAT] = true,
    [TEAM_SWATL] = true,
    [TEAM_SWATM] = true,
    [TEAM_SWATS] = true,
    [TEAM_JUG] = true,
    [TEAM_MAYORB] = true,
    [TEAM_TSF_O] = true,
    [TEAM_TSF_B] = true,
    [TEAM_TSF_C] = true,
    [TEAM_OFFICER] = true,
 [TEAM_SPY] = true,
 [TEAM_MAYORW] = true,
 [TEAM_JEDI] = true,
}

DarkRP.createCategory{
    name = "Events",
    categorises = "jobs",
    startExpanded = false,
    color = Color(158, 53, 210, 255),
    canSee = function(ply) return false end,
    sortOrder = 255,
}

local eventLoadout = function(ply)
    ply:StripWeapons()
    ply:Give("keys")
    return true
end

local eventModels = {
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
}

TEAM_EVENT = DarkRP.createJob("Event Participant", {
    color = Color(158, 53, 210, 255),
    model = eventModels,
    description = [[You are taking part in an event run by the MUTINY gamemakers.]],
    weapons = {},
    command = "mutinyevent",
    max = 0,
    salary = 0,
    admin = 0,
    vote = false,
    hasLicense = false,
    candemote = false,
    category = "Events",
    customCheck = function(ply) return false end,
    CustomCheckFailMsg = "Event jobs are assigned by gamemakers.",
    PlayerLoadout = eventLoadout
})

TEAM_EVENT_RED = DarkRP.createJob("Event Red", {
    color = Color(239, 68, 68, 255),
    model = eventModels,
    description = [[You are on the red team of a MUTINY event.]],
    weapons = {},
    command = "mutinyeventred",
    max = 0,
    salary = 0,
    admin = 0,
    vote = false,
    hasLicense = false,
    candemote = false,
    category = "Events",
    customCheck = function(ply) return false end,
    CustomCheckFailMsg = "Event jobs are assigned by gamemakers.",
    PlayerLoadout = eventLoadout
})

TEAM_EVENT_BLUE = DarkRP.createJob("Event Blue", {
    color = Color(59, 130, 246, 255),
    model = eventModels,
    description = [[You are on the blue team of a MUTINY event.]],
    weapons = {},
    command = "mutinyeventblue",
    max = 0,
    salary = 0,
    admin = 0,
    vote = false,
    hasLicense = false,
    candemote = false,
    category = "Events",
    customCheck = function(ply) return false end,
    CustomCheckFailMsg = "Event jobs are assigned by gamemakers.",
    PlayerLoadout = eventLoadout
})

if CLIENT then
    for _, eventTeam in ipairs({ TEAM_EVENT, TEAM_EVENT_RED, TEAM_EVENT_BLUE, TEAM_EVENTJOB, TEAM_EVENTJOBB }) do
        if RPExtraTeams[eventTeam] then
            RPExtraTeams[eventTeam].__isCustomXeninJob = true
        end
    end
end

