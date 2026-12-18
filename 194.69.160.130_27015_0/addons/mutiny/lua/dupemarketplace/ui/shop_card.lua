-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/shop_card.lua
local PANEL = {}
local UI = DupeMarket.UI

local COL_NOPREVIEW = Color(90, 90, 90)

local MAX_CARD_MODELS = 40

DupeMarket.CardAspect = 1.08

local function PanelOnScreen(pnl)
	local x, y = pnl:LocalToScreen(0, 0)
	local x2, y2 = x + pnl:GetWide(), y + pnl:GetTall()
	if x >= ScrW() or y >= ScrH() or x2 <= 0 or y2 <= 0 then return false end

	local parent = pnl:GetParent()
	local depth = 0
	while IsValid(parent) and depth < 5 do
		local pw, ph = parent:GetSize()
		if pw > 0 and ph > 0 then
			local px, py = parent:LocalToScreen(0, 0)
			if x >= px + pw or y >= py + ph or x2 <= px or y2 <= py then return false end
		end
		parent = parent:GetParent()
		depth = depth + 1
	end
	return true
end

local function TakeBuildSlot()
	local fn = FrameNumber()
	if DupeMarket.CardBuildFrame ~= fn then
		DupeMarket.CardBuildFrame = fn
		DupeMarket.CardBuildCount = 0
	end
	if DupeMarket.CardBuildCount >= 2 then return false end
	DupeMarket.CardBuildCount = DupeMarket.CardBuildCount + 1
	return true
end

