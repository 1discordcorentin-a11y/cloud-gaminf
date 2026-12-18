-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/ui/cotd.lua
local COTD_UI = {}

local C = FISHING.Colors
local S = FISHING.Scale
local jf = FISHING.Font

local function Cfg() return FISHING.COTDConfig end

local function GetCOTDColor()
	return (Cfg() and Cfg().color) or Color(255, 195, 70)
end

local function GetAccentColor()
	return (Cfg() and Cfg().accentColor) or Color(255, 220, 130)
end

local function GetMult(day)
	local cfg = Cfg()
	return (cfg and cfg.payoutMultiplier and cfg.payoutMultiplier[day]) or 1.0
end

local function State()
	return FISHING.COTD and FISHING.COTD.GetState and FISHING.COTD.GetState() or nil
end

local function ResetCountdown()
	local s = State()
	if not s or not s.dayKey or s.dayKey <= 0 then return nil end
	local resetHour = (Cfg() and Cfg().resetHour) or 0
	local remaining = 86400 - ((os.time() - resetHour * 3600) % 86400)
	local hours = math.floor(remaining / 3600)
	local minutes = math.floor((remaining % 3600) / 60)
	if hours > 0 then
		return hours .. "h " .. minutes .. "m"
	end
	return minutes .. "m"
end

function COTD_UI:Init()
	if FISHING.COTD and FISHING.COTD.RequestState then
		FISHING.COTD.RequestState()
	end

	self.scroll, self.container = FISHING.Column(self)

	self:BuildHero()
	self:BuildStreakCard()
	self:BuildPets()
	self:BuildLifetime()

	hook.Add("Fishing.COTD.Updated", self, function()
		if not IsValid(self) then return end
		if IsValid(self.heroModel) and self.heroModel.SetCOTDSpecies then
			self.heroModel:SetCOTDSpecies()
		end
	end)
end

