-- oink.industries
-- lua source: addons/mutiny/lua/threebow/sh_language.lua

local lMeta = {}
lMeta.__index = lMeta
lMeta.Strings = {}

function lMeta:AddString(key, text)
	self.Strings[key] = text
	return self
end

function lMeta:__call(str, ...)
	return (self.Strings[str] || "[INVALID]"):format(...)
end

Threebow.LanguageManager = function()
	return setmetatable({}, lMeta)
end
