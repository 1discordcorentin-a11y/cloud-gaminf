-- oink.industries
-- lua source: addons/mutiny/lua/ldt_radio/client/cl_utils.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

LDT_Radio.Config.Scrw, LDT_Radio.Config.Scrh = ScrW(), ScrH()
LDT_Radio.RadiosDisabled = false
LDT_Radio.RadiosNearYour = {}
LDT_Radio.FavouriteRadios = {}

function LDT_Radio.GetHeight(num)
    return (LDT_Radio.Config.Scrh*(num / 1080))
end

function LDT_Radio.GetWidth(num)
    return (LDT_Radio.Config.Scrw*(num / 1920))
end

local fontSize = {24, 26, 30, 40, 50}
local fontSizeBold = {30, 40}
local function CreateFonts()
	for k,v in ipairs(fontSize) do
		surface.CreateFont("WorkSans"..v, {font = "Work Sans Regular",    size = LDT_Radio.GetWidth(v),     weight = 500,	antialias = true})
	end

    for k,v in ipairs(fontSizeBold) do
		surface.CreateFont("WorkSans"..v.."-Bold", {font = "Work Sans Bold",    size = LDT_Radio.GetWidth(v),     weight = 500})
	end
end
CreateFonts()

hook.Add( "OnScreenSizeChanged", "LDT_Radio.OnScreenSizeChanged_ChnageFont", function()
    LDT_Radio.Config.Scrw, LDT_Radio.Config.Scrh = ScrW(), ScrH()
    CreateFonts()
end)

function LDT_Radio.Circle( x, y, radius, seg )
	local cir = {}

	table.insert( cir, { x = x, y = y, u = 0.5, v = 0.5 } )
	for i = 0, seg do
		local a = math.rad( ( i / seg ) * -360 )
		table.insert( cir, { x = x + math.sin( a ) * radius, y = y + math.cos( a ) * radius, u = math.sin( a ) / 2 + 0.5, v = math.cos( a ) / 2 + 0.5 } )
	end

	local a = math.rad( 0 )
	table.insert( cir, { x = x + math.sin( a ) * radius, y = y + math.cos( a ) * radius, u = math.sin( a ) / 2 + 0.5, v = math.cos( a ) / 2 + 0.5 } )

	surface.DrawPoly( cir )
end
