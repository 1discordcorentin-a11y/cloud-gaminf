-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/cl/zpiz_vgui.lua
if !CLIENT then return end

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local wMod = ScrW() / 1920
local hMod = ScrH() / 1080

local zpiz_RecipeMenu = {}
local zpiz_Main = {}

function zpiz_RecipeMenu:Init()
	self:SetSize(800 * wMod, 1000 * hMod)
	self:Center()
	self:MakePopup()

	zpiz_Main.Title = vgui.Create("DLabel", self)
	zpiz_Main.Title:SetPos(45 * wMod, 25 * hMod)
	zpiz_Main.Title:SetSize(500 * wMod, 125 * hMod)
	zpiz_Main.Title:SetFont("zpiz_vgui_font01")
	zpiz_Main.Title:SetText(zpiz.language.VGUI_Recipe)
	zpiz_Main.Title:SetColor(zpiz.default_colors["white01"])

	zpiz_Main.close = vgui.Create("DButton", self)
	zpiz_Main.close:SetText("")
	zpiz_Main.close:SetPos(685 * wMod, 55 * hMod)
	zpiz_Main.close:SetSize(70 * wMod, 70 * hMod)

	zpiz_Main.close.DoClick = function()

		net.Start("zpiz_select_pizza")
		net.WriteInt(-1, 16)
		net.WriteEntity(LocalPlayer().zpiz_PizzaDough)
		net.SendToServer()

		self:SetVisible(false)
	end

	zpiz_Main.close.Paint = function(s, w, h)
		if zpiz_Main.close:IsHovered() then
			surface.SetDrawColor(255, 160, 160, 255)
		else
			surface.SetDrawColor(255, 125, 125, 255)
		end

		surface.SetMaterial(zpiz.default_materials["zpiz_button02"])
		surface.DrawTexturedRect(0, 0, w, h)
		surface.SetFont("zpiz_vgui_font02")
		surface.SetTextColor(255, 255, 255, 255)
		surface.SetTextPos(20 * wMod, 10 * hMod)
		surface.DrawText("X")
	end

	RecipeItems(self, 1)
end

function zpiz_RecipeMenu:Paint(w, h)
	surface.SetDrawColor(179, 135, 84, 255)
	surface.SetMaterial(zpiz.default_materials["zpiz_ui_panel"])
	surface.DrawTexturedRect(0, 0, w, h)
end

