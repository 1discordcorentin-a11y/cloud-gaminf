-- oink.industries
-- lua source: addons/mutiny/lua/thirdperson/client/cl_thirdperson.lua
--[[
!ThirdPerson
By Imperial Knight.
Copyright © Imperial Knight 2019: Do not redistribute.
(76561198117251209)

CLIENTSIDE FILE
]]

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetOwner = EntMeta.GetOwner
local EntGetClass = EntMeta.GetClass
local VecDistToSqr = VecMeta.DistToSqr
local PlyTeam = PlyMeta.Team
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local EntEyePos = EntMeta.EyePos
local EntAlive = EntMeta.Alive
local PlyKeyDown = PlyMeta.KeyDown
local PlyGetCanZoom = PlyMeta.GetCanZoom
local PlyGetObserverMode = PlyMeta.GetObserverMode
local PlyInVehicle = PlyMeta.InVehicle
local PlyGetVehicle = PlyMeta.GetVehicle
local PlyGetEyeTrace = PlyMeta.GetEyeTrace
local PlyIsTyping = PlyMeta.IsTyping
local PlyGetNWBool = EntMeta.GetNWBool
local PlyIsAdmin = PlyMeta.IsAdmin
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function THIRDPERSON.getCrosshairColor()
	if THIRDPERSON.hasPermission( LocalPlayer(), "thirdperson_crosshaircolor" ) then
		local r = cvars.Number( "thirdperson_crosshair_color_r" );
		local g = cvars.Number( "thirdperson_crosshair_color_g" );
		local b = cvars.Number( "thirdperson_crosshair_color_b" );
		local a = cvars.Number( "thirdperson_crosshair_color_a" );

		return Color( r, g, b, a );
	else
		local colors = string.Explode( ",", string.gsub( THIRDPERSON.default.CrosshairColor, "%s+", "" ) );

		local r = tonumber( colors[1] );
		local g = tonumber( colors[2] );
		local b = tonumber( colors[3] );
		local a = tonumber( colors[4] );

		return Color( r, g, b, a );
	end
end

function THIRDPERSON.resetSetting( pl, cmd, setting )
	setting = setting[1];

	if ( setting == nil or ( THIRDPERSON.permissions[ "thirdperson_" .. setting ] == nil and setting ~= "all" and setting ~= "crosshaircolor" ) ) then
		if ( THIRDPERSON.broadcastChat ) then
			MutinyChat.AddText("Third Person",  Color(80, 215, 23), "[!ThirdPerson] ", Color(255, 255, 255), "Please provide a valid setting to reset. If all, use the argument 'all'." );
		end
		return;
	end

	function resetCrosshairColor()
		local colors = string.Explode( ",", string.gsub( THIRDPERSON.default.CrosshairColor, "%s+", "" ) );

		local r = tonumber( colors[1] );
		local g = tonumber( colors[2] );
		local b = tonumber( colors[3] );
		local a = tonumber( colors[4] );

		RunConsoleCommand( "thirdperson_crosshair_color_r", r );
		RunConsoleCommand( "thirdperson_crosshair_color_g", g );
		RunConsoleCommand( "thirdperson_crosshair_color_b", b );
		RunConsoleCommand( "thirdperson_crosshair_color_a", a );
	end

	if setting == "all" then
		for permission, configuration in pairs( THIRDPERSON.permissions ) do
			if permission == "thirdperson_view" then
				continue;
			end
			local value = THIRDPERSON.default[ configuration ];
			if type( value ) == "boolean" then
				RunConsoleCommand( permission, THIRDPERSON.boolToNumber( value ) );
			else
				RunConsoleCommand( permission, value );
			end
		end

		resetCrosshairColor();

		if ( THIRDPERSON.broadcastChat ) then
			MutinyChat.AddText("Third Person",  Color(80, 215, 23), "[!ThirdPerson] ", Color(255, 255, 255), "All Third-Person settings have been reset to their default values." );
		end
	elseif setting == "crosshaircolor" then
		resetCrosshairColor();
		if ( THIRDPERSON.broadcastChat ) then
			MutinyChat.AddText("Third Person",  Color(80, 215, 23), "[!ThirdPerson] ", Color(255, 255, 255), "The ", Color(243, 156, 18), "crosshaircolor", Color(255, 255, 255), " setting has been reset to its default value." );
		end
	else
		local value = THIRDPERSON.default[ THIRDPERSON.permissions[ "thirdperson_" .. setting ] ];

		if type( value ) == "boolean" then
			RunConsoleCommand( "thirdperson_" .. setting, THIRDPERSON.boolToNumber( value ) );
		else
			RunConsoleCommand( "thirdperson_" .. setting, value );
		end

		if ( THIRDPERSON.broadcastChat ) then
			MutinyChat.AddText("Third Person",  Color(80, 215, 23), "[!ThirdPerson] ", Color(255, 255, 255), "The ", Color(243, 156, 18), setting, Color(255, 255, 255), " setting has been reset to its default value." );
		end
	end
