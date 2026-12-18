-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/ui/stats.lua
local STATS = {}

local C = FISHING.Colors
local S = FISHING.Scale
local jf = FISHING.Font

local function SwitchTab(name)
	if IsValid(FISHING.Menu) and IsValid(FISHING.Menu.Sidebar) then
		FISHING.Menu.Sidebar:SetActiveByName(name)
	end
end

function STATS:Recompute()
	local stats = FISHING.GetPlayerStats()
	local level = stats.level or FISHING.Levels[1]
	local nextLevel = FISHING.Levels[(level.level or 1) + 1]
	local summary = FISHING.InventorySummary()

	local caught = stats.totalCaught or 0
	local earned = stats.totalEarned or 0

	local discovered = 0
	if stats.discoveredFish then
		for _ in pairs(stats.discoveredFish) do discovered = discovered + 1 end
	end

	local byRarity = {}
	for _, key in ipairs(FISHING.RarityOrder()) do
		byRarity[key] = {disc = 0, total = 0}
	end
	for _, fish in ipairs(FISHING.Fish) do
		local slot = byRarity[fish.rarity]
		if slot then
			slot.total = slot.total + 1
			if stats.discoveredFish and stats.discoveredFish[fish.name] then
				slot.disc = slot.disc + 1
			end
		end
	end

	local baitID = stats.selectedBait or "basic"
	local bait = FISHING.Baits and FISHING.Baits[baitID]
	local baitOwned = stats.bait and stats.bait[baitID] or 0
	local effChance = (level.bonus or 0) + (bait and bait.rarityBonus or 0)

	self.cache = {
		level = level,
		nextLevel = nextLevel,
		xp = stats.xp or 0,
		bonus = level.bonus or 0,
		caught = caught,
		caughtStr = string.Comma(caught),
		earnedStr = FISHING.ShortMoney(earned),
		avgStr = FISHING.Money(math.floor(earned / math.max(caught, 1))) .. " per fish",
		xpStr = string.Comma(stats.xp or 0),
		toNextStr = nextLevel and (string.Comma(math.max(0, nextLevel.xpRequired - (stats.xp or 0))) .. " XP to go") or "max level reached",
		invWorthStr = FISHING.ShortMoney(summary.totalValue),
		invSub = string.Comma(summary.totalFish) .. " fish held",
		invEmpty = summary.totalFish <= 0,
		baitID = baitID,
		bait = bait,
		baitOwned = baitOwned,
		effChanceStr = "+" .. math.floor(effChance * 100) .. "%",
		discovered = discovered,
		totalFishTypes = #FISHING.Fish,
		byRarity = byRarity
	}
end

