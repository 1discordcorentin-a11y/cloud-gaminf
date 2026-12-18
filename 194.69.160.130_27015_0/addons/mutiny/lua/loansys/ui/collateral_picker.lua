-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/collateral_picker.lua
local UI = LoanSys.UI

local PANEL = {}

local SORTS = {
	{ id = "rarity_high_to_low", label = "Highest Rarity" },
	{ id = "rarity_low_to_high", label = "Lowest Rarity" },
	{ id = "alphabetical_a_z", label = "A to Z" },
	{ id = "alphabetical_z_a", label = "Z to A" },
}

local function sortLabel(id)
	for _, s in ipairs(SORTS) do
		if s.id == id then return s.label end
	end
	return "Sort"
end

local function getRarityKey(rarity)
	if not BRICKS_SERVER or not BRICKS_SERVER.Func or not BRICKS_SERVER.Func.GetRarityInfo then return 0 end
	local _, key = BRICKS_SERVER.Func.GetRarityInfo(rarity or "")
	return tonumber(key) or 0
end

local function plural(n)
	return n == 1 and "" or "s"
end

local READONLY = { view = true, confirm = true }
local COUNTER_LABEL = { select = "LOCKING", seize = "SEIZING", request = "REQUESTING" }
local PICK_VERB = { seize = "TAKE ", request = "WANT " }

local function pickVerb(mode)
	return PICK_VERB[mode] or "LOCK "
end

local function pickColour(mode)
	return mode == "seize" and UI.Red() or UI.Accent()
end

local function manifestList(items)
	local lookup = BRICKS_SERVER and BRICKS_SERVER.UNBOXING and BRICKS_SERVER.UNBOXING.Func and BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey or nil
	local list, total = {}, 0

	for key, amt in pairs(items or {}) do
		local name, rarity = key, ""
		if lookup then
			local cfg = lookup(key)
			if cfg then
				name = cfg.Name or key
				rarity = cfg.Rarity or ""
			end
		end
		amt = tonumber(amt) or 0
		total = total + amt
		table.insert(list, { key = key, name = name, amount = amt, rarity = rarity })
	end

	return list, total
end

