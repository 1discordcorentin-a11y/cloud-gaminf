-- oink.industries
-- lua source: addons/mutiny/lua/deceive/sh_translations.lua
if SERVER then
	AddCSLuaFile("deceive/translations/us.lua")
	return
end

local english = include("deceive/translations/us.lua")

function deceive.Translate(str)
	return english[str:lower()] or ("??? invalid lang string ??? (" .. str .. ")")
end

