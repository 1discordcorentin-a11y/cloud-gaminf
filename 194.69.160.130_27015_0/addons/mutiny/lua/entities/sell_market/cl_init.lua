-- oink.industries
-- lua source: addons/mutiny/lua/entities/sell_market/cl_init.lua
include('shared.lua')

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local panel_width = 400
local panel_spacing = 20

surface.CreateFont("SellMarket_Font1", {
	font = "Montserrat",
	extended = false,
	size = 22,
	weight = 500,
	antialias = true,
})

surface.CreateFont("SellMarket_Font2", {
	font = "Verdana",
	extended = false,
	size = 16,
	weight = 0,
	antialias = true,
})

local color_40 = Color(40, 40, 40)
local color_50 = Color(50, 50, 50)
local color_60 = Color(60, 60, 60)
local color_100 = Color(100, 100, 100)
local color_green = Color(7, 201, 0)

local frame = vgui.Create("DFrame")
frame:SetTitle("PaintManual Test")
frame:SetSize(1896, 236)
frame:ShowCloseButton(false)
frame:SetTitle("")
frame:SetPaintedManually(true)
frame:SetMouseInputEnabled(false)
frame:SetKeyboardInputEnabled(false)
frame.Paint = function(s, w, h)
	draw.RoundedBox(0, 0, 0, w, h, color_40)
end

local items

local function updatePrices()
	if not (zmlab2 and zmlab2.config and zmlab2.config.MethTypes and zcm and zcm.config) then return end
	items = {}
	for k, v in pairs(zmlab2.config.MethTypes) do
		table.insert(items, {name=v.name, price=v.price})
	end
	for recipeID, basePrice in pairs(BLUES_PHARMA.CONFIG.SellPrices) do
		local namef
		if recipeID == 1 then
			namef = "Aspirin"
		elseif recipeID == 2 then
			namef = "Ibuprofen"
		elseif recipeID == 3 then
			namef = "Naproxen"
		elseif recipeID == 4 then
			namef = "Steroid"
		elseif recipeID == 5 then
			namef = "Vitamin"
		elseif recipeID == 6 then
			namef = "Corticosteroid"
		elseif recipeID == 7 then
			namef = "Dianabol"
		elseif recipeID == 8 then
			namef = "Anadrol"
		end
		table.insert(items, {name=namef, price=BLUES_PHARMA.CONFIG.SellPrices[recipeID]})
	end
	if(zrush) then
		for k, v in pairs(zrush.FuelTypes) do
			table.insert(items, {name=v.name, price=v.price})
		end
	end
	table.insert(items, {name="Fireworks", price=zcm.config.NPC.SellPrice["Default"]})
	table.insert(items, {name="Moonshine", price=SellMarket.MoonshinePrice})
	table.insert(items, {name="Gold", price=zgw.config.Lantern.GoldValue})
	if lean_updated and lean_updated.sellprice then
		table.insert(items, {name="Lean", price=lean_updated.sellprice.val})
	end
end

timer.Create("SellMarket_UpdateRollingDisplay", 1, 0, function()
	updatePrices()
end)

local panels = {}

local count = 1

