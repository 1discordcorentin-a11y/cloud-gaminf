-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_modules/zmc/sh_zmc_darkrp.lua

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

TEAM_ZMC_COOK = DarkRP.createJob("Master Chef", {
	color = Color(111, 150, 97, 255),
	model = {"models/ecott/chefcitizen.mdl"},
   description = [[<center><span style='color: rgb(138,43,226);'><b>MVP</span><br/>You have mastered the culinary world and now run your own Michelin star restaurant here in Downtown!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
	weapons = {},
	command = "zmc_cook",
	max = 2,
	salary = 15,
	admin = 0,
	isHTML = true,
	vote = false,
	category = "Citizens",
	hasLicense = false,
    customCheck = function(ply)
        return vip3Groups[ply:GetUserGroup()]
    end,
    CustomCheckFailMsg = "MVP Job (!donate)"
})

DarkRP.createCategory{
	name = "Cook",
	categorises = "entities",
	startExpanded = true,
	color = Color(111, 150, 97, 255),
	canSee = function(ply) return true end,
	sortOrder = 103
}

DarkRP.createEntity("Gastank", {
	ent = "zmc_gastank",
	model = "models/zerochain/props_kitchen/zmc_gastank.mdl",
	price = 500,
	max = 5,
	cmd = "buyzmcgastank",
	allowTools = true,
	allowed = TEAM_ZMC_COOK,
	category = "Cook"
})

DarkRP.createEntity("Buildkit", {
	ent = "zmc_buildkit",
	model = "models/zerochain/props_kitchen/zmc_buildkit.mdl",
	price = 500,
	max = 1,
	cmd = "buyzmc_buildkit",
	allowTools = true,
	allowed = TEAM_ZMC_COOK,
	category = "Cook"
})


