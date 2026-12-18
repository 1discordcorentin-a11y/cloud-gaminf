-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_vape_hallucinogenic.lua

if CLIENT then
	include('weapon_vape/cl_init.lua')
else
	include('weapon_vape/shared.lua')
end

SWEP.PrintName = "Hallucinogenic Vape"

SWEP.Instructions = "LMB: Rip Fat Clouds\n (Hold and release)\nRMB & Reload: Play Sounds\n\nThis juice contains hallucinogens (don't worry, they're healthy and all-natural)"

SWEP.VapeAccentColor = Vector(0.5,1,0)
SWEP.VapeTankColor = Vector(-1,-1,-1)

SWEP.VapeID = 5

if CLIENT then
	local hallucinogen = 0
	local lastDose = 0

	hook.Add("RenderScreenspaceEffects","HallucinogenicVape",function()
		if hallucinogen > 0 then
			local alpha = hallucinogen/100
			DrawMotionBlur( 0.04, alpha, 0 )

			local tab = {}
			tab[ "$pp_colour_colour" ] =   1 + (alpha*0.25)
			tab[ "$pp_colour_contrast" ] = 1 + alpha
			tab[ "$pp_colour_brightness" ] = -0.1*alpha
			DrawColorModify(tab)

		end
	end)

	timer.Create("HallucinogenicVapeCounter",0.1,0,function()
		local lp = LocalPlayer()
		if not IsValid(lp) then return end

		local dose = lp:GetNWInt("vapeHallucinogen", 0) + (vapeHallucinogen or 0)
		if dose < lastDose then
			hallucinogen = 0
		elseif dose > lastDose then
			hallucinogen = math.min(100, hallucinogen + (dose - lastDose))
		end
		lastDose = dose

		if hallucinogen > 0 then hallucinogen = hallucinogen-1 end
	end)
end
