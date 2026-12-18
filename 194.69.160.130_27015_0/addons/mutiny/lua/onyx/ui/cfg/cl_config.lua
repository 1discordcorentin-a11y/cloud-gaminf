-- oink.industries
-- lua source: addons/mutiny/lua/onyx/ui/cfg/cl_config.lua
onyx.cfg.fontFamily = 'Comfortaa'

local function hexcolor(hex)
	local r, g, b = string.match(hex, '#(..)(..)(..)')
	local a = string.len(hex) > 7 and string.Right(hex, 2) or "FF"

	return Color(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16), tonumber(a, 16))
end

onyx.cfg.colors = {}
onyx.cfg.colors.primary = hexcolor('#1e1e1e')
onyx.cfg.colors.secondary = hexcolor('#323232')
onyx.cfg.colors.tertiary = hexcolor('#30323B')
onyx.cfg.colors.quaternary = hexcolor('#26272E')
onyx.cfg.colors.accent = Color(74, 172, 252)
onyx.cfg.colors.lightgray = Color(235, 235, 235)
onyx.cfg.colors.gray = Color(144, 144, 144)
onyx.cfg.colors.positive = Color(39, 174, 96)
onyx.cfg.colors.negative = Color(235, 77, 75)

onyx.wimg.Register('user', 'https://cdn.mty.gg/J1fNKdK.png')
onyx.wimg.Register('dashboard', 'https://cdn.mty.gg/9jAEe6f.png')
onyx.wimg.Register('home', 'https://cdn.mty.gg/Tv1U4pn.png')
onyx.wimg.Register('close', 'https://cdn.mty.gg/0jZwhKu.png')
onyx.wimg.Register('close-circle', 'https://cdn.mty.gg/Ee3TAhI.png')
onyx.wimg.Register('gear', 'https://cdn.mty.gg/njRQmA5.png')

hook.Call('onyx.ui.LoadedConfig')

