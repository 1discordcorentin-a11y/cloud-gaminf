-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/map/sh_areas.lua
MutinyMap = MutinyMap or {}
MutinyMap.Areas = MutinyMap.Areas or {}

local areas = MutinyMap.Areas

function MutinyMap.SetAreas(list)
	for i = #areas, 1, -1 do
		areas[i] = nil
	end

	for i = 1, #list do
		areas[i] = list[i]
	end
end

function MutinyMap.AreaName(x, y, z)
	if isvector(x) then
		x, y, z = x.x, x.y, x.z
	end

	local under = (z or 0) < (MutinyMap.Config.UndergroundZ or -330)

	for i = 1, #areas do
		local a = areas[i]
		if (a.underground == true) == under and x >= a.x1 and x <= a.x2 and y >= a.y1 and y <= a.y2 then
			return a.name, a.color
		end
	end

	if not under then return nil end

	for i = 1, #areas do
		local a = areas[i]
		if a.underground ~= true and x >= a.x1 and x <= a.x2 and y >= a.y1 and y <= a.y2 then
			return a.name, a.color
		end
	end

	return nil
end

function MutinyMap.AreaEach(cb)
	for i = 1, #areas do
		local a = areas[i]
		cb(a.name, a.x1, a.y1, a.x2, a.y2, a.underground, a.color, a.label ~= false)
	end
end

