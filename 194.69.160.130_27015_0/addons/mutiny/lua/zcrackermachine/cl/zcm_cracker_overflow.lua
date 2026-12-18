-- oink.industries
-- lua source: addons/mutiny/lua/zcrackermachine/cl/zcm_cracker_overflow.lua
if SERVER then return end
zcm = zcm or {}
zcm.f = zcm.f or {}
local ActiveEffects = {}

function zcm.f.ParticleOverFlow_Check()
	local maxCount = GetConVar("zcm_cl_vfx_effectcount"):GetFloat()

	if ActiveEffects and table.Count(ActiveEffects) > 0 then
		for k, v in pairs(ActiveEffects) do
			if isnumber(v) and CurTime() > v then
				table.RemoveByValue(ActiveEffects, v)
			end
		end
	end

	if table.Count(ActiveEffects) > maxCount then
		return false
	else

		table.insert(ActiveEffects, CurTime() + 1)

		return true
	end
end

