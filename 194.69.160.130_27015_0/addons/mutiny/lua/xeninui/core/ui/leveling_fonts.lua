-- oink.industries
-- lua source: addons/mutiny/lua/xeninui/core/ui/leveling_fonts.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local function CreateFont(name, size, outline, weight, mergeTbl)
	local tbl = {
		font = "Montserrat Medium",

		size = size + 2,
		weight = weight or 500,
		extended = true,
        outline = outline
	}

	if mergeTbl then
		table.Merge(tbl, mergeTbl)
	end

	surface.CreateFont(name, tbl)
end

local function ScreenScale( number, min, max )
    number = number*(ScrW()/1750)

    if( min and max ) then
        return math.Clamp( number, min, max )
    elseif( min or max ) then
        return min and math.max( min, number ) or math.min( max, number )
    else
        return number
    end
end

local function createFonts()
    for i = 1, 30 do
        CreateFont("Leveling_" .. i, ScreenScale( i ), false, 500)
    end

    for i = 1, 30 do
        CreateFont("Leveling_" .. i .. "O", ScreenScale( i ), true, 500)
    end
end
createFonts()

hook.Add( "OnScreenSizeChanged", "Leveling.OnScreenSizeChanged.Fonts", createFonts )