timer.Create("SellMarket_CreateDisplay", 1, 0, function()
	if not (zmlab2 and zmlab2.config and zmlab2.config.MethTypes and items) then return end
	for k, v in ipairs(items) do
		local panel = vgui.Create("DPanel", frame)
		panel.Paint = function(s, w, h)
			draw.RoundedBox(0, 0, 0, w, h, color_50)
			draw.SimpleText(v.name, "SellMarket_Font1", 10, 10, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

			local price = DarkRP.formatMoney(items[k].price)
			surface.SetFont("SellMarket_Font1")
			local w, h = surface.GetTextSize(price)
			draw.SimpleText(price, "SellMarket_Font1", panel_width-10-w, 10, color_green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end
		panel:SetPos((count)*-(panel_width+panel_spacing), 0)
		panel:SetSize(panel_width, 236)
		table.insert(panels, panel)
		count = count + 1

		local graphCon = vgui.Create("DPanel", panel)
		graphCon:SetPos(20, 55)
		graphCon:SetSize(360, 158)
		graphCon.Paint = function(s, w, h)
			draw.RoundedBox(0, 0, 0, w, h, color_60)

			local timestamp = os.time()
			local minutes = timestamp % 3600
			local minutesRound = math.Round(minutes / 60)

			for i=0, 6 do
				surface.SetDrawColor(color_100)
				local lineX = i*60 - minutesRound
				if lineX > 360 or lineX < 0 then continue end
				surface.DrawLine(lineX, 0, lineX, 158)
			end

			for i=0, 6 do
				surface.SetDrawColor(color_100)
				surface.DrawLine(0, i*26.33, 360, i*26.33)
			end

			for i=0, 3 do
				local hour = timestamp - minutes
				hour = hour - (i*3600)
				local time = os.date("%H:%M", hour)
				surface.SetFont("SellMarket_Font2")
				local w, h = surface.GetTextSize(time)
				surface.SetTextColor(color_white)
				local textX = panel_width-40 - (w/2) - (i*60) - minutesRound
				if textX > 360 then continue end
				surface.SetTextPos(textX, 160)
				surface.DrawText(time)
			end

			local priceHistory = SellMarket.PriceHistory[items[k].name]
			if not priceHistory then return end
			local minPrice, maxPrice
			for k, v in ipairs(priceHistory) do
				if not minPrice then minPrice = v.price end
				if not maxPrice then maxPrice = v.price end
				if v.price < minPrice then minPrice = v.price end
				if v.price > maxPrice then maxPrice = v.price end
			end
			minPrice = SellMarket.Config.SellItems[items[k].name].MinPrice
			maxPrice = SellMarket.Config.SellItems[items[k].name].MaxPrice

			draw.SimpleText(DarkRP.formatMoney(maxPrice), "SellMarket_Font2", -10, -20, color_white)
			draw.SimpleText(DarkRP.formatMoney(minPrice), "SellMarket_Font2", -10, 160, color_white)

			local lastX, lastY
			for k, v in ipairs(priceHistory) do
				local timeDif = math.Round((timestamp - v.time) / 60)
				local newX = 360 - timeDif
				local yMultiplier = (v.price - minPrice) / (maxPrice - minPrice)
				local newY = 158 - yMultiplier * 158
				if lastX and lastY then
					surface.SetDrawColor(color_green)
					surface.DrawLine(lastX, lastY, newX, newY)
				end
				lastX = newX
				lastY = newY
			end
		end
	end
	timer.Remove("SellMarket_CreateDisplay")
end)

function ENT:Draw()
end

local positions = {}
function ENT:DrawTranslucent(flags)
	self:DrawModel()

	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	if VecDistToSqr(EntGetPos(lp), EntGetPos(self)) > 640000 then return end

	for k, v in pairs(panels) do
		positions[v] = positions[v] or v:GetX()
		positions[v] = positions[v] + .1/(.001/FrameTime())
		if positions[v] > 1896 then
			local lowest = 0
			for k, v in pairs(positions) do
				if v < lowest then lowest = v end
			end
			positions[v] = lowest - (panel_width + panel_spacing)
		end
		local x = positions[v]
		v:SetPos(x, 0)
	end

	local pos = EntGetPos(self)
	local ang = EntGetAngles(self)
	ang:RotateAroundAxis(ang:Up(), 90)
	cam.Start3D2D(pos + ang:Up()*2 - ang:Right()*47 - ang:Forward()*379, ang, .4)
		render.ClearStencil()
		render.SetStencilEnable(true)

		render.SetStencilWriteMask(0xFF)
		render.SetStencilTestMask(0xFF)
		render.SetStencilFailOperation(STENCILOPERATION_ZERO)
		render.SetStencilPassOperation(STENCILOPERATION_REPLACE)
		render.SetStencilZFailOperation(STENCILOPERATION_ZERO)
		render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_ALWAYS)
		render.SetStencilReferenceValue(1)

		surface.SetDrawColor(color_white)
		surface.DrawRect(0, 0, 1896, 236)

		render.SetStencilFailOperation(STENCILOPERATION_ZERO)
		render.SetStencilPassOperation(STENCILOPERATION_REPLACE)
		render.SetStencilZFailOperation(STENCILOPERATION_ZERO)
		render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_EQUAL)
		render.SetStencilReferenceValue(1)
		frame:PaintManual()
		render.SetStencilEnable(false)
	cam.End3D2D()
end