function RecipeItems(parent, content)
	zpiz_items = {}
	zpiz_items.panel = vgui.Create("DScrollPanel", parent)
	zpiz_items.panel:SetSize(300 * wMod, 200 * hMod)
	zpiz_items.panel:DockMargin(50 * wMod, 150 * hMod, 50 * wMod, 50 * hMod)
	zpiz_items.panel:Dock(FILL)
	zpiz_items.panel:GetVBar().Paint = function() return true end
	zpiz_items.panel:GetVBar().btnUp.Paint = function() return true end
	zpiz_items.panel:GetVBar().btnDown.Paint = function() return true end

	zpiz_items.panel.Paint = function(self, w, h)
		surface.SetDrawColor(0, 0, 0, 100)
		surface.SetMaterial(zpiz.default_materials["zpiz_square"])
		surface.DrawTexturedRect(0, 0, w, h)
	end

	zpiz_items.list = vgui.Create("DIconLayout", zpiz_items.panel)
	zpiz_items.list:SetSize(685 * wMod, 200 * hMod)
	zpiz_items.list:SetPos(0 * wMod, 17 * hMod)
	zpiz_items.list:SetSpaceY(10)

	if zpiz.config.Pizzas ~= nil then
		for i = 1, table.Count(zpiz.config.Pizzas) do

			local pizzsInfo = zpiz.config.Pizzas[i]

			zpiz_items[i] = zpiz_items.list:Add("DPanel")
			zpiz_items[i]:SetSize(zpiz_items.list:GetWide(), 120 * hMod)

			zpiz_items[i].Paint = function(self, w, h)
				local panelcolor = zpiz.default_colors["black03"]

				if zpiz_items[i].button:IsHovered() then
					surface.SetDrawColor(panelcolor.r, panelcolor.g, panelcolor.b, panelcolor.a)
				else
					surface.SetDrawColor(panelcolor.r, panelcolor.g, panelcolor.b, panelcolor.a * 0.5)
				end

				surface.SetMaterial(zpiz.default_materials["zpiz_square"])
				surface.DrawTexturedRect(15 * wMod, 0, w - 25, h)
			end

			zpiz_items[i].ImageBG = vgui.Create("DImage", zpiz_items[i])
			zpiz_items[i].ImageBG:SetPos(24 * wMod, 1 * hMod)
			zpiz_items[i].ImageBG:SetSize(120 * wMod, 120 * hMod)

			zpiz_items[i].ImageBG.Paint = function(self, w, h)
				surface.SetDrawColor(204, 112, 55)
				surface.SetMaterial(zpiz.default_materials["zpiz_circle"])
				surface.DrawTexturedRect(0, 0, w, h)
			end

			zpiz_items[i].Image = vgui.Create("DImage", zpiz_items[i])
			zpiz_items[i].Image:SetPos(34.5 * wMod, 10.5 * hMod)
			zpiz_items[i].Image:SetSize(100 * wMod, 100 * hMod)
			zpiz_items[i].Image.Paint = function(self, w, h)
				surface.SetDrawColor(255, 255, 255)
				surface.SetMaterial(pizzsInfo.PizzaTop)
				surface.DrawTexturedRect(0, 0, w, h)
			end

			zpiz_items[i].button = vgui.Create("DButton", zpiz_items[i])
			zpiz_items[i].button:SetPos(0 * wMod, 0 * hMod)
			zpiz_items[i].button:SetSize(zpiz_items.list:GetWide(), 100)
			zpiz_items[i].button:SetText("")
			zpiz_items[i].button.Paint = function(self, w, h) end
			zpiz_items[i].button.DoClick = function()
				SELECTED_PIZZA = i

				if SELECTED_PIZZA ~= nil then
					net.Start("zpiz_select_pizza")
					net.WriteInt(SELECTED_PIZZA, 16)
					net.WriteEntity(LocalPlayer().zpiz_PizzaDough)
					net.SendToServer()
					zpiz_RecipeMenu_panel:SetVisible(false)
				end
			end

			zpiz_items[i].PizzaName = vgui.Create("DLabel", zpiz_items[i])
			zpiz_items[i].PizzaName:SetPos(150 * wMod, -40 * hMod)
			zpiz_items[i].PizzaName:SetSize(260 * wMod, 125 * hMod)
			zpiz_items[i].PizzaName:SetFont("zpiz_vgui_font03")
			zpiz_items[i].PizzaName:SetText(pizzsInfo.Name)
			zpiz_items[i].PizzaName:SetColor(zpiz.default_colors["white01"])

			zpiz_items[i].PizzaDesc = vgui.Create("DLabel", zpiz_items[i])
			zpiz_items[i].PizzaDesc:SetPos(150 * wMod, -15 * hMod)
			zpiz_items[i].PizzaDesc:SetSize(400 * wMod, 125 * hMod)
			zpiz_items[i].PizzaDesc:SetFont("zpiz_vgui_font04")
			zpiz_items[i].PizzaDesc:SetText(pizzsInfo.Desc)
			zpiz_items[i].PizzaDesc:SetColor(zpiz.default_colors["white01"])
			local xPos = 0

			for k, v in pairs(pizzsInfo.Recipe) do
				if (v > 0) then
					local icon = zpiz.f.GetIngredientByName(k).Icon

					if (icon == nil) then
						icon = zpiz.default_materials["zpiz_square"]
					end

					zpiz_items[i].Ingredient_BG = vgui.Create("DImage", zpiz_items[i])
					zpiz_items[i].Ingredient_BG:SetPos((152 + xPos) * wMod, 64 * hMod)
					zpiz_items[i].Ingredient_BG:SetSize(40 * wMod, 40 * hMod)

					zpiz_items[i].Ingredient_BG.Paint = function(self, w, h)
						surface.SetDrawColor(75, 75, 75)
						surface.SetMaterial(zpiz.default_materials["zpiz_circle"])
						surface.DrawTexturedRect(0, 0, w, h)
					end

					zpiz_items[i].Ingredient = vgui.Create("DImage", zpiz_items[i])
					zpiz_items[i].Ingredient:SetPos((160 + xPos) * wMod, 71 * hMod)
					zpiz_items[i].Ingredient:SetSize(25 * wMod, 25 * hMod)

					zpiz_items[i].Ingredient.Paint = function(self, w, h)
						surface.SetDrawColor(255, 255, 255)
						surface.SetMaterial(icon)
						surface.DrawTexturedRect(0, 0, w, h)
					end

					zpiz_items[i].IngredientValue = vgui.Create("DLabel", zpiz_items[i])
					zpiz_items[i].IngredientValue:SetPos((160 + xPos) * wMod, 79 * hMod)
					zpiz_items[i].IngredientValue:SetSize(50 * wMod, 25 * hMod)
					zpiz_items[i].IngredientValue:SetFont("zpiz_vgui_font04")
					zpiz_items[i].IngredientValue:SetText(tostring(v))
					zpiz_items[i].IngredientValue:SetColor(zpiz.default_colors["white01"])
					xPos = xPos + 45
				end
			end

			zpiz_items[i].IngredientBG = vgui.Create("DImage", zpiz_items[i])
			zpiz_items[i].IngredientBG:SetPos(150 * wMod, 62 * hMod)
			zpiz_items[i].IngredientBG:SetSize(500 * wMod, 46 * hMod)

			zpiz_items[i].IngredientBG.Paint = function(self, w, h)
				surface.SetDrawColor(0, 0, 0, 50)
				surface.SetMaterial(zpiz.default_materials["zpiz_square"])
				surface.DrawTexturedRect(0, 0, w, h)
			end

			zpiz_items[i].PizzaInfo = vgui.Create("DLabel", zpiz_items[i])
			zpiz_items[i].PizzaInfo:SetPos(300 * wMod, -15 * hMod)
			zpiz_items[i].PizzaInfo:SetSize(350 * wMod, 125 * hMod)
			zpiz_items[i].PizzaInfo:SetFont("zpiz_vgui_font04")
			zpiz_items[i].PizzaInfo:SetText(zpiz.language.VGUI_RecipeBakeTime .. " " .. pizzsInfo.BakeTime .. "s   /   " .. zpiz.language.VGUI_RecipeProfit .. " " .. zpiz.config.Currency..pizzsInfo.Price)
			zpiz_items[i].PizzaInfo:SetColor(zpiz.default_colors["white01"])
			zpiz_items[i].PizzaInfo:SetContentAlignment(6)
		end
	end
