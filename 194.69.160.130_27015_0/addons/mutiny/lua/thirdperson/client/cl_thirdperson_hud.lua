-- oink.industries
-- lua source: addons/mutiny/lua/thirdperson/client/cl_thirdperson_hud.lua
--[[
!ThirdPerson
By Imperial Knight.
Copyright © Imperial Knight 2019: Do not redistribute.
(76561198117251209)

CLIENTSIDE FILE
]]

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local EntGetOwner = EntMeta.GetOwner
local PlyTeam = PlyMeta.Team
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local PlyGetEyeTrace = PlyMeta.GetEyeTrace
local PlyGetShootPos = PlyMeta.GetShootPos
local PlyGetAimVector = PlyMeta.GetAimVector
local LocalPlayer = LocalPlayer
local math_min = math.min
local draw_RoundedBox = draw.RoundedBox
local surface_SetDrawColor = surface.SetDrawColor

THIRDPERSON.crosshairs = {
	"1",
	"2",
	"3",
	"4",
	"5",
	"6",
};

local function crosshairThirdPerson()
	if THIRDPERSON.client.thirdperson_crosshair == nil then
		return;
	end

	local crosshair = string.lower( THIRDPERSON.client.thirdperson_crosshair );
	local weapon = PlyGetActiveWeapon(LocalPlayer());

	if ( not THIRDPERSON.client.thirdperson_view && not THIRDPERSON.persistentCrosshair ) or THIRDPERSON.runChecks( weapon ) or weapon.IsFAS2Weapon or weapon.CW20Weapon or weapon.IsTFAWeapon then
		return;
	end

	local ss = ScrH() / 1080
	local p = PlyGetEyeTrace(LocalPlayer()).HitPos:ToScreen();
	local x, y = p.x, p.y;

	surface.SetDrawColor( THIRDPERSON.getCrosshairColor() );

	if crosshair == "1" then
		local trace = {};
		trace.start = PlyGetShootPos(LocalPlayer());
		trace.endpos = trace.start + PlyGetAimVector(LocalPlayer()) * 9000;
		trace.filter = LocalPlayer();
		local tr = util.TraceLine( trace );

		local size = 15 * ss + 20 * ss * ( 1 - ( math.min( ( tr.HitPos - trace.start ):Length(), 1024 ) / 1024 ) );
		local offset = size * 0.5;
		local offset2 = offset - size * 0.1;

		surface.DrawLine( x - offset, y, x - offset2, y );
		surface.DrawLine( x + offset, y, x + offset2, y );
		surface.DrawLine( x, y - offset, x, y - offset2 );
		surface.DrawLine( x, y + offset, x, y + offset2 );

		surface.DrawLine( x - 0.5, y, x + 0.5, y );
	elseif crosshair == "2" then
		draw.RoundedBox( 6 * ss, x, y, 6 * ss, 6 * ss, Color( 0, 0, 0 ) );
		draw.RoundedBox( 5 * ss, x, y, 5 * ss, 5 * ss, THIRDPERSON.getCrosshairColor() );
	elseif crosshair == "3" then
		surface.DrawLine( x - 15 * ss, y, x, y );
		surface.DrawLine( x + 15 * ss, y, x, y );
		surface.DrawLine( x, y - 15 * ss, x, y );
		surface.DrawLine( x, y + 15 * ss, x, y );
	elseif crosshair == "4" then
		surface.DrawLine( x - 15 * ss, y, x - 5 * ss, y );
		surface.DrawLine( x + 15 * ss, y, x + 5 * ss, y );
		surface.DrawLine( x, y - 15 * ss, x, y - 5 * ss );
		surface.DrawLine( x, y + 15 * ss, x, y + 5 * ss );
	elseif crosshair == "5" then
		surface.DrawLine( x + 10 * ss, y + 10 * ss, x - 10 * ss, y - 10 * ss );
		surface.DrawLine( x - 10 * ss, y + 10 * ss, x + 10 * ss, y - 10 * ss );
	elseif crosshair == "6" then
		surface.DrawLine( x , y - 18 * ss, x + 7 * ss, y - 12 * ss );
		surface.DrawLine( x , y, x + 7 * ss, y - 6 * ss );
		surface.DrawLine( x + 11 * ss, y - 6 * ss, x + 18 * ss, y );
		surface.DrawLine( x + 11 * ss, y - 12 * ss, x + 18 * ss, y - 18 * ss );
	else
		return;
	end
end

hook.Add( "HUDPaint", "Crosshair", crosshairThirdPerson );

local function hideDefaultCrosshairThirdPerson( name )

	if THIRDPERSON.client.thirdperson_crosshair ~= nil and THIRDPERSON.client.thirdperson_crosshair ~= "None" then

		if ( name == "CHUDQuickInfo" ) then
			return false;
		end

		if ( name == "CHudCrosshair" ) then
			if table.HasValue( THIRDPERSON.crosshairs, string.lower( THIRDPERSON.client.thirdperson_crosshair ) ) then
				local weapon = PlyGetActiveWeapon(LocalPlayer());

				if ( not THIRDPERSON.client.thirdperson_view && not THIRDPERSON.persistentCrosshair ) or THIRDPERSON.runChecks( weapon ) or weapon.IsFAS2Weapon or weapon.CW20Weapon or weapon.IsTFAWeapon then
					return true;
				end

				return false;
			end
		end

	end
end

hook.Add( "HUDShouldDraw", "thirdperson_hidedefaultcrosshair", hideDefaultCrosshairThirdPerson );

