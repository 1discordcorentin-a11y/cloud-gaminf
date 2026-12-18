-- oink.industries
-- lua source: addons/mutiny/lua/zbot/sh_zbf_job_config_botnet.lua
zbf = zbf or {}
zbf.config = zbf.config or {}

zbf.config.Jobs = zbf.config.Jobs or {}
local function AddJob(data) return table.insert(zbf.config.Jobs,data) end

ZBF_JOB_BOTNET_PING = AddJob({
	type = ZBF_JOBTYPE_BOTNET,
	name = zbf.language[ "botnet_job01_name" ],
	desc = zbf.language[ "botnet_job01_desc" ],
	img = Material("materials/zerochain/zbot/jobs/botnet.png"),
	cooldown = 10,
	ticks = 125,
	jobs = {
		["Hacker"] = true,
			},
	OnFinish = function(Controller,ply,IP) zbf.Controller.Attack_Ping(Controller,ply,IP) end,
})

ZBF_JOB_BOTNET_STEAL = AddJob({
	type = ZBF_JOBTYPE_BOTNET,
	name = zbf.language[ "botnet_job02_name" ],
	desc = zbf.language[ "botnet_job02_desc" ],
	img = Material("materials/zerochain/zbot/jobs/botnet.png"),
	cooldown = 60,
	ticks = 125,
	jobs = {
		["Hacker"] = true,
			},
	OnFinish = function(Controller,ply,IP) zbf.Controller.Attack_Steal(Controller,ply,IP) end,
})

ZBF_JOB_BOTNET_REBOOT = AddJob({
	type = ZBF_JOBTYPE_BOTNET,
	name = zbf.language[ "botnet_job03_name" ],
	desc = zbf.language[ "botnet_job03_desc" ],
	img = Material("materials/zerochain/zbot/jobs/botnet.png"),
	cooldown = 60,
	ticks = 187,
	jobs = {
		["Hacker"] = true,
			},
	OnFinish = function(Controller,ply,IP) zbf.Controller.Attack_Reboot(Controller,ply,IP) end,
})

ZBF_JOB_BOTNET_CRASH = AddJob({
	type = ZBF_JOBTYPE_BOTNET,
	name = zbf.language[ "botnet_job04_name" ],
	desc = zbf.language[ "botnet_job04_desc" ],
	img = Material("materials/zerochain/zbot/jobs/botnet.png"),
	cooldown = 60,
	ticks = 375,
	jobs = {
		[ "Hacker" ] = true,
	},
	OnFinish = function(Controller, ply, IP) zbf.Controller.Attack_Crash(Controller, ply, IP) end,
})

ZBF_JOB_BOTNET_HIGHJACK = AddJob({
	type = ZBF_JOBTYPE_BOTNET,
	name = zbf.language[ "botnet_job05_name" ],
	desc = zbf.language[ "botnet_job05_desc" ],
	img = Material("materials/zerochain/zbot/jobs/botnet.png"),
	cooldown = 5,
	ticks = 187,
	jobs = {
		[ "Hacker" ] = true,
	},
	OnFinish = function(Controller, ply, IP) zbf.Controller.Attack_Highjack(Controller, ply, IP) end,
})

