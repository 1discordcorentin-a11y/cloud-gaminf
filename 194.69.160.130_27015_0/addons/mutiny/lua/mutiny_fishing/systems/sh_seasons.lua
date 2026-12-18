-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/systems/sh_seasons.lua
FISHING.Seasons = FISHING.Seasons or {}
FISHING.SeasonOrder = FISHING.SeasonOrder or {}
FISHING.SeasonLast = FISHING.SeasonLast or {}

local Seasons = FISHING.Seasons

local function sortOrder()
	table.sort(FISHING.SeasonOrder, function(a, b)
		local pa, pb = Seasons[a].priority, Seasons[b].priority
		if pa == pb then return a < b end
		return pa > pb
	end)
end

local function mapMatches(words)
	if not words then return false end
	local map = string.lower((game.GetMapRealName and game.GetMapRealName() or game.GetMap()) or "")
	for _, word in ipairs(words) do
		if string.find(map, word, 1, true) ~= nil then return true end
	end
	return false
end

function FISHING:SeasonInfo(id)
	return id and Seasons[id] or nil
end

function FISHING:IsSeasonActive(id)
	local def = Seasons[id]
	if not def then return false end
	if CLIENT then return GetGlobalBool(def.stateKey, false) end

	local mode = def.convar and GetConVar(def.convar)
	local setting = mode and mode:GetInt() or -1
	if setting >= 0 then return setting == 1 end

	if def.month and os.date("%m") == def.month then return true end
	if mapMatches(def.maps) then return true end
	if def.auto then
		local ok, on = pcall(def.auto)
		return ok and on == true
	end
	return false
end

function FISHING:ActiveSeasons()
	local list = {}
	for _, id in ipairs(self.SeasonOrder) do
		if self:IsSeasonActive(id) then list[#list + 1] = id end
	end
	return list
end

function FISHING:ActiveSeason()
	return self:ActiveSeasons()[1]
end

function FISHING:SeasonKey()
	return table.concat(self:ActiveSeasons(), "+")
end

function FISHING:StormIntensity()
	local X = MutinyXmas
	if X and isfunction(X.StormIntensity) then
		local ok, value = pcall(X.StormIntensity)
		if ok and isnumber(value) then return value end
	end

	local snow = MutinySnow
	if not snow or not isfunction(snow.Intensity) then return 0 end
	local start, finish = GetGlobalFloat("MutinySnow.Start", 0), GetGlobalFloat("MutinySnow.End", 0)
	local now = CurTime()
	if finish <= start or now >= finish then return 0 end
	return snow.Intensity((now - start) / (finish - start))
end

function FISHING:IsFishAvailable(fish)
	local season = fish.season
	if season then
		if not self:IsSeasonActive(season) then return false end
		if SERVER and not file.Exists(fish.model, "GAME") then return false end
	end
	if fish.storm and self:StormIntensity() < fish.storm then return false end
	return true
end

function FISHING:GetCOTDPool(species)
	local pools, regular = {}, {}
	for _, fish in ipairs(species or self.COTDConfig.species) do
		local season = fish.season
		if season then
			pools[season] = pools[season] or {}
			table.insert(pools[season], fish)
		else
			regular[#regular + 1] = fish
		end
	end
	for _, id in ipairs(self:ActiveSeasons()) do
		local pool = pools[id]
		if pool and #pool > 0 then return pool end
	end
	return regular
end

local function appendSpecies(catalog, fish, season)
	fish.season = season
	for index, existing in ipairs(catalog) do
		if existing.name == fish.name then
			catalog[index] = fish
			return
		end
	end
	table.insert(catalog, fish)
end

function FISHING:AddSeasonSpecies(season, fish, cotd)
	for _, entry in ipairs(fish) do
		appendSpecies(self.Fish, entry, season)
	end

	for _, species in ipairs(cotd) do
		appendSpecies(self.COTDConfig.species, species, season)
		self.COTDSpeciesIndex[species.name] = species
	end
end

function FISHING:SpeciesByName(name)
	if not name then return nil end
	for _, fish in ipairs(self.Fish) do
		if fish.name == name then return fish end
	end
	return self.COTDSpeciesIndex and self.COTDSpeciesIndex[name] or nil
end

local function refreshSeason(id)
	local def = Seasons[id]
	if not def then return end
	local active = FISHING:IsSeasonActive(id)
	if SERVER then SetGlobalBool(def.stateKey, active) end
	if FISHING.SeasonLast[id] == active then return end
	FISHING.SeasonLast[id] = active
	if def.hook then hook.Run(def.hook, active) end
	hook.Run("Fishing.SeasonChanged", id, active)
end

local function refreshAll()
	for _, id in ipairs(FISHING.SeasonOrder) do
		refreshSeason(id)
	end
end

FISHING.RefreshSeasons = refreshAll

function FISHING:RegisterSeason(id, def)
	def.id = id
	def.label = def.label or id
	def.stateKey = def.stateKey or ("Fishing.Season." .. id)
	def.priority = def.priority or 0
	if not Seasons[id] then
		table.insert(self.SeasonOrder, id)
	end
	Seasons[id] = def
	sortOrder()

	if SERVER and def.convar then
		CreateConVar(def.convar, "-1", {FCVAR_ARCHIVE, FCVAR_NOTIFY}, def.help or "", -1, 1)
		cvars.AddChangeCallback(def.convar, refreshAll, "Fishing.SeasonMode." .. id)
	end

	refreshSeason(id)
	return def
end

timer.Create("Fishing.SeasonState", SERVER and 30 or 1, 0, refreshAll)

