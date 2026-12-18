-- oink.industries
-- lua source: addons/mutiny/lua/threebow/sh_types.lua

function Threebow.IntToBool(int)
	return Either(isnumber(int), tobool(int), int)
end