end

local function autoCompleteReset()
	local tbl = { "thirdperson_reset all", "thirdperson_reset crosshaircolor" };

	for configuration, type in pairs( THIRDPERSON.configuration ) do
		configuration = string.gsub( configuration, "thirdperson_", "" );
		table.insert( tbl, "thirdperson_reset " .. configuration );
	end

	return tbl;
end

concommand.Add( "thirdperson_reset", THIRDPERSON.resetSetting, autoCompleteReset );

local function toggleThirdPerson()
	if THIRDPERSON.client.thirdperson_view then
		RunConsoleCommand( "thirdperson_view", "0" );

		if THIRDPERSON.hasPermission( LocalPlayer(), "thirdperson_view" ) then
			if ( THIRDPERSON.broadcastChat ) then

			end
		else
			if ( THIRDPERSON.broadcastChat ) then
				MutinyChat.AddText("Third Person",  Color(80, 215, 23), "[!ThirdPerson] ", Color(255, 50 ,50), "Error: ", Color(255, 255, 255), "You do not have permission to change your third-person state." );
			end
		end
	else
		RunConsoleCommand( "thirdperson_view", "1" );

		if THIRDPERSON.hasPermission( LocalPlayer(), "thirdperson_view" ) then
			if ( THIRDPERSON.broadcastChat ) then

			end
		else
			if ( THIRDPERSON.broadcastChat ) then
				MutinyChat.AddText("Third Person",  Color(80, 215, 23), "[!ThirdPerson] ", Color(255, 50 ,50), "Error: ", Color(255, 255, 255), "You do not have permission to change your third-person state." );
			end
		end
	end
end

concommand.Add( "thirdperson_toggle", toggleThirdPerson );

