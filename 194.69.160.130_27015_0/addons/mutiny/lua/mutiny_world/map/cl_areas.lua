-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/map/cl_areas.lua
MutinyDelivery.Require("map.districts", MutinyMap.SetAreas)

concommand.Add("mutiny_area", function(_, _, args)
	MutinyDelivery.Require("map.areaedit", function(editor) editor.Run(args) end)
end)

