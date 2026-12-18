-- oink.industries
-- lua source: addons/mutiny/lua/entities/durgz_lsd/shared.lua
ENT.Type = "anim"
ENT.Base = "durgz_base"
ENT.PrintName = "LSD"
ENT.Nicknames = {"LSD", "acid", "a tab", "a few tabs", "an entire vial of LSD", "a glass of LSD"}
ENT.OverdosePhrase = {"saw God whilst on", "peed in their mouth after taking", "drank"}
ENT.Author = "Jenna Huxley"
ENT.Spawnable = true
ENT.AdminSpawnable = true
ENT.Information	 = " lol high scientists"
ENT.Category = "Drugs"
ENT.TRANSITION_TIME = 6

if(CLIENT)then
	local LocalPlayer = LocalPlayer
	local CurTime = CurTime

	killicon.Add("durgz_lsd","killicons/durgz_lsd_killicon",Color( 255, 80, 0, 255 ))

	local TRANSITION_TIME = ENT.TRANSITION_TIME;
	local HIGH_INTENSITY = 0.77;

	local function DoLSD()
		if(!DURGZ_LOST_VIRGINITY)then return; end

		local pl = LocalPlayer();

		local tab = {}
		tab[ "$pp_colour_addr" ] = 0
		tab[ "$pp_colour_addg" ] = 0
		tab[ "$pp_colour_addb" ] = 0

		tab[ "$pp_colour_mulr" ] = 0
		tab[ "$pp_colour_mulg" ] = 0
		tab[ "$pp_colour_mulb" ] = 0

		if( pl:GetNWFloat("durgz_lsd_high_start") && pl:GetNWFloat("durgz_lsd_high_end") > CurTime() )then

			if( pl:GetNWFloat("durgz_lsd_high_start") + TRANSITION_TIME > CurTime() )then

				local s = pl:GetNWFloat("durgz_lsd_high_start");
				local e = s + TRANSITION_TIME;
				local c = CurTime();
				local pf = (c-s) / (e-s);

				tab[ "$pp_colour_colour" ] =   1 + pf*3
				tab[ "$pp_colour_brightness" ] = -pf*0.19
				tab[ "$pp_colour_contrast" ] = 1 + pf*5.31
				DrawBloom(0.65, (pf^2)*0.1, 9, 9, 4, 7.7,255,255,255)
				DrawColorModify( tab )

			elseif( pl:GetNWFloat("durgz_lsd_high_end") - TRANSITION_TIME < CurTime() )then

				local e = pl:GetNWFloat("durgz_lsd_high_end");
				local s = e - TRANSITION_TIME;
				local c = CurTime();
				local pf = 1 - (c-s) / (e-s);

				tab[ "$pp_colour_colour" ] =   1 + pf*3
				tab[ "$pp_colour_brightness" ] = -pf*0.19
				tab[ "$pp_colour_contrast" ] = 1 + pf*5.31
				DrawBloom(0.65, (pf^2)*0.1, 9, 9, 4, 7.7,255,255,255)
				DrawColorModify( tab )

			else

				tab[ "$pp_colour_colour" ] =   1 + 3
				tab[ "$pp_colour_brightness" ] = -0.19
				tab[ "$pp_colour_contrast" ] = 1 + 5.31
				DrawBloom(0.65, 0.1, 9, 9, 4, 7.7,255,255,255)
				DrawColorModify( tab )

			end

		end
	end

	hook.Add("RenderScreenspaceEffects", "durgz_lsd_high", DoLSD)
end

