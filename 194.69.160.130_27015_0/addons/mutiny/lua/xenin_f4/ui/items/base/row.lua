-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/items/base/row.lua

local PlyMeta = FindMetaTable("Player")
local PlyGetUserGroup = PlyMeta.GetUserGroup
local LocalPlayer = LocalPlayer

local S = MutinyUI.M

local PANEL = {}

local matStar = Material("xenin/f4/star.png", "smooth")
local matStarHollow = Material("xenin/f4/star_hollow.png", "smooth")
local matKeyboard = Material("icon16/keyboard.png", "smooth")
local matKeyboardHollow = Material("icon16/keyboard_delete.png", "smooth")

local COLOR_ROW_BG = Color(50, 50, 50)
local COLOR_NAME = Color(231, 231, 235)
local COLOR_SALARY = Color(182, 182, 182)
local COLOR_LEVEL_ARC = Color(224, 224, 224)

local EMPTY_FUNC = function() end

function PANEL:Init()
	self:SetText("")

	if (!F4Menu.Config.HideModels) then
		if F4Menu.Config.RealtimeModels then
			self.ModelPanel = self:Add("DModelPanel")
			self.ModelPanel:SetMouseInputEnabled(false)
			self.ModelPanel.LayoutEntity = function() end
			local basePaint = baseclass.Get("DModelPanel").Paint
			self.ModelPanel.Paint = function(pnl, w, h)
				MutinyUI.DrawCircle(h / 2, h / 2, h / 2, XeninUI.Theme.Navbar)

				MutinyUI.CircleMask(h / 2, h / 2, h / 2, function()
					local oldClearDepth = render.ClearDepth
					render.ClearDepth = EMPTY_FUNC
					basePaint(pnl, w, h)
					render.ClearDepth = oldClearDepth
				end)
			end
		else
			self.ModelPanel = self:Add("SpawnIcon")
			self.ModelPanel:SetMouseInputEnabled(false)
		end
	end

	self.Star = self:Add("DButton")
	self.Star:SetText("")
	self.Star.Overlay = 0
	self.Star.State = false
	self.Star.Paint = function(pnl, w, h)
		surface.SetDrawColor(XeninUI.Theme.Accent)
		surface.SetMaterial(matStarHollow)
		local size = h / 2
		local x = w / 2 - size / 2
		local y = h / 2 - size / 2
		surface.DrawTexturedRect(x, y, size, size)

		MutinyUI.CircleMask(h / 2, h / 2, (h / 3.8) * pnl.Overlay, function()
			surface.SetDrawColor(XeninUI.Theme.Accent)
			surface.SetMaterial(matStar)
			local size = h / 2
			local x = w / 2 - size / 2
			local y = h / 2 - size / 2
			surface.DrawTexturedRect(x, y, size, size)
		end)
	end
	self.Star.DoClick = function(pnl)
		pnl.State = !pnl.State

		pnl:EndAnimations()

		pnl:Lerp("Overlay", pnl.State and 1 or 0, 0.3, function()
			if pnl.State then
				F4Menu:SaveFavourite(self.Data.identifier, self.Data.name)

				local copy = table.Copy(self.Data)
				copy.deleteOnFavouriteRemove = true
				hook.Run("F4Menu.Items.FavouriteAdded." .. self.Data.identifier, copy)
			else
				F4Menu:RemoveFavourite(self.Data.identifier, self.Data.name)

				if self.Data.deleteOnFavouriteRemove then
					local cat = self:GetParent():GetParent()
					local height, children = cat:CalculateHeight(-1)

					if (children == 0) then
						cat:Expand(false)
						self:Remove()
					else
						self.Alpha = 255
						self:LerpAlpha(0, 0.3)
						cat.Top:Lerp("NextHeight", height, 0.3, function()
							self:Remove()
						end)
						cat:InvalidateLayout(true)
					end
				end
			end
		end)

		if (!pnl.State) then
			hook.Run("F4Menu.Items.FavouriteRemoved." .. self.Data.identifier, self.Data.name)
		end
	end

	self.IsDonator = self:Add("DPanel")
	self.IsDonator:SetMouseInputEnabled(false)
	self.IsDonator:SetVisible(false)
	self.IsDonator.Paint = function(pnl, w, h)
		local size = h / 2
		local x = w / 2 - size / 2
		local y = h / 2 - size / 2

		XeninUI:DrawIcon(x, y, size * 1.1, size, pnl)
	end

	self.Level = self:Add("DPanel")
	self.Level:SetMouseInputEnabled(false)
	self.Level:SetVisible(false)
	local lvl = F4Menu.Levels:getActive()
	self.Level.Paint = function(pnl, w, h)
		local size = (h / 2) - S(10)
		local level = self.Data.level or 0
		local frac = math.Clamp(((lvl and lvl:getLevel()) or 0) / level, 0, 1)
		local str = self.LevelStr
		local cx = w - S(16) - size / 2 - S(8)

		MutinyUI.DrawRing(cx, h / 2, size, size * 0.2, XeninUI.Theme.Background)

		MutinyUI.DrawArc(cx, h / 2, size, size * 0.2, 0, frac * 360, COLOR_LEVEL_ARC)

		XeninUI:DrawShadowText(str, "F4Menu.Jobs.Row.Level", cx, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, S(1), 125)
	end

	XeninUI:AddRippleClickEffect(self)
