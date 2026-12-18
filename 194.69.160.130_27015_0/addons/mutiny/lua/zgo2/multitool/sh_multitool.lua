-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/multitool/sh_multitool.lua
zgo2 = zgo2 or {}
zgo2.Multitool = zgo2.Multitool or {}

local vec01 = Vector(0, 0, -5)
local vec02 = Vector(0, 0, 5)
function zgo2.Multitool.PostionCheck(ent)

    local function AddTrace(l_pos,l_dir)
        local s_pos = ent:LocalToWorld(l_pos)
        local e_pos = ent:LocalToWorld(l_pos + l_dir)
        local c_trace = zclib.util.TraceLine({
            start = s_pos,
            endpos = e_pos,
            mask = MASK_SOLID_BRUSHONLY,
        }, "zgo2_PositionCheck")

        return c_trace and c_trace.Hit
    end

    local min, max = ent:GetCollisionBounds()

    local HasGround = true
    HasGround = AddTrace(Vector(min.x, min.y, min.z + 2), vec01)
    HasGround = AddTrace(Vector(max.x, min.y, min.z + 2), vec01)
    HasGround = AddTrace(Vector(max.x, max.y, min.z + 2), vec01)
    HasGround = AddTrace(Vector(min.x, max.y, min.z + 2), vec01)

    local AreaFree = true
    AreaFree = not AddTrace(Vector(min.x, min.y, max.z - 2), vec02)
    AreaFree = not AddTrace(Vector(max.x, min.y, max.z - 2), vec02)
    AreaFree = not AddTrace(Vector(max.x, max.y, max.z - 2), vec02)
    AreaFree = not AddTrace(Vector(min.x, max.y, max.z - 2), vec02)

    return HasGround and AreaFree
end

local function CanPlace(HitEntity)
	if zgo2.config.Shop.PlaceOnEntity then
		return true
	else
		if IsValid(HitEntity) then
			return false
		else
			return true
		end
	end
end

