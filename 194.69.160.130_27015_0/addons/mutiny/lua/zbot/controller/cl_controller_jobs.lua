-- oink.industries
-- lua source: addons/mutiny/lua/zbot/controller/cl_controller_jobs.lua
if SERVER then return end
zbf = zbf or {}
zbf.Controller = zbf.Controller or {}

function zbf.Controller.StartJob(Controller,JobID,TargetID)
	net.Start("zbf_Controller_StartJob")
	net.WriteEntity(Controller)
	net.WriteUInt(JobID, 8)
	net.WriteUInt(TargetID, 16)
	net.SendToServer()
end

net.Receive("zbf_Controller_UpdateCooldowns", function(len)
	zclib.Debug_Net("zbf_Controller_UpdateCooldowns", len)
	local ctrl = net.ReadEntity()
	if not IsValid(ctrl) then return end
	ctrl.Cooldowns = {}
	local count = net.ReadUInt(15)

	for i = 1, count do
		local job_id = net.ReadUInt(8)
		local end_time = net.ReadUInt(32)
		ctrl.Cooldowns[ job_id ] = end_time
	end
end)

net.Receive("zbf_Controller_UpdateJobOffers", function(len)
	zclib.Debug_Net("zbf_Controller_UpdateJobOffers", len)
	local ctrl = net.ReadEntity()
	if not IsValid(ctrl) then return end
	ctrl.JobOffers = {}
	local count = net.ReadUInt(15)

	for i = 1, count do
		local job_id = net.ReadUInt(8)
		local offer_time = net.ReadUInt(32)
		ctrl.JobOffers[ job_id ] = offer_time
	end
end)

net.Receive("zbf_Controller_UpdateUnlockedJobs", function(len)
	zclib.Debug_Net("zbf_Controller_UpdateUnlockedJobs", len)
	LocalPlayer().zbf_UnlockedJobs = {}
	local count = net.ReadUInt(15)
	for i = 1, count do
		LocalPlayer().zbf_UnlockedJobs[ net.ReadUInt(8) ] = true
	end
end)

