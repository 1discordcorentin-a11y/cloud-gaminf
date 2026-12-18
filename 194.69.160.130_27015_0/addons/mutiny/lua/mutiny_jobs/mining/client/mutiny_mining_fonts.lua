-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/mutiny_mining_fonts.lua
local Mutiny_Mining_FontSizes = { "6", "7", "8", "9", "10", "12", "14" }
local function Mutiny_Mining_CreateFonts()
	for k, font in ipairs( Mutiny_Mining_FontSizes ) do
		local font_path = "Open Sans"
		local boldness = 500
		surface.CreateFont( "Mutiny_Mining_Font_Size".. font, {
			font = font_path,
			size = ScreenScale( font ),
			weight = boldness
		} )
	end
end
Mutiny_Mining_CreateFonts()
surface.CreateFont( "Mutiny_Mining_Font_3D2D_35", {
    font = "Open Sans",
    size = 35,
    weight = 500
} )
surface.CreateFont( "Mutiny_Mining_Font_3D2D_60", {
    font = "Open Sans",
    size = 60,
    weight = 500
} )
surface.CreateFont( "Mutiny_Mining_Font_3D2D_100", {
    font = "Open Sans",
    size = 100,
    weight = 500
} )
surface.CreateFont( "Mutiny_Mining_Font_3D2D_120", {
    font = "Open Sans",
    size = 120,
    weight = 500
} )
surface.CreateFont( "Mutiny_Mining_Font_3D2D_300", {
    font = "Open Sans",
    size = 300,
    weight = 500
} )
surface.CreateFont( "Mutiny_Mining_Font_Toolgun", {
    font = "Open Sans",
    size = 30,
    weight = 500
} )
local function Mutiny_Mining_OnScreenSizeChanged()
	MUTINY_Mining.ScrW = ScrW()
	MUTINY_Mining.ScrH = ScrH()
    Mutiny_Mining_CreateFonts()
end
hook.Add( "OnScreenSizeChanged", "MUTINY_Mining_OnScreenSizeChanged", Mutiny_Mining_OnScreenSizeChanged )
local function MUTINY_Mining_CreateXeninFonts()
    local fonts = {
        {"Mutiny.Mining.TitleLarge", 36},
        {"Mutiny.Mining.Title", 28},
        {"Mutiny.Mining.Subtitle", 20},
        {"Mutiny.Mining.Body", 16},
        {"Mutiny.Mining.Small", 14},
        {"Mutiny.Mining.Button", 18},
        {"Mutiny.Mining.Header", 24},
        {"Mutiny.Mining.Value", 32},
        {"Mutiny.Mining.Tab", 16},
    }
    for _, v in ipairs(fonts) do
        if XeninUI and XeninUI.CreateFont then
            XeninUI:CreateFont(v[1], v[2])
        else
            surface.CreateFont(v[1], {
                font = "Montserrat Medium",
                size = v[2] + 2,
                weight = 500,
                extended = true
            })
        end
    end
end
MUTINY_Mining_CreateXeninFonts()