function zgo2.Multitool.IsPlaceTarget(ply,class,HitPos,HitEntity,category,ItemID)
	if not zclib.util.InDistance(HitPos, ply:GetPos(), 500) then return false end

	if not zgo2.Shop.List[category] then return end
	local data = zgo2.Shop.List[category].items[ItemID]
	if not data then return end

	if class == "zgo2_soil" and IsValid(HitEntity) and HitEntity:GetClass() == "zgo2_pot" then
		if HitEntity:GetHasSoil() then
			return false
		else
			return true
		end
	end

	if class == "zgo2_jar" and IsValid(HitEntity) and HitEntity:GetClass() == "zgo2_clipper" then return true end

	if class == "zgo2_seed" then
		if not IsValid(HitEntity) then return true end
		if HitEntity:GetClass() ~= "zgo2_pot" then return false end
		if not HitEntity:GetHasSoil() then return false end
		if IsValid(HitEntity:GetPlant()) then return false end

		if SERVER and not zgo2.Pot.GotPlaced(HitEntity) then
			zclib.Notify(ply,zgo2.language[ "PotsToRackRequierment" ], 1)
			return
		end

		return true
	end

	if class == "zgo2_battery" then
		if not IsValid(HitEntity) then
			if SERVER then zclib.Notify(ply,zgo2.language[ "BatteryToMachine" ], 1) end
			return false
		end

		if HitEntity:GetClass() ~= "zgo2_lamp" and HitEntity:GetClass() ~= "zgo2_clipper" then
			if SERVER then zclib.Notify(ply,zgo2.language[ "BatteryToMachine" ], 1) end
			return false
		end

		if HitEntity:GetPower() >= zgo2.config.Battery.Power then

			return false
		end

		if HitEntity:GetClass() == "zgo2_clipper" and not HitEntity:GetHasMotor() then
			if SERVER then zclib.Notify(ply,zgo2.language[ "ClipperNeedsMotor" ], 1) end
			return false
		end

		return true
	end

	if class == "zgo2_bulb" then
		if not IsValid(HitEntity) then
			if SERVER then zclib.Notify(ply,zgo2.language[ "BulbToSodiumLamp" ], 1) end
			return false
		end
		if HitEntity:GetClass() ~= "zgo2_lamp" then
			if SERVER then zclib.Notify(ply,zgo2.language[ "BulbToSodiumLamp" ], 1) end
			return false
		end
		return zgo2.Lamp.UsesBulbs(HitEntity)
	end

	if class == "zgo2_motor" then
		if not IsValid(HitEntity) then
			if SERVER then zclib.Notify(ply,zgo2.language[ "MotorToClipper" ], 1) end
			return false
		end
		if HitEntity:GetClass() ~= "zgo2_clipper" then
			if SERVER then zclib.Notify(ply,zgo2.language[ "MotorToClipper" ], 1) end
			return false
		end
		return not HitEntity:GetHasMotor()
	end

	if class == "zgo2_fuel" then
		if not IsValid(HitEntity) then return false end
		if HitEntity:GetClass() ~= "zgo2_generator" then return false end
		if zgo2.Generator.FuelLimitReached(HitEntity) then return false end
		return true
	end

	if class == "zgo2_pot" then
		if zgo2.config.Pot.RequiereRack then

			if not IsValid(HitEntity) then
				if SERVER then zclib.Notify(ply,zgo2.language[ "PotsToRackRequierment" ], 1) end
				return false
			end

			if HitEntity:GetClass() ~= "zgo2_rack" and HitEntity:GetClass() ~= "zgo2_tent" then
				if SERVER then zclib.Notify(ply,zgo2.language[ "PotsToRackRequierment" ], 1) end
				return false
			end

			if SERVER then
				if HitEntity:GetClass() == "zgo2_tent" and not zgo2.Tent.GetPotSpot(HitEntity) then return false end
				if HitEntity:GetClass() == "zgo2_rack" and not zgo2.Rack.GetPotSpot(HitEntity) then return false end
			end
		end
		return true
	end

	if class == "zgo2_lamp" then
		if zgo2.Lamp.TentOnly(data.id) then

			if not IsValid(HitEntity) then
				if SERVER then zclib.Notify(ply,zgo2.language[ "LampsToTentRequierment" ], 1) end
				return false
			end

			if HitEntity:GetClass() ~= "zgo2_tent" then
				if SERVER then zclib.Notify(ply,zgo2.language[ "LampsToTentRequierment" ], 1) end
				return false
			end

			if SERVER and not zgo2.Tent.GetLampSpot(HitEntity) then return false end

			return true
		else
			return CanPlace(HitEntity) , true
		end
	end

	if class == "zgo2_dryline" then
		if zgo2.config.Dryline.WorldOnly and (HitEntity and not HitEntity:IsWorld()) then
			return false
		else
			return true
		end
	end

	return CanPlace(HitEntity) , true
end

function zgo2.Multitool.IsHitTarget(ent, ply)
	if not IsValid(ent) then return false end

	local class = ent:GetClass()
	if class == "zgo2_plant" then return false end

	return true
end