end

vgui.Register( "zpiz_vgui_RecipeMenu", zpiz_RecipeMenu, "Panel" )

net.Receive("zpiz_pizzadough_net", function(len)
	LocalPlayer().zpiz_PizzaDough = net.ReadEntity()
	if IsValid(zpiz_RecipeMenu_panel) then
		zpiz_RecipeMenu_panel:SetVisible(true)
	else
		zpiz_RecipeMenu_panel = vgui.Create("zpiz_vgui_RecipeMenu")
	end
end)

net.Receive("zpiz_vgui_forceclose", function(len)
	if IsValid(zpiz_RecipeMenu_panel) then
		zpiz_RecipeMenu_panel:SetVisible(false)
	end
	if IsValid(zpiz_fridge_panel) then
		zpiz_fridge_panel:SetVisible(false)
	end
end)

local zpiz_fridge = {}
local zpiz_Fridge_Main = {}

function zpiz_fridge:Init()
	self:SetSize(800 * wMod, 1000 * hMod)
	self:Center()
	self:MakePopup()
	zpiz_Fridge_Main.Title = vgui.Create("DLabel", self)
	zpiz_Fridge_Main.Title:SetPos(45 * wMod, 25 * hMod)
	zpiz_Fridge_Main.Title:SetSize(700 * wMod, 125 * hMod)
	zpiz_Fridge_Main.Title:SetFont("zpiz_vgui_font01")
	zpiz_Fridge_Main.Title:SetText(zpiz.language.VGUI_ShopTitle)
	zpiz_Fridge_Main.Title:SetColor(zpiz.default_colors["white01"])
	zpiz_Fridge_Main.close = vgui.Create("DButton", self)
	zpiz_Fridge_Main.close:SetText("")
	zpiz_Fridge_Main.close:SetPos(685 * wMod, 55 * hMod)
	zpiz_Fridge_Main.close:SetSize(70 * wMod, 70 * hMod)

	zpiz_Fridge_Main.close.DoClick = function()
		self:SetVisible(false)
	end

	zpiz_Fridge_Main.close.Paint = function(s, w, h)
		if zpiz_Fridge_Main.close:IsHovered() then
			surface.SetDrawColor(255, 160, 160, 255)
		else
			surface.SetDrawColor(255, 125, 125, 255)
		end

		surface.SetMaterial(zpiz.default_materials["zpiz_button02"])
		surface.DrawTexturedRect(0, 0, w, h)
		surface.SetFont("zpiz_vgui_font02")
		surface.SetTextColor(255, 255, 255, 255)
		surface.SetTextPos(20 * wMod, 10 * hMod)
		surface.DrawText("X")
	end

	ShopItems(self, 1)
