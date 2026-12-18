-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/core/other.lua
if CHIFUMAS_LOADED then return end

local function CreateFonts()
	local ss = ScrH() / 1080

	surface.CreateFont("chifumas_15r", {font = chifumas.config.Font, extended = true, size = math.Round(15 * ss), antialias = true})

	surface.CreateFont("chifumas_16r", {font = chifumas.config.Font, extended = true, size = math.Round(16 * ss), antialias = true})

	surface.CreateFont("chifumas_19r", {font = chifumas.config.Font, extended = true, size = math.Round(19 * ss), antialias = true})

	surface.CreateFont("chifumas_20r", {font = chifumas.config.Font, extended = true, size = math.Round(20 * ss), antialias = true})

	surface.CreateFont("chifumas_24r", {font = chifumas.config.Font, extended = true, size = math.Round(24 * ss), antialias = true})
	surface.CreateFont("chifumas_24s", {font = chifumas.config.Font, extended = true, size = math.Round(24 * ss), blursize = math.Round(4 * ss), antialias = true})

	surface.CreateFont("chifumas_32b", {font = chifumas.config.Font, extended = true, size = math.Round(32 * ss), antialias = true})
	surface.CreateFont("chifumas_32sb", {font = chifumas.config.Font, extended = true, size = math.Round(32 * ss), blursize = math.Round(4 * ss), antialias = true})

	surface.CreateFont("chifumas_40b", {font = chifumas.config.FontBold, extended = true, size = math.Round(40 * ss), antialias = true})
	surface.CreateFont("chifumas_40sb", {font = chifumas.config.FontBold, extended = true, size = math.Round(40 * ss), blursize = math.Round(4 * ss), antialias = true})

end

CreateFonts()

if table.Count(chifumas.config.Elements) > 0 then

	local elements = chifumas.config.Elements

	hook.Add("HUDShouldDraw", "Chifumas_HideElements", function(name)
		if elements[name] then
			return false
		end
	end)

end

function chifumas.GetLanguage(id)

	return chifumas.config.Languages[chifumas.config.Language][id] or chifumas.config.Languages["english"][id]

end

function chifumas.GetColor(id)

	return chifumas.config.Colors[chifumas.config.Theme][id] or chifumas.config.Colors["default"][id]

end