local offsets = {
	["models/zerochain/props_growop2/zgo2_tent01.mdl"] = 90,
	["models/zerochain/props_growop2/zgo2_tent02.mdl"] = 90,
	["models/zerochain/props_growop2/zgo2_generator.mdl"] = 90,
	["models/zerochain/props_growop2/zgo2_watertank.mdl"] = 90,
	["models/zerochain/props_growop2/zgo2_watertank_small.mdl"] = 90,
	["models/zerochain/props_growop2/zgo2_rack.mdl"] = 90,
	["models/zerochain/props_growop2/zgo2_rack01.mdl"] = 90,
	["models/zerochain/props_growop2/zgo2_weedseeds.mdl"] = 90,
	["models/zerochain/props_growop2/zgo2_weedpacker.mdl"] = 180,
	["models/zerochain/props_growop2/zgo2_generator01.mdl"] = 90,
	["models/zerochain/props_growop2/zgo2_pump.mdl"] = 180,
	["models/zerochain/props_growop2/zgo2_led_lamp01.mdl"] = 180,
	["models/zerochain/props_growop2/zgo2_led_lamp02.mdl"] = 180,
	["models/zerochain/props_growop2/zgo2_led_lamp03.mdl"] = 180,

	["models/zerochain/props_growop2/zgo2_sodium_lamp01.mdl"] = 180,
	["models/zerochain/props_growop2/zgo2_sodium_lamp02.mdl"] = 180,
	["models/zerochain/props_growop2/zgo2_sodium_lamp03.mdl"] = 180,

	["models/zerochain/props_growop2/zgo2_lab.mdl"] = 90,

	["models/zerochain/props_growop2/zgo2_mixer.mdl"] = 90,
	["models/zerochain/props_growop2/zgo2_oven.mdl"] = 90,
}

function zgo2.Multitool.GetOffset(mdl)
	return offsets[mdl] or 0
end

if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local EntGetAngles = EntMeta.GetAngles
local EntGetClass = EntMeta.GetClass

local ACTIVE = Color(158, 53, 210)
local TEXT = Color(220, 220, 220)
local MUTED = Color(150, 150, 150)
local GREEN = Color(46, 204, 113)
local RED = Color(230, 58, 64)
local hoverCol = Color(255, 255, 255, 0)
local iconCol = Color(255, 255, 255, 255)

local ORDER = { "Seeds", "Pots", "Water", "Lamps", "Tents", "Processing", "Production" }
local NAMES = {
	Seeds = "Seeds",
	Pots = "Pots and racks",
	Water = "Water",
	Lamps = "Lamps and power",
	Tents = "Tents",
	Processing = "Processing",
	Production = "Production",
}

local function S(v)
	return math.Round(v * (ScrH() / 1080))
end

local function jf(n)
	return "JobCreator:" .. math.Clamp(math.Round(n * (ScrH() / 1080)), 6, 100)
end

local function textW(text, font)
	surface.SetFont(font)
	return (surface.GetTextSize(text))
end

local function fontH(font)
	surface.SetFont(font)
	local _, h = surface.GetTextSize("Ag")
	return h
end

local function fit(text, font, maxW)
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxW then return text end

	for n = #text - 1, 1, -1 do
		local cut = string.TrimRight(string.sub(text, 1, n)) .. "..."
		if surface.GetTextSize(cut) <= maxW then return cut end
	end

	return "..."
end

local function Hover(pnl, w, h, r)
	pnl.HoverAmt = Lerp(FrameTime() * 12, pnl.HoverAmt or 0, pnl:IsHovered() and 1 or 0)
	if pnl.HoverAmt > 0.01 then
		hoverCol.a = 9 * pnl.HoverAmt
		draw.RoundedBox(r, 0, 0, w, h, hoverCol)
	end
end