end

function PANEL:PerformLayout(w, h)
	if IsValid(self.ModelPanel) then
		self.ModelPanel:SetPos(S(12), S(8))
		self.ModelPanel:SetSize(h - S(16), h - S(16))
	end

	self.Level:SetSize(h, h)
	self.Level:AlignRight(h - S(10))
	self.Level:CenterVertical()

	if IsValid(self.Keybind) then
		self.Keybind:SetSize(h * 0.66, h * 0.66)
		self.Keybind:AlignRight(h + (self.Level:IsVisible() and (self.Level:GetWide() - S(16)) or -(self.Limit and 0 or (h - S(8)))) + h * 0.66 + S(4))
		self.Keybind:CenterVertical()
	end

	self.Star:SetSize(h * 0.66, h * 0.66)
	self.Star:AlignRight(h + (self.Level:IsVisible() and (self.Level:GetWide() - S(16)) or -(self.Limit and 0 or (h - S(8)))))
	self.Star:CenterVertical()

	self.IsDonator:SetSize(h, h)
	self.IsDonator:CenterVertical()
	if IsValid(self.Keybind) and self.Keybind:IsVisible() then
		local x = self.Keybind:GetPos()
		self.IsDonator:AlignLeft(x - self.Keybind:GetWide() - S(16))
	elseif self.Star:IsVisible() then
		local x = self.Star:GetPos()
		self.IsDonator:AlignLeft(x - self.Star:GetWide() - S(16))
	else
		local x = self.Level:GetPos()
		self.IsDonator:AlignLeft(x - self.Level:GetWide() - S(16))
	end
end

