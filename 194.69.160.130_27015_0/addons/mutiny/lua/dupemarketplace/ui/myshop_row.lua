-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/myshop_row.lua
local PANEL = {}

local UI = DupeMarket.UI

local statusColors = {
	pending = UI.Colors.Pending,
	approved = UI.Colors.Approved,
	denied = UI.Colors.Denied,
}

local statusLabels = {
	pending = "Waiting for approval",
	approved = "Live",
	denied = "Denied",
}

local function ReviewedByText(listing)
	local id = tostring(listing.reviewed_by or "")
	if id == "" then return nil end
	local name = tostring(listing.reviewed_by_name or "")
	if name == "" then name = id end
	if (listing.status or "approved") == "denied" then
		return "Denied by " .. name
	end
	return "Approved by " .. name
end

local function ReviewedAtText(listing)
	local ts = tonumber(listing.reviewed_at) or 0
	if ts <= 0 then return nil end
	return os.date("%d %b %Y", ts)
end

function PANEL:Init()
	self.Listing = {}

	self.MoreBtn = UI.Button(self, "More", "secondary", function(btn)
		self:OpenMore(btn)
	end)
	self.MoreBtn:SetSize(UI.Scale(78), UI.Scale(34))

	self.EditBtn = UI.Button(self, "Edit", "secondary", function()
		if not tonumber(self.Listing.id) then return end

		local popup = vgui.Create("DupeMarket.EditPricePopup")
		popup:SetListing(self.Listing)
	end)
	self.EditBtn:SetSize(UI.Scale(78), UI.Scale(34))

	self.LoadBtn = UI.Button(self, "Load to tool", "confirm", function(btn)
		if btn.Kind == "disabled" then return end
		UI.LoadToTool(tonumber(self.Listing.id), true)
	end)
	self.LoadBtn:SetSize(UI.Scale(112), UI.Scale(34))
	self.LoadBtn:SetVisible(false)
	self.LoadBtn.Think = function(btn)
		local text, kind
		if (DupeMarket.NextToolLoad or 0) > CurTime() then
			text, kind = "Ready in " .. math.ceil(DupeMarket.NextToolLoad - CurTime()) .. "s", "disabled"
		else
			text, kind = "Load to tool", "confirm"
		end
		if btn.Label ~= text then btn.Label = text end
		if btn.Kind ~= kind then btn:SetKind(kind) end
	end
end

local function CanLoad(listing)
	return tonumber(listing.id) ~= nil and (listing.status or "approved") ~= "denied" and listing.dupe_file ~= "pending"
end

function PANEL:OpenMore(anchor)
	local lid = tonumber(self.Listing.id)
	if not lid then return end

	local name = tostring(self.Listing.name or "this listing")
	local delisted = tonumber(self.Listing.delisted) == 1

	UI.Dropdown(anchor, {
		width = UI.Scale(220),
		alignRight = true,
		items = {
			{ text = "Replace dupe file", onSelect = function()
				if IsValid(self) and IsValid(anchor) then self:OpenFilePicker(anchor, lid) end
			end },
			{ text = delisted and "Put back on the market" or "Hide from the market", onSelect = function()
				if not IsValid(self) then return end
				if delisted then
					self:SendListed(lid, true)
					return
				end
				UI.Confirm("Hide Listing", "Nobody can buy or rent it while it is hidden. Sales history, reviews and buyer access are kept, and you can put it back any time.", "Hide listing", function()
					if IsValid(self) then self:SendListed(lid, false) end
				end, { heading = name })
			end },
			{ text = "Delete listing", color = UI.Colors.Red, onSelect = function()
				UI.Confirm("Delete Listing", "This removes it for good, including sales history and reviews. Hide it instead if you only want it off the market for now.", "Delete listing", function()
					net.Start("DupeMarket.DeleteListing")
					net.WriteUInt(lid, 32)
					net.SendToServer()
				end, { heading = name, danger = true })
			end },
		},
	})
end

function PANEL:SendListed(listingId, listed)
	net.Start("DupeMarket.SetListed")
	net.WriteUInt(listingId, 32)
	net.WriteBool(listed)
	net.SendToServer()
end

function PANEL:OpenFilePicker(anchor, listingId)
	local basePath = "advdupe2/" .. LocalPlayer():SteamID64()
	local files = file.Find(basePath .. "/*.txt", "DATA")

	if not files or #files == 0 then
		local rootFiles = file.Find("advdupe2/*.txt", "DATA")
		if rootFiles and #rootFiles > 0 then
			files = rootFiles
			basePath = "advdupe2"
		end
	end

	local items = {}
	for _, f in ipairs(files or {}) do
		local displayName = string.StripExtension(f)
		items[#items + 1] = {
			text = displayName,
			onSelect = function() self:ConfirmReupload(basePath, f, displayName, listingId) end,
		}
	end

	UI.Dropdown(anchor, {
		items = items,
		search = true,
		searchText = "Search your saves",
		emptyText = "No AdvDupe2 saves found",
		width = UI.Scale(260),
	})
end