function COTD_UI:BuildHero()
	local hero = self.container:Add("Panel")
	hero:Dock(TOP)
	hero:SetTall(S(196))
	hero:DockMargin(0, 0, 0, S(12))

	local cotdColor = GetCOTDColor()
	local pad = S(14)
	local stageW = S(200)

	local modelPanel = hero:Add("DModelPanel")
	modelPanel:SetMouseInputEnabled(false)
	modelPanel.SetCOTDSpecies = function(s)
		local sp = FISHING.COTD and FISHING.COTD.GetSpecies and FISHING.COTD.GetSpecies()
		local model = (sp and sp.model) or FISHING.DefaultFishModel
		if s.CurrentModel == model then return end
		s.CurrentModel = model
		FISHING.SetupModelPanel(s, model, {rotSpeed = 22, ground = true})
	end
	modelPanel:SetCOTDSpecies()
	self.heroModel = modelPanel

	hero.PerformLayout = function(pnl, w, h)
		FISHING.LayoutStageModel(modelPanel, pad, pad, stageW, h - pad * 2)
	end

	hero.Paint = function(pnl, w, h)
		FISHING.PaintPanel(w, h)
		FISHING.PaintStage(pad, pad, stageW, h - pad * 2, cotdColor, 22)

		local s = State()
		local sp = s and s.species
		local speciesInfo = sp and FISHING.COTDSpeciesIndex[sp.name]

		local textX = pad + stageW + S(18)
		local rightEdge = w - S(16)

		local season = speciesInfo and FISHING:SeasonInfo(speciesInfo.season)
		local title = season and (season.label .. " Catch of the Day") or "Catch of the Day"
		FISHING.Kicker(textX, S(20), title, cotdColor)
		draw.SimpleText(FISHING.FitText((sp and sp.name) or "Loading", jf(28), rightEdge - textX - S(120)), jf(28), textX, S(38), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		if not sp then
			draw.SimpleText("Waiting for today's species", jf(14), textX, S(76), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			return
		end

		draw.SimpleText(string.format("%.0f - %.0f lb", sp.minWeight or 0, sp.maxWeight or 0), jf(14), textX, S(76), C.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local curStreak = (s and s.streak) or 0
		local maxS = (Cfg() and Cfg().maxStreak) or 14
		local previewStreak = (curStreak >= maxS) and 1 or (curStreak + 1)
		local mult = GetMult(previewStreak)
		local previewPayout = math.floor((sp.baseValue or 0) * mult)
		local claimed = s and s.claimedToday

		if claimed then
			FISHING.PillRight(rightEdge, S(20), "CLAIMED TODAY", C.Green, true, S(22))
		else
			FISHING.PillRight(rightEdge, S(20), "AVAILABLE", cotdColor, true, S(22))
		end

		local wellY = h - pad - S(58)
		local wellH = S(58)
		local gap = S(10)
		local wellW = math.floor((rightEdge - textX - gap) / 2)

		FISHING.PaintWell(textX, wellY, wellW, wellH)
		FISHING.Kicker(textX + S(10), wellY + S(10), claimed and "Tomorrow's Reward" or "Today's Reward")
		local moneyW = FISHING.Num(FISHING.ShortMoney(previewPayout), jf(28), textX + S(10), wellY + S(26), C.Money)
		draw.SimpleText(string.format("x%.2f", mult), jf(14), textX + S(10) + moneyW + S(10), wellY + S(36), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local x2 = textX + wellW + gap
		FISHING.PaintWell(x2, wellY, wellW, wellH)
		local countdown = ResetCountdown()
		FISHING.Kicker(x2 + S(10), wellY + S(10), "Resets In")
		FISHING.Num(countdown or "-", jf(28), x2 + S(10), wellY + S(26), C.Text)

		draw.SimpleText("Hooks at random while fishing anywhere", jf(14), textX, wellY - S(26), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
end

function COTD_UI:BuildStreakCard()
	local card = self.container:Add("Panel")
	card:Dock(TOP)
	card:SetTall(S(128))
	card:DockMargin(0, 0, 0, S(12))

	local cotdColor = GetCOTDColor()
	local accent = GetAccentColor()

	card.Paint = function(pnl, w, h)
		FISHING.PaintPanel(w, h)

		local s = State()
		local streak = (s and s.streak) or 0
		local maxStreak = (Cfg() and Cfg().maxStreak) or 14
		local claimed = s and s.claimedToday
		local todayStreak = (streak >= maxStreak) and 1 or (streak + 1)
		local tomorrowStreak = (todayStreak >= maxStreak) and 1 or (todayStreak + 1)

		local pad = S(16)
		local rightEdge = w - pad

		FISHING.Kicker(pad, S(14), "Streak")
		local dayW = FISHING.Num("Day " .. streak, jf(28), pad, S(32), C.Text)
		draw.SimpleText("of " .. maxStreak, jf(16), pad + dayW + S(8), S(42), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		FISHING.Kicker(rightEdge, S(14), claimed and "Tomorrow Pays" or "Today Pays", C.Muted, true)
		local todayW = FISHING.Num(string.format("x%.2f", GetMult(todayStreak)), jf(28), rightEdge, S(32), accent, TEXT_ALIGN_RIGHT)
		FISHING.Num(string.format("then x%.2f", GetMult(tomorrowStreak)), jf(14), rightEdge - todayW - S(12), S(42), C.Muted, TEXT_ALIGN_RIGHT)

		local shield = (s and s.shield) or 0
		local shieldProgress = (s and s.shieldProgress) or 0
		local regenInterval = (Cfg() and Cfg().shieldRegenInterval) or 14
		local shieldText, shieldCol
		if shield > 0 then
			shieldText = shield > 1 and ("Shield ready x" .. shield .. ", miss a day without losing the streak") or "Shield ready, miss a day without losing the streak"
			shieldCol = accent
		else
			shieldText = "Shield " .. shieldProgress .. " / " .. regenInterval .. ", earned by keeping the streak alive"
			shieldCol = C.Muted
		end
		draw.SimpleText(FISHING.FitText(shieldText, jf(14), w - pad * 2), jf(14), pad, S(68), shieldCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local barY = h - S(32)
		local barW = w - pad * 2
		FISHING.Bar(pnl, "streak", pad, barY, barW, S(10), streak / maxStreak, cotdColor)

		local minStreak = (Cfg() and Cfg().petRollMinStreak) or 7
		if minStreak <= maxStreak then
			local notchX = pad + math.floor(barW * (minStreak / maxStreak))
			surface.SetDrawColor(255, 255, 255, 110)
			surface.DrawRect(notchX, barY - S(3), math.max(1, S(2)), S(16))
			draw.SimpleText("PET ROLLS FROM DAY " .. minStreak, jf(14), notchX, barY + S(15), streak >= minStreak and accent or C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		end
	end
end

local function ResolvePetModel(pet)
	if pet.petID == "Goldfish" then return "models/mutiny/goldfish.mdl" end
	if pet.petID == "Tortoise" then return "models/mutiny/tortoise.mdl" end
	if pet.petID == "Penguin" then return "models/defcongaming/pets/penguin.mdl" end
	if pet.petID == "walrus" then return "models/mutiny/walrus.mdl" end
	if pet.petID == "puffin" then return "models/mutiny/puffin.mdl" end
	if pet.petID == "polarbear" then return "models/mutiny/polarbear.mdl" end
	return "models/kaesar/pets/" .. (pet.petID or "") .. "/" .. (pet.petID or "") .. ".mdl"
end

function COTD_UI:BuildPets()
	local accent = GetAccentColor()

	FISHING.Section(self.container, "Sea Pets", function()
		local state = State()
		local streak = (state and state.streak) or 0
		local minStreak = (Cfg() and Cfg().petRollMinStreak) or 7
		if streak >= minStreak then
			local chance = (Cfg() and Cfg().petRollChance and Cfg().petRollChance[streak]) or 0
			local pctStr = string.gsub(string.format("%.3f", chance * 100), "%.?0+$", "")
			return {
				{text = "Awarded straight to your unboxing inventory", color = C.Faint},
				{text = pctStr .. "% per catch", color = accent}
			}
		end
		return {
			{text = "Unlocks at streak day " .. minStreak, color = C.Faint},
			{text = streak .. " / " .. minStreak, color = C.Second}
		}
	end)

	local pets = {}
	for _, p in ipairs((Cfg() and Cfg().seaPets) or {}) do
		table.insert(pets, p)
	end
	local rank = (Cfg() and Cfg().rarityRank) or {}
	table.sort(pets, function(a, b)
		return (rank[a.rarity] or 0) > (rank[b.rarity] or 0)
	end)

	local grid = self.container:Add("Panel")
	grid:Dock(TOP)
	grid:DockMargin(0, 0, 0, S(14))
	grid.Paint = nil
	FISHING.GridLayout(grid, {minW = S(136), cardH = S(158), gap = S(10)})

	for _, pet in ipairs(pets) do
		local petCol = pet.color or C.Muted

		local tile = grid:Add("Panel")
		tile:SetMouseInputEnabled(true)
		tile.HoverAmt = 0

		local mp = tile:Add("DModelPanel")
		FISHING.SetupModelPanel(mp, ResolvePetModel(pet), {rotate = "hover", rotSpeed = 30, hoverHost = tile, ground = true})
		mp:SetAmbientLight(Color(120, 120, 120))

		tile.Think = function(pnl)
			FISHING.Hover(pnl, pnl:IsHovered() or pnl:IsChildHovered())
			local state = State()
			local unlocked = ((state and state.streak) or 0) >= ((Cfg() and Cfg().petRollMinStreak) or 7)
			if pnl.WasUnlocked ~= unlocked and IsValid(mp.Entity) then
				pnl.WasUnlocked = unlocked
				mp.Entity:SetColor(unlocked and color_white or Color(120, 120, 128, 220))
			end
		end

		FISHING.ViewportGate(tile, self.scroll, {mp})

		local pad = S(8)
		local stageH = S(96)

		tile.Paint = function(pnl, w, h)
			FISHING.PaintCard(w, h, pnl.HoverAmt)
			FISHING.PaintStage(pad, pad, w - pad * 2, stageH, petCol, 22)
			draw.SimpleText(FISHING.FitText(pet.name, jf(16), w - S(14)), jf(16), w / 2, pad + stageH + S(10), C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			draw.SimpleText(FISHING.FitText(string.upper(pet.rarity or ""), jf(14), w - S(14)), jf(14), w / 2, pad + stageH + S(30), petCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		end

		tile.PerformLayout = function(pnl, w, h)
			FISHING.LayoutStageModel(mp, pad, pad, w - pad * 2, stageH)
		end
	end
end

function COTD_UI:BuildLifetime()
	local accent = GetAccentColor()

	FISHING.Section(self.container, "Lifetime")

	local wells = self.container:Add("Panel")
	wells:Dock(TOP)
	wells:SetTall(S(66))
	wells:DockMargin(0, 0, 0, S(8))
	wells.Paint = function(pnl, w, h)
		local s = State()
		local gap = S(10)
		local cellW = math.floor((w - gap * 2) / 3)
		local cells = {
			{"CATCHES CLAIMED", string.Comma((s and s.totalClaims) or 0), C.Text},
			{"PETS WON", tostring((s and s.totalPets) or 0), ((s and s.totalPets) or 0) > 0 and accent or C.Muted},
			{"BEST STREAK", tostring((s and s.bestStreak) or 0), C.Text}
		}
		for i, cell in ipairs(cells) do
			local x = (i - 1) * (cellW + gap)
			FISHING.PaintWell(x, 0, cellW, h)
			FISHING.Kicker(x + S(10), S(9), cell[1])
			FISHING.Num(cell[2], jf(20), x + S(10), S(30), cell[3])
		end
	end
end

vgui.Register("FishingCOTD", COTD_UI, "Panel")

