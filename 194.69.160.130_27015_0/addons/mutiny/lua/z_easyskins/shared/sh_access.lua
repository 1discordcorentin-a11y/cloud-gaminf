-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/shared/sh_access.lua
function SH_EASYSKINS.HasAccess(ply)
	if CLIENT and ply == nil then
		ply = LocalPlayer()
	end

	if ply:IsSuperAdmin() then
		return true
	end

	return SH_EASYSKINS.IsPlayerInSettingsTbl(SH_EASYSKINS.SETTINGS.ADMINS, ply)
end