function PANEL:Init()
	self.Mode = "select"
	self.Picks = {}
	self.Slots = {}
	self.ItemsByKey = {}
	self.Inventory = nil
	self.InstanceData = {}
	self.Required = 0
	self.TargetId = 0
	self.OtherName = ""
	self.SortMode = "rarity_high_to_low"
	self.SearchText = ""
	self.Submitted = false
	self.LastGridW = 0
	self.VisibleCount = 0

	local s = UI.S

	self:SetSize(math.min(ScrW() - s(80), s(1000)), math.min(ScrH() - s(80), s(720)))
	self:Center()
	self:MakePopup()

	self.Header = self:Add("Panel")
	self.Header:Dock(TOP)
	self.Header:SetTall(s(64))
	self.Header:DockMargin(s(14), s(10), s(14), 0)
	self.Header.Paint = function(_, w, h)
		UI.LeftStripe(w, h, self.AccentCol or UI.Accent())
		local counterW = COUNTER_LABEL[self.Mode] and s(180) or 0
		draw.SimpleText(UI.FitText(self.HeadTitle or "", "LoanSys.20", w - s(32) - counterW), "LoanSys.20", s(16), s(10), UI.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(UI.FitText(self.HeadSub or "", "LoanSys.14", w - s(32) - counterW), "LoanSys.14", s(16), s(36), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		if COUNTER_LABEL[self.Mode] then
			local picked = self:Picked()
			local col
			if self.Mode == "select" then
				col = picked >= self.Required and UI.Green() or (picked > 0 and UI.Accent() or UI.Neutral)
			elseif self.Mode == "request" then
				col = picked > 0 and UI.Accent() or UI.Neutral
			else
				col = picked > 0 and UI.Red() or UI.Neutral
			end
			local cx = w - s(164)
			draw.SimpleText(COUNTER_LABEL[self.Mode], "LoanSys.14", cx, s(10), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			draw.SimpleText(picked .. " of " .. self.Required, "LoanSys.20", cx, s(26), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			UI.Progress(cx, h - s(14), s(148), s(5), self.Required > 0 and picked / self.Required or 0, col)
		end
	end

	self.Toolbar = self:Add("Panel")
	self.Toolbar:Dock(TOP)
	self.Toolbar:SetTall(s(34))
	self.Toolbar:DockMargin(s(14), s(8), s(14), 0)
	self.Toolbar.Paint = function() end

	local ok, entry = pcall(vgui.Create, "XeninUI.TextEntry", self.Toolbar)
	self.SearchBar = (ok and IsValid(entry)) and entry or vgui.Create("DTextEntry", self.Toolbar)
	if self.SearchBar.SetPlaceholder then self.SearchBar:SetPlaceholder("Search items...") end
	local function onSearch(_, val)
		self.SearchText = string.lower(val or "")
		self:RebuildGrid()
	end
	if IsValid(self.SearchBar.textentry) then
		self.SearchBar.textentry:SetUpdateOnType(true)
		self.SearchBar.textentry.OnValueChange = onSearch
	else
		if self.SearchBar.SetUpdateOnType then self.SearchBar:SetUpdateOnType(true) end
		self.SearchBar.OnValueChange = onSearch
		self.SearchBar.OnChange = onSearch
	end

	self.SortBtn = UI.SmallBtn(self.Toolbar, sortLabel(self.SortMode), UI.Accent(), function(btn)
		local x, y = btn:LocalToScreen(0, btn:GetTall() + s(4))
		local dd = XeninUI:DropdownPopup(x, y)
		for _, opt in ipairs(SORTS) do
			dd:AddChoice(opt.label, function()
				if not IsValid(self) then return end
				self.SortMode = opt.id
				btn.Label = opt.label
				self:RebuildGrid()
			end, color_white, UI.Accent())
		end
	end)

	self.Toolbar.PerformLayout = function(_, w, h)
		local sortW = s(150)
		self.SearchBar:SetPos(0, 0)
		self.SearchBar:SetSize(w - sortW - s(8), h)
		self.SortBtn:SetPos(w - sortW, s(4))
		self.SortBtn:SetSize(sortW, h - s(8))
	end

	self.Footer = self:Add("Panel")
	self.Footer:Dock(BOTTOM)
	self.Footer:SetTall(s(44))
	self.Footer:DockMargin(s(14), s(8), s(14), s(14))
	self.Footer.Paint = function(_, w, h)
		local txt, col = self:FooterText()
		draw.SimpleText(txt, "LoanSys.14", 0, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	self.ConfirmBtn = UI.Btn(self.Footer, "Confirm", UI.Green(), function() self:Submit() end)
	self.ConfirmBtn:SetEnabled(false)

	self.CancelBtn = UI.SmallBtn(self.Footer, "Cancel", UI.Neutral, function() self:Remove() end)

	self.Footer.PerformLayout = function(_, w, h)
		local cw, ch = s(210), s(36)
		self.ConfirmBtn:SetSize(cw, ch)
		self.ConfirmBtn:SetPos(w - cw, (h - ch) / 2)
		self.CancelBtn:SetSize(s(90), s(28))
		self.CancelBtn:SetPos(w - cw - s(98), (h - s(28)) / 2)
	end

	self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)
	self.Scroll:DockMargin(s(14), s(10), s(14), s(6))

	self.Grid = self.Scroll:Add("DIconLayout")
	self.Grid:Dock(TOP)
	self.Grid:SetSpaceX(s(8))
	self.Grid:SetSpaceY(s(8))

	hook.Add("LoanSys.UnboxInventoryReceived", self, function(p, list)
		if not IsValid(p) or p.Mode ~= "select" then return end
		p.Inventory = list or {}
		p:RebuildGrid()
	end)

	hook.Add("LoanSys.SeizureInventoryReceived", self, function(p, payload)
		if not IsValid(p) or p.Mode ~= "seize" then return end
		if tonumber(payload.loan_id) ~= p.TargetId then return end
		p.Inventory = payload.items or {}
		p.HeadSub = "Take up to " .. p.Required .. " item" .. plural(p.Required) .. " from their inventory. They are " .. (payload.borrower_online and "online" or "offline") .. "."
		p:RebuildGrid()
	end)

	hook.Add("LoanSys.OfferInventoryReceived", self, function(p, payload)
		if not IsValid(p) or p.Mode ~= "request" then return end
		if payload.sid ~= p.TargetSid then return end
		p.OtherName = payload.name or p.OtherName
		p.HeadTitle = "Pick what you want from " .. p.OtherName
		p.Inventory = payload.items or {}
		p:RebuildGrid()
	end)

	hook.Add("LoanSys.AcceptOfferResult", self, function(p, resOk)
		if not IsValid(p) or (p.Mode ~= "select" and p.Mode ~= "confirm") then return end
		if resOk then
			p:Remove()
		else
			p.Submitted = false
			p:UpdateConfirm()
		end
	end)

	hook.Add("LoanSys.ClaimSeizureResult", self, function(p, resOk)
		if not IsValid(p) or p.Mode ~= "seize" then return end
		if resOk then
			p:Remove()
		else
			p.Submitted = false
			p:UpdateConfirm()
		end
	end)
end

function PANEL:Setup(mode, data)
	self.Mode = mode

	if mode == "select" then
		self.TargetId = tonumber(data.id) or 0
		self.OtherName = data.name or "The lender"
		self.Required = tonumber(data.count) or 0
		self.AccentCol = UI.Accent()
		self:SetTitle("Choose Collateral")
		self.HeadTitle = self.OtherName .. " wants " .. self.Required .. " item" .. plural(self.Required) .. " as collateral"
		self.HeadSub = "The bank holds them until the loan is repaid. If you default they go to " .. self.OtherName .. "."
		self.ConfirmBtn:SetText("CONFIRM AND ACCEPT")
		self.ConfirmBtn:SetSolidColor(UI.Green())
		net.Start("LoanSys.RequestUnboxInventory")
		net.SendToServer()
	elseif mode == "request" then
		self.TargetSid = data.sid or ""
		self.OtherName = data.name or "them"
		self.Required = tonumber(data.max) or 0
		self.OnPicked = data.onPicked
		self.AccentCol = UI.Accent()
		self:SetTitle("Choose Their Collateral")
		self.HeadTitle = "Pick what you want from " .. self.OtherName
		self.HeadSub = "They have to hand these exact items over to accept. The bank holds them until the loan is repaid."
		self.ConfirmBtn:SetText("USE THESE ITEMS")
		self.ConfirmBtn:SetSolidColor(UI.Accent())
		net.Start("LoanSys.RequestOfferInventory")
		net.WriteString(self.TargetSid)
		net.SendToServer()
	elseif mode == "confirm" then
		self.TargetId = tonumber(data.id) or 0
		self.OtherName = data.name or "The lender"
		self.AccentCol = UI.Accent()
		self:SetTitle("Collateral Requested")
		self.ConfirmBtn:SetText("ACCEPT AND HAND OVER")
		self.ConfirmBtn:SetSolidColor(UI.Green())

		local list, total = manifestList(data.items)
		self.Inventory = list
		self.Required = total
		self.HeadTitle = self.OtherName .. " wants " .. total .. " specific item" .. plural(total)
		self.HeadSub = "These exact items are held by the bank until you repay. If you default they go to " .. self.OtherName .. "."

		self:RebuildGrid()
	elseif mode == "seize" then
		self.TargetId = tonumber(data.id) or 0
		self.OtherName = data.name or "The borrower"
		self.Required = tonumber(data.count) or 0
		self.AccentCol = UI.Red()
		self:SetTitle("Claim Collateral")
		self.HeadTitle = self.OtherName .. " defaulted on their loan"
		self.HeadSub = "Take up to " .. self.Required .. " item" .. plural(self.Required) .. " from their inventory."
		self.ConfirmBtn:SetText("CONFIRM SEIZURE")
		self.ConfirmBtn:SetSolidColor(UI.Red())
		net.Start("LoanSys.RequestSeizureInventory")
		net.WriteUInt(self.TargetId, 32)
		net.SendToServer()
	else
		self.OtherName = data.name or "the other party"
		self.InstanceData = data.instanceData or {}
		self.AccentCol = UI.Accent()
		self:SetTitle("Collateral")
		self.Footer:SetVisible(false)

		local list, total = manifestList(data.items)
		self.Inventory = list

		local seized = data.escrow == "seized"
		if data.role == "borrower" then
			self.HeadTitle = total .. " item" .. plural(total) .. " held as collateral"
			if seized then
				self.HeadSub = "These items went to " .. self.OtherName .. " when the loan defaulted."
			else
				self.HeadSub = "Held in escrow until you finish paying. If you default they go to " .. self.OtherName .. "."
			end
		else
			self.HeadTitle = "Holding " .. total .. " item" .. plural(total) .. " from " .. self.OtherName
			if seized then
				self.HeadSub = "These items were transferred to you when the loan defaulted."
			else
				self.HeadSub = "Transferred to you if " .. self.OtherName .. " defaults."
			end
		end

		self:RebuildGrid()
	end

	self:UpdateConfirm()
end

function PANEL:Picked()
	local n = 0
	for _, v in pairs(self.Picks) do n = n + v end
	return n
end

function PANEL:Remaining()
	return math.max(0, self.Required - self:Picked())
end

function PANEL:FooterText()
	if self.Mode == "confirm" then
		return "Accepting hands these items straight to the bank", UI.Muted
	end

	if self.Mode == "select" then
		local remaining = self:Remaining()
		if remaining > 0 then
			return "Pick " .. remaining .. " more item" .. plural(remaining), UI.Muted
		end
		return "Ready to accept", UI.Green()
	end

	local picked = self:Picked()

	if self.Mode == "request" then
		if picked > 0 then
			return "Asking for " .. picked .. " item" .. plural(picked), UI.Accent()
		end
		return "Pick the items you want as collateral", UI.Muted
	end

	if picked > 0 then
		return "Taking " .. picked .. " of " .. self.Required .. " allowed", UI.Red()
	end
	return "Pick the items you want to take", UI.Muted
end

function PANEL:UpdateConfirm()
	if not IsValid(self.ConfirmBtn) or self.Mode == "view" then return end
	local picked = self:Picked()
	local enable
	if self.Mode == "confirm" then
		enable = not self.Submitted
	elseif self.Mode == "select" then
		enable = not self.Submitted and self.Required > 0 and picked == self.Required
	else
		enable = not self.Submitted and picked > 0
	end
	self.ConfirmBtn:SetEnabled(enable)
end

function PANEL:RefreshSlot(key)
	local slot = self.Slots[key]
	if not IsValid(slot) then return end

	local picked = self.Picks[key] or 0
	if picked > 0 then
		if not slot.LoanPickTagFn then
			slot.LoanPickTagFn = function()
				return pickVerb(self.Mode) .. (self.Picks[key] or 0)
			end
			if slot.AddTag then
				slot:AddTag(slot.LoanPickTagFn, pickColour(self.Mode), color_white, true)
			end
		end
	elseif slot.LoanPickTagFn then
		if slot.RemoveTag then slot:RemoveTag(slot.LoanPickTagFn) end
		slot.LoanPickTagFn = nil
	end
end

function PANEL:AddPick(key, amt)
	if READONLY[self.Mode] or self.Submitted then return end
	local item = self.ItemsByKey[key]
	if not item then return end
	local maxAmt = tonumber(item.amount) or 0
	local current = self.Picks[key] or 0
	local canAdd = math.min(amt, maxAmt - current, self:Remaining())
	if canAdd <= 0 then
		if self:Remaining() == 0 and current < maxAmt then
			local msg = "You have picked enough collateral"
			if self.Mode == "seize" then
				msg = "You have reached the seizure limit"
			elseif self.Mode == "request" then
				msg = "You can only ask for " .. self.Required .. " items"
			end
			XeninUI:Notify(msg, NOTIFY_HINT, 2, UI.Accent())
		end
		return
	end
	self.Picks[key] = current + canAdd
	self:RefreshSlot(key)
	self:UpdateConfirm()
end

function PANEL:ClearPick(key)
	if not self.Picks[key] or self.Submitted then return end
	self.Picks[key] = nil
	self:RefreshSlot(key)
	self:UpdateConfirm()
end

function PANEL:GridMetrics()
	local s = UI.S
	local gw = self.LastGridW
	if gw <= 0 then
		gw = self:GetWide() - s(28)
	end
	local slotsWide = math.max(2, math.floor((gw - s(8)) / s(150)))
	local slotSize = math.floor((gw - s(8) - (slotsWide - 1) * s(8)) / slotsWide) - 1
	return slotsWide, slotSize, math.floor(slotSize * 1.4)
end

function PANEL:LayoutGrid()
	if not IsValid(self.Grid) then return end
	local s = UI.S
	local slotsWide, slotSize, slotH = self:GridMetrics()

	for _, slot in pairs(self.Slots) do
		if IsValid(slot) then
			slot:SetSize(slotSize, slotH)
		end
	end

	local rows = math.ceil(math.max(0, self.VisibleCount) / slotsWide)
	self.Grid:SetTall(math.max(0, rows * (slotH + s(8)) - s(8)))
	self.Grid:InvalidateLayout()
end

function PANEL:RebuildGrid()
	if not IsValid(self.Grid) or self.Inventory == nil then return end
	local s = UI.S

	self.Grid:Clear()
	self.Slots = {}
	self.ItemsByKey = {}

	local filtered = {}
	for _, item in ipairs(self.Inventory) do
		self.ItemsByKey[item.key] = item
		if self.SearchText == "" or string.find(string.lower(item.name or ""), self.SearchText, 1, true) then
			table.insert(filtered, item)
		end
	end

	if self.SortMode == "rarity_high_to_low" then
		table.sort(filtered, function(a, b) return getRarityKey(a.rarity) > getRarityKey(b.rarity) end)
	elseif self.SortMode == "rarity_low_to_high" then
		table.sort(filtered, function(a, b) return getRarityKey(a.rarity) < getRarityKey(b.rarity) end)
	elseif self.SortMode == "alphabetical_a_z" then
		table.sort(filtered, function(a, b) return string.lower(a.name or "") < string.lower(b.name or "") end)
	elseif self.SortMode == "alphabetical_z_a" then
		table.sort(filtered, function(a, b) return string.lower(a.name or "") > string.lower(b.name or "") end)
	end

	self.VisibleCount = #filtered

	local hasBricks = vgui.GetControlTable("bricks_server_unboxingmenu_itemslot_x") ~= nil
	local _, slotSize, slotH = self:GridMetrics()

	for _, item in ipairs(filtered) do
		local key = item.key
		local slot

		if hasBricks then
			slot = self.Grid:Add("bricks_server_unboxingmenu_itemslot_x")
			slot:SetSize(slotSize, slotH)
			if READONLY[self.Mode] then
				slot:SetInstanceDataOverride(self.InstanceData[key] or {})
				slot:FillPanel(key, tonumber(item.amount) or 1, {})
			else
				local addLabel = self.Mode == "seize" and "Take 1" or "Add 1"
				local maxLabel = self.Mode == "seize" and "Take Max" or "Add Max"
				slot:FillPanel(key, tonumber(item.amount) or 1, {
					{ addLabel, function() self:AddPick(key, 1) end },
					{ maxLabel, function() self:AddPick(key, math.huge) end },
					{ "Clear", function() self:ClearPick(key) end },
				})
			end
		else
			slot = self.Grid:Add("DButton")
			slot:SetText("")
			slot:SetSize(slotSize, slotH)
			slot.Paint = function(p, w, h)
				local picked = self.Picks[key] or 0
				local col = picked > 0 and pickColour(self.Mode) or UI.Neutral
				UI.LeftStripe(w, h, col, UI.Hover(p, p:IsHovered()))
				draw.SimpleText(UI.FitText(item.name or "Unknown", "LoanSys.14", w - s(16)), "LoanSys.14", w / 2, h - s(38), UI.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
				draw.SimpleText("Owned " .. (item.amount or 0), "LoanSys.14", w / 2, h - s(20), UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
				if picked > 0 then
					UI.Pill(s(6), s(6), pickVerb(self.Mode) .. picked, col)
				end
			end
			if not READONLY[self.Mode] then
				slot.DoClick = function() self:AddPick(key, 1) end
				slot.DoRightClick = function() self:ClearPick(key) end
			end
		end

		self.Slots[key] = slot
		self:RefreshSlot(key)
	end

	self:LayoutGrid()
end

function PANEL:HoldSubmit()
	self.Submitted = true
	self:UpdateConfirm()

	timer.Simple(4, function()
		if not IsValid(self) or not self.Submitted then return end
		self.Submitted = false
		self:UpdateConfirm()
	end)
end

function PANEL:Submit()
	if self.Submitted or self.Mode == "view" then return end

	if self.Mode == "confirm" then
		self:HoldSubmit()
		net.Start("LoanSys.AcceptOffer")
		net.WriteUInt(self.TargetId, 32)
		net.WriteUInt(0, 8)
		net.SendToServer()
		return
	end

	local picked = self:Picked()

	if self.Mode == "select" and picked ~= self.Required then
		XeninUI:Notify("Pick exactly " .. self.Required .. " item" .. plural(self.Required), NOTIFY_ERROR, 4, UI.Red())
		return
	end
	if self.Mode ~= "select" and picked <= 0 then
		XeninUI:Notify("Pick at least 1 item", NOTIFY_ERROR, 4, UI.Red())
		return
	end

	local picks = {}
	for key, amt in pairs(self.Picks) do
		if amt > 0 then
			table.insert(picks, { key = key, amount = amt })
		end
	end

	if self.Mode == "request" then
		if self.OnPicked then self.OnPicked(picks) end
		self:Remove()
		return
	end

	self:HoldSubmit()

	if self.Mode == "select" then
		net.Start("LoanSys.AcceptOffer")
	else
		net.Start("LoanSys.ClaimSeizure")
	end
	net.WriteUInt(self.TargetId, 32)
	net.WriteUInt(math.min(#picks, 64), 8)
	for i = 1, math.min(#picks, 64) do
		net.WriteString(picks[i].key)
		net.WriteUInt(math.Clamp(picks[i].amount, 0, 65535), 16)
	end
	net.SendToServer()
end

function PANEL:Think()
	if self.BaseClass.Think then
		self.BaseClass.Think(self)
	end

	local sw = IsValid(self.Scroll) and self.Scroll:GetWide() or 0
	if sw > 0 and sw ~= self.LastGridW then
		self.LastGridW = sw
		self:LayoutGrid()
		self.RegridAt = CurTime() + 0.15
	end

	if self.RegridAt and CurTime() >= self.RegridAt then
		self.RegridAt = nil
		self:RebuildGrid()
	end
end

function PANEL:PaintOver(w, h)
	if self.BaseClass.PaintOver then
		self.BaseClass.PaintOver(self, w, h)
	end

	if not IsValid(self.Scroll) then return end
	local x, y = self.Scroll:GetPos()
	local sw, sh = self.Scroll:GetSize()

	if self.Inventory == nil then
		XeninUI:DrawLoadingCircle(x + sw / 2, y + sh / 2, UI.S(48))
		return
	end

	if #self.Inventory == 0 then
		local msg
		if self.Mode == "select" then
			msg = "You have no items to put up as collateral"
		elseif self.Mode == "seize" then
			msg = "They have no items left to seize"
		elseif self.Mode == "request" then
			msg = self.OtherName .. " has no items you can ask for"
		else
			msg = "No collateral recorded"
		end
		draw.SimpleText(msg, "LoanSys.20", x + sw / 2, y + sh / 2, UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

vgui.Register("LoanSys.ItemPicker", PANEL, "XeninUI.Frame")

local function createPicker()
	if IsValid(LoanSys.ActivePicker) then
		LoanSys.ActivePicker:Remove()
	end
	local frame = vgui.Create("LoanSys.ItemPicker")
	LoanSys.ActivePicker = frame
	return frame
end

function LoanSys.OpenCollateralSelect(offerId, lenderName, required)
	local frame = createPicker()
	frame:Setup("select", { id = offerId, name = lenderName, count = required })
	return frame
end

function LoanSys.OpenCollateralRequest(sid, name, max, onPicked)
	local frame = createPicker()
	frame:Setup("request", { sid = sid, name = name, max = max, onPicked = onPicked })
	return frame
end

function LoanSys.OpenCollateralConfirm(offerId, lenderName, items)
	local frame = createPicker()
	frame:Setup("confirm", { id = offerId, name = lenderName, items = items })
	return frame
end

function LoanSys.OpenSeizurePicker(loanId, borrowerName, required)
	local frame = createPicker()
	frame:Setup("seize", { id = loanId, name = borrowerName, count = required })
	return frame
end

function LoanSys.OpenCollateralView(loan, role)
	local manifest = util.JSONToTable(tostring(loan.collateral_items or "")) or {}
	local instData = util.JSONToTable(tostring(loan.collateral_data or "")) or {}
	local frame = createPicker()
	frame:Setup("view", {
		items = manifest,
		instanceData = instData,
		role = role,
		name = role == "borrower" and (loan.lender_name or "the lender") or (loan.borrower_name or "the borrower"),
		escrow = loan.escrow_state or "",
	})
	return frame
end

