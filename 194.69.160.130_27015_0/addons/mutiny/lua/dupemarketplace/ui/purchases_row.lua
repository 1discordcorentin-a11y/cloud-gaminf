-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/purchases_row.lua
local PANEL = {}

local UI = DupeMarket.UI

local function FormatRemaining(secs)
	if secs >= 3600 then
		return math.floor(secs / 3600) .. "h " .. math.floor((secs % 3600) / 60) .. "m left"
	end
	return math.max(1, math.floor(secs / 60)) .. "m left"
end

function PANEL:Init()
	self.Purchase = {}
	self.Expired = false
	self:SetMouseInputEnabled(true)
	self:SetCursor("hand")

	self.LoadBtn = UI.Button(self, "Load to tool", "confirm", function()
		if self.Expired then
			self:OpenDetail()
			return
		end
		UI.LoadToTool(tonumber(self.Purchase.id))
	end)
	self.LoadBtn.Think = function(btn)
		if self.Expired then
			if btn.Label ~= "Rent again" then btn.Label = "Rent again" btn:SetKind("secondary") end
			return
		end
		local remaining = (DupeMarket.NextToolLoad or 0) - CurTime()
		local label, kind = "Load to tool", "confirm"
		if remaining > 0 then
			label, kind = "Ready in " .. math.ceil(remaining) .. "s", "disabled"
		end
		if btn.Label ~= label then btn.Label = label end
		if btn.Kind ~= kind then btn:SetKind(kind) end
	end
end

function PANEL:IsRentExpired()
	local p = self.Purchase
	if p.purchase_type ~= "rent" then return false end
	local expiresAt = tonumber(p.expires_at) or 0
	return expiresAt > 0 and expiresAt <= os.time()
end

function PANEL:SetPurchase(purchase)
	self.Purchase = purchase
	self.Expired = self:IsRentExpired()

	local entCount = tonumber(purchase.entity_count) or 0
	local spawnCount = tonumber(purchase.spawn_count) or 0
	local spawnText = spawnCount == 1 and "Spawned once" or "Spawned " .. spawnCount .. " times"
	local kind = purchase.purchase_type == "rent" and "Rental" or "Bought"

	self.MetaParts = {kind, entCount .. " props", spawnText}
	self.MetaShort = {kind, entCount .. " props"}
	self.MetaFullW = UI.MetaWide(self.MetaParts)
end

function PANEL:Think()
	local expired = self:IsRentExpired()
	if expired ~= self.Expired then
		self.Expired = expired
	end
end

function PANEL:OpenDetail()
	local lid = tonumber(self.Purchase.listing_id)
	if not lid or lid <= 0 then return end

	local detail = vgui.Create("DupeMarket.ShopDetail")
	detail:SetListingId(lid)
end

function PANEL:OnMousePressed(mc)
	if mc ~= MOUSE_LEFT then return end
	self:OpenDetail()
end

function PANEL:Paint(w, h)
	UI.PaintCard(w, h, UI.R.Card, UI.UpdateHover(self, self:IsChildHovered()))
end

function PANEL:PaintOver(w, h)
	local p = self.Purchase
	local pad = UI.Scale(18)
	local rightX = self.LoadBtn:GetX() - UI.Scale(16)

	if self.Expired then
		draw.SimpleText("Expired", "DupeMarket.14", rightX, h / 2, UI.Colors.SubMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		surface.SetFont("DupeMarket.14")
		rightX = rightX - surface.GetTextSize("Expired") - UI.Scale(16)
	elseif p.purchase_type == "rent" then
		local remaining = (tonumber(p.expires_at) or 0) - os.time()
		if remaining > 0 then
			local timeText = FormatRemaining(remaining)
			draw.SimpleText(timeText, "DupeMarket.14", rightX, h / 2, remaining < 3600 and UI.Colors.Red or UI.Colors.Rent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			surface.SetFont("DupeMarket.14")
			rightX = rightX - surface.GetTextSize(timeText) - UI.Scale(16)
		end
	end

	local maxTextW = rightX - pad
	local name = tostring(p.listing_name or "Unknown Dupe")
	if name == "" or name == "NULL" then name = "Unknown Dupe" end
	draw.SimpleText(UI.FitText(name, "DupeMarket.20", maxTextW), "DupeMarket.20", pad, h / 2 - UI.Scale(11), self.Expired and UI.Colors.Muted or color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	if self.MetaParts then
		local parts = (self.MetaFullW or 0) > maxTextW and self.MetaShort or self.MetaParts
		UI.Meta(pad, h / 2 + UI.Scale(13), parts, "DupeMarket.14", self.Expired and UI.Colors.SubMuted or UI.Colors.Muted)
	end
end

function PANEL:PerformLayout(w, h)
	local btnW, btnH = UI.Scale(136), UI.Scale(36)
	self.LoadBtn:SetSize(btnW, btnH)
	self.LoadBtn:SetPos(w - btnW - UI.Scale(16), (h - btnH) / 2)
end

vgui.Register("DupeMarket.PurchasesRow", PANEL)

