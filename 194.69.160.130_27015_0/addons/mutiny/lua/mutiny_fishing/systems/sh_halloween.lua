-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/systems/sh_halloween.lua
FISHING:RegisterSeason("halloween", {
	label = "Halloween",
	color = Color(245, 145, 45),
	convar = "mutiny_fishing_halloween",
	help = "Halloween fishing: -1 follows October or a Halloween map, 0 disables, 1 enables.",
	month = "10",
	maps = {"halloween"},
	stateKey = "Fishing.HalloweenActive",
	hook = "Fishing.HalloweenChanged",
	priority = 10
})

function FISHING:IsHalloweenActive()
	return self:IsSeasonActive("halloween")
end

