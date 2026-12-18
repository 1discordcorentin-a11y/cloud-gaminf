-- oink.industries
-- lua source: addons/mutiny/lua/zbot/controller/sh_controller_hints.lua
zbf = zbf or {}
zbf.Controller = zbf.Controller or {}

function zbf.Controller.GetHintLifetime()
	local lifetime = 120
	if zbf.config.Controller.ip_hints and zbf.config.Controller.ip_hints.lifetime then
		lifetime = zbf.config.Controller.ip_hints.lifetime
	end
	return lifetime
end

if SERVER then
	function zbf.Controller.AddHints(Controller)

		local FoundIP
		for ip,ent in pairs(zbf.Controller.IPs) do

			if Controller.IPCache[ip] then continue end

			if not IsValid(ent) then continue end

			FoundIP = ip
			break
		end

		if FoundIP then
			if Controller.IPHints == nil then Controller.IPHints = {} end

			local function AddHint(ip)
				Controller.IPHints[ ip ] = math.Round(CurTime())
			end

			AddHint(FoundIP)
			for i = 1, zbf.config.Controller.ip_hints.fake do
				AddHint(math.random(zbf.config.Controller.ip_size))
			end
		end
	end

	concommand.Add("zbf.Controller.AddHints", function(ply, cmd, args)
		if zclib.Player.IsAdmin(ply) then
			local tr = ply:GetEyeTrace()
			if tr and IsValid(tr.Entity) and tr.Entity:GetClass() == "zbf_controller" then
				zbf.Controller.AddHints(tr.Entity)
			end
		end
	end)

	util.AddNetworkString("zbf_Controller_UpdateHints")
	function zbf.Controller.UpdateHints(Controller,ply)
		if Controller.IPHints == nil then Controller.IPHints = {} end

		local clean = {}
		for ip,time in pairs(Controller.IPHints) do
			if not time then continue end
			if Controller.IPCache[ip] then continue end
			if CurTime() < (time + zbf.Controller.GetHintLifetime()) then
				clean[ip] = time
			end
		end
		Controller.IPHints = clean

		net.Start("zbf_Controller_UpdateHints")
		net.WriteEntity(Controller)
		net.WriteUInt(table.Count(Controller.IPHints),20)
		for ip,time in pairs(Controller.IPHints) do
			net.WriteUInt(ip,32)
			net.WriteUInt(time,32)
		end
		net.Send(ply)
	end
else
	net.Receive("zbf_Controller_UpdateHints", function(len,ply)
	    zclib.Debug_Net("zbf_Controller_UpdateHints", len)
	    local Controller = net.ReadEntity()
	    if not IsValid(Controller) then return end

		Controller.IPHints = {}

		local count = net.ReadUInt(20)
		for i = 1, count do
			Controller.IPHints[ net.ReadUInt(32) ] = net.ReadUInt(32)
		end
	end)
end

