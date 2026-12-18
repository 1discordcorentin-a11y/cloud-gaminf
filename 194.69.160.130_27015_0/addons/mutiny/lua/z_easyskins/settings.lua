-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/settings.lua
SH_EASYSKINS.SETTINGS = {}
SH_EASYSKINS.SETTINGS.ADMINS = {}
SH_EASYSKINS.SETTINGS.WORLDMODELSKINS = true
SH_EASYSKINS.SETTINGS.ENABLENOTIFICATIONS = true
SH_EASYSKINS.SETTINGS.ADDSKINTOWEAPONAME = true
SH_EASYSKINS.SETTINGS.BASESKINMATERIAL = ""

SH_EASYSKINS.VAR = {}
SH_EASYSKINS.VAR.UNCATEGORIZED = "Uncategorized"
SH_EASYSKINS.VAR.MAP = game.GetMap()

SH_EASYSKINS.COL = {}
SH_EASYSKINS.COL.RED = Color(231, 76, 60)
SH_EASYSKINS.COL.GREEN = Color(46, 204, 113)
SH_EASYSKINS.COL.BLUE = Color(52, 152, 219)
SH_EASYSKINS.COL.GOLD = Color(255, 215, 0)
SH_EASYSKINS.COL.LIGHTBLACK = Color(25, 25, 25)
SH_EASYSKINS.COL.LIGHTBLACK_150 = ColorAlpha(SH_EASYSKINS.COL.LIGHTBLACK, 150)
SH_EASYSKINS.COL.LIGHTBLACK_200 = ColorAlpha(SH_EASYSKINS.COL.LIGHTBLACK, 200)
SH_EASYSKINS.COL.GREY = Color(50, 50, 50)
SH_EASYSKINS.COL.GREY_150 = ColorAlpha(SH_EASYSKINS.COL.GREY, 150)
SH_EASYSKINS.COL.LIGHTGREY = Color(150, 150, 150)
SH_EASYSKINS.COL.DARKGREY = Color(40, 40, 40)
SH_EASYSKINS.COL.DARKGREY_150 = ColorAlpha(SH_EASYSKINS.COL.DARKGREY, 150)

SH_EASYSKINS.NONLINKEDMODELS = {
	["weapon_357"] = {ViewModel = "models/weapons/c_357.mdl", WorldModel = "models/weapons/w_357.mdl"},
	["weapon_ar2"] = {ViewModel = "models/weapons/c_irifle.mdl", WorldModel = "models/weapons/w_irifle.mdl"},
	["weapon_bugbait"] = {ViewModel = "models/weapons/c_bugbait.mdl", WorldModel = "models/weapons/w_bugbait.mdl"},
	["weapon_crossbow"] = {ViewModel = "models/weapons/c_crossbow.mdl", WorldModel = "models/weapons/w_crossbow.mdl"},
	["weapon_crowbar"] = {ViewModel = "models/weapons/c_crowbar.mdl", WorldModel = "models/weapons/w_crowbar.mdl"},
	["weapon_frag"] = {ViewModel = "models/weapons/c_grenade.mdl", WorldModel = "models/weapons/w_grenade.mdl"},
	["weapon_physcannon"] = {ViewModel = "models/weapons/c_physcannon.mdl", WorldModel = "models/weapons/w_Physics.mdl"},
	["weapon_pistol"] = {ViewModel = "models/weapons/c_pistol.mdl", WorldModel = "models/weapons/w_pistol.mdl"},
	["weapon_rpg"] = {ViewModel = "models/weapons/c_rpg.mdl", WorldModel = "models/weapons/w_rocket_launcher.mdl"},
	["weapon_shotgun"] = {ViewModel = "models/weapons/c_shotgun.mdl", WorldModel = "models/weapons/w_shotgun.mdl"},
	["weapon_slam"] = {ViewModel = "models/weapons/c_slam.mdl", WorldModel = "models/weapons/w_slam.mdl"},
	["weapon_smg1"] = {ViewModel = "models/weapons/c_smg1.mdl", WorldModel = "models/weapons/w_smg1.mdl"},
	["weapon_stunstick"] = {ViewModel = "models/weapons/c_stunstick.mdl", WorldModel = "models/weapons/w_stunbaton.mdl"},
	["weapon_physgun"] = {ViewModel = "models/weapons/c_superphyscannon.mdl", WorldModel = "models/weapons/w_Physics.mdl"}
}

SH_EASYSKINS.SPECIALMATERIALS = {
	["Dayofdead"] = true,
	["Diamond"] = true,
	["Elite_ghost"] = true,
	["Gold"] = true,
	["Greenscreen"] = true,
	["Weed"] = true,
	["Wireframe"] = true,
	["Tf2_gold"] = true,
	["Tf2_ice"] = true,
	["Chrome"] = true
}

SH_EASYSKINS.EXTRAMATERIALS = {
	["z_easyskins/extra/tf2_gold.vmt"] = {
		icon = "z_easyskins/extra/tf2_gold_icon.vmt"
	},
	["z_easyskins/extra/tf2_ice.vmt"] = {
		icon = "z_easyskins/extra/tf2_ice_icon.vmt"
	},
	["z_easyskins/extra/chrome.vmt"] = {
		icon = "z_easyskins/extra/chrome_icon.vmt"
	}
}