function STATS:Init()
	self:Recompute()

	hook.Add("Fishing.StatsUpdated", self, function()
		if IsValid(self) then self:Recompute() end
	end)

	self.scroll, self.container = FISHING.Column(self)
	local container = self.container

	local hero = container:Add("Panel")
	hero:Dock(TOP)
	hero:SetTall(S(148))
	hero:DockMargin(0, 0, 0, S(12))
	hero.Paint = function(pnl, w, h)
		FISHING.PaintPanel(w, h)

		local c = self.cache
		local pad = S(18)
		local lvCol = FISHING.LevelColor(c.level.level)

		local numW = FISHING.Num(tostring(c.level.level or 1), jf(48), pad, S(16), lvCol)
		FISHING.Kicker(pad + numW + S(14), S(24), "Level")
		draw.SimpleText(FISHING.FitText(c.level.title or "Novice Angler", jf(28), w * 0.55), jf(28), pad + numW + S(14), S(40), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local rightEdge = w - pad
		FISHING.Kicker(rightEdge, S(24), "Level Bonus", C.Muted, true)
		FISHING.Num("+" .. math.floor(c.bonus * 100) .. "% rare fish", jf(20), rightEdge, S(42), C.Money, TEXT_ALIGN_RIGHT)

		local barY = h - S(30)
		if c.nextLevel then
			local span = math.max(1, c.nextLevel.xpRequired - c.level.xpRequired)
			local frac = math.Clamp((c.xp - c.level.xpRequired) / span, 0, 1)
			FISHING.Num(string.Comma(c.xp) .. " / " .. string.Comma(c.nextLevel.xpRequired) .. " XP", jf(14), pad, barY - S(20), C.Muted, TEXT_ALIGN_LEFT)
			local cur = FISHING.Bar(pnl, "xp", pad, barY, w - pad * 2, S(10), frac, lvCol)
			local pctW = FISHING.Num(math.floor(cur * 100) .. "%", jf(14), rightEdge, barY - S(20), C.Second, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
			draw.SimpleText("Level " .. c.nextLevel.level .. " next", jf(14), rightEdge - pctW - S(12), barY - S(20), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
		else
			draw.SimpleText("Max level reached", jf(14), pad, barY - S(20), C.Gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			FISHING.Num(string.Comma(c.xp) .. " lifetime XP", jf(14), rightEdge, barY - S(20), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
			FISHING.Bar(pnl, "xp", pad, barY, w - pad * 2, S(10), 1, C.Gold)
		end
	end

	local wells = container:Add("Panel")
	wells:Dock(TOP)
	wells:SetTall(S(66))
	wells:DockMargin(0, 0, 0, S(12))
	wells.Paint = function(pnl, w, h)
		local c = self.cache
		local gap = S(10)
		local cellW = math.floor((w - gap * 3) / 4)
		local cells = {
			{"TOTAL CAUGHT", c.caughtStr, C.Text},
			{"TOTAL EARNED", c.earnedStr, C.Money},
			{"TOTAL XP", c.xpStr, C.Text},
			{"RARE FISH CHANCE", c.effChanceStr, C.Money}
		}
		for i, cell in ipairs(cells) do
			local x = (i - 1) * (cellW + gap)
			FISHING.PaintWell(x, 0, cellW, h)
			FISHING.Kicker(x + S(10), S(9), cell[1])
			FISHING.Num(FISHING.FitText(cell[2], jf(20), cellW - S(20)), jf(20), x + S(10), S(30), cell[3])
		end
	end

	FISHING.Section(container, "Collection", function()
		local c = self.cache
		return {
			{text = c.discovered .. " / " .. c.totalFishTypes, color = C.Second},
			{text = math.floor((c.discovered / math.max(1, c.totalFishTypes)) * 100) .. "%", color = C.Accent}
		}
	end)

	local disc = FISHING.Row(container, S(112), {
		onClick = function() SwitchTab("Fish Index") end
	})
	disc:DockMargin(0, 0, 0, S(12))
	disc.PaintContent = function(pnl, w, h, P)
		local c = self.cache
		local pad = S(14)
		FISHING.Bar(pnl, "disc", pad, P + S(14), w - pad * 2, S(10), c.discovered / math.max(1, c.totalFishTypes), C.Accent)

		local order = FISHING.RarityOrder()
		local gap = S(8)
		local cellW = math.floor((w - pad * 2 - gap * (#order - 1)) / #order)
		local cellY = P + S(38)
		local cellH = h - P - S(38) - S(14)

		for i, key in ipairs(order) do
			local rData = FISHING.Rarities[key]
			local rcol = rData and rData.color or C.Muted
			local slot = c.byRarity[key]
			local x = pad + (i - 1) * (cellW + gap)
			local done = slot.disc >= slot.total
			FISHING.PaintWell(x, cellY, cellW, cellH, nil, rcol, done and 34 or 16)
			draw.SimpleText(FISHING.FitText(string.upper(rData and rData.name or key), jf(14), cellW - S(12)), jf(14), x + cellW / 2, cellY + S(10), rcol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			FISHING.Num(slot.disc .. " / " .. slot.total, jf(20), x + cellW / 2, cellY + S(28), done and C.Text or C.Second, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		end
	end

	FISHING.Section(container, "Gear")

	local baitRow = FISHING.Row(container, S(56), {
		onClick = function() SwitchTab("Bait Shop") end
	})
	baitRow.PaintContent = function(pnl, w, h, P)
		local c = self.cache
		local pad = S(14)
		local col = c.bait and FISHING.BaitTierColor(c.bait.levelRequired) or C.Muted
		draw.RoundedBox(S(3), pad, P + (h - P - S(12)) / 2, S(12), S(12), col)
		draw.SimpleText("Active bait", jf(14), pad + S(24), P + h / 2 - S(1), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		draw.SimpleText(c.bait and c.bait.name or "No bait equipped", jf(16), pad + S(24), P + h / 2 + S(1), c.bait and C.Body or C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		if c.bait then
			FISHING.Num(string.Comma(c.baitOwned) .. " left", jf(14), w - pad, P + h / 2, c.baitOwned <= 5 and C.Red or C.Second, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			surface.SetFont(jf(14))
			local lw = surface.GetTextSize(string.Comma(c.baitOwned) .. " left") + S(16)
			draw.SimpleText("+" .. math.floor((c.bait.rarityBonus or 0) * 100) .. "% rare   +" .. math.floor((c.bait.speedBonus or 0) * 100) .. "% speed", jf(14), w - pad - lw, P + h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	local invRow = FISHING.Row(container, S(56), {
		onClick = function() SwitchTab("Fish Inventory") end
	})
	invRow:DockMargin(0, 0, 0, S(8))
	invRow.PaintContent = function(pnl, w, h, P)
		local c = self.cache
		local pad = S(14)
		draw.RoundedBox(S(3), pad, P + (h - P - S(12)) / 2, S(12), S(12), C.Money)
		draw.SimpleText("Unsold catch", jf(14), pad + S(24), P + h / 2 - S(1), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		draw.SimpleText(c.invEmpty and "Nothing in the cooler" or c.invSub, jf(16), pad + S(24), P + h / 2 + S(1), c.invEmpty and C.Faint or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		FISHING.Num(c.invEmpty and "-" or c.invWorthStr, jf(20), w - pad, P + h / 2, c.invEmpty and C.Faint or C.Money, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	local avgRow = FISHING.Row(container, S(56), {})
	avgRow:DockMargin(0, 0, 0, S(8))
	avgRow.PaintContent = function(pnl, w, h, P)
		local c = self.cache
		local pad = S(14)
		draw.RoundedBox(S(3), pad, P + (h - P - S(12)) / 2, S(12), S(12), C.Accent)
		draw.SimpleText("Career average", jf(14), pad + S(24), P + h / 2 - S(1), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		draw.SimpleText(c.caught > 0 and c.avgStr or "Catch a fish to start the record", jf(16), pad + S(24), P + h / 2 + S(1), c.caught > 0 and C.Body or C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		FISHING.Num(c.toNextStr, jf(14), w - pad, P + h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
end

vgui.Register("FishingStats", STATS, "Panel")

