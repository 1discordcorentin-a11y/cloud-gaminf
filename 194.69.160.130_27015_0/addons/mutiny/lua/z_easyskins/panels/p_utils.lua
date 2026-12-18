-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/panels/p_utils.lua
local Panel = FindMetaTable("Panel")
function Panel:GetBottomY()
	local x, y, w, h = self:GetBounds()
	return y + h
end

function CL_EASYSKINS.CreateLbl(x, y, txt, font, col, parent, hasBG)
	local lbl = vgui.Create("DLabel", parent)
	lbl:SetFont(font)
	lbl:SetContentAlignment(5)
	lbl:SetTextColor(col)
	lbl:SetText(txt)
	lbl.UpdateSize = function(self)
		self:SetSize(self:GetContentSize() + 10)
		self:SizeToContentsY()
		self:SetPos(x, y)
	end
	lbl:UpdateSize()

	if hasBG then
		lbl.Paint = function(self, w, h)
			surface.SetDrawColor(SH_EASYSKINS.COL.GREY_150)
			surface.DrawRect(0, 0, w, h)
		end
	end

	return lbl
end

function CL_EASYSKINS.CreateTextInput(x, y, w, h, defaultVal, font, col, parent)
	local textInput = vgui.Create("DTextEntry", parent)
	textInput:SetPos(x, y)
	textInput:SetSize(w, h)
	textInput:SetFont(font)
	textInput:SetTextColor(col)
	textInput:SetText(defaultVal)
	textInput:SetDrawBackground(false)
	textInput.m_colCursor = col
	textInput.m_colPlaceholder = col
	textInput.bgCol = SH_EASYSKINS.COL.GREY_150

	local oldPaint = textInput.Paint
	textInput.Paint = function(self, w, h)
		surface.SetDrawColor(self.bgCol)
		surface.DrawRect(0, 0, w, h)
		oldPaint(self, w, h)
	end

	return textInput
end

function CL_EASYSKINS.CreateMaterialIcon(x, y, size, iconTxt, iconImg, parent, doClickFunc, center)
	local imgElement = doClickFunc ~= nil and "DImageButton" or "DImage"

	local materialImgBtn = vgui.Create(imgElement, parent)
	materialImgBtn:SetSize(size, size)
	materialImgBtn:SetPos(x, y)

	local function SetIcon(icon)
		if icon == nil or #icon == 0 then return end

		if SH_EASYSKINS.EXTRAMATERIALS[icon] ~= nil then
			icon = SH_EASYSKINS.EXTRAMATERIALS[icon].icon
		end

		if SH_EASYSKINS.EXTRADEFAULTMATERIALS[icon] or !string.StartWith(icon, "z_easyskins") then
			materialImgBtn:SetImage(icon)

			if imgElement == "DImage" then return end

			materialImgBtn.Paint = function(self)
				if CL_EASYSKINS.ShopPreviewIsOpen() then
					self:SetImage("brick/brick_model")
				else
					if self:GetImage() ~= icon then
						self:SetImage(icon)
					end
				end
			end

			return
		end

		local iconIsAnimated = SH_EASYSKINS.IsMaterialAnimated(icon)
		local unlitMat

		if iconIsAnimated then
			unlitMat = CL_EASYSKINS.AnimatedVMTToUnlitGeneric(icon)
		else
			unlitMat = CL_EASYSKINS.VMTToUnlitGeneric(icon)
		end

		materialImgBtn.Paint = function(self, w, h)
			surface.SetDrawColor(color_white)
			surface.SetMaterial(unlitMat)
			surface.DrawTexturedRect(0, 0, w, h)
		end
	end

	materialImgBtn.SetIcon = function(self, icon)
		if !string.StartWith(icon, "z_easyskins/vgui") then
			SetIcon(icon)
		else
			materialImgBtn:SetImage(icon)
		end
	end

	if iconImg ~= nil then
		materialImgBtn:SetIcon(iconImg)
	end

	if doClickFunc ~= nil then
		materialImgBtn.DoClick = doClickFunc
	end

	local materialLbl = vgui.Create("DLabel", parent)
	materialLbl:SetFont("z_easyskins_material_lbl")
	materialLbl:SetText(iconTxt or "")
	materialLbl:SetTextColor(color_white)
	materialLbl:SetSize(size, 0)

	local oldSetColor = materialImgBtn.SetColor
	materialImgBtn.SetColor = function(self, col)
		oldSetColor(self, col)
		materialLbl:SetTextColor(col)
	end

	local function autoSizeLabel()
		local materialLblX = x
		if (doClickFunc ~= nil and !center) or (doClickFunc == nil and !center) then
			materialLbl:SizeToContentsY()
		else
			materialLbl:SizeToContents()
			materialLblX = x + size / 2 - materialLbl:GetWide() / 2
		end
		materialLbl:SetPos(materialLblX, y + materialImgBtn:GetTall())
	end
	autoSizeLabel()

	materialImgBtn.DoRemove = function(self)
		materialLbl:Remove()
		self:Remove()
	end

	materialImgBtn.UpdateMaterial = function(self, material)
		materialImgBtn:SetImage(material.path)
		materialLbl:SetText(material.name)
		autoSizeLabel()
	end

	materialImgBtn.materialLbl = materialLbl

	return materialImgBtn, materialLbl
