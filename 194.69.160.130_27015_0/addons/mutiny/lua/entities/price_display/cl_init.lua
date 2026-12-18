-- oink.industries
-- lua source: addons/mutiny/lua/entities/price_display/cl_init.lua
include('shared.lua')

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

surface.CreateFont("SellMarket_Font3", {
	font = "Montserrat",
	extended = false,
	size = 55,
	weight = 500,
	antialias = true,
})

surface.CreateFont("SellMarket_Font4", {
	font = "Montserrat",
	extended = false,
	size = 75,
	weight = 500,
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
	local methItems = {}
	local fuelItems = {}
	local barItems = {}
        local pillItems = {}
	local otherItems = {}
	if (BLUES_PHARMA) then
		for i ,v in pairs(BLUES_PHARMA.CONFIG.SellPrices) do
			table.insert(pillItems, {name=BLUES_PHARMA.Medicines[i].name, price=v})
		end
		table.insert(items, {name="Pills", items=pillItems})

	end
	for k, v in pairs(zmlab2.config.MethTypes) do
		table.insert(methItems, {name=v.name, price=v.price})
	end
	if(zrush) then
		for k, v in pairs(zrush.FuelTypes) do
			table.insert(fuelItems, {name=v.name, price=v.price})
		end
	end
	table.insert(otherItems, {name="Fireworks", price=zcm.config.NPC.SellPrice["Default"]})
	table.insert(otherItems, {name="Moonshine", price=SellMarket.MoonshinePrice})
	if lean_updated and lean_updated.sellprice then
		table.insert(otherItems, {name="Lean", price=lean_updated.sellprice.val})
	end

	table.insert(items, {name="Meth", items=methItems})
	table.insert(items, {name="Oil", items=fuelItems})
	table.insert(items, {name="Mining", items=barItems})
	table.insert(items, {name="Misc", items=otherItems})
end

updatePrices()
timer.Create("SellMarket_UpdatePricesDisplay", 1, 0, function()
	updatePrices()
end)

function ENT:Draw()
	self:DrawModel()

	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	if VecDistToSqr(EntGetPos(lp), EntGetPos(self)) > 640000 then return end

	local pos = EntGetPos(self)
	local ang = EntGetAngles(self)
	ang:RotateAroundAxis(ang:Up(), 180)
	cam.Start3D2D(pos + ang:Up()*2 - ang:Right()*94.8 - ang:Forward()*47.3, ang, .0999)
		draw.RoundedBox(0, 0, 0, 948, 1897, color_40)
		draw.RoundedBox(0, 8, 8, 948-16, 1897-16, color_50)
		draw.RoundedBox(0, 13, 13, 948-26, 1897-26, color_40)
		local y = 20
		for k, v in pairs(items) do
			draw.SimpleText(v.name, "SellMarket_Font4", 20, y, color_white)
			y = y + 70

			for i, j in pairs(v.items) do
				draw.SimpleText(j.name, "SellMarket_Font3", 40, y, color_white)
				draw.SimpleText(DarkRP.formatMoney(j.price), "SellMarket_Font3", 920, y, color_green, TEXT_ALIGN_RIGHT)
				y = y + 50
			end
			y = y + 25
		end
	cam.End3D2D()
end
