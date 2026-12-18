-- oink.industries
-- lua source: addons/mutiny/lua/zbot/util/sh_util.lua
zbf = zbf or {}

function zbf.Print(msg)
	print("[Zero´s BotNet] " .. msg)
end

local CachedColor = {}
function zbf.GetPercentageColor(percent)
	percent = math.Round(percent)
	if CachedColor[percent] then
		return CachedColor[percent]
	else
		CachedColor[percent] = zclib.util.LerpColor((1 / 100) * percent, zclib.colors["red01"], zclib.colors["green01"])
		return CachedColor[percent]
	end
end