function PANEL:HandleData(data, index)
	local ply = LocalPlayer()
	local model = data.model
	if (!F4Menu.Config.HideModels) then
		if F4Menu.Config.RealtimeModels then
			self.ModelPanel:SetModel(model)
			if IsValid(self.ModelPanel.Entity) then
				local mn, mx = self.ModelPanel.Entity:GetRenderBounds()
				local size = 0
				size = math.max(size, math.abs(mn.x) + math.abs(mx.x))
				size = math.max(size, math.abs(mn.y) + math.abs(mx.y))
				size = math.max(size, math.abs(mn.z) + math.abs(mx.z))
				self.ModelPanel:SetFOV(45)
				self.ModelPanel:SetCamPos(Vector(size, size, size))
				self.ModelPanel:SetLookAt((mn + mx) * 0.5)

				if (SH_EASYSKINS and F4Menu.Config.EasySkins) then
					local skinTbl = SH_EASYSKINS.GetEnabledPurchasedSkinByClass(ply, data.ent)

					if skinTbl then
						local skin = SH_EASYSKINS.GetSkin(skinTbl.skinID)

						if skin then
							SH_EASYSKINS.ApplySkinToModel(self.ModelPanel.Entity, skin.material.path)
						end
					end
				end
			end
		else
			self.ModelPanel:SetModel(model)
			self.ModelPanel.Icon.PaintOver = function(pnl, w, h)
				F4Menu:PaintIconCircle(w, h)
			end
		end
	end

	self.Name = data.name
	local price = 0
	if (data.identifier == "weapons") then
		price = data.pricesep or data.price
	else
		price = data.price or data.pricesep
	end
	price = tonumber(price)
	if isfunction(data.getPrice) then
		price = tonumber(data.getPrice(ply, price)) or price or 0
	end

	self.Price = price
	self.PriceStr = DarkRP.formatMoney(price)
	self.Limit = data.getMax and data.getMax(ply, data.max) or data.max
	if data.removeMax then
		self.Limit = nil
	end
	self.CachedAmount = nil
	self.Data = data
	if data.favourite then
		self.Star.State = true
		self.Star.Overlay = 1
	end

	if F4Menu.Config.ShowKeybindButton and F4Menu.Config.KeybindableItems and F4Menu.Config.KeybindableItems[data.identifier] then
		self.Keybind = self:Add("DButton")
		self.Keybind:SetText("")
		self.Keybind:SetTooltip(false)
		self.Keybind.Overlay = 0
		self.Keybind.State = false
		self.Keybind.Paint = function(pnl, w, h)

			local col = self.BoundKey and XeninUI.Theme.Green or XeninUI.Theme.Purple
			surface.SetDrawColor(col)
			surface.SetMaterial(matKeyboardHollow)
			local size = h / 2
			local x = w / 2 - size / 2
			local y = h / 2 - size / 2
			surface.DrawTexturedRect(x, y, size, size)

			if self.BoundKey then
				MutinyUI.CircleMask(h / 2, h / 2, (h / 3.8) * pnl.Overlay, function()
					surface.SetDrawColor(col)
					surface.SetMaterial(matKeyboard)
					surface.DrawTexturedRect(x, y, size, size)
				end)
			end
		end
		self.Keybind.OnCursorEntered = function(pnl)
			if self.BoundKey then
				pnl:SetTooltip("Bound to: " .. input.GetKeyName(self.BoundKey))
			else
				pnl:SetTooltip("Click to set keybind")
			end
		end
		self.Keybind.DoClick = function(pnl)
			if not self.Data then return end
			local popup = vgui.Create("F4Menu.KeybindPopup")
			popup:SetItem(self.Data.name, self.Data.identifier)
			popup.OnConfirm = function(key)
				if not self.Data then return end
				if key then
					local itemId = self.Data.identifier .. ":" .. self.Data.name
					F4Menu.KeybindManager:SetBind(itemId, key)
					self.BoundKey = key
					pnl.State = true
					pnl:Lerp("Overlay", 1, 0.3)
				else

					local itemId = self.Data.identifier .. ":" .. self.Data.name
					F4Menu.KeybindManager:RemoveBind(itemId)
					self.BoundKey = nil
					pnl.State = false
					pnl:Lerp("Overlay", 0, 0.3)
				end
			end
		end

		local itemId = data.identifier .. ":" .. data.name
		self.BoundKey = F4Menu.KeybindManager:GetBind(itemId)
		if self.BoundKey then
			self.Keybind.State = true
			self.Keybind.Overlay = 1
		end
	end

	self.IsDonator:SetVisible(data.ranks)
	self.Level:SetVisible(isnumber(data.level) and F4Menu.Config.ItemsLevelIndicatorEnabled)
	self.LevelStr = "Lvl. " .. (data.level or 0)
	XeninUI:DownloadIcon(self.IsDonator, data.ranksIcon or {
		{
		id = "eozBUir" },
		{
			id = "aQK4lU",
			url = "https://i.hizliresim.com",
			type = "png"
		}
	})
	self.Donator = data.ranks and data.ranks[PlyGetUserGroup(ply)]

	hook.Add("F4Menu.Items.FavouriteRemoved." .. data.identifier, self.Star, function(pnl, name)
		if (self.Data.name == name) then
			self.Star:EndAnimations()
			self.Star.State = false
			self.Star:Lerp("Overlay", 0, 0.3)

			if self.Data.deleteOnFavouriteRemove then
				local cat = self:GetParent():GetParent()
				local height, children = cat:CalculateHeight(-1)

				if (children == 0) then
					cat:Expand(false)
					self:Remove()
				else
					self.Alpha = 255
					self:LerpAlpha(0, 0.3)
					cat.Top:Lerp("NextHeight", height, 0.3, function()
						self:Remove()
					end)
					cat:InvalidateLayout(true)
				end
			end
		end
	end)
	hook.Add("F4Menu.Items.FavouriteAdded." .. data.identifier, self.Star, function(pnl, data)
		if (data.name != self.Data.name) then return end

		pnl:Lerp("Overlay", 1, 0.3)
		pnl.State = true
	end)
