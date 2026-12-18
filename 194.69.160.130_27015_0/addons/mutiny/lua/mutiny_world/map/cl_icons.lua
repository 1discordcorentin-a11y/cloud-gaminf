-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/map/cl_icons.lua
local cvIconScale = CreateClientConVar("mutiny_map_iconscale", "1", true, false, "", 0.6, 2)

function MutinyMap.IconScale()
	return cvIconScale:GetFloat()
end

function MutinyMap.WarmIcons(list)
	local index = 0

	timer.Create("MutinyMap.WarmIcons." .. tostring(list), 0.25, #list, function()
		index = index + 1
		MutinyNPCIcons.Get(list[index])
	end)
end

hook.Add("InitPostEntity", "MutinyMap.WarmCoreIcons", function()
	timer.Simple(4, function()
		local warm = { "map_waypoint", "map_player", "map_north", "map_pin_small", "route_chevron" }
		for _, cat in ipairs(MutinyMap.Config.Categories) do
			warm[#warm + 1] = cat.icon
		end
		MutinyMap.WarmIcons(warm)
	end)
end)