end

function zpiz_fridge:Paint(w, h)
	surface.SetDrawColor(108, 137, 174, 255)
	surface.SetMaterial(zpiz.default_materials["zpiz_ui_panel"])
	surface.DrawTexturedRect(0, 0, w, h)
end

function ShopItems(parent, content)
	zpiz_shopitems = {}
	zpiz_shopitems.panel = vgui.Create("DScrollPanel", parent)
	zpiz_shopitems.panel:SetSize(300 * wMod, 200 * hMod)
	zpiz_shopitems.panel:DockMargin(50 * wMod, 150 * hMod, 50 * wMod, 50 * hMod)
	zpiz_shopitems.panel:Dock(FILL)
	zpiz_shopitems.panel:GetVBar().Paint = function() return true end
	zpiz_shopitems.panel:GetVBar().btnUp.Paint = function() return true end
	zpiz_shopitems.panel:GetVBar().btnDown.Paint = function() return true end

	zpiz_shopitems.panel.Paint = function(self, w, h)
		surface.SetDrawColor(0, 0, 0, 100)
		surface.SetMaterial(zpiz.default_materials["zpiz_square"])
		surface.DrawTexturedRect(0, 0, w, h)
	end

	zpiz_shopitems.list = vgui.Create("DIconLayout", zpiz_shopitems.panel)
	zpiz_shopitems.list:SetSize(690 * wMod, 200 * hMod)
	zpiz_shopitems.list:SetPos(0 * wMod, 17 * hMod)
	zpiz_shopitems.list:SetSpaceY(10)

	if zpiz.config.Ingredients ~= nil then
		for i = 1, table.Count(zpiz.config.Ingredients) do

			local ingInfo = zpiz.config.Ingredients[i]

			zpiz_shopitems[i] = zpiz_shopitems.list:Add("DPanel")
			zpiz_shopitems[i]:SetSize(zpiz_shopitems.list:GetWide(), 100 * hMod)

			zpiz_shopitems[i].Paint = function(self, w, h)
				local panelcolor = zpiz.default_colors["black03"]

				if zpiz_shopitems[i].button:IsHovered() then
					surface.SetDrawColor(panelcolor.r, panelcolor.g, panelcolor.b, panelcolor.a)
				else
					surface.SetDrawColor(panelcolor.r, panelcolor.g, panelcolor.b, panelcolor.a * 0.5)
				end

				surface.SetMaterial(zpiz.default_materials["zpiz_square"])
				surface.DrawTexturedRect(15 * wMod, 0, w - 25, h)
			end

			zpiz_shopitems[i].Image = vgui.Create("DImage", zpiz_shopitems[i])
			zpiz_shopitems[i].Image:SetPos(34.5 * wMod, 10.5 * hMod)
			zpiz_shopitems[i].Image:SetSize(80 * wMod, 80 * hMod)

			zpiz_shopitems[i].Image.Paint = function(self, w, h)
				surface.SetDrawColor(255, 255, 255)
				surface.SetMaterial(ingInfo.Icon)
				surface.DrawTexturedRect(0, 0, w, h)
			end

			zpiz_shopitems[i].button = vgui.Create("DButton", zpiz_shopitems[i])
			zpiz_shopitems[i].button:SetPos(0 * wMod, 0 * hMod)
			zpiz_shopitems[i].button:SetSize(zpiz_shopitems.list:GetWide(), 100)
			zpiz_shopitems[i].button:SetText("")
			zpiz_shopitems[i].button.Paint = function(self, w, h) end

			zpiz_shopitems[i].button.DoClick = function()
				SELECTED_INGREDIENT = i

				if SELECTED_INGREDIENT then
					net.Start("zpiz_fridge_buy")
					net.WriteInt(SELECTED_INGREDIENT, 16)
					net.WriteEntity(LocalPlayer().zpiz_ConnectedFridge)
					net.SendToServer()
				end
			end

			zpiz_shopitems[i].IngName = vgui.Create("DLabel", zpiz_shopitems[i])
			zpiz_shopitems[i].IngName:SetPos(160 * wMod, -20 * hMod)
			zpiz_shopitems[i].IngName:SetSize(500 * wMod, 125 * hMod)
			zpiz_shopitems[i].IngName:SetFont("zpiz_vgui_item_title")
			zpiz_shopitems[i].IngName:SetText(ingInfo.Name)
			zpiz_shopitems[i].IngName:SetColor(zpiz.default_colors["grey01"])

			zpiz_shopitems[i].IngDesc = vgui.Create("DLabel", zpiz_shopitems[i])
			zpiz_shopitems[i].IngDesc:SetPos(160 * wMod, 15 * hMod)
			zpiz_shopitems[i].IngDesc:SetSize(400 * wMod, 125 * hMod)
			zpiz_shopitems[i].IngDesc:SetFont("zpiz_vgui_font03")
			zpiz_shopitems[i].IngDesc:SetText(ingInfo.Desc)
			zpiz_shopitems[i].IngDesc:SetColor(zpiz.default_colors["grey02"])

			zpiz_shopitems[i].IngPrice = vgui.Create("DLabel", zpiz_shopitems[i])
			zpiz_shopitems[i].IngPrice:SetPos(260 * wMod, 0 * hMod)
			zpiz_shopitems[i].IngPrice:SetSize(400 * wMod, 125 * hMod)
			zpiz_shopitems[i].IngPrice:SetFont("zpiz_vgui_font05")
			zpiz_shopitems[i].IngPrice:SetText(zpiz.config.Currency .. ingInfo.Price)
			zpiz_shopitems[i].IngPrice:SetColor(zpiz.default_colors["green01"])
			zpiz_shopitems[i].IngPrice:SetContentAlignment(6)
		end
	end
end

vgui.Register( "zpiz_vgui_fridge", zpiz_fridge, "Panel" )

net.Receive( "zpiz_fridge_net", function( len )
	LocalPlayer().zpiz_ConnectedFridge = net.ReadEntity()

	if IsValid(zpiz_fridge_panel) then
		zpiz_fridge_panel:SetVisible(true)
	else
		zpiz_fridge_panel = vgui.Create( "zpiz_vgui_fridge" )
	end
end)


