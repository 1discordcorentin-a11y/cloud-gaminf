-- oink.industries
-- lua source: addons/mutiny/lua/zbot/jobs/sh_jobs.lua
zbf = zbf or {}
zbf.Jobs = zbf.Jobs or {}

game.AddParticles("particles/zbf_jobtype.pcf")
PrecacheParticleSystem("zbf_jobtype_complete_vgui")

if CLIENT then
	zclib.vgui.AddEffect("zbf_jobtype_complete_vgui","zbf_jobtype_complete_vgui")
end

zbf.Jobs.Types = {}
local function AddJobType(data)

	PrecacheParticleSystem(data.effect_world)
	PrecacheParticleSystem(data.effect_vgui)

	if CLIENT then
		zclib.vgui.AddEffect("zbf_jobtype_neuro_vgui","zbf_jobtype_neuro_vgui")
		zclib.vgui.AddEffect(data.effect_vgui,data.effect_vgui)
	end

	return table.insert(zbf.Jobs.Types,data)
end

ZBF_JOBTYPE_GENERIC = AddJobType({
    name = zbf.language[ "JobType_Generic" ],
    icon = Material("materials/zerochain/zbot/zbf_special_icon.png", "smooth"),
    color = Color(235, 200, 102),

	effect_world = "zbf_jobtype_generic_world",

	effect_vgui = "zbf_jobtype_generic_vgui",

	snd_seq_count = 64,

	snd_seq_interval = 0.124,

	snd_seq = "zbf/jobtype/generic/generic_seq$KEY.wav",

	snd_complete = "zbf/jobtype/generic/generic_complete.wav",
})

ZBF_JOBTYPE_BOTNET = AddJobType({
	name = zbf.language[ "JobType_BotNet" ],
	icon = Material("materials/zerochain/zbot/zbf_bot_icon.png", "smooth"),
	color = Color(86, 114, 194),
	effect_world = "zbf_jobtype_botnet_world",
	effect_vgui = "zbf_jobtype_botnet_vgui",
	snd_seq_count = 64,
	snd_seq_interval = 0.124,
	snd_seq = "zbf/jobtype/generic/generic_seq$KEY.wav",
	snd_complete = "zbf/jobtype/botnet/botnet_complete.wav"
})

ZBF_JOBTYPE_NEURO = AddJobType({
	name = zbf.language[ "JobType_Neuro" ],
	icon = Material("materials/zerochain/zbot/zbf_brain_icon.png", "smooth"),
	color = Color(243, 116, 53),
	effect_world = "zbf_jobtype_neuro_world",
	effect_vgui = "zbf_jobtype_neuro_vgui",
	snd_seq_count = 64,
	snd_seq_interval = 0.124,
	snd_seq = "zbf/jobtype/generic/generic_seq$KEY.wav",
	snd_complete = "zbf/jobtype/neuro/neuro_complete.wav"
})

ZBF_JOBTYPE_CRYPTO = AddJobType({
	name = zbf.language[ "JobType_Crypto" ],
	effect_world = "zbf_jobtype_crypto_world",
	effect_vgui = "zbf_jobtype_crypto_vgui",
	snd_seq_count = 64,
	snd_seq_interval = 0.124,
	snd_seq = "zbf/jobtype/generic/generic_seq$KEY.wav",
	snd_complete = "zbf/jobtype/generic/generic_complete.wav",
})

ZBF_JOBTYPE_SCAM = AddJobType({
	name = zbf.language[ "JobType_Scams" ],
	icon = Material("materials/zerochain/zbot/zbf_scam_icon.png", "smooth"),
	color = Color(194, 86, 86),
	effect_world = "zbf_jobtype_scam_world",
	effect_vgui = "zbf_jobtype_scam_vgui",
	snd_seq_count = 64,
	snd_seq_interval = 0.124,
	snd_seq = "zbf/jobtype/generic/generic_seq$KEY.wav",
	snd_complete = "zbf/jobtype/neuro/neuro_complete.wav",
})

