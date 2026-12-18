-- oink.industries
-- lua source: addons/mutiny/lua/zbot/sh_zbf_job_config_legal.lua
zbf = zbf or {}
zbf.config = zbf.config or {}

zbf.config.Jobs = zbf.config.Jobs or {}
local function AddJob(data) return table.insert(zbf.config.Jobs,data) end

local MovieList = {
	[1] = {
		name = zbf.language[ "legal_job01_name" ],
		desc = zbf.language[ "legal_job01_desc" ],
		img = Material("materials/zerochain/zbot/jobs/waifucatgirl.png"),
	},
	[2] = {
		name = zbf.language[ "legal_job02_name" ],
		desc = zbf.language[ "legal_job02_desc" ],
		img = Material("materials/zerochain/zbot/jobs/nofreedom.png"),
	},
	[3] = {
		name = zbf.language[ "legal_job03_name" ],
		desc = zbf.language[ "legal_job03_desc" ],
		img = Material("materials/zerochain/zbot/jobs/summer.png"),
	},
	[4] = {
		name = zbf.language[ "legal_job04_name" ],
		desc = zbf.language[ "legal_job04_desc" ],
		img = Material("materials/zerochain/zbot/jobs/daterunner.png"),
	},
	[5] = {
		name = zbf.language[ "legal_job05_name" ],
		desc = zbf.language[ "legal_job05_desc" ],
		img = Material("materials/zerochain/zbot/jobs/snailhunter.png"),
	},
	[6] = {
		name = zbf.language[ "legal_job06_name" ],
		desc = zbf.language[ "legal_job06_desc" ],
		img = Material("materials/zerochain/zbot/jobs/nolife.png"),
	},
	[7] = {
		name = zbf.language[ "legal_job07_name" ],
		desc = zbf.language[ "legal_job07_desc" ],
		img = Material("materials/zerochain/zbot/jobs/gallam.png"),
	},
	[8] = {
		name = zbf.language[ "legal_job08_name" ],
		desc = zbf.language[ "legal_job08_desc" ],
		img = Material("materials/zerochain/zbot/jobs/collector.png"),
	},
	[9] = {
		name = zbf.language[ "legal_job09_name" ],
		desc = zbf.language[ "legal_job09_desc" ],
		img = Material("materials/zerochain/zbot/jobs/enchant.png"),
	},
	[10] = {
		name = zbf.language[ "legal_job10_name" ],
		desc = zbf.language[ "legal_job10_desc" ],
		img = Material("materials/zerochain/zbot/jobs/candy.png"),
	},
	[11] = {
		name = zbf.language[ "legal_job11_name" ],
		desc = zbf.language[ "legal_job11_desc" ],
		img = Material("materials/zerochain/zbot/jobs/tomb.png"),
	},
	[12] = {
		name = zbf.language[ "legal_job12_name" ],
		desc = zbf.language[ "legal_job12_desc" ],
		img = Material("materials/zerochain/zbot/jobs/train.png"),
	},
	[13] = {
		name = zbf.language[ "legal_job13_name" ],
		desc = zbf.language[ "legal_job13_desc" ],
		img = Material("materials/zerochain/zbot/jobs/ody.png"),
	},
	[14] = {
		name = zbf.language[ "legal_job14_name" ],
		desc = zbf.language[ "legal_job14_desc" ],
		img = Material("materials/zerochain/zbot/jobs/memory.png"),
	},
	[15] = {
		name = zbf.language[ "legal_job15_name" ],
		desc = zbf.language[ "legal_job15_desc" ],
		img = Material("materials/zerochain/zbot/jobs/country.png"),
	},
	[16] = {
		name = zbf.language[ "legal_job16_name" ],
		desc = zbf.language[ "legal_job16_desc" ],
		img = Material("materials/zerochain/zbot/jobs/crowbar.png"),
	},
	[17] = {
		name = zbf.language[ "legal_job17_name" ],
		desc = zbf.language[ "legal_job17_desc" ],
		img = Material("materials/zerochain/zbot/jobs/spot.png"),
	},
	[18] = {
		name = zbf.language[ "legal_job18_name" ],
		desc = zbf.language[ "legal_job18_desc" ],
		img = Material("materials/zerochain/zbot/jobs/conse.png"),
	},
}
for k,v in pairs(MovieList) do
	AddJob({
		type = ZBF_JOBTYPE_GENERIC,

		name = v.name,
		desc = v.desc,
		img = v.img,

		unlockable = true,

		expire = 600,

		cooldown = 600,

		GetPayment = function() return ZBF_CURRENCY_MONEY , 7500 end,
		ticks = 1875,
		jobs = {
			["Render Farm Manager"] = true,
		}
	})
end

local t_list = table.Copy(zbf.Currency.List)
for k,v in pairs(t_list) do v.id = k end
table.sort( t_list, function(a, b) return a.name < b.name end)

for k,v in pairs(t_list) do

	if v.id == ZBF_CURRENCY_MONEY then continue end

	AddJob({
		type = ZBF_JOBTYPE_CRYPTO,
		name = zbf.Currency.GetName(v.id),
		desc = zbf.language[ "crypto_job_desc" ],

		icon = zbf.Currency.GetIcon(v.id),
		icon_size = 0.8,
		icon_color = color_white,
		img = Material("materials/zerochain/zbot/jobs/crypto.png"),

		ticks = 312,

		crypto_id = v.id,

		GetPayment = function(Controller, ply, TargetIP)
			local amount = zbf.config.Crypto.MoneyPerCycle / zbf.Currency.GetValue(v.id)
			return v.id , amount
		end,

		error = {
			interval = {min = 10,max = 60},
			types = {
				[30] = {ZBF_ERRORTYPE_CRASH,1,150},
				[3] = ZBF_ERRORTYPE_REBOOT,
				[6] = ZBF_ERRORTYPE_REBOOT,
				[9] = ZBF_ERRORTYPE_REBOOT,
				[12] = ZBF_ERRORTYPE_REBOOT,
			}
		},

		jobs = {
			["Crypto Miner"] = true,
			["Meme Lords"] = true,

		},
	})
end

