-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_vape_helium.lua

if CLIENT then
	include('weapon_vape/cl_init.lua')
else
	include('weapon_vape/shared.lua')
end

SWEP.Instructions = "LMB: Rip Fat Clouds\n (Hold and release)\nRMB & Reload: Play Sounds\n\nHelium-infused juice has a levitating effect when it enters the bloodstream."

SWEP.PrintName = "Helium Vape"

SWEP.VapeID = 4

SWEP.SoundPitchMod = 60

SWEP.VapeAccentColor = Vector(0.9,1,0)
SWEP.VapeTankColor = Vector(0.2,0.3,0.5)

if CLIENT then
	net.Receive("VapeHeliumSync", function()
		vapeHelium = net.ReadFloat()
		local lp = LocalPlayer()
		if not IsValid(lp) then return end
		local wep = lp:GetActiveWeapon()
		if IsValid(wep) and wep:GetClass() == "weapon_vape_helium" then
			wep.SoundPitchMod = vapeHelium
		end
	end)

	local heBgCol = Color( 0, 0, 0, 128 )
	local heBarCol = Color( 0, 100, 200, 255 )
	local heTextCol = Color( 255, 255, 255, 255 )
	hook.Add( "HUDPaint", "VapeHeliumBar", function()
		if (vapeHelium or 0) > 0 then
			local ss = ScrH() / 1080
			local alpha = math.min(1, vapeHelium/10)
			heBgCol.a = 128 * alpha
			heBarCol.a = 255 * alpha
			heTextCol.a = 255 * alpha
			draw.RoundedBox( 8 * ss, (ScrW()/2) - 64 * ss, ScrH() - 48 * ss, 128 * ss, 32 * ss, heBgCol )
			draw.RoundedBox( 0, (ScrW()/2) - 58 * ss, ScrH() - 42 * ss, 1.16 * vapeHelium * ss, 20 * ss, heBarCol )
			draw.DrawText("He", "DermaLarge", (ScrW()/2), ScrH() - 84 * ss, heTextCol, TEXT_ALIGN_CENTER )
		end
	end )
end

