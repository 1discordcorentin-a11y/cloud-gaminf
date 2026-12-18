-- oink.industries
-- lua source: addons/mutiny/lua/shelves/cl_init.lua
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

EliteShelves.Icons = Threebow.IconSet(EliteShelves.Config.Icons, "elite_shelves/")
local icons = EliteShelves.Icons

function EliteShelves.Notify(str, type, len)
	notification.AddLegacy(str, type || NOTIFY_GENERIC, len || 3)
	surface.PlaySound("ui/buttonclick.wav")
end

surface.CreateFont("EliteShelvesTitle", {font = "Roboto", size = 24})
surface.CreateFont("EliteShelvesClosed", {font = "Roboto Light", size = 36, weight = 100})
surface.CreateFont("EliteShelvesTab", {font = "Roboto", size = 18})
surface.CreateFont("EliteShelvesListEntry", {font = "Roboto", size = 24})
surface.CreateFont("EliteShelvesButton", {font = "Roboto", size = 24})

surface.CreateFont("EliteShelvesWeaponTitle", {font = "Roboto", size = 24})
surface.CreateFont("EliteShelvesWeaponSubtitle", {font = "Roboto", size = 18})
surface.CreateFont("EliteShelvesWeaponPrice", {font = "Consolas", size = 24})
surface.CreateFont("EliteShelvesWeaponProfitTitle", {font = "Roboto", size = 24})
surface.CreateFont("EliteShelvesWeaponProfit", {font = "Consolas", size = 36})
surface.CreateFont("EliteShelvesWeaponInfo", {font = "Roboto", size = 20})

surface.CreateFont("EliteShelvesTransactionType", {font = "Roboto", size = 18})
surface.CreateFont("EliteShelvesTransactionDescription", {font = "Roboto", size = 14})
surface.CreateFont("EliteShelvesTransactionMoney", {font = "Consolas", size = 24})

local PANEL = {}

