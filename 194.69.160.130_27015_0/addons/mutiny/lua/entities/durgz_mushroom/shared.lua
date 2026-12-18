-- oink.industries
-- lua source: addons/mutiny/lua/entities/durgz_mushroom/shared.lua
ENT.Type = "anim"
ENT.Base = "durgz_base"
ENT.PrintName = "Mushroom"
ENT.Nicknames = {"'shrooms", "magic mushrooms", "mushrooms", "Psilocybin", "Psilocin", "the greatest drug on earth", "lysol", "Eminem's drug of choice"}
ENT.OverdosePhrase = {"ate too many", "consumed a lot of"}
ENT.Author = "Matt Malone"
ENT.Category = "Drugs"
ENT.Spawnable = true
ENT.AdminSpawnable = true
ENT.Information	 = "*Insert mario reference here*"

ENT.TRANSITION_TIME = 6

if(CLIENT)then
	local LocalPlayer = LocalPlayer
	local CurTime = CurTime

	killicon.Add("durgz_mushroom","killicons/durgz_mushroom_killicon",Color( 255, 80, 0, 255 ))

	local MOVE_FACE_DOWN = 0;
	local MOVE_FACE_UP = 1;
	local MOVE_FACE_LEFT = 2;
	local MOVE_FACE_RIGHT = 3;

	local TRANSITION_TIME = ENT.TRANSITION_TIME;
	local HIGH_INTENSITY = 0.77;
	local TIME_TO_GO_ACROSS_SCREEN = 3;
	local whichWay = 2;
	local startawesomefacemove = 0;

	local shroom_tab = {
		[ "$pp_colour_addr" ] = 0,
		[ "$pp_colour_addg" ] = 0,
		[ "$pp_colour_addb" ] = 0,
		[ "$pp_colour_mulr" ] = 0,
		[ "$pp_colour_mulg" ] = 0,
		[ "$pp_colour_mulb" ] = 0,
	}
	local awesomeface_exists = file.Exists("../materials/VGUI/durgzmod/awesomeface.vmt","GAME")
	local function DoMushrooms()
		if(!DURGZ_LOST_VIRGINITY)then return; end

		local pl = LocalPlayer();

		if( pl:GetNWFloat("durgz_mushroom_high_start") && pl:GetNWFloat("durgz_mushroom_high_end") > CurTime() )then

			if( pl:GetNWFloat("durgz_mushroom_high_start") + TRANSITION_TIME > CurTime() )then

				local s = pl:GetNWFloat("durgz_mushroom_high_start");
				local e = s + TRANSITION_TIME;
				local c = CurTime();
				local pf = (c-s) / (e-s);

				shroom_tab[ "$pp_colour_colour" ] =   1 - pf*0.37
				shroom_tab[ "$pp_colour_brightness" ] = -pf*0.15
				shroom_tab[ "$pp_colour_contrast" ] = 1 + pf*1.57

				DrawColorModify( shroom_tab )
				DrawSharpen( 8.32,1.03*pf )

			elseif( pl:GetNWFloat("durgz_mushroom_high_end") - TRANSITION_TIME < CurTime() )then

				local e = pl:GetNWFloat("durgz_mushroom_high_end");
				local s = e - TRANSITION_TIME;
				local c = CurTime();
				local pf = 1 - (c-s) / (e-s);

				shroom_tab[ "$pp_colour_colour" ] = 1 - pf*0.37
				shroom_tab[ "$pp_colour_brightness" ] = -pf*0.15
				shroom_tab[ "$pp_colour_contrast" ] = 1 + pf*1.57

				DrawColorModify( shroom_tab )
				DrawSharpen( 8.32,1.03*pf )

			else

				shroom_tab[ "$pp_colour_colour" ] = 0.63
				shroom_tab[ "$pp_colour_brightness" ] = -0.15
				shroom_tab[ "$pp_colour_contrast" ] = 2.57

				DrawColorModify( shroom_tab )
				DrawSharpen( 8.32,1.03 )

			end

		end
	end
	local function DoMushroomsFace()
		if(!DURGZ_LOST_VIRGINITY)then return; end
		local pl = LocalPlayer();
		if( pl:GetNWFloat("durgz_mushroom_high_start") && pl:GetNWFloat("durgz_mushroom_high_end") > CurTime() && awesomeface_exists )then
			local pf = 1;
			if( pl:GetNWFloat("durgz_mushroom_high_start") + TRANSITION_TIME > CurTime() )then

				local s = pl:GetNWFloat("durgz_mushroom_high_start");
				local e = s + TRANSITION_TIME;
				local c = CurTime();
				pf = (c-s) / (e-s);

			elseif( pl:GetNWFloat("durgz_mushroom_high_end") - TRANSITION_TIME < CurTime() )then

				local e = pl:GetNWFloat("durgz_mushroom_high_end");
				local s = e - TRANSITION_TIME;
				local c = CurTime();
				pf = 1 - (c-s) / (e-s);

			end

			if( startawesomefacemove + TIME_TO_GO_ACROSS_SCREEN < CurTime() )then
				startawesomefacemove = CurTime();
				whichWay = math.random(0,3);
			end

			local pfscr = (CurTime() - startawesomefacemove) / TIME_TO_GO_ACROSS_SCREEN;

			local ScrH = ScrH()

			local x, y;
			if( whichWay == MOVE_FACE_DOWN )then
				x = (ScrW() - ScrH)/2
				y = (2*pfscr-1)*ScrH
			elseif( whichWay == MOVE_FACE_LEFT )then
				x = (1-2*pfscr)*ScrW()
				y = 0;
			elseif( whichWay == MOVE_FACE_UP )then
				x = (ScrW() - ScrH)/2
				y = (1-2*pfscr)*ScrH
			else
				x = (2*pfscr-1)*ScrW();
				y = 0;
			end
			surface.SetTexture(surface.GetTextureID("VGUI/durgzmod/awesomeface"))
			surface.SetDrawColor(255, 255, 255, pf*180)
			surface.DrawTexturedRect(x, y, ScrH, ScrH)
		end
	end
	hook.Add("RenderScreenspaceEffects", "durgz_mushroom_high", DoMushrooms)
	hook.Add("HUDPaint", "durgz_mushroom_awesomeface", DoMushroomsFace)

end


