-- oink.industries
-- lua source: addons/mutiny/lua/autorun/fishing_load.lua
FISHING = FISHING or {}

function FISHING:IncludeClient(path)
	if CLIENT then
		include("mutiny_fishing/" .. path .. ".lua")
	end

	if SERVER then
		AddCSLuaFile("mutiny_fishing/" .. path .. ".lua")
	end
end

function FISHING:IncludeServer(path)
	if SERVER then
		include("mutiny_fishing/" .. path .. ".lua")
	end
end

function FISHING:IncludeShared(path)
	self:IncludeServer(path)
	self:IncludeClient(path)
end

local function Load()
	FISHING:IncludeShared("configuration/config")
	FISHING:IncludeShared("configuration/catch_of_the_day")
	FISHING:IncludeShared("systems/sh_seasons")
	FISHING:IncludeShared("configuration/halloween")
	FISHING:IncludeShared("configuration/christmas")
	FISHING:IncludeShared("systems/sh_halloween")
	FISHING:IncludeShared("systems/sh_fight")
	FISHING:IncludeShared("essentials/helpers")
	FISHING:IncludeServer("essentials/sv_helpers")
	FISHING:IncludeClient("essentials/ui_helpers")

	FISHING:IncludeServer("networking/server")
	FISHING:IncludeClient("networking/client")

	FISHING:IncludeServer("systems/sv_cotd")
	FISHING:IncludeServer("systems/sv_christmas")
	FISHING:IncludeClient("systems/cl_cotd")
	FISHING:IncludeClient("systems/cl_christmas_fx")
	FISHING:IncludeServer("systems/sv_integrity")
	FISHING:IncludeServer("systems/sv_fight")

	FISHING:IncludeClient("ui/menu")
	FISHING:IncludeClient("ui/shop")
	FISHING:IncludeClient("ui/cotd")
	FISHING:IncludeClient("ui/stats")
	FISHING:IncludeClient("ui/inventory")
	FISHING:IncludeClient("ui/index")
	FISHING:IncludeClient("ui/leaderboard")
	FISHING:IncludeClient("ui/bait_select")
	FISHING:IncludeClient("ui/minigame")
	FISHING:IncludeClient("ui/notifications")

	FISHING.FinishedLoading = true
	hook.Run("FISHING.Loaded")
end

if XeninUI then
	Load()
else
	hook.Add("XeninUI.Loaded", "FISHING", Load)
end

if SERVER then
	resource.AddWorkshop("3803927432")
end