ZBF_JOBTYPE_CYBERDEF = AddJobType({
	name = zbf.language[ "JobType_CyberDef" ],
	icon = Material("materials/zerochain/zbot/zbf_special_icon.png", "smooth"),
	color = Color(86, 140, 194),
	effect_world = "zbf_jobtype_scam_world",
	effect_vgui = "zbf_jobtype_scam_vgui",
	snd_seq_count = 64,
	snd_seq_interval = 0.124,
	snd_seq = "zbf/jobtype/generic/generic_seq$KEY.wav",
	snd_complete = "zbf/jobtype/neuro/neuro_complete.wav",
})

function zbf.Jobs.GetJobTypeData(id)
	return zbf.Jobs.Types[id]
end

function zbf.Jobs.GetJobTypeColor(id)
	local dat = zbf.Jobs.GetJobTypeData(id)

	return dat.color or color_white
end

function zbf.Jobs.GetWorldEffect(id)
	local dat = zbf.Jobs.GetJobTypeData(id)
	return dat.effect_world or "zbf_jobtype_generic_world"
end

function zbf.Jobs.GetVGUIEffect(id)
	local dat = zbf.Jobs.GetJobTypeData(id)
	return dat.effect_vgui or "zbf_jobtype_generic_vgui"
end

function zbf.Jobs.GetJobTypeName(id)
	local dat = zbf.Jobs.GetJobTypeData(id)

	return dat.name or color_white
end

function zbf.Jobs.GetData(id)
	return zbf.config.Jobs[id]
end

