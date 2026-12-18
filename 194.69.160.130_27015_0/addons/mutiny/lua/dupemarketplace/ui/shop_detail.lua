-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/shop_detail.lua
local PANEL = {}

local UI = DupeMarket.UI

local PENDING_TIMER = "DupeMarket.DetailPending"

local function S(v)
	return UI.Scale(v)
end

local function ReviewedText(listing)
	local id = tostring(listing.reviewed_by or "")
	if id == "" then return nil end
	local name = tostring(listing.reviewed_by_name or "")
	if name == "" then name = id end
	local text = ((listing.status or "approved") == "denied" and "Denied by " or "Approved by ") .. name
	local ts = tonumber(listing.reviewed_at) or 0
	if ts > 0 then text = text .. ", " .. os.date("%d %b %Y", ts) end
	return text
end

local function TimeLeft(secs)
	secs = math.max(0, secs)
	if secs >= 3600 then
		return math.floor(secs / 3600) .. "h " .. math.floor((secs % 3600) / 60) .. "m left"
	end
	return math.max(1, math.floor(secs / 60)) .. "m left"
end

local function FindPurchase(listingId)
	local best
	for _, p in ipairs(DupeMarket.CachedPurchases or {}) do
		if tonumber(p.listing_id) == listingId then
			if p.purchase_type ~= "rent" then return p end
			local exp = tonumber(p.expires_at) or 0
			if exp > os.time() and (not best or exp > (tonumber(best.expires_at) or 0)) then
				best = p
			end
		end
	end
	return best
end

local function ApplyVisuals(ent, data)
	if not IsValid(ent) then return end
	if data.clr then ent.DupeClr = data.clr end
	if data.skin then ent:SetSkin(data.skin) end
	if data.mat and data.mat ~= "" then ent:SetMaterial(data.mat) end
	if data.bg then for k, v in pairs(data.bg) do ent:SetBodygroup(tonumber(k) or 0, tonumber(v) or 0) end end
	if data.scale and data.scale ~= 1 then
		local m = Matrix()
		m:Scale(Vector(data.scale, data.scale, data.scale))
		ent:EnableMatrix("RenderMultiply", m)
	end
end

local function SwitchTab(className, before)
	if not IsValid(DupeMarket.Frame) or not IsValid(DupeMarket.Frame.sidebar) then return false end
	local sb = DupeMarket.Frame.sidebar
	for i, v in ipairs(sb.Sidebar) do
		if v.PanelClass == className then
			if before then before() end
			sb:SetActive(i)
			return true
		end
	end
	return false
end

function PANEL:Init()
	self:SetSize(ScrW(), ScrH())
	self:MakePopup()
	self:SetTitle("Dupe Marketplace")
	self:SetAlpha(0)
	self:AlphaTo(255, 0.15)
	self.Close = UI.ClosePopup

	self.ListingData = nil
	self.Reviews = {}
	self.HasPurchased = false
	self.HasReviewed = false
	self.Loading = true
	self.RentHours = 1
	self.Mode = "buy"

	self:SetBackgroundWidth(math.Round(math.Clamp(ScrW() * 0.52, S(900), S(1040))))
	self:SetBackgroundHeight(math.Round(math.Clamp(ScrH() * 0.68, S(600), S(700))))

	DupeMarket.OpenPopups = (DupeMarket.OpenPopups or 0) + 1

	hook.Add("DupeMarket.DetailReceived", self, function(s, listing, reviews, hasPurchased, hasReviewed)
		if not IsValid(s) then return end
		s.Loading = false
		s.ListingData = listing
		s.Reviews = reviews
		s.HasPurchased = hasPurchased
		s.HasReviewed = hasReviewed
		if hasPurchased and not FindPurchase(tonumber(listing.id) or 0) then
			net.Start("DupeMarket.RequestPurchases")
			net.SendToServer()
		end
		s:BuildContent()
	end)

	hook.Add("DupeMarket.PurchasesReceived", self, function(s)
		if not IsValid(s) or not s.ListingData then return end
		s:BuildAction()
	end)

	hook.Add("DupeMarket.PurchaseResult", self, function(s, success)
		if not IsValid(s) then return end
		s:ClearPending()
		if success then
			s.HasPurchased = true
			net.Start("DupeMarket.RequestPurchases")
			net.SendToServer()
			s:BuildAction()
		end
	end)

	hook.Add("DupeMarket.RentResult", self, function(s, success)
		if not IsValid(s) then return end
		s:ClearPending()
		if success then
			s.HasPurchased = true
			net.Start("DupeMarket.RequestPurchases")
			net.SendToServer()
			s:BuildAction()
		end
	end)

	hook.Add("DupeMarket.ReviewResult", self, function(s, success)
		if not IsValid(s) then return end
		if success then
			s.HasReviewed = true
			if s.ListingData then s:SetListingId(tonumber(s.ListingData.id)) end
		end
	end)

	hook.Add("DupeMarket.ReplyReviewResult", self, function(s, success)
		if not IsValid(s) then return end
		if success and s.ListingData then s:SetListingId(tonumber(s.ListingData.id)) end
	end)