end

function PANEL:Paint(w, h)
	XeninUI:DrawRoundedBox(6, 0, 0, w - 0, h, COLOR_ROW_BG)

	local x = IsValid(self.ModelPanel) and (self.ModelPanel.x + self.ModelPanel:GetWide() + self.ModelPanel.x) or S(16)

	XeninUI:DrawShadowText(self.Name, "F4Menu.Jobs.Row.Name", x, h / 2, COLOR_NAME, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM, S(1), 150)
	XeninUI:DrawShadowText(self.PriceStr, "F4Menu.Jobs.Row.Salary", x, h / 2, COLOR_SALARY, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, S(1), 150)

	local limit = self.Limit
	if limit then
		local frac = 0
		local str = ""
		if (limit == 0) then
			frac = 0
			str = "∞"
		else
			local amount = LocalPlayer():getCustomEntity(self.Data)

			frac = math.Clamp(amount / limit, 0, 1)

			if (self.CachedAmount != amount) then
				self.CachedAmount = amount
				self.CachedLimitStr = amount .. "/" .. limit
			end

			str = self.CachedLimitStr
		end

		local size = h / 2 - S(10)
		local cx = w - S(16) - size / 2 - S(8)
		MutinyUI.DrawRing(cx, h / 2, size, size * 0.2, XeninUI.Theme.Background)

		MutinyUI.DrawArc(cx, h / 2, size, size * 0.2, 0, frac * 360, XeninUI.Theme.Green)

		XeninUI:DrawShadowText(str, "F4Menu.Jobs.Row.Limit", cx, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, S(1), 125)
	end
end

function PANEL:DoClick()
	local name = self.Data.identifier

	if (name == "entities") then
		RunConsoleCommand("darkrp", self.Data.cmd)
	elseif (name == "weapons") then
		RunConsoleCommand("darkrp", "buy", self.Data.name)
	elseif (name == "shipments") then
		RunConsoleCommand("darkrp", "buyshipment", self.Data.name)
	elseif (name == "vehicles") then
		RunConsoleCommand("darkrp", "buyvehicle", self.Data.command or self.Data.name)
	elseif (name == "food") then
		RunConsoleCommand("darkrp", "buyfood", self.Data.name)
	elseif (name == "ammo") then
		RunConsoleCommand("darkrp", "buyammo", self.Data.id)
	end
end

vgui.Register("F4Menu.Items.Row", PANEL, "DButton")