local function Categories(ply)
	local out, seen = {}, {}

	local function push(key)
		local cat = zgo2.Shop.List[key]
		if seen[key] or not cat or not cat.items then return end
		seen[key] = true

		local items = {}
		for id, data in SortedPairs(cat.items) do
			if data.mdl and zgo2.Shop.CanBuy(ply, key, id) then
				items[#items + 1] = { id = id, data = data }
			end
		end

		if #items > 0 then
			out[#out + 1] = { key = key, name = NAMES[key] or key, icon = cat.icon, items = items }
		end
	end

	for _, key in ipairs(ORDER) do push(key) end
	for key in SortedPairs(zgo2.Shop.List) do push(key) end

	return out
end

local function StatLine(data)
	if data.class == "zgo2_seed" then
		local plant = zgo2.Plant.GetData(data.id)
		if plant and plant.grow and plant.weed then
			return string.NiceTime(plant.grow.time) .. ", " .. plant.weed.amount .. (zgo2.config.UoM or "g")
		end
	elseif data.class == "zgo2_pot" then
		local parts = {}
		local speed, yield = zgo2.Pot.GetNiceTimeBoost(data.id), zgo2.Pot.GetNiceAmountBoost(data.id)
		if speed ~= "--%" then parts[#parts + 1] = "Speed " .. speed end
		if yield ~= "--%" then parts[#parts + 1] = "Yield " .. yield end
		if #parts > 0 then return table.concat(parts, ", ") end
	elseif data.class == "zgo2_watertank" and zgo2.Watertank and zgo2.Watertank.GetData then
		local tank = zgo2.Watertank.GetData(data.id)
		if tank and tank.Capacity then
			return "Holds " .. tank.Capacity .. ", refills " .. (tank.RefillRate or 0)
		end
	end
end

local function LightColor(data)
	if data.class ~= "zgo2_seed" then return end
	local plant = zgo2.Plant.GetData(data.id)
	if plant and plant.grow and plant.grow.pref_lightcolor_req then
		return plant.grow.pref_lightcolor_color
	end
end

local function CardName(data)
	local name = data.name or ""
	if data.class == "zgo2_seed" then name = string.gsub(name, "%s*%[[^%]]*%]$", "") end
	return name
end

local function Thumb(data)
	if data.class == "zgo2_seed" then
		local plant = zgo2.Plant.GetData(data.id)
		return { class = "zgo2_seed", model = "models/zerochain/props_growop2/zgo2_weedseeds.mdl", PlantID = plant and plant.uniqueid }
	elseif data.class == "zgo2_pot" then
		local pot = zgo2.Pot.GetData(data.id)
		return { class = "zgo2_pot", model = zgo2.Pot.GetModel(data.id), PotID = pot and pot.uniqueid }
	end

	return { class = data.class, model = data.mdl }
end

zclib.Hook.Add("zclib_PreRenderStartProductImage", "MutinyGrowShop_SeedBud", function(ItemData)
	local plant = ItemData and ItemData.class == "zgo2_seed" and ItemData.PlantID and zgo2.Plant.GetData(ItemData.PlantID)
	if plant and zgo2.Plant.CachedMaterials and zgo2.Plant.CachedMaterials["zgo2_plant_bud_dried_" .. plant.uniqueid] == nil then
		zgo2.Plant.RebuildMaterial(plant, false, true)
	end
end)

function zgo2.Multitool.OpenMenu(CurrentKey)
	if IsValid(zgo2.Multitool.Frame) then zgo2.Multitool.Frame:Remove() end
	if not XeninUI or not zgo2.Shop or not zgo2.Shop.List then return end

	local ply = LocalPlayer()
	local cats = Categories(ply)

	if isstring(CurrentKey) then zgo2.Multitool.LastCategory = CurrentKey end

	local frame = vgui.Create("XeninUI.Frame")
	frame:SetSize(math.min(S(860), ScrW() - S(40)), math.min(S(580), ScrH() - S(40)))
	frame:Center()
	frame:SetTitle("Grow Shop")
	frame:MakePopup()
	frame:SetAlpha(0)
	frame:AlphaTo(255, 0.18, 0)
	frame.MutinyNoResize = true
	frame.MutinyNoPiP = true
	zgo2.Multitool.Frame = frame

	local rowFont, labelFont = jf(16), jf(14)
	local nameFont, priceFont, statFont = jf(16), jf(15), jf(13)

	local body = frame:Add("Panel")
	body:Dock(FILL)
	body:DockPadding(S(12), S(12), S(12), S(12))

	local side = body:Add("Panel")
	side:Dock(LEFT)
	side:SetWide(S(200))
	side:DockMargin(0, 0, S(12), 0)
	side:DockPadding(S(8), S(8), S(8), S(8))
	side.Paint = function(_, w, h)
		draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
	end

	local main = body:Add("Panel")
	main:Dock(FILL)
	main:DockPadding(S(12), S(10), S(12), S(12))
	main.Paint = function(_, w, h)
		draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
	end

	local current

	local head = main:Add("Panel")
	head:Dock(TOP)
	head:SetTall(math.max(S(24), fontH(labelFont) + S(4)))
	head:DockMargin(S(2), 0, 0, S(6))
	head.Paint = function(_, w, h)
		if not current then return end
		draw.SimpleText(string.upper(current.name), labelFont, 0, h / 2, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local scroll = main:Add("XeninUI.ScrollPanel")
	scroll:Dock(FILL)

	local grid = scroll:Add("DIconLayout")
	grid:Dock(TOP)
	grid:SetSpaceX(S(8))
	grid:SetSpaceY(S(8))

	if #cats == 0 then
		head.Paint = function(_, w, h)
			draw.SimpleText("Nothing in this shop is available to your job", labelFont, 0, h / 2, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	local pad, gap = S(8), S(8)

	local function AddCard(cat, entry)
		local data = entry.data
		local priceText = DarkRP.formatMoney(math.floor(data.price or 0))
		local stat = StatLine(data)
		local light = LightColor(data)
		local cardName = CardName(data)

		local card = grid:Add("DButton")
		card:SetText("")
		card.Limit = zgo2.Shop.ReachedLimit(ply, cat.key, entry.id)
		card.NextCheck = CurTime() + 1

		card.Think = function(s)
			if CurTime() < s.NextCheck then return end
			s.NextCheck = CurTime() + 1
			s.Limit = zgo2.Shop.ReachedLimit(ply, cat.key, entry.id)
		end

		card.Paint = function(s, w, h)
			local wellH = math.Round((w - pad * 2) * 0.78)
			draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Primary)
			if not s.Limit then Hover(s, w, h, S(8)) end

			draw.RoundedBox(S(6), pad, pad, w - pad * 2, wellH, XeninUI.Theme.Background)

			local x, y = pad + S(2), pad + wellH + S(8)
			draw.SimpleText(fit(cardName, nameFont, w - x - pad), nameFont, x, y, TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			y = y + fontH(nameFont) + S(2)

			if s.Limit then
				draw.SimpleText("Limit reached", priceFont, x, y, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			else
				local afford = not ply.canAfford or ply:canAfford(data.price or 0)
				draw.SimpleText(priceText, priceFont, x, y, afford and GREEN or RED, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			end

			if stat then
				y = y + fontH(priceFont) + S(2)
				local dot = light and S(8) or 0
				local text = fit(stat, statFont, w - x - pad - (light and dot + S(6) or 0))
				draw.SimpleText(text, statFont, x, y, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

				if light then
					local tx = x + textW(text, statFont) + S(6)
					draw.RoundedBox(math.floor(dot / 2), tx, y + math.floor((fontH(statFont) - dot) / 2), dot, dot, light)
				end
			end
		end

		local inset = S(10)
		local img = card:Add("DImage")
		img:SetKeepAspect(true)
		img:SetMouseInputEnabled(false)
		img.PaintOver = function(s)
			s:SetAlpha(card.Limit and 90 or 255)
		end

		card.PerformLayout = function(s, w, h)
			local well = w - pad * 2
			img:SetPos(pad + inset, pad + S(4))
			img:SetSize(well - inset * 2, math.Round(well * 0.78) - S(8))
		end

		local path = zclib.Snapshoter.Get(Thumb(data), img)
		img:SetImage(path or "materials/zerochain/zerolib/ui/icon_loading.png")

		card.DoClick = function(s)
			if s.Limit then
				surface.PlaySound("buttons/button10.wav")
				return
			end

			surface.PlaySound("UI/buttonclick.wav")
			zgo2.Multitool.LastCategory = cat.key
			frame:Remove()

			zgo2.Multitool.BuyItem(cat.key, entry.id, data, function()
				zgo2.Multitool.OpenMenu(cat.key)
			end)
		end
	end

	local fittedW, fittedH

	local function Fit()
		if not current then return end

		local sw, sh = scroll:GetWide(), scroll:GetTall()
		fittedW, fittedH = sw, sh
		if sw <= 0 then return end

		local hasStat = false
		for _, entry in ipairs(current.items) do
			if StatLine(entry.data) then hasStat = true break end
		end

		local function Measure(avail)
			local cols = math.max(2, math.floor((avail + gap) / (S(160) + gap)))
			local cw = math.floor((avail - gap * (cols - 1)) / cols)
			local ch = pad + math.Round((cw - pad * 2) * 0.78) + S(8) + fontH(nameFont) + S(2) + fontH(priceFont) + pad
			if hasStat then ch = ch + fontH(statFont) + S(2) end
			local rows = math.ceil(#current.items / cols)
			return cw, ch, rows * ch + (rows - 1) * gap
		end

		local cw, ch, total = Measure(sw)
		if total > sh then
			local bar = scroll.GetVBar and IsValid(scroll:GetVBar()) and scroll:GetVBar():GetWide() or 12
			cw, ch = Measure(sw - bar - S(6))
		end

		for _, card in ipairs(grid:GetChildren()) do
			card:SetSize(cw, ch)
		end

		grid:Layout()
	end

	main.Think = function()
		if scroll:GetWide() ~= fittedW or scroll:GetTall() ~= fittedH then Fit() end
	end

	local function Select(cat)
		current = cat
		zgo2.Multitool.LastCategory = cat.key
		grid:Clear()

		for _, entry in ipairs(cat.items) do
			AddCard(cat, entry)
		end

		Fit()

		local vbar = scroll.GetVBar and scroll:GetVBar()
		if IsValid(vbar) then vbar:SetScroll(0) end
	end

	if zgo2.Shop.List["Sell"] then
		local remove = side:Add("XeninUI.ButtonV2")
		remove:Dock(BOTTOM)
		remove:SetTall(S(36))
		remove:SetText("Remove an item")
		remove:SetFont(rowFont)
		remove:SetRoundness(6)
		remove:SetSolidColor(XeninUI.Theme.Primary)
		remove:SetTextColor(TEXT)
		remove.DoClick = function()
			surface.PlaySound("UI/buttonclick.wav")
			frame:Remove()
			zgo2.Multitool.SellItem()
		end
	end

	for _, cat in ipairs(cats) do
		local row = side:Add("DButton")
		row:SetText("")
		row:Dock(TOP)
		row:SetTall(S(38))
		row:DockMargin(0, 0, 0, S(4))
		row.Paint = function(s, w, h)
			local active = current == cat

			if active then
				draw.RoundedBox(S(6), 0, 0, w, h, ACTIVE)
			else
				Hover(s, w, h, S(6))
			end

			local mat = cat.icon and zclib.Materials.Get(cat.icon)
			local size = S(18)
			if mat then
				iconCol.a = active and 255 or 190
				surface.SetDrawColor(iconCol)
				surface.SetMaterial(mat)
				surface.DrawTexturedRect(S(10), math.floor((h - size) / 2), size, size)
			end

			draw.SimpleText(fit(cat.name, rowFont, w - S(46)), rowFont, S(38), h / 2, active and color_white or TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
		row.DoClick = function()
			if current == cat then return end
			surface.PlaySound("UI/buttonclick.wav")
			Select(cat)
		end
	end

	frame:InvalidateLayout(true)
	body:InvalidateLayout(true)
	main:InvalidateLayout(true)

	local start = cats[1]
	for _, cat in ipairs(cats) do
		if cat.key == zgo2.Multitool.LastCategory then start = cat break end
	end

	if start then Select(start) end
end

function zgo2.Multitool.SecondaryAttack(Multitool)
	if LocalPlayer().zgo2_LockSwep and LocalPlayer().zgo2_LockSwep > CurTime() then return end
	if IsValid(zgo2.Multitool.Frame) then return end

	zgo2.Multitool.OpenMenu(zgo2.Multitool.LastCategory)
end

function zgo2.Multitool.Holster(Multitool)
	if not IsFirstTimePredicted() then return end
	zclib.PointerSystem.Stop()
end

function zgo2.Multitool.BuyItem(category,itemid,ItemData,OnClose)

	local ply = LocalPlayer()

	local ItemScale = 1
	if ItemData.class == "zgo2_pot" then
		local dat = zgo2.Pot.GetData(ItemData.id)
		ItemScale =  dat.scale or 1
	end

	local label = "Buy " .. (ItemData.name or "item") .. " for " .. DarkRP.formatMoney(math.floor(ItemData.price or 25))

	zclib.PointerSystem.Start(ply, function()

		zclib.PointerSystem.Data.MainColor = GREEN
		zclib.PointerSystem.Data.ActionName = label
		zclib.PointerSystem.Data.CancelName = "Back to shop"
	end, function()

		net.Start("zgo2.Shop.Purchase")
		net.WriteString(category)
		net.WriteUInt(itemid,32)
		net.SendToServer()
	end, function()

		local IsPlaceTarget,SnapToEntity = zgo2.Multitool.IsPlaceTarget(ply,ItemData.class,zclib.PointerSystem.Data.Pos,zclib.PointerSystem.Data.HitEntity,category,itemid)

		zclib.PointerSystem.Data.MainColor = IsPlaceTarget and GREEN or RED

		ply.zgo2_LockSwep = CurTime() + 1

		if IsValid(zclib.PointerSystem.Data.PreviewModel) then

			local ent = zclib.PointerSystem.Data.HitEntity

			if zgo2.Multitool.IsHitTarget(ent, ply) and IsPlaceTarget then
				if SnapToEntity then
					zclib.PointerSystem.Data.PreviewModel:SetModel(ItemData.mdl)
					zclib.PointerSystem.Data.PreviewModel:SetColor(zclib.PointerSystem.Data.MainColor)

					local ang = (ply:GetPos() - zclib.PointerSystem.Data.Pos):Angle()
					ang = Angle(0, 180 + ang.y + zgo2.Multitool.GetOffset(zclib.PointerSystem.Data.PreviewModel:GetModel()), 0)

					zclib.PointerSystem.Data.PreviewModel:SetPos(zclib.PointerSystem.Data.Pos)
					zclib.PointerSystem.Data.PreviewModel:SetAngles(ang)
					zclib.PointerSystem.Data.PreviewModel:SetModelScale(1)
				else
					zclib.PointerSystem.Data.PreviewModel:SetModel(ent:GetModel())
					zclib.PointerSystem.Data.PreviewModel:SetColor(zclib.PointerSystem.Data.MainColor)
					zclib.PointerSystem.Data.PreviewModel:SetPos(ent:GetPos())
					zclib.PointerSystem.Data.PreviewModel:SetAngles(EntGetAngles(ent))
					zclib.PointerSystem.Data.PreviewModel:SetModelScale(ent:GetModelScale() or 1)
				end

			else
				zclib.PointerSystem.Data.PreviewModel:SetModel(ItemData.mdl)
				zclib.PointerSystem.Data.PreviewModel:SetColor(zclib.PointerSystem.Data.MainColor)

				local ang,pos
				if ItemData.class == "zgo2_dryline" then
					ang = zclib.PointerSystem.Data.Ang
					pos = zclib.PointerSystem.Data.Pos
				else
					ang = (ply:GetPos() - zclib.PointerSystem.Data.Pos):Angle()
					ang = Angle(0, 180 + ang.y + zgo2.Multitool.GetOffset(zclib.PointerSystem.Data.PreviewModel:GetModel()), 0)
					pos = zclib.PointerSystem.Data.Pos
				end

				local min,max = zclib.PointerSystem.Data.PreviewModel:GetCollisionBounds()
				local height = math.abs(min.z) + math.abs(max.z)

				zclib.PointerSystem.Data.PreviewModel:SetPos(pos + Vector(0,0,height - math.abs(max.z)))
				zclib.PointerSystem.Data.PreviewModel:SetAngles(ang)
				zclib.PointerSystem.Data.PreviewModel:SetModelScale(ItemScale)
			end
		end
	end, nil, function()

		pcall(OnClose)
	end)
end

function zgo2.Multitool.SellItem()

	if IsValid(zgo2.Multitool.Frame) then zgo2.Multitool.Frame:Remove() end

	local ply = LocalPlayer()

	local function GetNearestEnt()
		local ent
		for k,v in ipairs(ents.FindInSphere(zclib.PointerSystem.Data.Pos,5)) do
			if IsValid(v) and v.zgo2_shop_price then
				ent = v
				break
			end
		end
		return ent
	end

	zclib.PointerSystem.Start(ply, function()

		zclib.PointerSystem.Data.MainColor = RED
		zclib.PointerSystem.Data.ActionName = "Aim at an item to remove"
		zclib.PointerSystem.Data.CancelName = "Back to shop"
	end, function()

		local ent = GetNearestEnt()
		if not IsValid(ent) then return end

		net.Start("zgo2.Shop.Sell")
		net.WriteEntity(ent)
		net.SendToServer()
	end, function()

		if IsValid(zclib.PointerSystem.Data.PreviewModel) then

			local ent = GetNearestEnt()

			local IsSellTarget = IsValid(ent) and zgo2.Shop.IsItem[EntGetClass(ent)]
			zclib.PointerSystem.Data.MainColor = RED

			if IsSellTarget then
				zclib.PointerSystem.Data.ActionName = "Remove it, no refund"

				zclib.PointerSystem.Data.PreviewModel:SetModel(ent:GetModel())
				zclib.PointerSystem.Data.PreviewModel:SetColor(zclib.PointerSystem.Data.MainColor)
				zclib.PointerSystem.Data.PreviewModel:SetPos(ent:GetPos())
				zclib.PointerSystem.Data.PreviewModel:SetAngles(EntGetAngles(ent))
				zclib.PointerSystem.Data.PreviewModel:SetModelScale(ent:GetModelScale() or 1)
				zclib.PointerSystem.Data.PreviewModel:SetNoDraw(false)
			else
				zclib.PointerSystem.Data.ActionName = "Aim at an item to remove"
				zclib.PointerSystem.Data.PreviewModel:SetNoDraw(true)
			end
		end
	end, nil, function()

		zgo2.Multitool.OpenMenu(zgo2.Multitool.LastCategory)
	end)
end

local tabletAlpha = 0
local tabletSegments = { { "Right click", "Open the grow shop" } }

hook.Add("HUDPaint", "zgo2.Multitool.Hint", function()
	local lp = LocalPlayer()
	if not IsValid(lp) or not MutinyDrugs or not MutinyDrugs.Prompt then return end

	local wep = lp:GetActiveWeapon()
	local show = lp:Alive() and IsValid(wep) and wep:GetClass() == "zgo2_multitool"
		and not IsValid(zgo2.Multitool.Frame)
		and not (zclib.PointerSystem and zclib.PointerSystem.Data and zclib.PointerSystem.Data.From)
		and not vgui.CursorVisible()

	tabletAlpha = Lerp(FrameTime() * 10, tabletAlpha, show and 1 or 0)
	if tabletAlpha < 0.02 then return end

	MutinyDrugs.Prompt(tabletSegments, ScrW() / 2, ScrH() * 0.8, ACTIVE, tabletAlpha, true)
end)

