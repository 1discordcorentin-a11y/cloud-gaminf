-- oink.industries
-- lua source: addons/mutiny/lua/lean_production/cl_fonts.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

surface.CreateFont("lean_top",{
	font = "Arial",
	size = 75,
	antialias = true
})
surface.CreateFont("lean_ingredients",{
	font = "Marlett",
	size = 75,
	antialias = true
})