SH_EASYSKINS.EXTRADEFAULTMATERIALS = {
	["models/shiny.vmt"] = "Shiny White",
	["models/wireframe.vmt"] = "Wireframe",
	["models/spawn_effect2.vmt"] = "Spawn Effect",
	["models/props_combine/com_shield001a.vmt"] = "Combine Shield",
	["models/props_lab/Tank_Glass001.vmt"] = "Jelly",
	["models/props_combine/stasisshield_sheet.vmt"] = "Stasis",
	["effects/combinedisplay001b.vmt"] = "Cyber Attack",
	["effects/combinedisplay002b.vmt"] = "Cyber Hack",
	["models/effects/vol_light001.vmt"] = "Volumetric",
	["models/effects/splodearc_sheet.vmt"] = "Arc",
	["effects/ar2_altfire1.vmt"] = "Dark Energy",
	["models/props_combine/portalball001_sheet.vmt"] = "Portal",
	["debug/env_cubemap_model.vmt"] = "Mirror"
}

SH_EASYSKINS.WEPBLACKLIST = {
	["keys"] = true,
	["pocket"] = true,
	["arrest_stick"] = true,
	["unarrest_stick"] = true,
	["weaponchecker"] = true,
}

SH_EASYSKINS.MATBLACKLIST = {
	["v_hands"] = true,
	["screen"] = true,
	["toolgun2"] = true,
	["toolgun3"] = true,
	["___error"] = true,
	["handle"] = true,
	["blackseal"] = true,
	["head_uvw"] = true,
	["v_irifle_core"] = true,
	["texture4"] = true,
	["texture5"] = true,
	["smg_crosshair"] = true,
	["bugbait_inside"] = true,
	["string"] = true,
	["lasersight"] = true,
	["glove_handpak"] = true,
	["gloved_knuckle"] = true,
	["rubberglovechrome"] = true,
	["gloved_sleeve"] = true,
	["pythoncylrear2"] = true,
	["pythonhandle"] = true,
	["bulletchrome"] = true,
	["grip"] = true,
	["stock"] = true,
	["lenschrome"] = true,
	["clipside"] = true,
	["ladder"] = true,
	["xbow_sleeve"] = true,
	["chrome"] = true,
	["gclipinside"] = true,
	["gclip"] = true,
	["top"] = true,
	["collarsides_work"] = true,
	["ringchrome"] = true,
	["controls_work"] = true,
	["ring_attach_work"] = true,
	["ring_work"] = true,
	["grenchrome"] = true,
	["spoont"] = true,
	["hgun_bottom1"] = true,
	["hgun_horn1"] = true,
	["glback"] = true,
	["handleback"] = true,
	["hk_chrome"] = true,
	["silencerback"] = true,
	["buttstockrear"] = true,
	["player_chrome2"] = true,
	["player_forearm1"] = true,
	["player_cuff1"] = true,
	["sighttop"] = true,
	["rocket"] = true,
	["rocketmotor"] = true,
	["join"] = true,
	["m6cl"] = true,
	["m10cl"] = true,
	["m11cl"] = true,
	["m9cl"] = true,
	["m8cl"] = true,
	["m7cl"] = true,
	["m4cl"] = true,
	["m12cl"] = true,
	["sboxback"] = true,
	["m13cl"] = true,
	["m16cl"] = true,
	["m18cl"] = true,
	["m3cl"] = true,
	["expl"] = true,
	["bucklechrome"] = true,
	["radioside"] = true,
	["strap"] = true,
	["sqk_mouth1"] = true,
	["chrome1"] = true,
	["sqk_eye1"] = true,
	["shell"] = true,
	["barrel_chrome"] = true,
	["hand_forearm1"] = true,
	["spinnerbright"] = true,
	["nuspinner"] = true,
	["nuspinner2"] = true,
	["spinner_rear"] = true,
	["barrelchrome"] = true,
	["bottle"] = true,
	["wire_chrome"] = true,
	["battery"] = true,
	["batteryend"] = true,
	["batterybox"] = true,
	["light"] = true,
	["lenta"] = true,
	["v_hand_sheet"] = true,
	["lightning_chamber_glass_c"] = true,
	["lightning_chamber_main_c"] = true,
	["vacuum_tube_c"] = true,
	["vacuum_tube_c0"] = true,
	["~-gzombie_teleporter_glow_c"] = true,
	["weapon_red_dot_c"] = true,
	["battery_c"] = true,
	["~-gmtl_t5_weapon_zom_sniper_lens_c"] = true,
	["zombie_sniper_glow_c"] = true,
	["freezegunammo_d"] = true,
	["~-gmtl_t6_wpn_zmb_raygun2_col3"] = true,
	["mtl_t6_wpn_zmb_raygun2_glow2"] = true,
	["_-gzombie_teleporter_glow_c"] = true,
	["~-gt5_weapon_human_gun_glass_c"] = true,
	["~-gt5_weapon_human_gun_arm_c"] = true,
	["_-gmtl_t6_attach_optic_acog_lens_col"] = true,
	["_-gt5_weapon_shrinkray_dragon_c"] = true,
	["coyotee_d"] = true,
	["flashlight_d"] = true,
	["lens"] = true,
	["bullet_d"] = true,
	["metal"] = true,
	["glass"] = true,
}

