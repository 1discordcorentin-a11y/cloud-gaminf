-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/preview_viewer.lua
local PANEL = {}
local UI = DupeMarket.UI

function PANEL:Init()
	self:SetSize(ScrW(), ScrH())
	self:MakePopup()
	self:SetTitle("Dupe Preview")

	self:SetBackgroundWidth(math.min(ScrW() * 0.7, UI.Scale(900)))
	self:SetBackgroundHeight(math.min(ScrH() * 0.75, UI.Scale(650)))

	DupeMarket.OpenPopups = (DupeMarket.OpenPopups or 0) + 1
	DupeMarket.ViewerOpen = true

	self.Models = {}
	self.CamAngle = Angle(25, 220, 0)
	self.CamDist = 500
	self.CamCenter = Vector(0, 0, 0)
	self.Dragging = false
	self.Panning = false
	self.LastMouseX = 0
	self.LastMouseY = 0
	self.ExtraEnts = {}
end

function PANEL:SetModels(models)
	self.Models = models or {}
	self:BuildScene()
end

function PANEL:ApplyVisuals(ent, data)
	if not IsValid(ent) then return end

	if data.clr then
		ent.DupeClr = data.clr
	end

	if data.skin then
		ent:SetSkin(data.skin)
	end

	if data.mat and data.mat ~= "" then
		ent:SetMaterial(data.mat)
	end

	if data.bg then
		for bgId, bgVal in pairs(data.bg) do
			ent:SetBodygroup(tonumber(bgId) or 0, tonumber(bgVal) or 0)
		end
	end

	if data.scale and data.scale ~= 1 then
		local mat = Matrix()
		mat:Scale(Vector(data.scale, data.scale, data.scale))
		ent:EnableMatrix("RenderMultiply", mat)
	end
end

