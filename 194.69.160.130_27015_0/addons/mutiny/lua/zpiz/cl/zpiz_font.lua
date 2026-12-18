-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/cl/zpiz_font.lua
if not CLIENT then return end

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

surface.CreateFont("zpiz_oven_font01", {
	font = "Marlett",
	extended = false,
	size = 15,
	weight = 1000,
	antialias = true,
	outline = false
})

surface.CreateFont("zpiz_pizza_font01", {
	font = "Marlett",
	extended = false,
	size = 50,
	weight = 1000,
	antialias = true,
	outline = false
})

surface.CreateFont("zpiz_plate_font02", {
	font = "Marlett",
	extended = false,
	size = 60,
	weight = 1000,
	antialias = true,
	outline = false
})

surface.CreateFont("zpiz_vgui_font01", {
	font = "Marlett",
	extended = false,
	size = ScreenScale(25),
	weight = ScreenScale(300),
	antialias = true,
	outline = false
})

surface.CreateFont("zpiz_vgui_font02", {
	font = "Marlett",
	extended = false,
	size = ScreenScale(18),
	weight = ScreenScale(300),
	antialias = true,
	outline = false
})

surface.CreateFont("zpiz_vgui_font03", {
	font = "Marlett",
	extended = false,
	size = ScreenScale(10),
	weight = ScreenScale(300),
	antialias = true,
	outline = false
})

surface.CreateFont("zpiz_vgui_font04", {
	font = "Marlett",
	extended = false,
	size = ScreenScale(7),
	weight = ScreenScale(100),
	antialias = true,
	outline = false
})

surface.CreateFont("zpiz_vgui_font05", {
	font = "Marlett",
	extended = false,
	size = ScreenScale(20),
	weight = ScreenScale(300),
	antialias = true,
	outline = false
})

surface.CreateFont("zpiz_vgui_item_title", {
	font = "Marlett",
	extended = false,
	size = ScreenScale(15),
	weight = ScreenScale(300),
	antialias = true,
	outline = false
})