function THIRDPERSON.runChecks( weapon )

	if MutinyComp and LocalPlayer():GetNWString("MutinyComp_Team", "none") ~= "none" then
		return true;
	end

	if PlyKeyDown(LocalPlayer(), IN_ZOOM ) and PlyGetCanZoom(LocalPlayer()) then
		return true;
	end

	if PlyGetObserverMode(LocalPlayer()) ~= OBS_MODE_NONE then
		return true;
	end

	if PlyInVehicle(LocalPlayer()) && ( EntGetClass(PlyGetVehicle(LocalPlayer())) ~= "prop_vehicle_prisoner_pod" ) then
		return true;
	end

	if PlyTeam(LocalPlayer()) == TEAM_SPECTATOR then
		return true;
	end

	if bKeypads and ( IsValid( bKeypads.LOCKED_KEYPAD ) or ( bKeypads.FakeAngles and IsValid( bKeypads.FakeAngles.Keypad ) ) ) then
		return true;
	end

	if IsValid( weapon ) then

		if THIRDPERSON.client.thirdperson_scoping then

			if ( weapon.GetIronsights and weapon:GetIronsights() ) and not PlyKeyDown(LocalPlayer(), IN_SPEED ) then
				return true;
			end

			if weapon.IsFAS2Weapon and weapon.dt and ( weapon.dt.Status == FAS_STAT_ADS or weapon.dt.Status == FAS_STAT_CUSTOMIZE ) then
				return true;
			end

			if weapon.CW20Weapon and weapon.dt then
				if weapon.dt.State == CW_CUSTOMIZE then
					return true;
				end
				if weapon.dt.State == CW_AIMING then
					return true;
				end
			end

			if ( weapon.IsTFAWeapon and weapon:GetIronSights() ) then
				return true;
			end

		end

		if EntGetClass(weapon) == "gmod_gphone" or weapon.PrintName == "gPhone" then
			return true;
		end

		if weapon.PrintName == "Phone" then
			return true;
		end

		if THIRDPERSON.LockpickKeypadcrack then
			if ( weapon.IsDarkRPLockpick or EntGetClass(weapon) == "lockpick" or EntGetClass(weapon) == "pro_lockpick" ) then
				if ( weapon.dt and weapon:GetIsLockpicking() ) then
					return true;
				end
			end

			if EntGetClass(weapon) == "keypad_cracker" and weapon.dt and weapon.IsCracking then
				return true;
			end
		end

		if ( THIRDPERSON.weapons[ EntGetClass(weapon) ] == true ) then
			return true;
		elseif ( THIRDPERSON.weapons[ EntGetClass(weapon) ] ~= nil && type( THIRDPERSON.weapons[ EntGetClass(weapon) ] ) == "function" ) then
			local customWeaponCheck = THIRDPERSON.weapons[ EntGetClass(weapon) ];
			if ( customWeaponCheck( weapon ) == true ) then
				return true;
			end
		end

		if THIRDPERSON.client.thirdperson_entityview then
			local ent = {};
			ent.entity = PlyGetEyeTrace(LocalPlayer()).Entity;

			if ent.entity:IsValid() then
				ent.distance = EntEyePos(LocalPlayer()):Distance( EntGetPos(ent.entity) );
				ent.class = EntGetClass(ent.entity);
			else
				ent.entity = nil;
				ent.distance = nil;
				ent.class = nil;
			end

			if THIRDPERSON.entities[ ent.class ] ~= nil then
				if ent.distance <= THIRDPERSON.entities[ ent.class ] then
					return true;
				end
			end
		end

		if ( ThreesBuilder and ThreesBuilder.IsBuilding ) then
			return true;
		end

		if ( PHE and (gmod.GetGamemode().Name == "Prop Hunt: ENHANCED" or gmod.GetGamemode().Name == "Prop Hunt: ENHANCED PLUS") ) then
			if ( PlyGetNWBool(LocalPlayer(), "isBlind") ) then
				return true;
			end
		end

		if ( gmod.GetGamemode().Name == "Prop Hunt" ) then
			if ( blind ) then
				return true;
			end
		end

	else
		return false;
	end
end

local function DrawThirdPerson( pl )
	if THIRDPERSON.client.thirdperson_view and ( EntAlive(LocalPlayer()) and IsValid(LocalPlayer()) ) then

		local weapon = PlyGetActiveWeapon(pl);

		if THIRDPERSON.runChecks( weapon ) then
			return;
		end

		return true;
	end
end

hook.Add( "ShouldDrawLocalPlayer", "DrawThirdperson", DrawThirdPerson );

