-- oink.industries
-- lua source: addons/mutiny/lua/titlestore_core/dermas/cl_fonts.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local surface = surface

surface.CreateFont( "titlestore120", {
	font = TitleStore.Config.Font,
	size = 120,
	weight = 100
})
surface.CreateFont( "titlestore40", {
	font = TitleStore.Config.Font,
	size = 40,
	weight = 100
})
surface.CreateFont( "titlestore30", {
	font = TitleStore.Config.Font,
	size = 30,
	weight = 100
})

surface.CreateFont( "titlestore25", {
	font = TitleStore.Config.Font,
	size = 25,
	weight = 100
})

surface.CreateFont( "titlestore15", {
	font = TitleStore.Config.Font,
	size = 15,
	weight = 100
})

surface.CreateFont( "titlestore"..TitleStore.Config.DefaultTitleFont.."120", {
	font = TitleStore.Config.DefaultTitleFont,
	size = 120,
	weight = 100
})

surface.CreateFont( "titlestore"..TitleStore.Config.DefaultTitleFont.."25", {
	font = TitleStore.Config.DefaultTitleFont,
	size = 25,
	weight = 100
})

for k,v in pairs(TitleStore.Config.Fonts) do
	surface.CreateFont( "titlestore"..k.."120", {
		font = k,
		size = 120,
		weight = 100
	})

	surface.CreateFont( "titlestore"..k.."25", {
		font = k,
		size = 25,
		weight = 100
	})
end