function zbf.Jobs.GetType(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData == nil then return end
	return JobData.type
end

function zbf.Jobs.GetNextError(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData and JobData.error and JobData.error.types then
		return table.Random(JobData.error.types)
	else
		return ZBF_ERRORTYPE_REBOOT , 30
	end
end

function zbf.Jobs.GetName(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData == nil or JobData.name == nil then return end
	return JobData.name
end

function zbf.Jobs.GetDesc(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData == nil or JobData.desc == nil then return end

	local str = JobData.desc
	if JobData.type == ZBF_JOBTYPE_NEURO then
		str = string.Replace(str,"$BoostValue",JobData.boost_val)
	end

	return str
end

function zbf.Jobs.GetIcon(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData.icon then return JobData.icon end
	local JobTypeData = zbf.Jobs.GetJobTypeData(JobData.type)
	return JobTypeData.icon or ""
end

function zbf.Jobs.GetBackgroundIcon(id)
	local JobData = zbf.Jobs.GetData(id)

	if JobData.type == ZBF_JOBTYPE_GENERIC then return end

	if zbf.Jobs.IsCryptoJob(job_id) then
		return zbf.Currency.GetIcon(JobData.crypto_id)
	end

	local JobTypeData = zbf.Jobs.GetJobTypeData(JobData.type)
	return JobTypeData.icon
end

function zbf.Jobs.GetIconColor(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData.icon_color then return JobData.icon_color end
	return zbf.Jobs.GetJobTypeColor(JobData.type)
end

function zbf.Jobs.GetIconSize(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData.icon_size then return JobData.icon_size end
	return 1
end

function zbf.Jobs.CanRepeat(id)
	local JobData = zbf.Jobs.GetData(id)

	return JobData.cooldown == nil
end

function zbf.Jobs.IsNeuroJob(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData == nil then return false end
	return JobData.type == ZBF_JOBTYPE_NEURO
end

function zbf.Jobs.IsBadNeuroJob(id)
	if id == ZBF_JOB_NEURO_CRIPPLE then return true end
	if id == ZBF_JOB_NEURO_OVERHEAT then return true end
	if id == ZBF_JOB_NEURO_ANEURYSM then return true end
	return false
end

function zbf.Jobs.IsCryptoJob(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData == nil then return false end
	return JobData.type == ZBF_JOBTYPE_CRYPTO
end

function zbf.Jobs.IsBotNetJob(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData == nil then return false end
	return JobData.type == ZBF_JOBTYPE_BOTNET
end

function zbf.Jobs.IsTargetingBots(id)
	return id == ZBF_JOB_BOTNET_REBOOT or id == ZBF_JOB_BOTNET_CRASH or id == ZBF_JOB_BOTNET_HIGHJACK
end

function zbf.Jobs.GetExpireTime(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData == nil then return false end
	return JobData.expire
end

function zbf.Jobs.IsContract(id)
	local JobData = zbf.Jobs.GetData(id)
	if JobData == nil then return false end
	return JobData.expire ~= nil
end

function zbf.Jobs.GetPayment(id, ply, Controller, TargetIP)
	local JobData = zbf.Jobs.GetData(id)

	if JobData and JobData.GetPayment then
		local c_type, c_amount = JobData.GetPayment(ply, Controller, TargetIP)
		local overwrite_type, overwrite_amount = hook.Run("zbf_Modify_JobPayment", ply, Controller, id, c_type, c_amount)

		if overwrite_type then
			c_type = overwrite_type
		end

		if overwrite_amount then
			c_amount = overwrite_amount
		end

		if type(c_amount) ~= "number" or c_amount ~= c_amount or c_amount == math.huge or c_amount == -math.huge or c_amount < 0 then
			c_amount = 0
		end

		if c_amount > 10 then
			c_amount = math.Round(c_amount)
		else
			c_amount = math.Round(c_amount, zbf.Currency.GetPrecision(c_type))
		end

		return c_type, c_amount
	end
end

function zbf.Jobs.CanDo(id, ply)
	if not IsValid(ply) then
		return false
	end

	local overwrite = hook.Run("zbf_Job_Block", ply, id)
	if overwrite ~= nil then
		return false
	end

	local JobData = zbf.Jobs.GetData(id)

	if JobData and JobData.jobs["Scammer"] then
		if not zbf.IsScammer(ply) then return false end
		return true
	end

	if JobData and JobData.jobs["Cyber Defender"] and zbf.IsCyberDefender(ply) then
		return true
	end

	if JobData and JobData.jobs and not (zclib.Player.JobCheck(ply, JobData.jobs) or (JobData.jobs["Crypto Miner"] and zbf.IsCryptoMiner(ply))) then
		return false
	end

	if JobData and JobData.ranks and not zclib.Player.RankCheck(ply, JobData.ranks) then
		return false
	end

	if JobData and JobData.crypto_id then
		local result = hook.Run("zbf_Crypto_CanMine", ply, zbf.Currency.GetShort(JobData.crypto_id))
		if result ~= nil then
			return result
		end
	end

	return true
end

local MaxCrashAmount = 0
function zbf.Jobs.GetCrashAmount(id)
	local JobData = zbf.Jobs.GetData(id)

	local CrashAmount = 0

	if JobData.error then

		local interval = 0
		if isnumber(JobData.error.interval) then
			interval = JobData.error.interval
		else
			local diff = JobData.error.interval.max - JobData.error.interval.min
			interval = JobData.error.interval.min + (diff / 2)
		end

		local ErrorCalls = JobData.ticks / interval

		local CrashTypeCount = 0

		for e_time,e_data in pairs(JobData.error.types) do
			if isnumber(e_data) then

				if e_data == ZBF_ERRORTYPE_CRASH then

					CrashTypeCount = CrashTypeCount + 1

					local crash_val = 1

					local fix_mul = math.Clamp(2 - (1 / 10) * e_time,0.1,1)

					crash_val = crash_val + fix_mul

					CrashAmount = CrashAmount + crash_val
				end
			else

				if e_data[1] == ZBF_ERRORTYPE_CRASH then

					CrashTypeCount = CrashTypeCount + 1

					local crash_val = 1

					local fix_mul = math.Clamp(2 - (1 / 10) * e_time,0.1,1)
					crash_val = crash_val + fix_mul

					local dmg_mul = (1 / 10) * e_data[3]
					crash_val = crash_val + dmg_mul

					crash_val = crash_val * e_data[2]

					CrashAmount = CrashAmount + crash_val
				end
			end
		end

		ErrorCalls = (ErrorCalls / table.Count(JobData.error.types)) * CrashTypeCount

		CrashAmount = CrashAmount * ErrorCalls
	end

	if CrashAmount > MaxCrashAmount then
		MaxCrashAmount = CrashAmount
	end

	return CrashAmount
end

timer.Simple(1,function()
	for k,v in pairs(zbf.config.Jobs) do
		local CrashAmount = zbf.Jobs.GetCrashAmount(k)
		v.CrashAmount = CrashAmount
	end
end)

function zbf.Jobs.GetDifficulty(id)
	local JobData = zbf.Jobs.GetData(id)

	return math.Round((1 / MaxCrashAmount) * JobData.CrashAmount,4)
end

