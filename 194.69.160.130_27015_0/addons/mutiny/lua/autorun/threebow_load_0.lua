-- oink.industries
-- lua source: addons/mutiny/lua/autorun/threebow_load.lua

Threebow = {}

Threebow.Autoload = function(path)
	local files = file.Find(path.."*.lua", "LUA")

	for _, f in pairs(files) do
		local path = path..f

		if(!table.HasValue({"sv_", "cl_", "sh_"}, f:sub(1, 3))) then continue end

		if(SERVER) then
			if(f:StartWith("sh_")) then
				AddCSLuaFile(path)
				include(path)
			end

			if(f:StartWith("cl_")) then
				AddCSLuaFile(path)
			end

			if(f:StartWith("sv_")) then
				include(path)
			end
		else
			include(path)
		end
	end
end

Threebow.Autoload("threebow/")
Threebow.Autoload("threebow/database/")
