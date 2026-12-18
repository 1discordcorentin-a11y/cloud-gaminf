-- oink.industries
-- lua source: addons/mutiny/lua/zbot/sh_zbf_job_config_cyberdef.lua
zbf = zbf or {}
zbf.config = zbf.config or {}

zbf.config.Jobs = zbf.config.Jobs or {}
local function AddJob(data) return table.insert(zbf.config.Jobs,data) end

AddJob({
	type = ZBF_JOBTYPE_CYBERDEF,
	name = zbf.language[ "cyberdef_job01_name" ],
	desc = zbf.language[ "cyberdef_job01_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_delivery.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 8500 end,
	ticks = 88,
	error = {
		interval = {min = 10,max = 60},
		types = {
			[30] = {ZBF_ERRORTYPE_CRASH,1,2},
			[3] = ZBF_ERRORTYPE_REBOOT,
			[6] = ZBF_ERRORTYPE_REBOOT,
			[9] = ZBF_ERRORTYPE_REBOOT,
			[12] = ZBF_ERRORTYPE_REBOOT,
		}
	},
	jobs = {
		["Cyber Defender"] = true,
	}
})

AddJob({
	type = ZBF_JOBTYPE_CYBERDEF,
	name = zbf.language[ "cyberdef_job02_name" ],
	desc = zbf.language[ "cyberdef_job02_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_romance.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 13500 end,
	ticks = 125,
	error = {
		interval = {min = 10,max = 60},
		types = {
			[30] = {ZBF_ERRORTYPE_CRASH,1,2},
			[3] = ZBF_ERRORTYPE_REBOOT,
			[6] = ZBF_ERRORTYPE_REBOOT,
			[9] = ZBF_ERRORTYPE_REBOOT,
			[12] = ZBF_ERRORTYPE_REBOOT,
		}
	},
	jobs = {
		["Cyber Defender"] = true,
	}
})

AddJob({
	type = ZBF_JOBTYPE_CYBERDEF,
	name = zbf.language[ "cyberdef_job03_name" ],
	desc = zbf.language[ "cyberdef_job03_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_award.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 25000 end,
	ticks = 250,
	error = {
		interval = {min = 10,max = 60},
		types = {
			[30] = {ZBF_ERRORTYPE_CRASH,1,2},
			[3] = ZBF_ERRORTYPE_REBOOT,
			[6] = ZBF_ERRORTYPE_REBOOT,
			[9] = ZBF_ERRORTYPE_REBOOT,
			[12] = ZBF_ERRORTYPE_REBOOT,
		}
	},
	jobs = {
		["Cyber Defender"] = true,
	}
})

AddJob({
	type = ZBF_JOBTYPE_CYBERDEF,
	name = zbf.language[ "cyberdef_job04_name" ],
	desc = zbf.language[ "cyberdef_job04_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_religion.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 18500 end,
	ticks = 194,
	error = {
		interval = {min = 10,max = 60},
		types = {
			[30] = {ZBF_ERRORTYPE_CRASH,1,2},
			[3] = ZBF_ERRORTYPE_REBOOT,
			[6] = ZBF_ERRORTYPE_REBOOT,
			[9] = ZBF_ERRORTYPE_REBOOT,
			[12] = ZBF_ERRORTYPE_REBOOT,
		}
	},
	jobs = {
		["Cyber Defender"] = true,
	}
})

AddJob({
	type = ZBF_JOBTYPE_CYBERDEF,
	name = zbf.language[ "cyberdef_job05_name" ],
	desc = zbf.language[ "cyberdef_job05_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_bank.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 24500 end,
	ticks = 300,
	error = {
		interval = {min = 10,max = 60},
		types = {
			[30] = {ZBF_ERRORTYPE_CRASH,1,2},
			[3] = ZBF_ERRORTYPE_REBOOT,
			[6] = ZBF_ERRORTYPE_REBOOT,
			[9] = ZBF_ERRORTYPE_REBOOT,
			[12] = ZBF_ERRORTYPE_REBOOT,
		}
	},
	jobs = {
		["Cyber Defender"] = true,
	}
})

AddJob({
	type = ZBF_JOBTYPE_CYBERDEF,
	name = zbf.language[ "cyberdef_job06_name" ],
	desc = zbf.language[ "cyberdef_job06_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_refund.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 28950 end,
	ticks = 375,
	error = {
		interval = {min = 10,max = 60},
		types = {
			[30] = {ZBF_ERRORTYPE_CRASH,1,2},
			[3] = ZBF_ERRORTYPE_REBOOT,
			[6] = ZBF_ERRORTYPE_REBOOT,
			[9] = ZBF_ERRORTYPE_REBOOT,
			[12] = ZBF_ERRORTYPE_REBOOT,
		}
	},
	jobs = {
		["Cyber Defender"] = true,
	}
})

