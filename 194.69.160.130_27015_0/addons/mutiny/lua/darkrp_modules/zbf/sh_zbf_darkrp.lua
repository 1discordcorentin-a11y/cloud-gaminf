-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_modules/zbf/sh_zbf_darkrp.lua
	TEAM_ZBF_MINER = DarkRP.createJob("Crypto Miner", {
		color = Color(111, 150, 97, 255),
		model = {"models/player/lulsec.mdl"},
		description = [[<center><b>You mine crypto currencies.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
		weapons = {},
		command = "zbl_cryptominer",
		max = 5,
		salary = 15,
		admin = 0,
		vote = false,
		isHTML = true,
		category = "Citizens",
		hasLicense = false,
               canDemote = false
	})

	TEAM_ZBF_HACKER = DarkRP.createJob("Hacker", {
		color = Color(111, 150, 97, 255),
		model = {"models/player/aiden_pearce.mdl"},
		description = [[<center><b>You perform illegal hack attacks for paying individuals.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base:&#9989; (Yes)</center>]],
		weapons = {},
		command = "zbl_hacker",
		max = 4,
		salary = 15,
		admin = 0,
		vote = false,
		isHTML = true,
		category = "Cyber Criminals",
		hasLicense = false,
               canDemote = false
	})

	--[[TEAM_ZBF_RENDERFARM = DarkRP.createJob("Render Farm Manager", {
		color = Color(111, 150, 97, 255),
		model = {"models/player/group03/male_07.mdl"},
		description = [Movie Studios pay you to render out their latest films in 4k.], (might need to add an extra [] to this)
		weapons = {},
		command = "zbl_renderfarm",
		max = 5,
		salary = 15,
		admin = 0,
		vote = false,
		category = "Citizens",
		hasLicense = false
	})]]

	TEAM_ZBF_SCAMMER = DarkRP.createJob("Scammer", {
		color = Color(111, 150, 97, 255),
		model = {"models/player/group03/male_05.mdl"},
		description = [[<center><b>You manage systems which flood the internet with spam emails.</b><br/>Job Rules:<br/>Can Raid: &#10060;<br/>Can Mug: &#10060;<br/> Can Base: &#9989;</center>]],
		weapons = {},
		command = "zbl_scammer",
		max = 5,
		salary = 15,
		isHTML = true,
		admin = 0,
		vote = false,
		category = "Cyber Criminals",
		hasLicense = false,
               canDemote = false
	})

