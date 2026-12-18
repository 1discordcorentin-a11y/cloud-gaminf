-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_modules/zmlab2/sh_zmlab2_darkrp.lua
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

TEAM_ZMLAB2_COOK = DarkRP.createJob("Meth Cook", {
	color = Color(0, 128, 255, 255),
	model = {"models/walterwhite/playermodels/walterwhitecas.mdl"},
	description = [[<center><b>You manufacture methamphetamine</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
	weapons = {"zgo2_backpack"},
	command = "zmlab2_MethCook",
	max = 5,
	salary = 0,
	isHTML = true,
	admin = 0,
	vote = false,
	category = "Gangsters",
	hasLicense = false
})

TEAM_ZMLAB2_COOK_PRO = DarkRP.createJob("Pro Meth Cook", {
	color = Color(0, 128, 255, 255),
	model = {"models/walterwhite/playermodels/walterwhitechem.mdl"},
	description = [[<center><span style='color: rgb(138,43,226);'><b>MVP</span><br/>You manufacture methamphetamine, with access to larger tents and the Drug Exporter, you can take full advantage of the market to maximize your profits.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
	weapons = {"zgo2_backpack"},
	command = "zmlab2_MethCook_pro",
	max = 5,
	isHTML = true,
	salary = 0,
	admin = 0,
	vote = false,
	category = "Gangsters",
	customCheck = function(ply)
        return vip3Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "MVP Job (!donate)",
	hasLicense = false
})

DarkRP.createCategory{
	name = "Meth Cook",
	categorises = "entities",
	startExpanded = true,
	color = Color(0, 125, 255, 255),
	canSee = function(ply) return true end,
	sortOrder = 0
}

DarkRP.createEntity("Tent Kit", {
	ent = "zmlab2_tent",
	model = "models/zerochain/props_methlab/zmlab2_tentkit.mdl",
	price = 1000,
	max = 1,
	cmd = "buytent",
	allowTools = true,
	allowed = {TEAM_ZMLAB2_COOK, TEAM_ZMLAB2_COOK_PRO},
	category = "Meth Cook"
})

DarkRP.createEntity("Equipment Crate", {
	ent = "zmlab2_equipment",
	model = "models/zerochain/props_methlab/zmlab2_chest.mdl",
	price = 1000,
	max = 1,
	cmd = "buyequipment",
	allowed = {TEAM_ZMLAB2_COOK, TEAM_ZMLAB2_COOK_PRO},
	category = "Meth Cook"
})

DarkRP.createEntity("Tent Kit", {
	ent = "zmlab2_tent",
	model = "models/zerochain/props_methlab/zmlab2_tentkit.mdl",
	price = 1000,
	max = 1,
	cmd = "buytent2",
	allowTools = true,
	customCheck = function(ply) return (ply:getDarkRPVar("Meth"))  end,
	category = "Meth Cook"
})

DarkRP.createEntity("Equipment Crate", {
	ent = "zmlab2_equipment",
	model = "models/zerochain/props_methlab/zmlab2_chest.mdl",
	price = 1000,
	max = 1,
	cmd = "buyequipment2",
	customCheck = function(ply) return (ply:getDarkRPVar("Meth"))  end,
	category = "Meth Cook"
})


