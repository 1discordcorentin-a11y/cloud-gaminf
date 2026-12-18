-- oink.industries
-- lua source: addons/mutiny/lua/threebow/sh_string.lua

function Threebow.TitleCase(str)
	return str:gsub("^%l", string.upper)
end

function Threebow.FormatStr(str, tbl)
	for k, v in pairs(tbl) do
		str = str:Replace(k, v)
	end

	return str
end