end

function CL_EASYSKINS.CreateWeaponModelPnl(x, y, size, model, isViewModel, parent, canDrag, center)
	local modelPnl = vgui.Create("DModelPanel", parent)
	modelPnl:SetSize(size, size)
	modelPnl:SetPos(x, y)
	modelPnl:NoClipping(false)

	local modelLbl = vgui.Create("DLabel", parent)
	modelLbl:SetFont("z_easyskins_material_lbl")
	modelLbl:SetContentAlignment(5)
	modelLbl:SetTextColor(color_white)

	modelPnl.UpdateModel = function(self, model)
		if #model > 0 then
			modelPnl:SetModel(model)
			modelPnl.Entity:SetModelScale(2)
			modelPnl:SetDirectionalLight(BOX_TOP, color_white)
			modelPnl:SetDirectionalLight(BOX_FRONT, color_white)

			modelLbl:SetText(isViewModel and CL_EASYSKINS.Translate("viewmodel") or CL_EASYSKINS.Translate("worldmodel"))
			modelLbl:SetSize(modelLbl:GetContentSize() + 10)
			modelLbl:SizeToContentsY()
			modelLbl:SetPos(x + size / 2 - modelLbl:GetWide() / 2, y + size - modelLbl:GetTall() * 2)

			local mn, mx = modelPnl.Entity:GetRenderBounds()
			local modelSize = 0
			modelSize = math.max(modelSize, math.abs(mn.x) + math.abs(mx.x))
			modelSize = math.max(modelSize, math.abs(mn.y) + math.abs(mx.y))
			modelSize = math.max(modelSize, math.abs(mn.z) + math.abs(mx.z))

			if center then
				modelPnl:SetCamPos((mn:Distance(mx) * Vector(1, 1, 0)))
				modelPnl:SetLookAt(((mn + mx) / 2))
				local lookAng = ((modelPnl:GetLookAt() - modelPnl:GetCamPos())):Angle()
				modelPnl:SetLookAng(lookAng)
			else
				modelPnl:SetFOV(45)
				modelPnl:SetCamPos(Vector(modelSize, modelSize, modelSize))
				modelPnl:SetLookAt((mn + mx) * 0.5)
			end

			if isViewModel and canDrag then
				modelPnl.Entity:SetPos(Vector(modelSize / 4, modelSize / 4, 0))
			end
		else
			modelPnl:SetModel("")
			modelLbl:SetText("")
		end
	end

	modelPnl:UpdateModel(model)

	modelPnl.DragMousePress = function(self)
		self.mouseX, self.mouseY = gui.MousePos()
		self.pressed = true
	end

	modelPnl.DragMouseRelease = function(self)
		self.pressed = false
	end

	if canDrag then
		modelPnl.OnMouseWheeled = function(self, scrollDelta)
			scrollDelta = -scrollDelta / 2
			local modelScale = self.Entity:GetModelScale()
			self.Entity:SetModelScale(math.max(modelScale + scrollDelta, 1), 0)
		end
	end

	modelPnl.angles = Angle(0, 0, 0)
	modelPnl.LayoutEntity = function(self, ent)
		if canDrag and self.pressed then
			local mx, my = gui.MousePos()
			self.angles = self.angles - Angle((self.mouseY or my) - my, (self.mouseX or mx) - mx, 0)
			self.mouseX, self.mouseY = gui.MousePos()
			ent:SetAngles(self.angles)
		end
	end

	return modelPnl, modelLbl
end

function CL_EASYSKINS.HookWepPanelFilter(searchInput, wepPanels)
	searchInput.OnChange = function(self)
		local filter = string.Trim(self:GetText():lower())
		local prevWepPnl = nil

		for class, wepPanel in SortedPairs(wepPanels) do
			if #filter == 0 or string.find(wepPanel.wepInfo.name:lower(), filter, 1, true) ~= nil then
				if prevWepPnl ~= nil then
					wepPanel.prevWepPnlRef = prevWepPnl
				else
					wepPanel.prevWepPnlRef = nil
					wepPanel:SetPos(5, searchInput:GetBottomY() + 5)
				end
				wepPanel:SetVisible(true)
				prevWepPnl = wepPanel
				continue
			end
			wepPanel:Hide()
		end
	end
end

function CL_EASYSKINS.CenterInElement(panel, element)
	local _, y = panel:GetPos()
	panel:SetPos(element:GetWide() / 2 - panel:GetWide() / 2, y)
end

function CL_EASYSKINS.SkinScrollPanel(scrollP)
	local sbar = scrollP:GetVBar()
	local sbarCol = Color(0, 0, 0, 100)

	sbar:SetWide(4)
	sbar:SetHideButtons(true)

	function sbar:Paint(w, h)
		draw.RoundedBox(0, 0, 0, w, h, sbarCol)
	end

	function sbar.btnGrip:Paint(w, h)
		draw.RoundedBox(0, 0, 0, w, h, color_white)
	end
end