function PANEL:ConfirmReupload(basePath, fileName, displayName, listingId)
	local data = file.Read(basePath .. "/" .. fileName, "DATA")
	if not data then
		XeninUI:Notify("Failed to read file", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		return
	end

	local ok = pcall(function()
		local success = AdvDupe2.Decode(data)
		if not success then error("decode failed") end
	end)

	if not ok then
		XeninUI:Notify("Invalid dupe file", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		return
	end

	local name = tostring(self.Listing.name or "this listing")
	UI.Confirm(
		"Replace Dupe File",
		"It goes back to the approval queue and stays off the market until staff approve it. Price, reviews and buyer access are kept.",
		"Replace file",
		function()
			net.Start("DupeMarket.ReplaceFile")
			net.WriteUInt(listingId, 32)
			net.WriteStream(data)
			net.SendToServer()
		end,
		{ heading = name, rows = { { "New file", displayName .. ".txt" } } }
	)
end

function PANEL:SetListing(listing)
	self.Listing = listing

	if (listing.status or "approved") == "denied" then
		self:SetTall(UI.Scale(92))
	end

	self.LoadBtn:SetVisible(CanLoad(listing))
	self:InvalidateLayout()
end

function PANEL:Paint(w, h)
	local statusCol = UI.Colors.Muted
	if tonumber(self.Listing.delisted) ~= 1 then
		statusCol = statusColors[self.Listing.status or "approved"] or UI.Colors.Muted
	end
	local hoverAmt = UI.UpdateHover(self, self:IsChildHovered())
	UI.PaintCard(w, h, UI.R.Card, hoverAmt)
end

function PANEL:PaintOver(w, h)
	local l = self.Listing
	local delisted = tonumber(l.delisted) == 1
	local status = l.status or "approved"

	local statusCol = delisted and UI.Colors.Muted or (statusColors[status] or UI.Colors.Muted)
	local statusText = delisted and "Hidden" or (statusLabels[status] or status)

	local textX = UI.Scale(16)
	local maxRight = (self.ButtonsLeft or w) - UI.Scale(12)

	surface.SetFont("DupeMarket.14")
	local pillW = surface.GetTextSize(statusText) + UI.Scale(8) * 2

	local name = UI.FitText(l.name or "Unknown", "DupeMarket.20", maxRight - textX - pillW - UI.Scale(10))
	draw.SimpleText(name, "DupeMarket.20", textX, UI.Scale(8), UI.Colors.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	surface.SetFont("DupeMarket.20")
	local nameW = surface.GetTextSize(name)
	UI.DrawStatusPill(textX + nameW + UI.Scale(10), UI.Scale(8), statusText, "DupeMarket.14", statusCol)

	local sellerCut = DupeMarket.Config.SellerCut or 1
	local earned = math.floor((tonumber(l.total_revenue) or 0) * sellerCut)
	local infoParts = {
		UI.Money(tonumber(l.price) or 0),
		(tonumber(l.total_sales) or 0) .. " sales",
		UI.Money(earned) .. " earned",
	}
	while #infoParts > 1 and UI.MetaWide(infoParts) > maxRight - textX do
		table.remove(infoParts)
	end
	UI.Meta(textX, UI.Scale(32) + draw.GetFontHeight("DupeMarket.14") / 2, infoParts, "DupeMarket.14", UI.Colors.Muted)

	local starSize = UI.Scale(12)
	local starY = UI.Scale(52)
	local starsW = UI.DrawStars(textX, starY, starSize, tonumber(l.avg_rating) or 0)

	local metaX = textX + starsW + UI.Scale(8)
	local metaParts = {"(" .. (tonumber(l.review_count) or 0) .. ")"}
	local reviewedBy = ReviewedByText(l)
	if reviewedBy then
		metaParts[#metaParts + 1] = reviewedBy
		local reviewedAt = ReviewedAtText(l)
		if reviewedAt then
			metaParts[#metaParts + 1] = reviewedAt
		end
	end
	while #metaParts > 1 and metaX + UI.MetaWide(metaParts) > maxRight do
		table.remove(metaParts)
	end
	UI.Meta(metaX, starY + starSize / 2, metaParts, "DupeMarket.14", UI.Colors.SubMuted)

	if status == "denied" and l.denial_reason and l.denial_reason ~= "" then
		local reason = UI.FitText("Reason: " .. l.denial_reason, "DupeMarket.14", maxRight - textX)
		draw.SimpleText(reason, "DupeMarket.14", textX, UI.Scale(70), UI.Colors.Red, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
end

function PANEL:PerformLayout(w, h)
	local gap = UI.Scale(8)
	local y = UI.Scale(19)
	local x = w - UI.Scale(16)

	for _, btn in ipairs({self.MoreBtn, self.EditBtn, self.LoadBtn}) do
		if btn:IsVisible() then
			x = x - btn:GetWide()
			btn:SetPos(x, y)
			x = x - gap
		end
	end

	self.ButtonsLeft = x + gap
end

vgui.Register("DupeMarket.MyShopRow", PANEL)

