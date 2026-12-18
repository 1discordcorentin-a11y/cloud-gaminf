-- oink.industries
-- lua source: addons/mutiny/lua/zbot/controller/sh_controller_jobs.lua
zbf = zbf or {}
zbf.Controller = zbf.Controller or {}

function zbf.Controller.GetAvailableJobs(ply)
	local jobs = {}

	local isScammer = zbf.IsScammer(ply)
	local isCyberDefender = zbf.IsCyberDefender(ply)
	local isCryptoMiner = zbf.IsCryptoMiner(ply)

	for k, v in pairs(zbf.config.Jobs) do
		if v == nil then continue end

		if (isScammer and v.jobs["Scammer"]) or (isCyberDefender and v.jobs["Cyber Defender"]) or (isCryptoMiner and v.jobs["Crypto Miner"]) or zclib.Player.JobCheck(ply, v.jobs) then
			jobs[k] = v
		end
	end

	return jobs
end

function zbf.Controller.GetAvailableOffers(Controller,ply)
	local jobs = {}

	for k,v in pairs(zbf.Controller.GetAvailableJobs(ply)) do
		if v and zbf.Jobs.IsContract(k) then

			if not zbf.Jobs.CanDo(k,ply) then continue end

			if Controller.JobOffers and Controller.JobOffers[k] then continue end

			if ply.zbf_UnlockedJobs and ply.zbf_UnlockedJobs[k] then continue end

			jobs[k] = v
		end
	end

	return jobs
end

function zbf.Controller.GetNextOffer(Controller,ply)
	local jobs = zbf.Controller.GetAvailableOffers(Controller,ply)
	if jobs == nil or table.Count(jobs) <= 0 then return end
	local _ , JobID = table.Random(jobs)
	return JobID
end

function zbf.Controller.HasCooldown(Controller, JobID, ply)
	if ply.zbf_UnlockedJobs[JobID] then return false end
	if Controller.Cooldowns and Controller.Cooldowns[JobID] then
		return math.Clamp(Controller.Cooldowns[JobID] - CurTime(), 0, 999999999999999999999) > 0
	else
		return false
	end
end

function zbf.Controller.GetUnlockedJobs(ply)
	local jobs = {}

	if ply.zbf_UnlockedJobs == nil then ply.zbf_UnlockedJobs = {} end
	for k,v in pairs(ply.zbf_UnlockedJobs) do
		if k == nil or v == nil then continue end

		if not zbf.Jobs.CanDo(k,ply) then continue end

		jobs[k] = v
	end

	return jobs
end

function zbf.Controller.IsUnlocked(ply, JobID)
	if ply.zbf_UnlockedJobs == nil then ply.zbf_UnlockedJobs = {} end
	return ply.zbf_UnlockedJobs[JobID] ~= nil
end

