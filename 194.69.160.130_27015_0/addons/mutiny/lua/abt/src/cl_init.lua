-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/cl_init.lua

local IsValid = IsValid

ABT.Materials = ABT.Materials || {}

local function loadIcons()
	ABT.Materials = Threebow.IconSet(ABT.Config.Materials, "abt/")
end

loadIcons()
hook.Add("ABTConfigLoaded", "ABT", loadIcons)

function ABT.GetTypeIcon(key)
	if(BRS_CRYSTALS && BRS_CRYSTALS.GetArt) then
		return BRS_CRYSTALS.GetArt(key)
	end
	return nil
end

hook.Add("Think", "ABTInit", function()
	local ply = LocalPlayer()
	if(IsValid(ply)) then ply.ABT = ply.ABT || {} end

	hook.Remove("Think", "ABTInit")
end)

