-- oink.industries
-- lua source: addons/mutiny/lua/zbot/sh_zbf_job_config_illegal.lua
zbf = zbf or {}
zbf.config = zbf.config or {}

zbf.config.Jobs = zbf.config.Jobs or {}
local function AddJob(data) return table.insert(zbf.config.Jobs,data) end

AddJob({
	type = ZBF_JOBTYPE_GENERIC,
	name = zbf.language[ "illegal_job01_name" ],
	desc = zbf.language[ "illegal_job01_desc" ],
	img = Material("materials/zerochain/zbot/jobs/amazon.png"),

	GetPayment = function() return ZBF_CURRENCY_MONEY , 1500 end,

	ticks = 175,

	cooldown = 60,

	expire = 300,

	error = {

		interval = 50,

		types = {

			[30] = ZBF_ERRORTYPE_REBOOT,
			[15] = ZBF_ERRORTYPE_REBOOT,
			[60] = ZBF_ERRORTYPE_CRASH,
		}
	},

	jobs = {
		["Hacker"] = true,
			},

	OnFinish = function(Controller,ply,IP)

	end,
})

AddJob({
	type = ZBF_JOBTYPE_GENERIC,
	name = zbf.language[ "illegal_job02_name" ],
	desc = zbf.language[ "illegal_job02_desc" ],
	img = Material("materials/zerochain/zbot/jobs/gmodrage.png"),
	cooldown = 300,
	expire = 60,
	GetPayment = function() return ZBF_CURRENCY_MONEY , 75000 end,
	ticks = 42,
	error = {
		interval = 30,
		types = {
			[5] = ZBF_ERRORTYPE_REBOOT,
		}
	},
	jobs = {
		["Hacker"] = true,
			}
})

AddJob({
	type = ZBF_JOBTYPE_GENERIC,
	name = zbf.language[ "illegal_job03_name" ],
	desc = zbf.language[ "illegal_job03_desc" ],
	img = Material("materials/zerochain/zbot/jobs/hacker.png"),
	cooldown = 600,
	expire = 60,
	GetPayment = function() return ZBF_CURRENCY_MONEY , 150000 end,
	ticks = 1250,
	error = {
		interval = 5,
		types = {
			[10] = ZBF_ERRORTYPE_CRASH,
		}
	},
	jobs = {
		["Hacker"] = true,
			}
})

AddJob({
	type = ZBF_JOBTYPE_GENERIC,
	name = zbf.language[ "illegal_job04_name" ],
	desc = zbf.language[ "illegal_job04_desc" ],
	img = Material("materials/zerochain/zbot/jobs/datacenter.png"),
	cooldown = 600,
	expire = 20,
	GetPayment = function() return ZBF_CURRENCY_MONEY , 250000 end,
	ticks = 2625,

	error = {
		interval = {min = 25,max = 40},
		types = {
			[5] = {ZBF_ERRORTYPE_CRASH,10,50},
			[3] = ZBF_ERRORTYPE_CRASH,
			[4] = ZBF_ERRORTYPE_CRASH,
			[5] = {ZBF_ERRORTYPE_CRASH,15,25},
		}
	},

	jobs = {
		["Hacker"] = true,
			}
})

AddJob({
	type = ZBF_JOBTYPE_SCAM,
	name = zbf.language[ "scam_job01_name" ],
	desc = zbf.language[ "scam_job01_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_delivery.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 10625 end,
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
		["Scammer"] = true,
	}
})

AddJob({
	type = ZBF_JOBTYPE_SCAM,
	name = zbf.language[ "scam_job02_name" ],
	desc = zbf.language[ "scam_job02_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_romance.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 16875 end,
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
		["Scammer"] = true,
	}
})

AddJob({
	type = ZBF_JOBTYPE_SCAM,
	name = zbf.language[ "scam_job03_name" ],
	desc = zbf.language[ "scam_job03_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_award.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 31250 end,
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
		["Scammer"] = true,
	}
})

AddJob({
	type = ZBF_JOBTYPE_SCAM,
	name = zbf.language[ "scam_job04_name" ],
	desc = zbf.language[ "scam_job04_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_religion.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 23125 end,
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
		["Scammer"] = true,
	}
})

AddJob({
	type = ZBF_JOBTYPE_SCAM,
	name = zbf.language[ "scam_job05_name" ],
	desc = zbf.language[ "scam_job05_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_bank.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 30625 end,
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
		["Scammer"] = true,
	}
})

AddJob({
	type = ZBF_JOBTYPE_SCAM,
	name = zbf.language[ "scam_job06_name" ],
	desc = zbf.language[ "scam_job06_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_refund.png"),
	GetPayment = function() return ZBF_CURRENCY_MONEY , 36190 end,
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
		["Scammer"] = true,
	}
})

AddJob({
	type = ZBF_JOBTYPE_SCAM,
	name = zbf.language[ "scam_job07_name" ],
	desc = zbf.language[ "scam_job07_desc" ],
	img = Material("materials/zerochain/zbot/jobs/scam_ransome.png"),
	GetPayment = function()

		local amount = 4000 / zbf.Currency.List[ZBF_CURRENCY_BTC].value
		return ZBF_CURRENCY_BTC , amount
	end,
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
		["Hacker"] = true,
	}
})

if not DarkRP then return end

AddJob({
	type = ZBF_JOBTYPE_NEURO,
	name = zbf.language[ "darkrp_hack01_title" ],
	desc = zbf.language[ "darkrp_hack01_desc" ],
	img = Material("materials/zerochain/zbot/jobs/hacker.png"),
	cooldown = 1325,
	ticks = 2650,
	jobs = {
		["Hacker"] = true,
	},
	OnFinish = function(Controller,ply,UserID)
		local Target = Player(UserID)
		if not IsValid(Target) then return end
		Target:wanted(ply, zbf.language[ "darkrp_hack01_reason" ])
	end,
})

AddJob({
	type = ZBF_JOBTYPE_NEURO,
	name = zbf.language[ "darkrp_hack02_title" ],
	desc = zbf.language[ "darkrp_hack02_desc" ],
	img = Material("materials/zerochain/zbot/jobs/hacker.png"),
	cooldown = 60,
	ticks = 1325,
	jobs = {
		["Hacker"] = true,
	},
	OnFinish = function(Controller,ply,UserID)
		local Target = Player(UserID)
		if not IsValid(Target) then return end
		Target:unWanted(ply)
	end,
})

AddJob({
	type = ZBF_JOBTYPE_NEURO,
	name = zbf.language[ "darkrp_hack04_title" ],
	desc = zbf.language[ "darkrp_hack04_desc" ],
	img = Material("materials/zerochain/zbot/jobs/hacker.png"),
	cooldown = 60,
	ticks = 1300,
	jobs = {
		["Hacker"] = true,
	},
	OnFinish = function(Controller,ply,UserID)
		local Target = Player(UserID)
		if not IsValid(Target) then return end
		Target:unArrest(ply)
	end,
})