function PANEL:Init()
	self:TDLib():FadeIn()

	self:SetSize(500, 350)
	self:Center()
	self:MakePopup()
	self:DockPadding(1, 1, 1, 1)

	self.TitleBar = TDLib("DPanel", self)
	self.TitleBar:Stick(TOP)
	self.TitleBar:SetTall(48)
	self.TitleBar.Paint = function(s, w, h)
		surface.SetDrawColor(255, 255, 255, 10)
		surface.DrawRect(0, 0, w, h)

		local str = EliteShelves.Lang("shelf_management")
		local tw, th = Threebow.TextSize("EliteShelvesTitle", str)

		draw.SimpleText(str, "EliteShelvesTitle", (h-th)/2, h/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	self.CloseBtn = TDLib("DButton", self.TitleBar)
	self.CloseBtn:Stick(RIGHT, 6)
	self.CloseBtn:SquareFromHeight()
	self.CloseBtn:ClearPaint()
	self.CloseBtn:Circle(Color(255, 255, 255, 10))
	self.CloseBtn:CircleFadeHover()
	self.CloseBtn:SetText("")
	self.CloseBtn:Text(Threebow.MULTIPLICATION_SYMBOL, "EliteShelvesClosed", color_white, TEXT_ALIGN_CENTER, 0, -3, true)
	self.CloseBtn:SetRemove(self)

	self.Sidebar = TDLib("DPanel", self)
	self.Sidebar:Stick(LEFT)
	self.Sidebar:DivWide(4)
	self.Sidebar.Selected = 0
	self.Sidebar.Paint = function(s, w, h)
		surface.SetDrawColor(255, 255, 255, 5)
		surface.DrawRect(0, 0, w, h)
	end

	self.Body = TDLib("DPanel", self)
	self.Body:Stick(FILL)
	self.Body:DockPadding(2, 2, 2, 2)
	self.Body.Paint = nil
end

function PANEL:SetShelf(shelf)
	local perm = shelf:GetPermShelf()

	self.OverviewTab = self:AddTab("overview", self.OpenOverviewTab)
	self.ItemsTab = self:AddTab("items", self.OpenItemsTab)

	if(!perm) then
		self.OwnersTab = self:AddTab("owners", self.OpenOwnersTab)
		self.UpgradesTab = self:AddTab("upgrades", self.OpenUpgradesTab)
		self.TransactionsTab = self:AddTab("transactions", self.OpenTransactionsTab)
	end

	self.GlassColorTab = self:AddTab("glass_color", self.OpenGlassColorTab)

	if(perm) then
		self.AdminTab = self:AddTab("admin", self.OpenAdminTab)
	end

	self.Shelf = shelf
	self.OverviewTab:DoClick()
end

function PANEL:GetShelf()
	return self.Shelf
end

function PANEL:SwitchContents(fn, ...)
	self.Body:Clear()
	fn(self, ...)
	self.Body:FadeIn()
end

function PANEL:AddTab(name, fn)
	local tab = self.Sidebar:Add("DButton")
	tab:TDLib()
	tab.TabID = #self.Sidebar:GetChildren()
	tab:Stick(TOP)
	tab:DockMargin(0, 0, 0, 1)
	tab:SetTall(32)
	tab:SetText("")
	tab:SetupTransition("Hover", 16, function(s) return s:IsHovered() || s.TabID == self.Sidebar.Selected end)
	tab:SetupTransition("Selected", 16, function(s) return s.TabID == self.Sidebar.Selected end)
	tab.Paint = function(s, w, h)
		local hover = math.floor(s.Hover*4)
		local col = TDLibUtil.LerpColor(s.Selected, color_white, EliteShelves.Config.Colors.Primary)

		surface.SetDrawColor(col)
		surface.DrawRect(0, 0, hover, h)
		draw.SimpleText(EliteShelves.Lang("tab_" .. name), "EliteShelvesTab", 8 + hover, h/2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	tab.DoClick = function(s)
		self.Sidebar.Selected = s.TabID
		self:SwitchContents(fn)
	end

	return tab
end

function PANEL:OpenOverviewTab()
	if(self:GetShelf():GetPermShelf()) then
		local txt = TDLib("DPanel", self.Body)
		txt:Stick(FILL)
		txt.Paint = function(s, w, h)
			draw.SimpleText(EliteShelves.Lang("is_perm_shelf"), "EliteShelvesWeaponProfitTitle", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		return
	end

	local function getPainter(title, getSubtitle)
		return function(s, w, h)
			local shelf = self:GetShelf()
			if(!IsValid(shelf)) then return end

			local tf = "EliteShelvesWeaponProfitTitle"
			local tw, th = Threebow.TextSize(tf, title)

			local subtitle = getSubtitle(shelf)
			local sf = "EliteShelvesWeaponProfit"
			local sw, sh = Threebow.TextSize(sf, subtitle)

			draw.SimpleText(EliteShelves.Lang(title), tf, 8, h/2-sh/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(subtitle, sf, 8, h/2+th/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	local balance = TDLib("DPanel", self.Body)
	balance:Stick(TOP)
	balance:DivTall(4)
	balance.Paint = getPainter("current_balance", function(shelf) return DarkRP.formatMoney(shelf:GetBalance()) end)

	local profit = TDLib("DPanel", self.Body)
	profit:Stick(TOP)
	profit:DivTall(4)
	profit.Paint = getPainter("total_profit", function(shelf) return DarkRP.formatMoney(shelf:GetProfit()) end)

	local sold = TDLib("DPanel", self.Body)
	sold:Stick(TOP)
	sold:DivTall(4)
	sold.Paint = getPainter("items_sold", function(shelf) return shelf:GetItemsSold() end)

	local buttons = vgui.Create("DPanel", self.Body)
	buttons:Dock(BOTTOM)
	buttons:DockMargin(0, 2, 0, 0)
	buttons:SetTall(36)
	buttons.Paint = nil

	local withdraw = TDLib("EliteShelvesButton", buttons)
	withdraw:Stick(RIGHT)
	withdraw:DockMargin(4, 0, 0, 0)
	withdraw:SetWide(200)
	withdraw:SetButtonText("withdraw_balance")
	withdraw:SetButtonColor(EliteShelves.Config.Colors.Success)
	withdraw.DoClick = function(s)
		EliteShelves.Net.Withdraw
			:Send(self:GetShelf())
	end

	local toggle = TDLib("EliteShelvesButton", buttons)
	toggle:Stick(RIGHT)
	toggle:SetWide(70)
	toggle:On("Think", function(s, w, h)
		local shelf = self:GetShelf()
		if(!IsValid(shelf)) then return end

		if(shelf:GetOpen()) then
			s:SetButtonText("close")
			s:SetButtonColor(EliteShelves.Config.Colors.Danger)
		else
			s:SetButtonText("open")
			s:SetButtonColor(EliteShelves.Config.Colors.Success)
		end
	end)
	toggle.DoClick = function(s)
		EliteShelves.Net.ToggleShelfOpened
			:Send(self:GetShelf())
	end
end

function PANEL:OpenItemsTab()
	local mdl = TDLib("DModelPanel", self.Body)
	mdl:Stick(FILL)
	mdl:SetModel(self:GetShelf():GetModel())
	mdl:SetAmbientLight(Color(255, 255, 255, 255))

	local mn, mx = mdl.Entity:GetRenderBounds()
	local size = 0
	size = math.max(size, math.abs(mn.x) + math.abs(mx.x))
	size = math.max(size, math.abs(mn.y) + math.abs(mx.y))
	size = math.max(size, math.abs(mn.z) + math.abs(mx.z))

	mdl:SetFOV(60)
	mdl:SetCamPos(Vector(140, 0, 0))
	mdl:SetLookAt((mn + mx) * 0.5)
	mdl:GetEntity():SetPos(Vector(0, -2, 0))
	mdl.LayoutEntity = function() end

	local shelf = self:GetShelf()
	for k, anchors in ipairs(shelf.Anchors) do
		local wep = shelf:GetWeapons()[k]
		local filled = tobool(wep)

		local btn = TDLib("DButton", mdl)
		btn:SetSize(42, 42)
		btn:SetPos(mdl:GetWide() * anchors.iconPos.x - btn:GetWide()/2, mdl:GetTall() * anchors.iconPos.y - btn:GetTall()/2)
		btn:SetText("")
		btn:SetupTransition("Hover", 16, TDLibUtil.HoverFunc)
		local filledCol = filled && (wep.rarity && (EliteShelves.Variants.RarityByName[wep.rarity] && EliteShelves.Variants.RarityByName[wep.rarity].color || Color(230, 126, 34, 255)) || Color(230, 126, 34, 255)) || nil
		btn.Paint = function(s, w, h)
			Threebow.DrawRoundedBox(math.ceil(Lerp(s.Hover, 8, h/2)), 0, 0, w, h, TDLibUtil.LerpColor(s.Hover, Color(0, 0, 0, 200), filled && filledCol || EliteShelves.Config.Colors.Success))

			local col = ColorAlpha(color_white, s.Hover*255)

			if(filled) then
				Threebow.DrawMaterial(icons.SlotFilled, 5, 5, 32, 32, ColorAlpha(color_white, 255 - s.Hover * 255))
				Threebow.DrawMaterial(icons.EditSlot, 5, 5, 32, 32, col)

				DisableClipping(true)

				local displayName = wep.rarity && (wep.rarity .. " " .. shelf:FindWeapon(wep.class).name) || shelf:FindWeapon(wep.class).name
				draw.SimpleText(displayName, "EliteShelvesWeaponInfo", -8, h/2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
				draw.SimpleText(DarkRP.formatMoney(wep.price), "EliteShelvesWeaponInfo", w+8, h/2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

				DisableClipping(false)
			else
				draw.SimpleText("+", "EliteShelvesClosed", w/2, h/2-1, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
		btn.DoClick = function(s)
			self:SwitchContents(filled && self.EditWeapon || self.AddWeapon, k)
		end
	end
end

function PANEL:OpenOwnersTab()
	local scroll = self:SetupScroll()
	local shelf = self:GetShelf()

	local buttons = vgui.Create("DPanel", self.Body)
	buttons:Dock(BOTTOM)
	buttons:DockMargin(0, 2, 0, 0)
	buttons:SetTall(36)
	buttons.Paint = nil

	local add = TDLib("EliteShelvesButton", buttons)
	add:Stick(RIGHT)
	add:SetWide(80)
	add:SetButtonText("add")
	add:SetButtonColor(EliteShelves.Config.Colors.Success)
	add.DoClick = function(s)
		local m = DermaMenu(s)

		local unset = true
		local owners = self:GetShelf():GetOwners()

		for _, ply in ipairs(player.GetAll()) do
			if(owners[ply]) then continue end

			m:AddOption(ply:Nick(), function()
				EliteShelves.Net.AddShelfOwner
					:Send(self:GetShelf(), ply)
			end)

			unset = false
		end

		if(unset) then
			EliteShelves.Notify(EliteShelves.Lang("no_players"), NOTIFY_ERROR)
		else
			m:Open()
		end
	end

	for ply, _ in pairs(shelf:GetOwners()) do
		local pnl = vgui.Create("EliteShelvesTab", scroll)
		pnl:SetText(ply:Nick())
		pnl:SetAvatar(ply)
		pnl:SetButtonColor(EliteShelves.Config.Colors.Danger)
		pnl:SetButtonText(Threebow.MULTIPLICATION_SYMBOL)
		pnl:SetButtonOffset(3)

		pnl.DoClick = function(s)
			EliteShelves.Net.RemoveShelfOwner
				:Send(self:GetShelf(), ply)
		end

		if(ply == LocalPlayer() || ply == shelf:Getowning_ent()) then
			pnl:SetDisabled(true)
		end
	end
end

function PANEL:OpenUpgradesTab()
	local scroll = self:SetupScroll()

	for k, name in ipairs(self:GetShelf().Upgrades) do
		local pnl = TDLib("DButton", scroll)
		pnl:Stick(TOP)
		pnl:SetTall(56)
		pnl:DockMargin(0, 0, 0, 2)
		pnl:SetText("")
		pnl:SetupTransition("Hover", 16, TDLibUtil.HoverFunc)
		pnl.Paint = function(s, w, h)
			local shelf = self:GetShelf()
			if(!IsValid(shelf)) then return end

			local has = shelf:HasUpgrade(name)
			local col = has && EliteShelves.Config.Colors.Success || color_white

			surface.SetDrawColor(255, 255, 255, has && 5 || (10 + s.Hover*15))
			surface.DrawRect(0, 0, w, h)

			local is = 32
			local m = (h-is)/2
			Threebow.DrawMaterial(icons[name.."Upgrade"], m, m, 32, 32, col)

			local title = EliteShelves.Lang("upgrade_"..name:lower())
			local tf = "EliteShelvesTransactionType"
			local tw, th = Threebow.TextSize(tf, title)

			local subtitle
			local subCol = col

			if(has) then
				subtitle = EliteShelves.Lang("upgrade_purchased")
			else
				if(s:IsHovered()) then
					local price = EliteShelves.Config.UpgradePrices[name]
					if(LocalPlayer():canAfford(price)) then
						subtitle = EliteShelves.Lang("buy_upgrade", DarkRP.formatMoney(price))
						subCol = EliteShelves.Config.Colors.Success
					else
						subtitle = EliteShelves.Lang("cannot_afford_upgrade", DarkRP.formatMoney(price))
						subCol = EliteShelves.Config.Colors.Danger
					end
				else
					subtitle = EliteShelves.Lang("upgrade_"..name:lower().."_description")
				end
			end

			local sf = "EliteShelvesTransactionDescription"
			local sw, sh = Threebow.TextSize(sf, subtitle)

			draw.SimpleText(title, tf, h, h/2-sh/2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(subtitle, sf, h, h/2+th/2, subCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(subtitle, sf, h, h/2+th/2, subCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
		pnl.DoClick = function(s)
			local shelf = self:GetShelf()
			if(!IsValid(shelf) || shelf:HasUpgrade(name)) then return end

			EliteShelves.Net.BuyShelfUpgrade
				:Send(shelf, k)
		end
	end
end

function PANEL:OpenTransactionsTab()
	local scroll = self:SetupScroll()

	local tbl = table.Reverse(self:GetShelf().Transactions || {})

	if(#tbl < 1) then
		local txt = TDLib("DPanel", self.Body)
		txt:Stick(FILL)
		txt.Paint = function(s, w, h)
			draw.SimpleText(EliteShelves.Lang("no_transactions"), "EliteShelvesWeaponProfitTitle", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		return
	end

	for _, trans in ipairs(tbl) do
		local pnl = TDLib("DPanel", scroll)
		pnl:Stick(TOP)
		pnl:DockMargin(0, 0, 0, 2)
		pnl:SetTall(56)
		pnl.Paint = function(s, w, h)
			surface.SetDrawColor(255, 255, 255, 10)
			surface.DrawRect(0, 0, w, h)

			local title = EliteShelves.Lang("transaction_"..trans.type):upper()
			local tf = "EliteShelvesTransactionType"
			local tw, th = Threebow.TextSize(tf, title)

			local sf = "EliteShelvesTransactionDescription"
			local sw, sh = Threebow.TextSize(sf, trans.description)

			draw.SimpleText(title, tf, 8, h/2-sh/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(trans.description, sf, 8, h/2+th/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			local credit = trans.amount >= 0
			draw.SimpleText((credit && "+" || "")..DarkRP.formatMoney(trans.amount), "EliteShelvesTransactionMoney", w-8, h/2, credit && EliteShelves.Config.Colors.Success || EliteShelves.Config.Colors.Danger, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end
end

function PANEL:OpenGlassColorTab()
	local mixer = TDLib("DColorMixer", self.Body)
	mixer:Stick(FILL)
	mixer:SetPalette(true)
	mixer:SetAlphaBar(false)
	mixer:SetWangs(true)
	mixer:SetColor(self:GetShelf():GetColor())
	mixer.ValueChanged = function(s, col)
		self:GetShelf():SetColor(col)
	end

	local save = TDLib("EliteShelvesButton", self.Body)
	save:Stick(BOTTOM)
	save:SetTall(36)
	save:DockMargin(0, 2, 0, 0)
	save:SetButtonColor(EliteShelves.Config.Colors.Success)
	save:SetButtonText("save")
	save.DoClick = function(s, w, h)
		local col = mixer:GetColor()
		EliteShelves.Net.SetShelfColor
			:Send(self:GetShelf(), Color(col.r, col.g, col.b, 255))
	end
end

function PANEL:AddWeapon(anchor)
	local shelf = self:GetShelf()
	local activeFilter = "all"

	local rarityFilters = {
		{id = "all", label = "All", color = color_white},
		{id = "Standard", label = "Default", color = Color(200, 200, 200)},
		{id = "Common", label = "Common", color = Color(125, 125, 125)},
		{id = "Uncommon", label = "Uncommon", color = Color(46, 204, 113)},
		{id = "Rare", label = "Rare", color = Color(41, 128, 185)},
		{id = "Epic", label = "Epic", color = Color(142, 68, 173)},
		{id = "Legendary", label = "Legendary", color = Color(251, 197, 49)},
	}

	local filterBar = vgui.Create("DPanel", self.Body)
	filterBar:Dock(TOP)
	filterBar:DockMargin(0, 0, 0, 2)
	filterBar:SetTall(24)
	filterBar.Paint = nil

	local scroll = self:SetupScroll()

	local buttons = vgui.Create("DPanel", self.Body)
	buttons:Dock(BOTTOM)
	buttons:DockMargin(0, 2, 0, 0)
	buttons:SetTall(36)
	buttons.Paint = nil

	local back = TDLib("EliteShelvesButton", buttons)
	back:Stick(RIGHT)
	back:SetWide(80)
	back:SetButtonText("back")
	back:SetButtonColor(EliteShelves.Config.Colors.Warning)
	back.DoClick = function(s)
		self.ItemsTab:DoClick()
	end

	local weaponList = shelf:GetSellableWeapons(LocalPlayer())

	local function populate()
		scroll:Clear()

		for _, wep in ipairs(weaponList) do
			if(activeFilter == "all" || activeFilter == "Standard") then
				local pnl = vgui.Create("EliteShelvesTab", scroll)
				pnl:SetText(wep.name)
				pnl:SetSpawnIcon(wep.model)
				pnl:SetButtonColor(EliteShelves.Config.Colors.Success)
				pnl:SetButtonText("+")
				pnl:SetButtonOffset(1)

				pnl.DoClick = function(s)
					EliteShelves.Net.AddWeapon
						:Send(shelf, wep.entity, anchor)
				end
			end

			for _, r in ipairs(EliteShelves.Variants.Rarities) do
				if(activeFilter != "all" && activeFilter != r.name) then continue end
				if(!EliteShelves.Variants.CanStore(wep.entity)) then continue end

				local pnl = vgui.Create("EliteShelvesTab", scroll)
				pnl:SetText(r.name .. " " .. wep.name)
				pnl:SetSpawnIcon(wep.model)
				pnl:SetButtonColor(r.color)
				pnl:SetButtonText("+")
				pnl:SetButtonOffset(1)

				pnl.DoClick = function(s)
					self:SwitchContents(self.SetVariantPrice, wep, r, anchor)
				end
			end
		end
	end

	for _, f in ipairs(rarityFilters) do
		local fbtn = TDLib("DButton", filterBar)
		fbtn:Dock(LEFT)
		fbtn:DockMargin(0, 0, 2, 0)
		fbtn:SetText("")

		surface.SetFont("EliteShelvesTransactionDescription")
		local tw = surface.GetTextSize(f.label)
		fbtn:SetWide(tw + 12)

		fbtn:SetupTransition("Hover", 16, function(s) return s:IsHovered() || activeFilter == f.id end)
		fbtn.Paint = function(s, w, h)
			local active = activeFilter == f.id
			Threebow.DrawRoundedBox(4, 0, 0, w, h, active && ColorAlpha(f.color, 180) || ColorAlpha(Color(255, 255, 255), 5 + s.Hover*15))
			draw.SimpleText(f.label, "EliteShelvesTransactionDescription", w/2, h/2, active && color_white || ColorAlpha(f.color, 150 + s.Hover*105), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		fbtn.DoClick = function()
			activeFilter = f.id
			populate()
		end
	end

	populate()
end

function PANEL:SetVariantPrice(wep, rarity, anchor)
	local shelf = self:GetShelf()

	local buttons = vgui.Create("DPanel", self.Body)
	buttons:Dock(BOTTOM)
	buttons:DockMargin(0, 2, 0, 0)
	buttons:SetTall(36)
	buttons.Paint = nil

	local confirm = TDLib("EliteShelvesButton", buttons)
	confirm:Stick(RIGHT)
	confirm:DockMargin(4, 0, 0, 0)
	confirm:SetWide(80)
	confirm:SetButtonText("add")
	confirm:SetButtonColor(rarity.color)

	local back = TDLib("EliteShelvesButton", buttons)
	back:Stick(RIGHT)
	back:SetWide(80)
	back:SetButtonText("back")
	back:SetButtonColor(EliteShelves.Config.Colors.Warning)
	back.DoClick = function(s)
		self:SwitchContents(self.AddWeapon, anchor)
	end

	local top = TDLib("DPanel", self.Body)
	top:Stick(TOP)
	top:DockMargin(0, 0, 0, 2)
	top:SetTall(56)
	top.Paint = function(s, w, h)
		surface.SetDrawColor(255, 255, 255, 5)
		surface.DrawRect(0, 0, w, h)

		surface.SetDrawColor(rarity.color.r, rarity.color.g, rarity.color.b, 200)
		surface.DrawRect(0, 0, 3, h)

		draw.SimpleText(rarity.name .. " " .. wep.name, "EliteShelvesWeaponTitle", h, h/2-8, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(rarity.name .. " Variant", "EliteShelvesWeaponSubtitle", h, h/2+10, rarity.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local icon = TDLib("SpawnIcon", top)
	icon:Stick(LEFT, 8)
	icon:SquareFromHeight()
	icon:SetModel(wep.model)

	local priceLabel = TDLib("DPanel", self.Body)
	priceLabel:Stick(TOP, 8)
	priceLabel:SetTall(20)
	priceLabel.Paint = function(s, w, h)
		draw.SimpleText(EliteShelves.Lang("sell_price"), "EliteShelvesWeaponSubtitle", 0, 0, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	local priceBg = TDLib("DPanel", self.Body)
	priceBg:Stick(TOP)
	priceBg:SetTall(48)
	priceBg.Paint = function(s, w, h)
		surface.SetDrawColor(255, 255, 255, 5)
		surface.DrawRect(0, 18, w, h-18)
	end

	local price = TDLib("DTextEntry", priceBg)
	price:Stick(FILL)
	price:DockMargin(0, 18, 0, 0)
	price:ReadyTextbox()
	price:BarHover(rarity.color, 2, 16)
	price:SetFont("EliteShelvesWeaponPrice")
	local basePrice = math.floor((wep.minPrice || 0) * EliteShelves.Variants.GetPriceMultiplier(rarity.name))
	price:SetText(tostring(basePrice))
	price:SetTextColor(color_white)
	price:SetCursorColor(rarity.color)

	confirm.DoClick = function(s)
		local num = tonumber(price:GetText())
		if(!num || num < 1) then
			EliteShelves.Notify(EliteShelves.Lang("enter_valid_number"), NOTIFY_ERROR, 3)
			return
		end

		EliteShelves.Net.AddVariant
			:Send(shelf, wep.entity, rarity.name, num, anchor)
	end
end

function PANEL:EditWeapon(anchor)
	local scroll = self:SetupScroll()

	local buttons = vgui.Create("DPanel", self.Body)
	buttons:Dock(BOTTOM)
	buttons:DockMargin(0, 2, 0, 0)
	buttons:SetTall(36)
	buttons.Paint = nil

	local save = TDLib("EliteShelvesButton", buttons)
	save:Stick(RIGHT)
	save:DockMargin(4, 0, 0, 0)
	save:SetWide(80)
	save:SetButtonText("save")
	save:SetButtonColor(EliteShelves.Config.Colors.Success)

	local remove = TDLib("EliteShelvesButton", buttons)
	remove:Stick(RIGHT)
	remove:DockMargin(4, 0, 0, 0)
	remove:SetWide(100)
	remove:SetButtonText("remove")
	remove:SetButtonColor(EliteShelves.Config.Colors.Danger)
	remove.DoClick = function(s)
		EliteShelves.Net.RemoveWeapon
			:Send(self:GetShelf(), anchor)
	end

	local back = TDLib("EliteShelvesButton", buttons)
	back:Stick(RIGHT)
	back:SetWide(80)
	back:SetButtonText("back")
	back:SetButtonColor(EliteShelves.Config.Colors.Warning)
	back.DoClick = function(s)
		self.ItemsTab:DoClick()
	end

	local data = self:GetShelf():GetWeapons()[anchor]
	local wep = Threebow.Find(self:GetShelf():GetSellableWeapons(LocalPlayer()), function(v, k) return v.entity == data.class end)

	local top = TDLib("DPanel", self.Body)
	top:Stick(TOP)
	top:DockMargin(0, 0, 0, 2)
	top:DivTall(4)
	top.Paint = function(s, w, h)
		surface.SetDrawColor(255, 255, 255, 5)
		surface.DrawRect(0, 0, w, h)

		local displayName = data.rarity && (data.rarity .. " " .. wep.name) || wep.name
		local tf = "EliteShelvesWeaponTitle"
		local tw, th = Threebow.TextSize(tf, displayName)

		local effectiveMinPrice = data.rarity && math.floor(wep.minPrice * EliteShelves.Variants.GetPriceMultiplier(data.rarity)) || wep.minPrice
		local str = EliteShelves.Lang("min_price", DarkRP.formatMoney(effectiveMinPrice))
		local sf = "EliteShelvesWeaponSubtitle"
		local sw, sh = Threebow.TextSize(sf, str)

		if data.rarity then
			local info = EliteShelves.Variants.RarityByName[data.rarity]
			if info then
				surface.SetDrawColor(info.color.r, info.color.g, info.color.b, 200)
				surface.DrawRect(0, 0, 3, h)
			end
		end

		draw.SimpleText(displayName, tf, h, h/2-sh/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(str, sf, h, h/2+th/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local icon = TDLib("SpawnIcon", top)
	icon:Stick(LEFT, 8)
	icon:SquareFromHeight()
	icon:SetModel(wep.model)

	local priceBg = TDLib("DPanel", self.Body)
	priceBg:Stick(TOP, 8)
	priceBg:SetTall(48)
	priceBg.Paint = function(s, w, h)
		draw.SimpleText(EliteShelves.Lang("sell_price"), "EliteShelvesWeaponSubtitle", 0, 0, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_LEFT)

		surface.SetDrawColor(255, 255, 255, 5)
		surface.DrawRect(0, 18, w, h-18)
	end

	local price = TDLib("DTextEntry", priceBg)
	price:Stick(FILL)
	price:DockMargin(0, 18, 0, 0)
	price:ReadyTextbox()
	price:BarHover(Color(52, 152, 219, 255), 2, 16)
	price:SetFont("EliteShelvesWeaponPrice")
	price:SetText(data.price)

	price:SetTextColor(color_white)
	price:SetCursorColor(Color(52, 152, 219, 255))

	local editMinPrice = data.rarity && math.floor(wep.minPrice * EliteShelves.Variants.GetPriceMultiplier(data.rarity)) || wep.minPrice

	price.GetPrice = function(s)
		local num = tonumber(s:GetText())

		if(num == nil) then
			return false, EliteShelves.Lang("enter_valid_number")
		elseif(num < editMinPrice) then
			return false, EliteShelves.Lang("enter_higher_number")
		end

		return true, num
	end

	local profit = TDLib("DPanel", self.Body)
	profit:Stick(FILL)
	profit.Paint = function(s, w, h)
		local valid, numOrMessage = price:GetPrice()
		if(!valid) then
			draw.SimpleText(numOrMessage, "EliteShelvesWeaponProfitTitle", w/2, h/2, EliteShelves.Config.Colors.Danger, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			return
		end

		local title = EliteShelves.Lang("profit")
		local tf = "EliteShelvesWeaponProfitTitle"
		local tw, th = Threebow.TextSize(tf, title)

		local subtitle = DarkRP.formatMoney(numOrMessage - editMinPrice)
		local sf = "EliteShelvesWeaponProfit"
		local sw, sh = Threebow.TextSize(sf, subtitle)

		draw.SimpleText(title, tf, w/2, h/2-sh/2, EliteShelves.Config.Colors.Success, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(subtitle, sf, w/2, h/2+th/2, EliteShelves.Config.Colors.Success, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	save.DoClick = function(s)
		local valid, numOrMessage = price:GetPrice()
		if(valid) then
			EliteShelves.Net.UpdateWeapon
				:Send(self:GetShelf(), anchor, numOrMessage)
		else
			EliteShelves.Notify(numOrMessage, NOTIFY_ERROR, 3)
		end
	end
end

function PANEL:OpenAdminTab()
	local txt = TDLib("DPanel", self.Body)
	txt:Stick(FILL)
	txt.Paint = function(s, w, h)
		local shelf = self:GetShelf()
		if(!IsValid(shelf)) then return end

		local pos = EntGetPos(shelf)

		draw.SimpleText(EliteShelves.Lang("perm_shelf"), "EliteShelvesWeaponTitle", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
		draw.SimpleText(pos.x..", "..pos.y..", "..pos.z, "EliteShelvesWeaponSubtitle", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	end

	local remove = TDLib("EliteShelvesButton", self.Body)
	remove:Stick(BOTTOM)
	remove:DockMargin(0, 2, 0, 0)
	remove:SetTall(32)
	remove:SetButtonText("remove")
	remove:SetButtonColor(EliteShelves.Config.Colors.Danger)
	remove.DoClick = function(s)
		EliteShelves.Net.RemovePermShelf
			:Send(self:GetShelf())
	end

	local save = TDLib("EliteShelvesButton", self.Body)
	save:Stick(BOTTOM)
	save:SetTall(32)
	save:SetButtonText("save")
	save:SetButtonColor(EliteShelves.Config.Colors.Success)
	save.DoClick = function(s)
		EliteShelves.Net.SavePermShelf
			:Send(self:GetShelf())
	end
end

function PANEL:SetupScroll()
	local scroll = TDLib("DScrollPanel", self.Body)
	scroll:Stick(FILL)

	local vbar = scroll:GetVBar()
	vbar.Paint = nil
	vbar:SetWide(4)

	local function paint(s, w, h)
		surface.SetDrawColor(255, 255, 255, 15)
		surface.DrawRect(0, 0, w, h)
	end

	vbar.btnUp.Paint = paint
	vbar.btnDown.Paint = paint
	vbar.btnGrip.Paint = paint

	return scroll
end

local blur = Material("pp/blurscreen")
function PANEL:Paint(w, h)
	if(EliteShelves.Config.Colors.BackgroundBlur) then
		local x, y = self:LocalToScreen(0, 0)
		local scrW, scrH = ScrW(), ScrH()

		surface.SetDrawColor(255, 255, 255)
		surface.SetMaterial(blur)

		for i = 1, 3 do
			blur:SetFloat("$blur", (i / 3) * 4)
			blur:Recompute()

			render.UpdateScreenEffectTexture()
			surface.DrawTexturedRect(x * -1, y * -1, scrW, scrH)
		end
	end

	surface.SetDrawColor(ColorAlpha(EliteShelves.Config.Colors.Background, EliteShelves.Config.Colors.BackgroundBlur && 180 || 255))
	surface.DrawRect(0, 0, w, h)

	surface.SetDrawColor(0, 0, 0, 100)
	surface.DrawOutlinedRect(0, 0, w, h)
end

function PANEL:Think()
	if(!IsValid(self:GetShelf())) then self:Remove() end
end

vgui.Register("EliteShelvesUI", PANEL, "EditablePanel")

local TAB = {}

AccessorFunc(TAB, "text", "Text")
AccessorFunc(TAB, "spawnIcon", "SpawnIcon")
AccessorFunc(TAB, "avatar", "Avatar")
AccessorFunc(TAB, "disabled", "Disabled")

AccessorFunc(TAB, "buttonColor", "ButtonColor")
AccessorFunc(TAB, "buttonText", "ButtonText")
AccessorFunc(TAB, "buttonOffset", "ButtonOffset", FORCE_NUMBER)

function TAB:Init()
	self:TDLib()
	self:Stick(TOP)
	self:DockMargin(0, 0, 0, 2)
	self:InvalidateParent(true)
	self:SetTall(48)

	self:SetButtonOffset(0)

	self.Overlay = TDLib("DButton", self)
	self.Overlay:SetSize(self:GetWide(), self:GetTall())
	self.Overlay:SetText("")
	self.Overlay:SetupTransition("Hover", 20, TDLibUtil.HoverFunc)
	self.Overlay.Paint = function(s, w, h)
		if(self:GetDisabled()) then return end

		local col = self:GetButtonColor()

		surface.SetDrawColor(ColorAlpha(col, s.Hover*25))
		surface.DrawRect(0, 0, w, h)

		local size = 16
		local margin = (h-size)/2
		local offset = h - s.Hover * h
		local x = math.floor(w-size-margin/2 + offset)
		TDLibUtil.DrawCircle(x, h/2, size, ColorAlpha(col, 100))
		draw.SimpleText(self:GetButtonText(), "EliteShelvesClosed", x, h/2-self:GetButtonOffset(), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.Overlay.DoClick = function(s) if(!self:GetDisabled()) then self:DoClick() end end
end

function TAB:SetSpawnIcon(mdl)
	self.Left = TDLib("SpawnIcon", self)
	self.Left:SetModel(mdl)
	self:InitLeft()
end

function TAB:SetAvatar(ply)
	self.Left = TDLib("DPanel", self)
	self.Left:CircleAvatar()
	self.Left:SetPlayer(ply, 64)
	self:InitLeft()
end

function TAB:InitLeft()
	self.Left:Stick(LEFT, 4)
	self.Left:SquareFromHeight()
end

function TAB:Paint(w, h)
	surface.SetDrawColor(255, 255, 255, 10)
	surface.DrawRect(0, 0, w, h)

	draw.SimpleText(self:GetText(), "EliteShelvesListEntry", h+4, h/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

vgui.Register("EliteShelvesTab", TAB, "DPanel")

local BUTTON = {}

AccessorFunc(BUTTON, "buttonText", "ButtonText")
AccessorFunc(BUTTON, "buttonColor", "ButtonColor")

function BUTTON:Init()
	self:TDLib():SetupTransition("Hover", 16, TDLibUtil.HoverFunc)
	self:SetText("")
end

function BUTTON:Paint(w, h)
	local col = self:GetButtonColor()

	surface.SetDrawColor(ColorAlpha(col, 40 + self.Hover*20))
	surface.DrawRect(0, 0, w, h)
	surface.DrawOutlinedRect(0, 0, w, h)

	draw.SimpleText(EliteShelves.Lang(self:GetButtonText()), "EliteShelvesButton", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

vgui.Register("EliteShelvesButton", BUTTON, "DButton")

EliteShelves.Net.ConfirmPurchase
	:Callback(function(shelf, weaponName, price, purchaseID)
		XeninUI:SimpleQuery("Confirm Purchase?", "Purchase " .. weaponName .. " for " .. DarkRP.formatMoney(tonumber(price)) .. "?", "Confirm", function()
			EliteShelves.Net.CompletePurchase
				:Send(shelf, purchaseID, true)
		end, "Cancel", function()
			EliteShelves.Net.CompletePurchase
				:Send(shelf, purchaseID, false)
		end)
	end)
