-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/ui/inventory.lua
local INVENTORY = {}

local C = FISHING.Colors
local S = FISHING.Scale
local jf = FISHING.Font

local CARD_MIN_W = 196
local CARD_H = 250

local function HoldFish(name, weight)
	net.Start("Fishing:HoldFish")
		net.WriteString(name)
		net.WriteFloat(weight)
	net.SendToServer()

	if IsValid(FISHING.Menu) then
		FISHING.Menu:Remove()
	end
end

local function FavouriteFish(name, weight, want)
	net.Start("Fishing:FavouriteFish")
		net.WriteString(name)
		net.WriteFloat(weight)
		net.WriteBool(want)
	net.SendToServer()
end

function INVENTORY:Init()
	local header = self:Add("Panel")
	header:Dock(TOP)
	header:SetTall(S(112))
	header:DockMargin(0, 0, 0, S(12))
	header.Paint = function(pnl, w, h)
		FISHING.PaintPanel(w, h)

		local pad = S(16)
		local summary = FISHING.InventorySummary()

		draw.SimpleText("Raw Fish Inventory", jf(28), pad, S(14), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local subY = S(50)
		local fishStr = summary.totalFish == 1 and "1 fish" or (string.Comma(summary.totalFish) .. " fish")
		draw.SimpleText(fishStr, jf(16), pad, subY, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		surface.SetFont(jf(16))
		local cursor = pad + surface.GetTextSize(fishStr) + S(10)

		draw.SimpleText("raw value", jf(16), cursor, subY, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		cursor = cursor + surface.GetTextSize("raw value") + S(8)

		local worth = FISHING.Money(summary.totalValue)
		FISHING.Num(worth, jf(16), cursor, subY, C.Money, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local kept = summary.totalFish - summary.sellableFish
		if kept > 0 then
			cursor = cursor + surface.GetTextSize(worth) + S(12)
			draw.SimpleText(kept .. " favourited", jf(16), cursor, subY, C.Gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end
		draw.SimpleText(FISHING.FitText("Cook in a Fish Smoker  >  Carry the crate  >  Sell to the Fishmonger", jf(14), w - pad * 2), jf(14), pad, S(82), C.Gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	self.scroll, self.container = FISHING.Column(self)

	self:RefreshInventory()

	hook.Add("Fishing.StatsUpdated", self, function()
		if IsValid(self) then self:RefreshInventory() end
	end)
end

function INVENTORY:BuildCard(grid)
	local card = grid:Add("Panel")
	card:SetMouseInputEnabled(true)
	card.HoverAmt = 0

	local mp = card:Add("DModelPanel")
	mp:SetMouseInputEnabled(false)
	card.ModelPanel = mp

	card.Think = function(pnl)
		FISHING.Hover(pnl, pnl:IsHovered() or pnl:IsChildHovered())
	end

	local pad = S(10)
	local stageH = S(102)

	card.Paint = function(pnl, w, h)
		local item = pnl.Item
		if not item then return end

		FISHING.PaintCard(w, h, pnl.HoverAmt)
		FISHING.PaintStage(pad, pad, w - pad * 2, stageH, pnl.Accent, 22)

		local x = S(14)
		local nameY = pad + stageH + S(12)
		draw.SimpleText(FISHING.FitText(item.name, jf(20), w - x * 2 - S(4)), jf(20), x, nameY, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(string.format("%.1f lb", item.weight), jf(14), x, nameY + S(25), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local rowH = S(28)
		local rowY = h - pad - S(30) - S(8) - rowH
		FISHING.PaintWell(pad, rowY, w - pad * 2, rowH)
		draw.SimpleText("RAW VALUE", jf(14), pad + S(8), rowY + rowH / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		surface.SetFont(jf(14))
		local labelW = surface.GetTextSize("RAW VALUE")
		FISHING.Num(FISHING.FitText(FISHING.Money(item.value), jf(16), w - pad * 2 - labelW - S(24)), jf(16), w - pad - S(8), rowY + rowH / 2, C.Money, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	local btnH = S(30)

	local holdBtn = FISHING.Button(card, "HOLD", "secondary", function()
		local item = card.Item
		if not item then return end
		HoldFish(item.name, item.weight)
	end)

	local starBtn = card:Add("DButton")
	starBtn:SetText("")
	starBtn:SetCursor("hand")
	starBtn.HoverAmt = 0
	card.StarButton = starBtn
	starBtn.Paint = function(pnl, w, h)
		local a = FISHING.Hover(pnl, pnl:IsHovered())
		draw.RoundedBox(S(4), 0, 0, w, h, ColorAlpha(color_black, 90 + 40 * a))
		local col = card.Item and card.Item.fav and C.Gold or C.Faint
		local r = (w * 0.32) * (1 + a * 0.12)
		FISHING.DrawStar(w / 2, h / 2, r, col)
	end
	starBtn.DoClick = function(pnl)
		local item = card.Item
		if not item then return end
		if (pnl.NextUse or 0) > CurTime() then return end
		pnl.NextUse = CurTime() + 0.4
		FavouriteFish(item.name, item.weight, not item.fav)
	end

	card.PerformLayout = function(pnl, w, h)
		local inner = w - pad * 2
		FISHING.LayoutStageModel(mp, pad, pad, inner, stageH)

		local starS = S(24)
		starBtn:SetSize(starS, starS)
		starBtn:SetPos(w - pad - starS - S(6), pad + S(6))

		holdBtn:SetSize(inner, btnH)
		holdBtn:SetPos(pad, h - btnH - pad)
	end

	return card
end

function INVENTORY:AssignCard(card, item, rarity)
	if card.Item == item then return end
	card.Item = item
	card.HoverAmt = 0
	card.Accent = FISHING.RarityColor(rarity)
	card.StarButton:SetTooltip(item.fav and "Favourited: kept when you bulk-load a smoker" or "Favourite: keeps this fish out of bulk cooking")

	local model = item.model or FISHING.DefaultFishModel
	if card.ModelPath ~= model then
		card.ModelPath = model
		FISHING.SetupModelPanel(card.ModelPanel, model, {rotate = "hover", rotSpeed = 40, hoverHost = card, ground = true})
	end
end

function INVENTORY:BuildGrid(items, rarity)
	local minW, cardH, gap = S(CARD_MIN_W), S(CARD_H), S(12)
	local step = cardH + gap

	local grid = self.container:Add("Panel")
	grid:Dock(TOP)
	grid:DockMargin(0, 0, 0, S(14))
	grid.Paint = nil
	grid.Active = {}
	grid.Free = {}

	local function Place(card, i)
		local cols = grid.Cols
		local col = (i - 1) % cols
		local row = math.floor((i - 1) / cols)
		card:SetPos(col * (grid.CardW + gap), row * step)
		card:SetSize(grid.CardW, cardH)
	end

	grid.PerformLayout = function(s, w, h)
		local cols = math.max(1, math.floor((w + gap) / (minW + gap)))
		s.Cols = cols
		s.CardW = math.floor((w - (cols - 1) * gap) / cols)
		local rows = math.ceil(#items / cols)
		local tall = rows > 0 and (rows * cardH + (rows - 1) * gap) or 0
		if s:GetTall() ~= tall then s:SetTall(tall) end
		s.First, s.Last = nil, nil
		for i, card in pairs(s.Active) do Place(card, i) end
	end

	grid.Think = function(s)
		local scroll = self.scroll
		if not s.Cols or s:GetWide() <= 0 or not IsValid(scroll) then return end

		local _, sy = scroll:LocalToScreen(0, 0)
		local _, gy = s:LocalToScreen(0, 0)
		local top = sy - gy - step
		local bottom = sy + scroll:GetTall() - gy + step
		local first = math.max(0, math.floor(top / step)) * s.Cols + 1
		local last = math.min(#items, (math.floor(bottom / step) + 1) * s.Cols)
		if last < first then first, last = 1, 0 end
		if s.First == first and s.Last == last then return end
		s.First, s.Last = first, last

		for i, card in pairs(s.Active) do
			if i < first or i > last then
				s.Active[i] = nil
				card:SetVisible(false)
				s.Free[#s.Free + 1] = card
			end
		end

		for i = first, last do
			if not s.Active[i] then
				local card = table.remove(s.Free) or self:BuildCard(s)
				s.Active[i] = card
				self:AssignCard(card, items[i], rarity)
				Place(card, i)
				card:SetVisible(true)
			end
		end
	end

	grid:InvalidateLayout(true)
	return grid
end

function INVENTORY:RefreshInventory()
	if not IsValid(self.container) then return end

	local summary = FISHING.InventorySummary()
	local sig = summary.totalFish .. ":" .. summary.totalValue .. ":" .. summary.sellableFish .. ":" .. summary.sellableValue
	if self.builtSig == sig then return end
	self.builtSig = sig

	local bar = self.scroll.VBar
	local restoreScroll = bar and bar:GetScroll() or 0

	self.container:Clear()

	if summary.totalFish <= 0 then
		local empty = self.container:Add("Panel")
		empty:Dock(TOP)
		empty:SetTall(S(320))
		empty.Paint = function(pnl, w, h)
			FISHING.PaintPanel(w, h)
			draw.SimpleText("No fish caught yet", jf(20), w / 2, h / 2 - S(30), C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText("Equip bait, cast into water and land the minigame to fill this up", jf(14), w / 2, h / 2 - S(6), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		local shopBtn = FISHING.Button(empty, "OPEN BAIT SHOP", "primary", function()
			if IsValid(FISHING.Menu) and IsValid(FISHING.Menu.Sidebar) then
				FISHING.Menu.Sidebar:SetActiveByName("Bait Shop")
			end
		end, S(180), S(34))
		empty.PerformLayout = function(pnl, w, h)
			shopBtn:SetPos((w - shopBtn:GetWide()) / 2, h / 2 + S(22))
		end
		return
	end

	local order = FISHING.RarityOrder()
	for i = #order, 1, -1 do
		local rarity = order[i]
		local stacks = summary.stacks[rarity]
		if stacks and #stacks > 0 then
			local rarityData = FISHING.Rarities[rarity]
			local count = summary.rarityCounts[rarity]
			local value = summary.rarityValues[rarity]

			FISHING.Section(self.container, rarityData and rarityData.name or rarity, function()
				return {
					{text = string.Comma(count) .. (count == 1 and " fish" or " fish"), color = C.Second},
					{text = FISHING.Money(value), color = C.Money}
				}
			end)

			local sorted = {}
			for _, entry in ipairs(stacks) do
				table.insert(sorted, entry)
			end
			table.sort(sorted, function(a, b) return a.name < b.name end)

			local items = {}
			for _, entry in ipairs(sorted) do
				for _, fishEntry in ipairs(entry.weights) do
					items[#items + 1] = {name = entry.name, model = entry.model, weight = fishEntry.weight, value = fishEntry.value, fav = fishEntry.fav}
				end
			end

			self:BuildGrid(items, rarity)
		end
	end

	if bar then
		timer.Simple(0, function()
			if IsValid(bar) then bar:SetScroll(restoreScroll) end
		end)
	end
end

vgui.Register("FishingInventory", INVENTORY, "Panel")

