-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/essentials/helpers.lua
FISHING.FishIndex = {}
for i, fish in ipairs(FISHING.Fish) do
	FISHING.FishIndex[fish.name] = {
		index = i,
		name = fish.name,
		rarity = fish.rarity,
		minWeight = fish.minWeight,
		maxWeight = fish.maxWeight,
		model = fish.model,
		scale = fish.scale,
		season = fish.season
	}
end

function FISHING:GetAverageWeight(fishName)
	local fishInfo = self.FishIndex[fishName]
	if not fishInfo then return 1.0 end
	return (fishInfo.minWeight + fishInfo.maxWeight) / 2
end

function FISHING:GetPlayerLevel(xp)
	for i = #self.Levels, 1, -1 do
		if xp >= self.Levels[i].xpRequired then
			return self.Levels[i]
		end
	end
	return self.Levels[1]
end

function FISHING:CalculateReward(fish, baitType, weight, level)
	local rarity = self.Rarities[fish.rarity]
	if not rarity then return 0 end

	local baseReward = rarity.baseValue

	local levelNum = 1
	if level then
		levelNum = type(level) == "table" and level.level or level
	end
	local levelMultiplier = 1 + (levelNum * 0.05)

	baseReward = baseReward * levelMultiplier

	if weight then
		local avgWeight = self:GetAverageWeight(fish.name)
		local weightFactor = weight / avgWeight
		weightFactor = math.Clamp(weightFactor, 0.5, 2.0)
		baseReward = baseReward * weightFactor
	end

	return math.floor(baseReward)
end