end

function PANEL:Paint(w, h)
	surface.SetDrawColor(8, 8, 11, 200)
	surface.DrawRect(0, 0, w, h)

	if self.Loading and IsValid(self.background) then
		local bx, by = self.background:GetPos()
		local bw, bh = self.background:GetSize()
		XeninUI:DrawLoadingCircle(bx + bw / 2, by + bh / 2, S(60))
	end
end

function PANEL:OnRemove()
	timer.Remove(PENDING_TIMER)
	DupeMarket.OpenPopups = math.max(0, (DupeMarket.OpenPopups or 0) - 1)
end

function PANEL:SetListingId(id)
	self.Loading = true
	self.ListingId = id
	net.Start("DupeMarket.RequestDetail")
	net.WriteUInt(id, 32)
	net.SendToServer()
end

function PANEL:BeginPending(btn)
	self.PendingBtn = btn
	btn.Pending = true
	timer.Create(PENDING_TIMER, 6, 1, function()
		if IsValid(self) then self:ClearPending() end
	end)
end

function PANEL:ClearPending()
	timer.Remove(PENDING_TIMER)
	if IsValid(self.PendingBtn) then
		self.PendingBtn.Pending = false
	end
	self.PendingBtn = nil
end

function PANEL:BuildPreview(stage, listing)
	local models = {}
	if isstring(listing.thumbnail_models) then
		models = util.JSONToTable(listing.thumbnail_models) or {}
	elseif istable(listing.thumbnail_models) then
		models = listing.thumbnail_models
	end
	self.DetailModels = models

	local firstIdx
	for i, m in ipairs(models) do
		if m.mdl and m.mdl ~= "" then
			firstIdx = i
			break
		end
	end

	if not firstIdx then
		stage.NoPreview = true
		return
	end

	local mdl = vgui.Create("DModelPanel", stage)
	mdl:Dock(FILL)
	mdl:DockMargin(S(6), S(6), S(6), S(6))
	mdl:SetModel(models[firstIdx].mdl)
	mdl:SetFOV(55)
	ApplyVisuals(mdl.Entity, models[firstIdx])

	if IsValid(mdl.Entity) then
		local fp, fa = models[firstIdx].pos or {}, models[firstIdx].ang or {}
		mdl.Entity:SetPos(Vector(fp[1] or 0, fp[2] or 0, fp[3] or 0))
		mdl.Entity:SetAngles(Angle(fa[1] or 0, fa[2] or 0, fa[3] or 0))
	end

	local extraEnts = {}
	for i = 1, #models do
		if i == firstIdx then continue end
		if #extraEnts >= 60 then break end
		local m = models[i]
		if not m.mdl or m.mdl == "" then continue end
		local csModel = ClientsideModel(m.mdl, RENDERGROUP_OPAQUE)
		if not IsValid(csModel) then continue end
		local mp, ma = m.pos or {}, m.ang or {}
		csModel:SetNoDraw(true)
		csModel:SetPos(Vector(mp[1] or 0, mp[2] or 0, mp[3] or 0))
		csModel:SetAngles(Angle(ma[1] or 0, ma[2] or 0, ma[3] or 0))
		ApplyVisuals(csModel, m)
		extraEnts[#extraEnts + 1] = csModel
	end

	local allEnts = { mdl.Entity }
	for _, e in ipairs(extraEnts) do allEnts[#allEnts + 1] = e end

	local mins, maxs = Vector(math.huge, math.huge, math.huge), Vector(-math.huge, -math.huge, -math.huge)
	for _, e in ipairs(allEnts) do
		if not IsValid(e) then continue end
		local emn, emx = e:GetRenderBounds()
		local pos = e:GetPos()
		mins.x = math.min(mins.x, emn.x + pos.x) mins.y = math.min(mins.y, emn.y + pos.y) mins.z = math.min(mins.z, emn.z + pos.z)
		maxs.x = math.max(maxs.x, emx.x + pos.x) maxs.y = math.max(maxs.y, emx.y + pos.y) maxs.z = math.max(maxs.z, emx.z + pos.z)
	end

	local center = (mins + maxs) / 2
	local size = math.max((maxs - mins):Length(), 16)
	local orbitRadius = size * 0.7
	local orbitHeight = size * 0.3

	mdl.FarZ = math.max(4096, math.ceil(size * 4))
	mdl:SetCamPos(center + Vector(orbitRadius * 0.707, orbitRadius * 0.707, orbitHeight))
	mdl:SetLookAt(center)
	mdl:SetMouseInputEnabled(false)

	mdl.LayoutEntity = function() end
	mdl.OrbitYaw = 45

	local mainEnt = mdl.Entity
	local oldPaint = mdl.Paint
	mdl.Paint = function(s, w, h)
		if DupeMarket.ViewerOpen then return end

		s.OrbitYaw = (s.OrbitYaw + FrameTime() * 12) % 360
		local rad = math.rad(s.OrbitYaw)
		s:SetCamPos(center + Vector(math.cos(rad) * orbitRadius, math.sin(rad) * orbitRadius, orbitHeight))
		s:SetLookAt(center)

		if IsValid(mainEnt) and mainEnt.DupeClr then
			local c = mainEnt.DupeClr
			render.SetColorModulation((c[1] or 255) / 255, (c[2] or 255) / 255, (c[3] or 255) / 255)
			render.SetBlend((c[4] or 255) / 255)
		end
		oldPaint(s, w, h)
		render.SetColorModulation(1, 1, 1)
		render.SetBlend(1)
	end

	mdl.PostDrawModel = function()
		for _, extra in ipairs(extraEnts) do
			if IsValid(extra) then
				if extra.DupeClr then
					local c = extra.DupeClr
					render.SetColorModulation((c[1] or 255) / 255, (c[2] or 255) / 255, (c[3] or 255) / 255)
					render.SetBlend((c[4] or 255) / 255)
				end
				extra:DrawModel()
				render.SetColorModulation(1, 1, 1)
				render.SetBlend(1)
			end
		end
	end

	mdl.OnRemove = function()
		for _, extra in ipairs(extraEnts) do
			if IsValid(extra) then extra:Remove() end
		end
	end
end

function PANEL:BuildContent()
	if IsValid(self.ContentPanel) then self.ContentPanel:Remove() end

	local listing = self.ListingData
	if not listing or not listing.id then return end

	local lp = LocalPlayer()
	local rank = lp.sam_getrank and lp:sam_getrank() or ""
	local isOwner = listing.seller_steamid == lp:SteamID64()
	local listingId = tonumber(listing.id) or 0
	self.IsOwner = isOwner

	local pad = S(16)
	local root = self.background:Add("Panel")
	root:Dock(FILL)
	root:DockPadding(pad, pad, pad, pad)
	self.ContentPanel = root

	local left = root:Add("Panel")
	left:Dock(LEFT)
	left:DockMargin(0, 0, S(12), 0)
	left:SetWide(math.floor((self.background:GetWide() - pad * 2 - S(12)) * 0.5))

	local stats = left:Add("Panel")
	stats:Dock(BOTTOM)
	stats:SetTall(S(64))
	stats:DockMargin(0, S(10), 0, 0)
	stats.Paint = function(s, w, h)
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, XeninUI.Theme.Navbar)
		local items = {
			{ "Props", string.Comma(tonumber(listing.entity_count) or 0) },
			{ "Constraints", string.Comma(tonumber(listing.constraint_count) or 0) },
			{ "Sales", string.Comma(tonumber(listing.total_sales) or 0) },
		}
		local colW = w / #items
		for i, item in ipairs(items) do
			local cx = colW * (i - 0.5)
			draw.SimpleText(string.upper(item[1]), "DupeMarket.13", cx, S(13), UI.Colors.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			draw.SimpleText(item[2], "DupeMarket.20", cx, S(32), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		end
	end

	local stage = left:Add("Panel")
	stage:Dock(FILL)
	stage.Paint = function(s, w, h)
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, UI.Colors.Stage)
		if s.NoPreview then
			draw.SimpleText("No preview for this dupe", "DupeMarket.16", w / 2, h / 2, UI.Colors.SubMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	self:BuildPreview(stage, listing)

	if not stage.NoPreview then
		local viewer = UI.Button(stage, "Open 3D viewer", "secondary", function()
			if self.DetailModels and #self.DetailModels > 0 then
				local v = vgui.Create("DupeMarket.PreviewViewer")
				v:SetModels(self.DetailModels)
			end
		end)
		viewer:SetSize(S(136), S(32))
		stage.PerformLayout = function(s, w, h)
			viewer:SetPos(w - viewer:GetWide() - S(10), h - viewer:GetTall() - S(10))
			viewer:MoveToFront()
		end
	end

	local right = root:Add("Panel")
	right:Dock(FILL)
	right:DockPadding(S(18), S(16), S(18), S(16))
	right.Paint = function(s, w, h)
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, XeninUI.Theme.Navbar)
	end
	self.Right = right

	local canRemove = not isOwner and (DupeMarket.Config.RemovalRanks or DupeMarket.Config.DeletionRanks or {})[rank]

	local header = right:Add("Panel")
	header:Dock(TOP)
	header:SetTall(S(84))
	header.Paint = function(s, w, h)
		local reserve = canRemove and S(96) or 0
		draw.SimpleText(UI.FitText(listing.name or "Unknown", "DupeMarket.24", w - reserve), "DupeMarket.24", 0, 0, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local avg = tonumber(listing.avg_rating) or 0
		local count = tonumber(listing.review_count) or 0
		local size = S(15)
		local y = S(60)
		local sw = UI.DrawStars(0, y - size / 2, size, avg)
		if count > 0 then
			draw.SimpleText(string.format("%.1f", avg), "DupeMarket.14", sw + S(10), y, UI.Colors.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			surface.SetFont("DupeMarket.14")
			local aw = surface.GetTextSize(string.format("%.1f", avg))
			draw.SimpleText(count == 1 and "1 review" or (count .. " reviews"), "DupeMarket.14", sw + S(16) + aw, y, UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		else
			draw.SimpleText("No reviews yet", "DupeMarket.14", sw + S(10), y, UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	local seller = header:Add("DButton")
	seller:SetText("")
	seller:SetCursor("hand")
	surface.SetFont("DupeMarket.14")
	local sellerLabel = "by " .. tostring(listing.seller_name or "Unknown")
	seller:SetSize(surface.GetTextSize(sellerLabel) + S(4), S(20))
	seller:SetPos(0, S(30))
	seller.Paint = function(s, w, h)
		local hover = UI.UpdateHover(s)
		draw.SimpleText(sellerLabel, "DupeMarket.14", 0, h / 2, hover > 0.5 and color_white or UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	seller.DoClick = function()
		if not listing.seller_steamid then return end
		local switched = SwitchTab("DupeMarket.BrowseAll", function()
			if IsValid(DupeMarket.BrowseAllPanel) then
				DupeMarket.BrowseAllPanel:ApplyFilters({ seller_steamid = listing.seller_steamid, seller_name = listing.seller_name })
			end
		end)
		if switched then self:Close() end
	end

	if canRemove then
		local del = UI.Button(header, "Delete", "dangerText", function()
			UI.Confirm("Delete Listing", "This removes the listing for good. Buyers keep what they already own.", "Delete listing", function()
				net.Start("DupeMarket.DeleteListing")
				net.WriteUInt(listingId, 32)
				net.SendToServer()
				if IsValid(self) then self:Close() end
			end, { danger = true, heading = listing.name or "?", rows = { { "Seller", tostring(listing.seller_name or "?") } } })
		end)
		del:SetSize(S(86), S(28))
		header.PerformLayout = function(s, w, h)
			del:SetPos(w - del:GetWide(), 0)
		end
	end

	local reviewed = ReviewedText(listing)
	if reviewed and DupeMarket.Config.ApprovalRanks[rank] then
		local staff = right:Add("Panel")
		staff:Dock(TOP)
		staff:SetTall(S(18))
		staff:DockMargin(0, 0, 0, S(4))
		staff.Paint = function(s, w, h)
			draw.SimpleText(UI.FitText(reviewed, "DupeMarket.13", w), "DupeMarket.13", 0, h / 2, UI.Colors.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	self:BuildAction()

	local scroll = right:Add("XeninUI.Scrollpanel.Wyvern")
	scroll:Dock(FILL)
	scroll:DockMargin(0, S(8), 0, S(12))

	local desc = string.Trim(tostring(listing.description or ""))
	if desc ~= "" then
		local descLabel = scroll:Add("DLabel")
		descLabel:Dock(TOP)
		descLabel:DockMargin(0, 0, S(8), S(14))
		descLabel:SetFont("DupeMarket.14")
		descLabel:SetTextColor(UI.Colors.TextSecondary)
		descLabel:SetText(desc)
		descLabel:SetWrap(true)
		descLabel:SetAutoStretchVertical(true)
	end

	local reviewHeader = UI.SectionLabel(scroll, "Reviews")
	reviewHeader:SetTall(S(28))
	reviewHeader:DockMargin(0, 0, S(8), S(6))
	local reviewCount = #(self.Reviews or {})
	if reviewCount > 0 then
		reviewHeader.RightText = { { text = reviewCount == 1 and "1 review" or (reviewCount .. " reviews") } }
	end

	if self.HasPurchased and not self.HasReviewed and not isOwner then
		reviewHeader.RightText = nil
		local writeBtn = UI.Button(reviewHeader, "Write a review", "secondary", function()
			local popup = vgui.Create("DupeMarket.ReviewCreate")
			popup:SetListingId(listingId)
		end)
		writeBtn:Dock(RIGHT)
		writeBtn:SetWide(S(124))
	end

	if reviewCount > 0 then
		for _, review in ipairs(self.Reviews) do
			local row = scroll:Add("DupeMarket.ReviewDisplay")
			row:Dock(TOP)
			row:DockMargin(0, 0, S(8), S(6))
			row:SetReview(review, isOwner)
		end
	else
		local none = scroll:Add("Panel")
		none:Dock(TOP)
		none:SetTall(S(44))
		none:DockMargin(0, 0, S(8), 0)
		none.Paint = function(s, w, h)
			XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, XeninUI.Theme.Background)
			draw.SimpleText(isOwner and "Nobody has reviewed this yet" or "No reviews yet, buyers can leave one", "DupeMarket.14", S(14), h / 2, UI.Colors.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end
end

function PANEL:ActionState()
	local listing = self.ListingData
	if self.IsOwner then return "own" end
	if self.HasPurchased then return "owned" end
	if tonumber(listing.delisted) == 1 then return "delisted" end
	return "market"
end

local function Stepper(parent, get, set, maxFn)
	local box = parent:Add("Panel")
	box:SetSize(S(132), S(36))
	box.Paint = function(s, w, h)
		XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, XeninUI.Theme.Background)
		draw.SimpleText(get() .. "h", "DupeMarket.16", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	box.OnMouseWheeled = function(s, delta)
		set(get() + (delta > 0 and 1 or -1))
		return true
	end

	local function Hold(btn, dir)
		btn:SetDoubleClickingEnabled(false)
		btn.DoClick = function(s)
			if s.Repeated then
				s.Repeated = nil
				return
			end
			set(get() + dir)
		end
		btn.Think = function(s)
			if not s:IsDown() then
				s.HoldAt = nil
				s.Repeated = nil
				return
			end
			local now = RealTime()
			if not s.HoldAt then
				s.HoldAt = now + 0.35
			elseif now >= s.HoldAt then
				s.HoldAt = now + 0.05
				s.Repeated = true
				set(get() + dir)
			end
		end
	end

	local minus = UI.Button(box, "-", "secondary")
	minus:Dock(LEFT)
	minus:DockMargin(S(3), S(3), 0, S(3))
	minus:SetWide(S(32))
	Hold(minus, -1)

	local plus = UI.Button(box, "+", "secondary")
	plus:Dock(RIGHT)
	plus:DockMargin(0, S(3), S(3), S(3))
	plus:SetWide(S(32))
	Hold(plus, 1)

	return box
end

function PANEL:BuildAction()
	if not IsValid(self.Right) then return end
	if IsValid(self.ActionBox) then self.ActionBox:Remove() end

	local listing = self.ListingData
	local listingId = tonumber(listing.id) or 0
	local price = tonumber(listing.price) or 0
	local rentRate = tonumber(listing.rent_hourly_rate) or 0
	local maxH = math.max(1, tonumber(listing.rent_max_hours) or 168)
	local state = self:ActionState()
	local canRent = state == "market" and rentRate > 0
	if not canRent then self.Mode = "buy" end
	self.RentHours = math.Clamp(self.RentHours or 1, 1, maxH)

	local box = self.Right:Add("Panel")
	box:Dock(BOTTOM)
	box:DockPadding(0, S(14), 0, 0)
	box.Paint = function(s, w, h)
		UI.DrawDivider(0, 0, w)
	end
	self.ActionBox = box

	local function Rebuild()
		if IsValid(self) then self:BuildAction() end
	end

	local tall = S(14)

	if canRent then
		local tabs = box:Add("Panel")
		tabs:Dock(TOP)
		tabs:SetTall(S(34))
		tabs:DockMargin(0, 0, 0, S(12))
		tabs:DockPadding(S(3), S(3), S(3), S(3))
		tabs.Paint = function(s, w, h)
			XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, XeninUI.Theme.Background)
		end
		local buyTab = UI.Button(tabs, "Buy it", self.Mode == "buy" and "tabOn" or "tab", function()
			self.Mode = "buy"
			Rebuild()
		end)
		local rentTab = UI.Button(tabs, "Rent it", self.Mode == "rent" and "tabOn" or "tab", function()
			self.Mode = "rent"
			Rebuild()
		end)
		tabs.PerformLayout = function(s, w, h)
			local half = math.floor((w - S(6)) / 2)
			buyTab:SetPos(S(3), S(3))
			buyTab:SetSize(half, h - S(6))
			rentTab:SetPos(S(3) + half, S(3))
			rentTab:SetSize(w - S(6) - half, h - S(6))
		end
		tall = tall + S(46)
	end

	local info = box:Add("Panel")
	info:Dock(TOP)
	info:SetTall(S(50))
	info:DockMargin(0, 0, 0, S(12))
	tall = tall + S(62)

	local cta = UI.Button(box, "", "disabled")
	cta:Dock(TOP)
	cta:SetTall(S(42))
	cta.Font = "DupeMarket.16"
	tall = tall + S(42)

	local note = box:Add("Panel")
	note:Dock(TOP)
	note:SetTall(S(18))
	note:DockMargin(0, S(10), 0, 0)
	tall = tall + S(28)
	box:SetTall(tall)

	local function NoteText(text, col)
		note.Paint = function(s, w, h)
			local t = isfunction(text) and text() or text
			draw.SimpleText(UI.FitText(t, "DupeMarket.13", w), "DupeMarket.13", 0, h / 2, col or UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	if state == "market" and self.Mode == "buy" then
		info.Paint = function(s, w, h)
			UI.DrawKickerValue(0, 0, "Price", UI.Money(price), "DupeMarket.24", UI.Colors.Green)
			if rentRate > 0 then
				UI.DrawKickerValue(w, 0, "Or rent", UI.Money(rentRate) .. "/hr", "DupeMarket.16", UI.Colors.TextPrimary, true)
			end
		end

		cta.Think = function(s)
			local short = price - UI.Balance()
			local label, kind
			if short > 0 then
				label, kind = UI.Money(short) .. " short", "disabled"
			else
				label, kind = "Buy for " .. UI.Money(price), "confirm"
			end
			if s.Label ~= label then s.Label = label end
			if s.Kind ~= kind then s:SetKind(kind) end
		end

		cta.DoClick = function(s)
			if s.Kind == "disabled" or s.Pending then return end
			UI.Confirm("Confirm Purchase", nil, "Buy for " .. UI.Money(price), function()
				if not IsValid(self) or not IsValid(s) then return end
				self:BeginPending(s)
				net.Start("DupeMarket.Purchase")
				net.WriteUInt(listingId, 32)
				net.SendToServer()
			end, {
				heading = listing.name or "Unknown",
				rows = { { "Seller", tostring(listing.seller_name or "Unknown") }, { "Price", UI.Money(price), UI.Colors.Green } },
				note = { "Money left after this", function() return UI.Money(math.max(0, UI.Balance() - price)) end },
			})
		end

		NoteText(function()
			local left = UI.Balance() - price
			if left < 0 then return "You have " .. UI.Money(UI.Balance()) .. ", " .. UI.Money(-left) .. " short" end
			return "You have " .. UI.Money(UI.Balance()) .. ", " .. UI.Money(left) .. " left after this"
		end)
	elseif state == "market" then
		local function MaxAffordable()
			return math.Clamp(math.floor(UI.Balance() / rentRate), 1, maxH)
		end
		local function SetHours(n)
			self.RentHours = math.Clamp(math.Round(n), 1, maxH)
		end

		local stepper = Stepper(info, function() return self.RentHours end, SetHours)
		stepper:SetPos(0, S(14))

		local chips = {}
		for _, def in ipairs({ { "1h", 1 }, { "24h", 24 }, { "Max", MaxAffordable } }) do
			local chip = UI.Button(info, def[1], "secondary", function()
				SetHours(isfunction(def[2]) and def[2]() or def[2])
			end)
			chip:SetSize(S(46), S(30))
			chips[#chips + 1] = chip
		end

		info.PerformLayout = function(s, w, h)
			local x = stepper:GetWide() + S(10)
			for _, chip in ipairs(chips) do
				chip:SetPos(x, S(17))
				x = x + chip:GetWide() + S(6)
			end
			s.ChipsEnd = x
		end

		info.Paint = function(s, w, h)
			draw.SimpleText("HOURS", "DupeMarket.14", 0, 0, UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			local value = UI.Money(rentRate * self.RentHours)
			surface.SetFont("DupeMarket.24")
			if w - (s.ChipsEnd or w) - S(12) >= surface.GetTextSize(value) then
				UI.DrawKickerValue(w, 0, "Total", value, "DupeMarket.24", UI.Colors.Green, true)
			end
		end

		cta.Think = function(s)
			local total = rentRate * self.RentHours
			local short = total - UI.Balance()
			local label, kind
			if short > 0 then
				label, kind = UI.Money(short) .. " short", "disabled"
			else
				label, kind = "Rent " .. self.RentHours .. "h for " .. UI.Money(total), "confirm"
			end
			if s.Label ~= label then s.Label = label end
			if s.Kind ~= kind then s:SetKind(kind) end
		end

		cta.DoClick = function(s)
			if s.Kind == "disabled" or s.Pending then return end
			local hours = self.RentHours
			local total = rentRate * hours
			UI.Confirm("Confirm Rental", nil, "Rent for " .. UI.Money(total), function()
				if not IsValid(self) or not IsValid(s) then return end
				self.PendingRentHours = hours
				self:BeginPending(s)
				net.Start("DupeMarket.Rent")
				net.WriteUInt(listingId, 32)
				net.WriteUInt(hours, 16)
				net.SendToServer()
			end, {
				heading = listing.name or "Unknown",
				rows = { { "Hours", hours .. "h" }, { "Total", UI.Money(total), UI.Colors.Green } },
				note = { "Money left after this", function() return UI.Money(math.max(0, UI.Balance() - total)) end },
			})
		end

		NoteText(function()
			return UI.Money(rentRate) .. " per hour, up to " .. maxH .. "h. You have " .. UI.Money(UI.Balance())
		end)
	elseif state == "owned" then
		local purchase = FindPurchase(listingId)
		info.Paint = function(s, w, h)
			local p = FindPurchase(listingId)
			if p and p.purchase_type == "rent" then
				UI.DrawKickerValue(0, 0, "Rented", TimeLeft((tonumber(p.expires_at) or 0) - os.time()), "DupeMarket.24", UI.Colors.Rent)
			else
				UI.DrawKickerValue(0, 0, "Owned", "Yours to keep", "DupeMarket.24", color_white)
			end
			if p then
				local spawns = tonumber(p.spawn_count) or 0
				UI.DrawKickerValue(w, 0, "Spawned", spawns == 1 and "1 time" or (spawns .. " times"), "DupeMarket.16", UI.Colors.TextPrimary, true)
			end
		end

		cta.Think = function(s)
			local p = FindPurchase(listingId)
			local label, kind
			if not p then
				label, kind = "Loading your copy", "disabled"
			elseif (DupeMarket.NextToolLoad or 0) > CurTime() then
				label, kind = "Ready in " .. math.ceil(DupeMarket.NextToolLoad - CurTime()) .. "s", "disabled"
			else
				label, kind = "Load to tool", "confirm"
			end
			if s.Label ~= label then s.Label = label end
			if s.Kind ~= kind then s:SetKind(kind) end
		end

		cta.DoClick = function(s)
			if s.Kind == "disabled" then return end
			local p = FindPurchase(listingId)
			if not p then return end
			if UI.LoadToTool(tonumber(p.id)) and IsValid(self) then self:Close() end
		end

		NoteText("Also in your dupe tool under Marketplace Dupes")
	elseif state == "own" then
		local status = listing.status or "approved"
		local label = tonumber(listing.delisted) == 1 and "Hidden from the market" or (status == "pending" and "Waiting for approval" or (status == "denied" and "Denied" or "Live on the market"))
		info.Paint = function(s, w, h)
			UI.DrawKickerValue(0, 0, "Your listing", label, "DupeMarket.20", color_white)
			UI.DrawKickerValue(w, 0, "Price", UI.Money(price), "DupeMarket.20", UI.Colors.Green, true)
		end
		if status ~= "denied" and listing.dupe_file ~= "pending" then
			cta.Think = function(s)
				local text, kind
				if (DupeMarket.NextToolLoad or 0) > CurTime() then
					text, kind = "Ready in " .. math.ceil(DupeMarket.NextToolLoad - CurTime()) .. "s", "disabled"
				else
					text, kind = "Load to tool", "confirm"
				end
				if s.Label ~= text then s.Label = text end
				if s.Kind ~= kind then s:SetKind(kind) end
			end
			cta.DoClick = function(s)
				if s.Kind == "disabled" then return end
				if UI.LoadToTool(listingId, true) and IsValid(self) then self:Close() end
			end
			NoteText("Edit, hide or replace it from My Shop")
		else
			cta:SetKind("secondary")
			cta.Label = "Manage in My Shop"
			cta.DoClick = function()
				if SwitchTab("DupeMarket.MyShop") and IsValid(self) then self:Close() end
			end
			NoteText("Edit, hide or replace the file from My Shop")
		end
	else
		info.Paint = function(s, w, h)
			UI.DrawKickerValue(0, 0, "Price", UI.Money(price), "DupeMarket.24", UI.Colors.SubMuted)
		end
		cta.Label = "No longer for sale"
		NoteText("The seller took this listing off the market")
	end
end

vgui.Register("DupeMarket.ShopDetail", PANEL, "XeninUI.Popup")

