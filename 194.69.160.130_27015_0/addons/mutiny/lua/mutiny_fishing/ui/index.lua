-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/ui/index.lua
local INDEX = {}

local C = FISHING.Colors
local S = FISHING.Scale
local jf = FISHING.Font

local CARD_MIN_W = 178
local CARD_H = 158

function INDEX:Init()
	local header = self:Add("Panel")
	header:Dock(TOP)
	header:SetTall(S(104))
	header:DockMargin(0, 0, 0, S(12))
	header.Paint = function(pnl, w, h)
		FISHING.PaintPanel(w, h)

		local pad = S(16)
		draw.SimpleText("Fish Index", jf(28), pad, S(14), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local seasonalCount = 0
		for _, fish in ipairs(FISHING.Fish) do
			if fish.season and FISHING:IsFishAvailable(fish) then seasonalCount = seasonalCount + 1 end
		end
		local subtitle = seasonalCount > 0
			and (seasonalCount .. " seasonal species are in the water right now")
			or "Discover new species to earn bonus money and XP"
		draw.SimpleText(subtitle, jf(16), pad, S(50), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local stats = FISHING.GetPlayerStats()
		local discovered = 0
		if stats.discoveredFish then
			for _ in pairs(stats.discoveredFish) do discovered = discovered + 1 end
		end
		local total = #FISHING.Fish
		local frac = total > 0 and (discovered / total) or 0

		local rightEdge = w - pad
		FISHING.Kicker(rightEdge, S(16), "Discovered", C.Muted, true)
		local pctW = FISHING.Num(math.floor(frac * 100) .. "%", jf(28), rightEdge, S(34), C.Accent, TEXT_ALIGN_RIGHT)
		FISHING.Num(discovered .. " / " .. total, jf(16), rightEdge - pctW - S(12), S(42), C.Second, TEXT_ALIGN_RIGHT)

		FISHING.Bar(pnl, "disc", pad, h - S(24), w - pad * 2, S(10), frac, C.Accent)
	end

	self.scroll, self.container = FISHING.Column(self)

	self:RefreshIndex()

	hook.Add("Fishing.StatsUpdated", self, function()
		if IsValid(self) then self:RefreshIndex() end
	end)
end

function INDEX:BuildCard(grid, fish, discovered)
	local accent = FISHING.RarityColor(fish.rarity)
	local bonus = FISHING.DiscoveryBonuses and FISHING.DiscoveryBonuses[fish.rarity]

	local card = grid:Add("Panel")
	card:SetMouseInputEnabled(true)
	card.HoverAmt = 0

	local mp = card:Add("DModelPanel")
	FISHING.LazyModelPanel(mp, fish.model or FISHING.DefaultFishModel, {rotate = "hover", rotSpeed = 40, hoverHost = card, ground = true}, function(p)
		if discovered or not IsValid(p.Entity) then return end
		p.Entity:SetMaterial("models/debug/debugwhite")
		p.PreDrawModel = function()
			render.ClearDepth()
			render.SetColorModulation(0.09, 0.09, 0.11)
			return true
		end
		p.PostDrawModel = function() render.SetColorModulation(1, 1, 1) end
	end)

	card.Think = function(pnl)
		FISHING.Hover(pnl, pnl:IsHovered() or pnl:IsChildHovered())
	end

	FISHING.ViewportGate(card, self.scroll, {mp})

	local season = FISHING:SeasonInfo(fish.season)
	if season then
		local lines = {fish.flavor or ("A " .. season.label .. " species.")}
		if fish.hint then lines[#lines + 1] = fish.hint end
		lines[#lines + 1] = "Kept catches stay in your collection after the event."
		card:SetTooltip(table.concat(lines, " "))
	end

	local pad = S(10)
	local stageH = S(88)

	card.Paint = function(pnl, w, h)
		FISHING.PaintCard(w, h, pnl.HoverAmt)
		FISHING.PaintStage(pad, pad, w - pad * 2, stageH, discovered and accent or nil, 22)

		if season then
			local active = FISHING:IsSeasonActive(fish.season)
			local label = fish.pill or string.upper(season.label)
			local tint = fish.pill and fish.glow or season.color
			FISHING.PillRight(w - pad - S(6), pad + S(6), active and label or "SEASONAL", active and tint or C.Faint, false, S(18), S(7))
		end

		local x = S(14)
		local nameY = pad + stageH + S(10)

		if discovered then
			draw.SimpleText(FISHING.FitText(fish.name, jf(20), w - x * 2), jf(20), x, nameY, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			draw.SimpleText(string.format("%.1f - %.1f lb", fish.minWeight or 0, fish.maxWeight or 0), jf(14), x, nameY + S(25), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		else
			draw.SimpleText("Undiscovered", jf(20), x, nameY, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			if bonus then
				FISHING.Num(FISHING.Money(bonus.money) .. " on discovery", jf(14), x, nameY + S(25), C.Money, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			end
		end
	end

	card.PerformLayout = function(pnl, w, h)
		FISHING.LayoutStageModel(mp, pad, pad, w - pad * 2, stageH)
	end
end

function INDEX:RefreshIndex()
	if not IsValid(self.container) then return end

	local playerStats = FISHING.GetPlayerStats()

	local discovered = 0
	if playerStats.discoveredFish then
		for _ in pairs(playerStats.discoveredFish) do discovered = discovered + 1 end
	end
	if self.builtDiscoveredCount == discovered and self.builtFishCount == #FISHING.Fish then return end
	self.builtDiscoveredCount = discovered
	self.builtFishCount = #FISHING.Fish

	local bar = self.scroll.VBar
	local restoreScroll = bar and bar:GetScroll() or 0

	self.container:Clear()

	for _, rarity in ipairs(FISHING.RarityOrder()) do
		local rarityData = FISHING.Rarities[rarity]
		local bonus = FISHING.DiscoveryBonuses and FISHING.DiscoveryBonuses[rarity]

		local fishOfRarity = {}
		local discoveredCount = 0
		for _, fish in ipairs(FISHING.Fish) do
			if fish.rarity == rarity then
				table.insert(fishOfRarity, fish)
				if playerStats.discoveredFish and playerStats.discoveredFish[fish.name] then
					discoveredCount = discoveredCount + 1
				end
			end
		end

		if #fishOfRarity > 0 then
			local complete = discoveredCount >= #fishOfRarity
			local count = #fishOfRarity

			FISHING.Section(self.container, rarityData and rarityData.name or rarity, function()
				local parts = {}
				if bonus then
					parts[#parts + 1] = {text = FISHING.Money(bonus.money) .. " and " .. string.Comma(bonus.xp) .. " XP each", color = C.Faint}
				end
				if complete then
					parts[#parts + 1] = {text = "COMPLETE", color = C.Green}
				else
					parts[#parts + 1] = {text = discoveredCount .. " / " .. count, color = C.Second}
				end
				return parts
			end)

			local grid = self.container:Add("Panel")
			grid:Dock(TOP)
			grid:DockMargin(0, 0, 0, S(14))
			grid.Paint = nil
			FISHING.GridLayout(grid, {minW = S(CARD_MIN_W), cardH = S(CARD_H), gap = S(12)})

			for _, fish in ipairs(fishOfRarity) do
				self:BuildCard(grid, fish, playerStats.discoveredFish and playerStats.discoveredFish[fish.name])
			end
		end
	end

	if bar then
		timer.Simple(0, function()
			if IsValid(bar) then bar:SetScroll(restoreScroll) end
		end)
	end
end

vgui.Register("FishingIndex", INDEX, "Panel")