function PANEL:BuildScene()
	for _, ent in ipairs(self.ExtraEnts) do
		if IsValid(ent) then ent:Remove() end
	end
	self.ExtraEnts = {}
	self.SceneBuilt = false
	self.Truncated = false

	if IsValid(self.RenderPanel) then
		self.RenderPanel:Remove()
		self.RenderPanel = nil
	end

	if #self.Models == 0 then return end

	local renderPanel = self.background:Add("DPanel")
	renderPanel:Dock(FILL)
	renderPanel:DockMargin(UI.Scale(8), UI.Scale(4), UI.Scale(8), UI.Scale(8))
	self.RenderPanel = renderPanel

	local allEnts = {}

	for _, data in ipairs(self.Models) do
		if #self.ExtraEnts >= 200 then
			self.Truncated = true
			break
		end
		if not data.mdl or data.mdl == "" then continue end

		local ent = ClientsideModel(data.mdl, RENDERGROUP_OPAQUE)
		if not IsValid(ent) then continue end

		local dp, da = data.pos or {}, data.ang or {}
		ent:SetNoDraw(true)
		ent:SetPos(Vector(dp[1] or 0, dp[2] or 0, dp[3] or 0))
		ent:SetAngles(Angle(da[1] or 0, da[2] or 0, da[3] or 0))

		self:ApplyVisuals(ent, data)

		table.insert(self.ExtraEnts, ent)
		table.insert(allEnts, ent)
	end

	if #allEnts == 0 then return end

	local mins = Vector(math.huge, math.huge, math.huge)
	local maxs = Vector(-math.huge, -math.huge, -math.huge)
	for _, ent in ipairs(allEnts) do
		if not IsValid(ent) then continue end
		local emn, emx = ent:GetRenderBounds()
		local pos = ent:GetPos()
		mins.x = math.min(mins.x, emn.x + pos.x)
		mins.y = math.min(mins.y, emn.y + pos.y)
		mins.z = math.min(mins.z, emn.z + pos.z)
		maxs.x = math.max(maxs.x, emx.x + pos.x)
		maxs.y = math.max(maxs.y, emx.y + pos.y)
		maxs.z = math.max(maxs.z, emx.z + pos.z)
	end

	self.CamCenter = (mins + maxs) / 2
	self.CamDist = (maxs - mins):Length() * 0.8
	self.SceneBuilt = true

	local viewer = self
	renderPanel.Paint = function(pnl, w, h)
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, UI.Colors.Well)

		if not viewer.SceneBuilt then return end

		local x, y = pnl:LocalToScreen(0, 0)

		local dir = viewer.CamAngle:Forward()
		local camPos = viewer.CamCenter - dir * viewer.CamDist

		cam.Start3D(camPos, viewer.CamAngle, 70, x, y, w, h)
			render.SuppressEngineLighting(true)
			render.SetLightingOrigin(viewer.CamCenter)
			render.ResetModelLighting(0.3, 0.3, 0.3)
			render.SetModelLighting(BOX_TOP, 0.9, 0.9, 1.0)
			render.SetModelLighting(BOX_FRONT, 0.6, 0.6, 0.7)
			render.SetModelLighting(BOX_RIGHT, 0.5, 0.5, 0.6)
			render.SetModelLighting(BOX_LEFT, 0.4, 0.4, 0.5)
			render.SetModelLighting(BOX_BACK, 0.3, 0.3, 0.4)
			render.SetModelLighting(BOX_BOTTOM, 0.2, 0.2, 0.25)

			for _, ent in ipairs(viewer.ExtraEnts) do
				if IsValid(ent) then
					if ent.DupeClr then
						local c = ent.DupeClr
						render.SetColorModulation((c[1] or 255) / 255, (c[2] or 255) / 255, (c[3] or 255) / 255)
						render.SetBlend((c[4] or 255) / 255)
					end
					ent:SetupBones()
					ent:DrawModel()
					render.SetColorModulation(1, 1, 1)
					render.SetBlend(1)
				end
			end

			render.SuppressEngineLighting(false)
		cam.End3D()

		local hintParts = {"LMB: Orbit", "RMB: Pan", "Scroll: Zoom"}
		local hintWide = UI.MetaWide(hintParts, "DupeMarket.14")
		UI.Meta(w / 2 - hintWide / 2, h - UI.Scale(16), hintParts, "DupeMarket.14", UI.Colors.Muted)

		if viewer.Truncated then
			draw.SimpleText("Showing 200 of " .. #viewer.Models .. " models", "DupeMarket.14", w / 2, UI.Scale(14), UI.Colors.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	renderPanel.OnMousePressed = function(pnl, mc)
		if mc == MOUSE_LEFT then
			viewer.Dragging = true
		elseif mc == MOUSE_RIGHT then
			viewer.Panning = true
		end
		viewer.LastMouseX = gui.MouseX()
		viewer.LastMouseY = gui.MouseY()
		pnl:MouseCapture(true)
	end

	renderPanel.OnMouseReleased = function(pnl, mc)
		if mc == MOUSE_LEFT then
			viewer.Dragging = false
		elseif mc == MOUSE_RIGHT then
			viewer.Panning = false
		end
		if not viewer.Dragging and not viewer.Panning then
			pnl:MouseCapture(false)
		end
	end

	renderPanel.OnMouseWheeled = function(pnl, delta)
		viewer.CamDist = math.Clamp(viewer.CamDist - delta * viewer.CamDist * 0.1, 10, 50000)
	end

	renderPanel.Think = function(pnl)
		local mx, my = gui.MouseX(), gui.MouseY()
		local dx = mx - viewer.LastMouseX
		local dy = my - viewer.LastMouseY
		viewer.LastMouseX = mx
		viewer.LastMouseY = my

		if viewer.Dragging then
			viewer.CamAngle.y = viewer.CamAngle.y - dx * 0.3
			viewer.CamAngle.p = math.Clamp(viewer.CamAngle.p + dy * 0.3, -89, 89)
		end

		if viewer.Panning then
			local right = viewer.CamAngle:Right()
			local up = viewer.CamAngle:Up()
			local panSpeed = viewer.CamDist * 0.001
			viewer.CamCenter = viewer.CamCenter + right * dx * panSpeed - up * dy * panSpeed
		end
	end
end

function PANEL:Paint(w, h)
	if self.BaseClass and self.BaseClass.Paint then
		self.BaseClass.Paint(self, w, h)
	end
	if not IsValid(self.background) then return end
	local bx, by = self.background:GetPos()
	local bw, bh = self.background:GetSize()
	XeninUI:MaskInverse(function()
		XeninUI:DrawRoundedBox(UI.R.Card, bx, by, bw, bh, color_white)
	end, function()
		surface.SetDrawColor(8, 8, 11, 200)
		surface.DrawRect(0, 0, w, h)
	end)
end

function PANEL:OnRemove()
	for _, ent in ipairs(self.ExtraEnts) do
		if IsValid(ent) then ent:Remove() end
	end
	self.ExtraEnts = {}

	DupeMarket.OpenPopups = math.max(0, (DupeMarket.OpenPopups or 0) - 1)
	DupeMarket.ViewerOpen = false
end

vgui.Register("DupeMarket.PreviewViewer", PANEL, "XeninUI.Popup")

