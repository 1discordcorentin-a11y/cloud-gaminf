-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_modules/weaponsettings/sh_weaponsettings.lua

local weapon = weapons.GetStored
local function edit()
	if CLIENT then return end

	local stunstick = weapon("stunstick")
	if not stunstick then return end

	function stunstick:DoFlash(ply)
		if not IsValid(ply) or not ply:IsPlayer() then return end

		ply:ScreenFade(SCREENFADE.IN, color_white, 1.2, 0)

		local owner = self:GetOwner()
		if IsValid(owner) and owner:IsPlayer() then
			hook.Run("MUTINY_StunstickHit", owner, ply, owner:KeyDown(IN_ATTACK2))
		end
	end
end
hook.Add("OnGamemodeLoaded", "weaponsettings", edit)
hook.Add("OnReloaded", "weaponsettings", edit)