local function viewThirdPerson( pl, pos, angles, fov )
	if THIRDPERSON.client.thirdperson_view and ( pl:Alive() and pl:IsValid() ) and not THIRDPERSON.runChecks( PlyGetActiveWeapon(pl) ) then
		local offsets = {};

		if THIRDPERSON.client.thirdperson_horizontalview < -50 then
			offsets.right = -50;
		elseif THIRDPERSON.client.thirdperson_horizontalview > 50 then
			offsets.right = 50;
		else
			offsets.right = THIRDPERSON.client.thirdperson_horizontalview;
		end

		if THIRDPERSON.client.thirdperson_verticalview < -50 then
			offsets.up = -50;
		elseif THIRDPERSON.client.thirdperson_verticalview > 50 then
			offsets.up = 50;
		else
			offsets.up = THIRDPERSON.client.thirdperson_verticalview;
		end

		if THIRDPERSON.client.thirdperson_distance < 0 then
			offsets.distance = 0;
		elseif THIRDPERSON.client.thirdperson_distance > THIRDPERSON.maxDistance then
			offsets.distance = THIRDPERSON.maxDistance;
		else
			offsets.distance = THIRDPERSON.client.thirdperson_distance;
		end

		local view = {};
		local trace = {};

		view.origin = pos - ( angles:Forward() * offsets.distance ) + ( angles:Right() * offsets.right ) + ( angles:Up() * offsets.up );

			trace.start  = pos;
			trace.endpos = view.origin;
			trace.filter = pl;

			local trace = util.TraceLine( trace )

			if trace.Fraction <	1.0 then
				view.origin = trace.HitPos + trace.HitNormal * 5;
			end

		view.angles = angles;
		view.fov = fov;
		return view;
	end
end

hook.Add( "CalcView", "viewThirdperson", viewThirdPerson );

local function chatThirdPerson( pl, text, teamChat, isDead )
	if ( pl != LocalPlayer() ) then
		return;
	end

	if ( string.lower( text ) == "!thirdperson entity" ) then

		if ( not PlyIsAdmin(LocalPlayer()) ) then
			if ( THIRDPERSON.broadcastChat ) then
				MutinyChat.AddText("Third Person",  Color(80, 215, 23), "[!ThirdPerson] ", Color(192, 57, 43), "Admin: ", Color(255, 255, 255), "You do not have access to this command." );
			end
			return true;
		end

		local ent = {};
		ent.entity = PlyGetEyeTrace(LocalPlayer()).Entity;

		if ent.entity:IsValid() then
			ent.distance = EntEyePos(LocalPlayer()):Distance( EntGetPos(ent.entity) );
			ent.class = ent.entity:GetClass();
		else
			ent.entity = nil;
			ent.distance = nil;
			ent.class = nil;
		end

		if ( ent.entity == nil or ent.class == nil or ent.distance == nil ) then
			MutinyChat.AddText("Third Person",  Color(80, 215, 23), "[!ThirdPerson] ", Color(192, 57, 43), "Admin: ", Color(255, 255, 255), "No entities were found. Please look directly at the entity before running the command." );
			return true;
		else
			MutinyChat.AddText("Third Person",  Color(80, 215, 23), "[!ThirdPerson] ", Color(192, 57, 43), "Admin: ", Color(255, 255, 255), "The entity you are looking at is: ", Color(61, 61, 61), ent.class, Color(255, 255, 255), " (distance: " .. math.Round( ent.distance ) ..")" );
			return true;
		end
	end
end

hook.Add( "OnPlayerChat", "chatThirdPersonClient", chatThirdPerson );

THIRDPERSON.bindDown = false;

function THIRDPERSON.bindThirdPerson()
	if ( THIRDPERSON.client.thirdperson_bind ~= "none" and THIRDPERSON.client.thirdperson_bind ~= nil ) then
		local bind = input.GetKeyCode( THIRDPERSON.client.thirdperson_bind );

		local validBind = ( bind >= KEY_FIRST and bind <= KEY_LAST )
		if ( not PlyIsTyping(LocalPlayer()) and bind and bind ~= KEY_ESCAPE and ( ( validBind and input.IsKeyDown( bind ) ) or ( input.IsMouseDown( bind ) and not validBind ) ) ) then
			if ( not THIRDPERSON.bindDown ) then
				RunConsoleCommand( "thirdperson_toggle" );
			end
			THIRDPERSON.bindDown = true;
		else
			THIRDPERSON.bindDown = false;
		end
	end
end

hook.Add( "Think", "THIRDPERSON.bindThirdPerson", THIRDPERSON.bindThirdPerson );

