-- oink.industries
-- lua source: addons/mutiny/lua/zbot/controller/cl_controller_botnet.lua
if SERVER then return end
zbf = zbf or {}
zbf.Controller = zbf.Controller or {}

net.Receive("zbf_Controller_IPCache_Update", function(len)
	zclib.Debug_Net("zbf_Controller_IPCache_Update", len)
	local ctrl = net.ReadEntity()
	ctrl.BotNetIP = net.ReadUInt(15)
	ctrl.TargetIP = net.ReadUInt(15)

	ctrl.IPCache = {}
	local count = net.ReadUInt(15)
	for i = 1, count do
		local ip = net.ReadUInt(15)
		local contrll = net.ReadEntity()
		local ForeignConnections = net.ReadUInt(8)
		local LastUpdate = net.ReadUInt(32)

		ctrl.IPCache[ ip ] = {
			ControllerEntity = contrll,
			ForeignConnections = ForeignConnections,
			LastUpdate = LastUpdate,
		}
	end

	if IsValid(zclib_main_panel) and zclib_main_panel.RebuildMap then
		zclib_main_panel:RebuildMap()
	end
end)

net.Receive("zbf_Controller_RefreshIP", function(len)
	zclib.Debug_Net("zbf_Controller_RefreshIP", len)
	zbf.Controller.IPMap(zbf.language["BotNet Map"], nil, nil, true)
end)

net.Receive("zbf_Controller_RefreshMap", function(len)
	zclib.Debug_Net("zbf_Controller_RefreshMap", len)
	zbf.Controller.IPMap(zbf.language["BotNet Map"], nil, nil, true)
end)

