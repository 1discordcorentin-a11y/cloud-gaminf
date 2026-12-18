-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/networking/client.lua
FISHING.PlayerStats = FISHING.PlayerStats or {
	xp = 0,
	totalCaught = 0,
	totalEarned = 0,
	bait = {},
	level = nil,
	selectedBait = "basic",
	fishInventory = {},
	favourites = {},
	discoveredFish = {}
}

function FISHING.GetPlayerStats()
	return FISHING.PlayerStats
end

net.Receive("Fishing:UpdateStats", function()
	local len = net.ReadUInt(32)
	FISHING.PlayerStats = util.JSONToTable(util.Decompress(net.ReadData(len)) or "") or {}
	if not FISHING.PlayerStats.level and FISHING.Levels then
		FISHING.PlayerStats.level = FISHING.Levels[1]
	end
	FISHING.StatsRev = (FISHING.StatsRev or 0) + 1
	hook.Run("Fishing.StatsUpdated")
end)


