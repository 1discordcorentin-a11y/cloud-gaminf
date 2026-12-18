-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/map/sh_config.lua
MutinyMap = MutinyMap or {}

local downtown = {
	mins = Vector(-6400, -9600, -1400),
	maxs = Vector(13440, 8448, 2500),
	groundZ = -195,
	camHeight = 11800,
	spawn = Vector(880, -496, -183),
}

MutinyMap.Config = {
	DataDir = "mutiny_map/icons",
	OpenKey = KEY_M,

	Danger = Color(232, 78, 78),
	Waypoint = Color(164, 110, 255),
	PartyColor = Color(79, 163, 255),
	GangColor = Color(46, 204, 113),
	PropertyColor = Color(255, 200, 90),

	AtlasSize = 4096,
	TileSize = 512,
	RefreshInterval = 10,
	UndergroundZ = -330,
	UndergroundAtlas = 2048,

	MinimapSpan = 2400,
	VehicleZoomOut = 1.35,

	RouteWidth = 20,

	Maps = {
		["rp_downtown_mutiny_v1"] = downtown,
		["rp_downtown_mutiny_halloween_v1"] = downtown,
		["rp_downtown_mutiny_xmas_v1"] = downtown,
	},

	Categories = {
		{ key = "services", label = "Services", icon = "map_info", color = Color(120, 170, 255) },
		{ key = "shops", label = "Shops", icon = "map_market", color = Color(255, 176, 88) },
		{ key = "jobs", label = "Jobs", icon = "map_jobs", color = Color(190, 190, 200) },
		{ key = "government", label = "Government", icon = "map_police", color = Color(96, 140, 245) },
		{ key = "illegal", label = "Illegal", icon = "map_illegal", color = Color(232, 78, 78) },
		{ key = "gambling", label = "Casino", icon = "map_casino", color = Color(240, 200, 90) },
		{ key = "social", label = "People", icon = "map_party", color = Color(79, 163, 255) },
		{ key = "misc", label = "Misc", icon = "map_misc", color = Color(160, 160, 170) },
	},
}

function MutinyMap.MapName()
	local get = game.GetMapRealName or game.GetMap
	return get()
end

local derived

function MutinyMap.MapInfo()
	local info = MutinyMap.Config.Maps[MutinyMap.MapName()]
	if info then return info end

	if not derived then
		local world = game.GetWorld()
		if not IsValid(world) then
			return downtown
		end

		local mins, maxs = world:GetModelBounds()
		derived = {
			mins = Vector(math.max(mins.x, -16384), math.max(mins.y, -16384), math.max(mins.z, -8192)),
			maxs = Vector(math.min(maxs.x, 16384), math.min(maxs.y, 16384), math.min(maxs.z, 8192)),
			groundZ = 0,
			camHeight = math.min(maxs.z, 8192) - 256,
			spawn = Vector(0, 0, 0),
		}
	end

	return derived
end

local mathClamp = math.Clamp
local mathRound = math.Round
local mathSqrt = math.sqrt

function MutinyMap.WorldToFrac(x, y)
	local info = MutinyMap.MapInfo()
	local mins, maxs = info.mins, info.maxs
	local u = (x - mins.x) / (maxs.x - mins.x)
	local v = (maxs.y - y) / (maxs.y - mins.y)
	return mathClamp(u, 0, 1), mathClamp(v, 0, 1)
end

function MutinyMap.FracToWorld(u, v)
	local info = MutinyMap.MapInfo()
	local mins, maxs = info.mins, info.maxs
	return mins.x + u * (maxs.x - mins.x), maxs.y - v * (maxs.y - mins.y)
end

function MutinyMap.Dist2D(a, b)
	local dx = a.x - b.x
	local dy = a.y - b.y
	return mathSqrt(dx * dx + dy * dy)
end

function MutinyMap.FormatDistance(units)
	local meters = units * 0.01905
	if meters >= 1000 then
		return string.format("%.1fkm", meters / 1000)
	end
	return mathRound(meters) .. "m"
end