function PANEL:Init()
	self.Listing = {}
	self.ParsedModels = nil

	self:SetCursor("hand")

	self.ModelArea = self:Add("DPanel")
	self.ModelArea:SetMouseInputEnabled(false)
	self.ModelArea.Paint = function(pnl, w, h)
		XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, UI.Colors.Stage)
	end

	self.SellerBtn = self:Add("DButton")
	self.SellerBtn:SetText("")
	self.SellerBtn:SetCursor("hand")
	self.SellerBtn.Paint = function(pnl, w, h)
		local hover = UI.UpdateHover(pnl)
		local seller = self.DispSeller or "Unknown"
		if pnl.FitSrc ~= seller or pnl.FitW ~= w then
			pnl.FitSrc = seller
			pnl.FitW = w
			pnl.FitLabel = UI.FitText(seller, "DupeMarket.14", w)
		end
		draw.SimpleText(pnl.FitLabel, "DupeMarket.14", 0, h / 2, hover > 0.5 and color_white or UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	self.SellerBtn.DoClick = function()
		if not self.Listing.seller_steamid then return end
		if IsValid(DupeMarket.Frame) and IsValid(DupeMarket.Frame.sidebar) then
			local sb = DupeMarket.Frame.sidebar
			for i, v in ipairs(sb.Sidebar) do
				if v.PanelClass == "DupeMarket.BrowseAll" then
					if IsValid(DupeMarket.BrowseAllPanel) then
						DupeMarket.BrowseAllPanel:ApplyFilters({
							seller_steamid = self.Listing.seller_steamid,
							seller_name = self.Listing.seller_name,
						})
					end
					sb:SetActive(i)
					return
				end
			end
		end
	end
end

function PANEL:ApplyVisuals(ent, data)
	if not IsValid(ent) then return end
	if data.clr then
		ent.DupeClr = data.clr
	end
	if data.skin then ent:SetSkin(data.skin) end
	if data.mat and data.mat ~= "" then ent:SetMaterial(data.mat) end
	if data.bg then
		for bgId, bgVal in pairs(data.bg) do ent:SetBodygroup(tonumber(bgId) or 0, tonumber(bgVal) or 0) end
	end
	if data.scale and data.scale ~= 1 then
		local mat = Matrix()
		mat:Scale(Vector(data.scale, data.scale, data.scale))
		ent:EnableMatrix("RenderMultiply", mat)
	end
end

function PANEL:BuildModelPreview()
	if self.ModelPanelCreated then return end
	self.ModelPanelCreated = true

	local raw = self.Listing.thumbnail_models
	local models
	if isstring(raw) then
		models = util.JSONToTable(raw) or {}
	else
		models = raw or {}
	end
	self.ParsedModels = models

	local firstIdx
	for i, m in ipairs(models) do
		if m.mdl and m.mdl ~= "" then
			firstIdx = i
			break
		end
	end
	if not firstIdx then
		self.ParsedModels = {}
		return
	end

	local mdlPanel = vgui.Create("DModelPanel", self.ModelArea)
	mdlPanel:Dock(FILL)
	mdlPanel:SetModel(models[firstIdx].mdl)
	mdlPanel:SetFOV(55)

	if not IsValid(mdlPanel.Entity) then
		mdlPanel:Remove()
		self.ParsedModels = {}
		return
	end

	self:ApplyVisuals(mdlPanel.Entity, models[firstIdx])

	local fp, fa = models[firstIdx].pos or {}, models[firstIdx].ang or {}
	mdlPanel.Entity:SetPos(Vector(fp[1] or 0, fp[2] or 0, fp[3] or 0))
	mdlPanel.Entity:SetAngles(Angle(fa[1] or 0, fa[2] or 0, fa[3] or 0))

	local allEnts = {}
	table.insert(allEnts, mdlPanel.Entity)

	for i = 1, #models do
		if i == firstIdx then continue end
		if #allEnts >= MAX_CARD_MODELS then break end
		local m = models[i]
		if not m.mdl or m.mdl == "" then continue end

		local csModel = ClientsideModel(m.mdl, RENDERGROUP_OPAQUE)
		if not IsValid(csModel) then continue end

		local mp, ma = m.pos or {}, m.ang or {}
		csModel:SetNoDraw(true)
		csModel:SetPos(Vector(mp[1] or 0, mp[2] or 0, mp[3] or 0))
		csModel:SetAngles(Angle(ma[1] or 0, ma[2] or 0, ma[3] or 0))
		self:ApplyVisuals(csModel, m)

		table.insert(allEnts, csModel)
	end

	local mins, maxs = Vector(math.huge, math.huge, math.huge), Vector(-math.huge, -math.huge, -math.huge)
	for _, ent in ipairs(allEnts) do
		if not IsValid(ent) then continue end
		local emn, emx = ent:GetRenderBounds()
		local pos = ent:GetPos()
		emn = emn + pos
		emx = emx + pos
		mins.x = math.min(mins.x, emn.x)
		mins.y = math.min(mins.y, emn.y)
		mins.z = math.min(mins.z, emn.z)
		maxs.x = math.max(maxs.x, emx.x)
		maxs.y = math.max(maxs.y, emx.y)
		maxs.z = math.max(maxs.z, emx.z)
	end

	local center = (mins + maxs) / 2
	local size = (maxs - mins):Length()
	local camDist = size * 0.9

	mdlPanel.FarZ = math.max(4096, math.ceil(size * 4))
	mdlPanel:SetCamPos(center + Vector(camDist * 0.55, camDist * 0.55, camDist * 0.35))
	mdlPanel:SetLookAt(center)
	mdlPanel.LayoutEntity = function() end

	local extraEnts = {}
	for i = 2, #allEnts do
		table.insert(extraEnts, allEnts[i])
	end

	local mainEnt = mdlPanel.Entity
	local oldPaint = mdlPanel.Paint
	mdlPanel.Paint = function(s, w, h)
		if (DupeMarket.OpenPopups or 0) > 0 then return end
		if IsValid(mainEnt) and mainEnt.DupeClr then
			local c = mainEnt.DupeClr
			render.SetColorModulation((c[1] or 255) / 255, (c[2] or 255) / 255, (c[3] or 255) / 255)
			render.SetBlend((c[4] or 255) / 255)
		end
		oldPaint(s, w, h)
		render.SetColorModulation(1, 1, 1)
		render.SetBlend(1)
	end

	mdlPanel.PostDrawModel = function(s, ent)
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

	mdlPanel.OnRemove = function(s)
		for _, extra in ipairs(extraEnts) do
			if IsValid(extra) then extra:Remove() end
		end
	end

	self.DModelPanel = mdlPanel
	self.ExtraModels = extraEnts
end

function PANEL:SetListing(listing)
	self.Listing = listing
	self.ModelPanelCreated = false
	self.ParsedModels = nil
	self.FitW = nil

	self.DispName = tostring(listing.name or "Unknown")

	self.DispPrice = UI.Money(tonumber(listing.price) or 0)

	local rentRate = tonumber(listing.rent_hourly_rate) or 0
	if rentRate > 0 then
		self.DispRent = UI.Money(rentRate) .. "/hr"
	else
		self.DispRent = nil
	end

	self.StarCount = math.floor((tonumber(listing.avg_rating) or 0) + 0.5)
	self.ReviewCount = tonumber(listing.review_count) or 0
	self.DispReviewCount = tostring(self.ReviewCount)

	self.DispProps = tostring(listing.entity_count or 0) .. " props"

	self.DispSeller = tostring(listing.seller_name or "Unknown")

	self:InvalidateLayout()
end

function PANEL:OnMousePressed(mc)
	if mc ~= MOUSE_LEFT then return end
	local mx, my = input.GetCursorPos()
	self.PressX, self.PressY = mx, my
	local canvas = self:GetParent()
	local row = IsValid(canvas) and canvas:GetParent() or nil
	if IsValid(row) and isfunction(row.StartDrag) then
		row:StartDrag(self)
	end
end

function PANEL:OnMouseReleased(mc)
	if mc ~= MOUSE_LEFT then return end
	self:DoOpen()
end

function PANEL:DoOpen()
	if not self.PressX then return end
	local mx, my = input.GetCursorPos()
	local moved = math.max(math.abs(mx - self.PressX), math.abs(my - self.PressY))
	self.PressX, self.PressY = nil, nil
	if moved >= 5 then return end
	local detail = vgui.Create("DupeMarket.ShopDetail")
	detail:SetListingId(tonumber(self.Listing.id))
end

function PANEL:Think()
	local onScreen = PanelOnScreen(self)

	if IsValid(self.DModelPanel) and self.DModelPanel:IsVisible() ~= onScreen then
		self.DModelPanel:SetVisible(onScreen)
	end

	if self.ModelPanelCreated or not onScreen then return end
	if not TakeBuildSlot() then return end
	self:BuildModelPreview()
end

function PANEL:OnRemove()
	if self.ExtraModels then
		for _, ent in ipairs(self.ExtraModels) do
			if IsValid(ent) then ent:Remove() end
		end
	end
end

function PANEL:Paint(w, h)
	UI.PaintCard(w, h, UI.R.Card, UI.UpdateHover(self))
end

function PANEL:PaintOver(w, h)
	if not self.DispName then return end
	local pad = UI.Scale(10)
	local infoY = h * 0.58 + UI.Scale(8)

	if self.FitW ~= w then
		self.FitW = w
		self.NameFit = UI.FitText(self.DispName, "DupeMarket.16", w - pad * 2)
		local rentW = 0
		if self.DispRent then
			surface.SetFont("DupeMarket.14")
			rentW = surface.GetTextSize(self.DispRent) + UI.Scale(8)
		end
		self.PriceFit = UI.FitText(self.DispPrice, "DupeMarket.16", w - pad * 2 - rentW)
	end

	draw.SimpleText(self.NameFit, "DupeMarket.16", pad, infoY, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	draw.SimpleText(self.PriceFit, "DupeMarket.16", pad, infoY + UI.Scale(20), UI.Colors.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	if self.DispRent then
		draw.SimpleText(self.DispRent, "DupeMarket.14", w - pad, infoY + UI.Scale(22), UI.Colors.TextSecondary, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
	end

	if self.ReviewCount > 0 then
		local starsW = UI.DrawStars(pad, h - UI.Scale(18), UI.Scale(12), self.StarCount)
		draw.SimpleText(self.DispReviewCount, "DupeMarket.14", pad + starsW + UI.Scale(6), h - UI.Scale(12), UI.Colors.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	draw.SimpleText(self.DispProps, "DupeMarket.14", w - pad, h - UI.Scale(12), UI.Colors.SubMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	if self.ParsedModels and #self.ParsedModels == 0 then
		draw.SimpleText("No preview", "DupeMarket.14", w / 2, h * 0.58 / 2 + UI.Scale(4), COL_NOPREVIEW, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

function PANEL:PerformLayout(w, h)
	local previewH = math.floor(h * 0.58)
	local inset = UI.Scale(8)
	self.ModelArea:SetPos(inset, inset)
	self.ModelArea:SetSize(w - inset * 2, previewH - inset)
	if IsValid(self.SellerBtn) then
		surface.SetFont("DupeMarket.14")
		local tw = surface.GetTextSize(self.DispSeller or "Unknown")
		self.SellerBtn:SetPos(UI.Scale(10), h - UI.Scale(40))
		self.SellerBtn:SetSize(math.min(w - UI.Scale(20), tw + UI.Scale(4)), UI.Scale(18))
	end
end

vgui.Register("DupeMarket.ShopCard", PANEL)

