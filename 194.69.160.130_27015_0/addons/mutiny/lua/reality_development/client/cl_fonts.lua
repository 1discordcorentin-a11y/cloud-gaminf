-- oink.industries
-- lua source: addons/mutiny/lua/reality_development/client/cl_fonts.lua
surface.CreateFont("RD_FONTS_CORE_OVERHEAD", {
    font = "Good Times Rg",
    extended = false,
    size = 40,
    weight = 500,
    blursize = 0,
    scanlines = 0,
    antialias = true
})
surface.CreateFont("RD_FONTS_CORE_OVERHEAD_SMALL", {
    font = "Good Times Rg",
    extended = false,
    size = 20,
    weight = 500,
    blursize = 0,
    scanlines = 0,
    antialias = true
})

surface.CreateFont( "RD_FONTS_CORE_LABEL_LOWER", {
    font = "Montserrat",
    size = ScrW() * 0.012,
    weight = 0,
    blursize = 0,
    scanlines = 0,
    antialias = true,
    extended = true,
} )

surface.CreateFont("RD_FONTS_CORE_PROPERTY_TABS", {
    font = "Montserrat",
    size = ScrW() * 0.01,
    weight = 0,
    blursize = 0,
    scanlines = 0,
    antialias = true,
    extended = true,
})
