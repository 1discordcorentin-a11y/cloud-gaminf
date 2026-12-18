-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/ui/shop.lua
local SHOP = {}

local C = FISHING.Colors
local S = FISHING.Scale
local jf = FISHING.Font

local CARD_MIN_W = 224
local CARD_H = 314

function SHOP:Init()
	local header = self:Add("Panel")
	header:Dock(TOP)
	header:SetTall(S(96))
	header:DockMargin(0, 0, 0, S(12))
	header.Paint = function(pnl, w, h)
		FISHING.PaintPanel(w, h)

		local pad = S(16)
		local stats = FISHING.GetPlayerStats()
		local level = stats.level or FISHING.Levels[1]
		local nextLevel = FISHING.Levels[(level.level or 1) + 1]

		local barW = math.min(S(280), math.floor(w * 0.36))
		local barX = w - barW - pad

		draw.SimpleText(FISHING.FitText(level.title or "Novice Angler", jf(28), barX - pad - S(20)), jf(28), pad, S(14), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local subY = S(52)
		local lvStr = "Level " .. (level.level or 1)
		draw.SimpleText(lvStr, jf(16), pad, subY, FISHING.LevelColor(level.level), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		surface.SetFont(jf(16))
		local cursor = pad + surface.GetTextSize(lvStr) + S(14)

		draw.SimpleText("Balance", jf(16), cursor, subY, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		cursor = cursor + surface.GetTextSize("Balance") + S(8)
		FISHING.Num(FISHING.Money(LocalPlayer():getDarkRPVar("money") or 0), jf(16), cursor, subY, C.Money, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local barY = h - S(30)
		if nextLevel and stats.xp then
			draw.SimpleText("EXPERIENCE", jf(14), barX, barY - S(20), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			FISHING.Num(string.Comma(stats.xp) .. " / " .. string.Comma(nextLevel.xpRequired), jf(14), barX + barW, barY - S(20), C.Second, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
			local span = math.max(1, nextLevel.xpRequired - level.xpRequired)
			FISHING.Bar(pnl, "xp", barX, barY, barW, S(10), (stats.xp - level.xpRequired) / span, C.Accent)
		else
			draw.SimpleText("Max level reached", jf(16), w - pad, h / 2, C.Gold, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	self.scroll, self.container = FISHING.Column(self)

	FISHING.Section(self.container, "Bait Supplies", function()
		local stats = FISHING.GetPlayerStats()
		local level = stats.level or FISHING.Levels[1]
		local unlocked = 0
		local total = 0
		for _, bait in pairs(FISHING.Baits) do
			total = total + 1
			if (level.level or 1) >= bait.levelRequired then unlocked = unlocked + 1 end
		end
		return {{text = unlocked .. " / " .. total .. " unlocked", color = C.Muted}}
	end)

	self.grid = self.container:Add("Panel")
	self.grid:Dock(TOP)
	self.grid:DockMargin(0, 0, 0, S(8))
	self.grid.Paint = nil
	FISHING.GridLayout(self.grid, {minW = S(CARD_MIN_W), cardH = S(CARD_H), gap = S(12)})

	self:RefreshShop()

	hook.Add("Fishing.StatsUpdated", self, function()
		if IsValid(self) then self:RefreshShop() end
	end)
end

function SHOP:RefreshShop()
	if not IsValid(self.grid) then return end

	local bar = self.scroll.VBar
	local restoreScroll = bar and bar:GetScroll() or 0

	self.grid:Clear()

	local playerStats = FISHING.GetPlayerStats()
	local level = playerStats.level or FISHING.Levels[1]

	local sortedBaits = {}
	for id, bait in pairs(FISHING.Baits) do
		table.insert(sortedBaits, {id = id, bait = bait})
	end
	table.sort(sortedBaits, function(a, b) return a.bait.levelRequired < b.bait.levelRequired end)

	for _, data in ipairs(sortedBaits) do
		self:BuildCard(data.id, data.bait, playerStats, level)
	end

	if bar then
		timer.Simple(0, function()
			if IsValid(bar) then bar:SetScroll(restoreScroll) end
		end)
	end
end

function SHOP:BuildCard(baitID, bait, playerStats, level)
	local owned = playerStats.bait and playerStats.bait[baitID] or 0
	local equipped = (playerStats.selectedBait or "basic") == baitID
	local locked = (level.level or 1) < bait.levelRequired
	local accent = FISHING.BaitTierColor(bait.levelRequired)

	local card = self.grid:Add("Panel")
	card:SetMouseInputEnabled(true)
	card.HoverAmt = 0

	local modelPath = FISHING.BaitModels and FISHING.BaitModels[baitID] or "models/props_junk/PopCan01a.mdl"
	local mp = card:Add("DModelPanel")
	FISHING.SetupModelPanel(mp, modelPath, {rotate = "hover", rotSpeed = 40, hoverHost = card, ground = true})
	if locked and IsValid(mp.Entity) then
		mp.Entity:SetColor(Color(80, 80, 88, 160))
	end

	card.Think = function(pnl)
		FISHING.Hover(pnl, not locked and (pnl:IsHovered() or pnl:IsChildHovered()))
	end

	FISHING.ViewportGate(card, self.scroll, {mp})

	local pad = S(10)
	local stageH = S(116)
	local titleColor = locked and C.Muted or C.Text
	local statColor = locked and C.Faint or accent

	card.Paint = function(pnl, w, h)
		FISHING.PaintCard(w, h, pnl.HoverAmt)
		FISHING.PaintStage(pad, pad, w - pad * 2, stageH, accent, locked and 10 or 22)

		local x = S(14)
		local btnY = h - pad - S(30)
		local priceH = S(32)
		local priceY = btnY - S(8) - priceH
		local statH = S(32)
		local statY = priceY - S(8) - statH

		if equipped then
			FISHING.PillRight(w - pad - S(6), pad + S(6), "EQUIPPED", C.Green, true, S(20))
		elseif locked then
			FISHING.PillRight(w - pad - S(6), pad + S(6), "LEVEL " .. bait.levelRequired, C.Faint, false, S(20))
		end

		local nameY = pad + stageH + S(10)
		draw.SimpleText(FISHING.FitText(bait.name, jf(20), w - x * 2), jf(20), x, nameY, titleColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(FISHING.FitText(bait.description or "", jf(14), w - x * 2), jf(14), x, nameY + S(25), locked and C.Faint or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local gap = S(8)
		local cellW = math.floor((w - pad * 2 - gap) / 2)
		FISHING.PaintWell(pad, statY, cellW, statH)
		draw.SimpleText("RARE", jf(14), pad + S(8), statY + statH / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		FISHING.Num("+" .. math.floor(bait.rarityBonus * 100) .. "%", jf(16), pad + cellW - S(8), statY + statH / 2, bait.rarityBonus > 0 and statColor or C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		local x2 = pad + cellW + gap
		FISHING.PaintWell(x2, statY, cellW, statH)
		draw.SimpleText("SPEED", jf(14), x2 + S(8), statY + statH / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		FISHING.Num("+" .. math.floor(bait.speedBonus * 100) .. "%", jf(16), x2 + cellW - S(8), statY + statH / 2, bait.speedBonus > 0 and statColor or C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		FISHING.PaintWell(pad, priceY, w - pad * 2, priceH)
		FISHING.Num(FISHING.Money(bait.price), jf(16), pad + S(8), priceY + priceH / 2, locked and C.Faint or C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if owned > 0 then
			draw.SimpleText("OWNED", jf(14), w - pad - S(8), priceY + priceH / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			surface.SetFont(jf(14))
			local ow = surface.GetTextSize("OWNED")
			FISHING.Num(string.Comma(owned), jf(16), w - pad - S(8) - ow - S(8), priceY + priceH / 2, C.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	local buyBtn, equipBtn

	if locked then
		buyBtn = FISHING.Button(card, "REACH LEVEL " .. bait.levelRequired, "disabled", nil)
	else
		buyBtn = FISHING.Button(card, "PURCHASE", "primary", function()
			SHOP.OpenBuyPopup(bait, baitID)
		end)

		if owned > 0 and not equipped then
			equipBtn = FISHING.Button(card, "EQUIP", "confirm", function()
				net.Start("Fishing:SelectBait")
					net.WriteString(baitID)
				net.SendToServer()
			end)
		end
	end

	card.PerformLayout = function(pnl, w, h)
		local inner = w - pad * 2
		FISHING.LayoutStageModel(mp, pad, pad, inner, stageH)

		local btnH = S(30)
		local btnY = h - btnH - pad
		local gap = S(8)
		if IsValid(equipBtn) then
			local buyW = math.floor((inner - gap) * 0.58)
			buyBtn:SetSize(buyW, btnH)
			buyBtn:SetPos(pad, btnY)
			equipBtn:SetSize(inner - buyW - gap, btnH)
			equipBtn:SetPos(pad + buyW + gap, btnY)
		else
			buyBtn:SetSize(inner, btnH)
			buyBtn:SetPos(pad, btnY)
		end
	end
end

function SHOP.OpenBuyPopup(bait, baitID)
	if IsValid(FISHING.BuyPopup) then
		FISHING.BuyPopup:Remove()
	end

	local dimmer = vgui.Create("DPanel")
	dimmer:SetSize(ScrW(), ScrH())
	dimmer:SetPos(0, 0)
	dimmer:MakePopup()
	dimmer:SetKeyboardInputEnabled(false)
	dimmer.Alpha = 0
	dimmer.Paint = function(p, w, h)
		p.Alpha = math.min(p.Alpha + FrameTime() * 700, 170)
		surface.SetDrawColor(0, 0, 0, p.Alpha)
		surface.DrawRect(0, 0, w, h)
	end

	local popup = vgui.Create("XeninUI.Frame")
	popup:SetSize(S(440), S(324))
	popup:Center()
	popup:SetTitle("Purchase " .. bait.name)
	popup:MakePopup()
	popup.OnRemove = function() if IsValid(dimmer) then dimmer:Remove() end end
	dimmer.OnMousePressed = function() popup:Remove() end
	FISHING.BuyPopup = popup

	local pad = S(18)
	local body = popup:Add("Panel")
	body:Dock(FILL)
	body:DockPadding(pad, S(14), pad, S(16))

	local amount = 1
	local settingSlider = false

	local function Money() return LocalPlayer():getDarkRPVar("money") or 0 end
	local function Total() return bait.price * amount end
	local function MaxAffordable() return math.Clamp(math.floor(Money() / math.max(1, bait.price)), 1, 100) end

	local values = body:Add("Panel")
	values:Dock(TOP)
	values:SetTall(S(56))
	values.Paint = function(pnl, w, h)
		local gap = S(10)
		local cellW = math.floor((w - gap) / 2)
		FISHING.PaintWell(0, 0, cellW, h)
		FISHING.Kicker(S(10), S(9), "Amount")
		FISHING.Num(tostring(amount), jf(28), S(10), S(26), C.Text)

		FISHING.PaintWell(cellW + gap, 0, cellW, h)
		local afford = Total() <= Money()
		FISHING.Kicker(w - S(10), S(9), "Total", C.Muted, true)
		FISHING.Num(FISHING.Money(Total()), jf(28), w - S(10), S(26), afford and C.Money or C.Red, TEXT_ALIGN_RIGHT)
	end

	local slider = body:Add("XeninUI.Slider")
	slider:Dock(TOP)
	slider:DockMargin(0, S(14), 0, S(12))
	slider:SetTall(S(20))
	slider:SetMin(1)
	slider:SetMax(100)
	slider.fraction = 0

	local function SetAmount(n, fromSlider)
		amount = math.Clamp(math.Round(n), 1, 100)
		if not fromSlider then
			settingSlider = true
			slider.fraction = (amount - 1) / 99
			settingSlider = false
		end
	end

	slider.OnValueChanged = function(_, frac)
		if settingSlider then return end
		SetAmount(1 + frac * 99, true)
	end

	local chips = body:Add("Panel")
	chips:Dock(TOP)
	chips:SetTall(S(30))
	chips:DockMargin(0, 0, 0, S(12))
	chips.Paint = nil

	local chipDefs = {
		{label = "1", n = function() return 1 end},
		{label = "10", n = function() return 10 end},
		{label = "25", n = function() return 25 end},
		{label = "50", n = function() return 50 end},
		{label = "MAX", n = MaxAffordable}
	}
	local chipBtns = {}
	for i, def in ipairs(chipDefs) do
		local btn = chips:Add("DButton")
		btn:SetText("")
		btn.HoverAmt = 0
		btn.Paint = function(s, w, h)
			local sel = amount == def.n()
			local a = FISHING.Hover(s, s:IsHovered() and not sel)
			draw.RoundedBox(S(6), 0, 0, w, h, sel and C.RowSel or C.Row)
			if not sel and a > 0.01 then
				draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 10 * a))
			end
			draw.SimpleText(def.label, jf(14), w / 2, h / 2, sel and C.Text or C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			s:SetCursor("hand")
		end
		btn.DoClick = function() SetAmount(def.n()) end
		chipBtns[i] = btn
	end

	chips.PerformLayout = function(pnl, w, h)
		local gap = S(8)
		local bw = math.floor((w - gap * (#chipBtns - 1)) / #chipBtns)
		for i, btn in ipairs(chipBtns) do
			btn:SetPos((i - 1) * (bw + gap), 0)
			btn:SetSize(bw, h)
		end
	end

	local balance = body:Add("Panel")
	balance:Dock(TOP)
	balance:SetTall(S(22))
	balance.Paint = function(pnl, w, h)
		draw.SimpleText("Balance", jf(14), 0, h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		surface.SetFont(jf(14))
		local lw = surface.GetTextSize("Balance")
		FISHING.Num(FISHING.Money(Money()), jf(14), lw + S(8), h / 2, C.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local btnRow = body:Add("Panel")
	btnRow:Dock(BOTTOM)
	btnRow:SetTall(S(38))
	btnRow.Paint = nil

	local cancelBtn = FISHING.Button(btnRow, "CANCEL", "secondary", function()
		popup:Remove()
	end)
	cancelBtn:Dock(LEFT)
	cancelBtn:DockMargin(0, 0, S(8), 0)
	cancelBtn:SetWide(S(120))

	local confirmBtn = FISHING.Button(btnRow, "CONFIRM PURCHASE", "primary", function()
		if Total() > Money() then return end
		net.Start("Fishing:BuyBait")
			net.WriteString(baitID)
			net.WriteUInt(amount, 16)
		net.SendToServer()
		popup:Remove()
	end)
	confirmBtn:Dock(FILL)
	local baseThink = confirmBtn.Think
	confirmBtn.Think = function(s)
		if baseThink then baseThink(s) end
		local afford = Total() <= Money()
		local want = afford and "primary" or "disabled"
		if s.KitKind ~= want then
			s:SetKind(want)
			s:SetLabel(afford and "CONFIRM PURCHASE" or "NOT ENOUGH MONEY")
		end
	end
end

vgui.Register("FishingShop", SHOP, "Panel")

