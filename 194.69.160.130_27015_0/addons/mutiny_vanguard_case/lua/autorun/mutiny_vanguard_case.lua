-- oink.industries
-- lua source: addons/mutiny_vanguard_case/lua/autorun/mutiny_vanguard_case.lua
if GetConVar("DebugM9K") == nil then
    CreateConVar("DebugM9K", "0", {FCVAR_REPLICATED, FCVAR_ARCHIVE})
end
for _, cv in ipairs({
    {"M9KWeaponStrip", "0"}, {"M9KDisablePenetration", "0"}, {"M9KDynamicRecoil", "1"},
    {"M9KAmmoDetonation", "1"}, {"M9KDamageMultiplier", "1"}, {"M9KDefaultClip", "-1"}, {"M9KUniqueSlots", "1"}
}) do
    if GetConVar(cv[1]) == nil then
        CreateConVar(cv[1], cv[2], {FCVAR_REPLICATED, FCVAR_NOTIFY, FCVAR_ARCHIVE})
    end
end
if not game.SinglePlayer() and CLIENT and GetConVar("M9KGasEffect") == nil then
    CreateClientConVar("M9KGasEffect", "1", true, true)
end

if CLIENT then
    local icol = Color(255, 255, 255, 255)
    killicon.Add("m9k_svi_infinit", "vgui/hud/m9k_svi_infinit", icol)
    killicon.Add("m9k_car4", "vgui/hud/m9k_car4", icol)
    killicon.Add("avenger_xr2", "vgui/hud/avenger_xr2", icol)
    killicon.Add("blast_rfb", "vgui/hud/blast_rfb", icol)
    killicon.Add("blast_qbu88", "vgui/hud/blast_qbu88", icol)
    killicon.Add("blast_pecheneg", "vgui/hud/blast_pecheneg", icol)
    killicon.Add("blast_ballista", "vgui/hud/blast_ballista", icol)
    killicon.Add("blast_gm6", "vgui/hud/blast_gm6", icol)
end

sound.Add({
	name = 			"svi_infinit",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/svi_infinit/svi_infinit.wav"
})

sound.Add({
	name = 			"Weapon_P228.Clipout",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/p228/p228_clipout.wav"
})

sound.Add({
	name = 			"Weapon_P228.Clipin",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/p228/p228_clipin.wav"
})

sound.Add({
	name = 			"Weapon_P228.Sliderelease",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/p228/p228_sliderelease.wav"
})

sound.Add({
	name = 			"Weapon_P228.Slidepull",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/p228/p228_slidepull.wav"
})

sound.Add({
	name = 			"Weapon_P228.Slideback",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/p228/p228_slideback.wav"
})

sound.Add({
	name = 			"codghoripper.single",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/ripper/fire.wav"
})

sound.Add({
	name = 			"codghoripper.Clipin",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ripper/clipin.wav"
})

sound.Add({
	name = 			"codghoripper.Clipout",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ripper/clipout.wav"
})

sound.Add({
	name = 			"codghoripper.Boltpull",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ripper/boltpull.wav"
})

sound.Add({
	name = 			"evo.draw",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ripper/deploy.wav"
})

sound.Add({
	name = 			"magdrop",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ripper/magdrop.wav"
})

sound.Add({
	name = 			"arx160.single",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/arx/arx-1.wav"
})

sound.Add({
	name = 			"ryryghostarx.Clipin",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/arx/clipin.wav"
})

sound.Add({
	name = 			"ryryghostarx.Clipout",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/arx/clipout.wav"
})

sound.Add({
	name = 			"ryryghostarx.Boltpull",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/arx/boltpull.wav"
})

sound.Add({
	name = 			"arx16.single",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/arx/draw.wav"
})

sound.Add({
	name = 			"ryak.single",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/ak12/shoot.wav"
})

sound.Add({
	name = 			"ryak.Magin",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ak12/magin.wav"
})

sound.Add({
	name = 			"ryak.Magout",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ak12/magout.wav"
})

sound.Add({
	name = 			"ryak.BoltPull",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ak12/boltpull.wav"
})

sound.Add({
	name = 			"ryak.Foley",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ak12/foley.wav"
})

sound.Add({
	name = 			"ryak.Deploy",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ak12/deploy.wav"
})

sound.Add({
	name = 			"ryak.Shoulder",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ak12/shoulder.wav"
})

sound.Add({
	name = 			"car4_shoot",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/car4/car4_fire.wav"
})

sound.Add({
	name = 			"Car4.magout",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/car4/car4_magout.wav"
})

sound.Add({
	name = 			"Car4.magin",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/car4/car4_magin.wav"
})

sound.Add({
	name = 			"Car4.pull",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/car4/car4_pull.wav"
})

sound.Add({
	name = 			"Car4.deploy",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/car4/car4_deploy.wav"
})

sound.Add({
	name = 			"avenger_xr2_shoot",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			{"weapons/avenger_xr2/m4a1_unsil-1.wav",
						"weapons/avenger_xr2/m4a1_unsil-2.wav"}
})

sound.Add({
	name = 			"avenger_xr2_silent",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			{"weapons/avenger_xr2/m4a1-1.wav",
						"weapons/avenger_xr2/m4a1-2.wav"}
})

sound.Add({
	name = 			"pew_avgrxr2.Clipout",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/avenger_xr2/m4a1_clipout.wav"
})

sound.Add({
	name = 			"pew_avgrxr2.Clipin",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/avenger_xr2/m4a1_clipin.wav"
})

sound.Add({
	name = 			"pew_avgrxr2.Magtap",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/avenger_xr2/m4a1_magtap.wav"
})

sound.Add({
	name = 			"pew_avgrxr2.Boltrelease",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/avenger_xr2/m4a1_boltrelease.wav"
})

sound.Add({
	name = 			"pew_avgrxr2.Silencer_On",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/avenger_xr2/m4a1_silencer_on.wav"
})

sound.Add({
	name = 			"pew_avgrxr2.Silencer_Off",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/avenger_xr2/m4a1_silencer_off.wav"
})

sound.Add({
	name = 			"rfb.single",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/rfb/shoot.wav"
})

sound.Add({
	name = 			"rfb.boltpull",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/rfb/bolt.wav"
})

sound.Add({
	name = 			"rfb.draw",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/rfb/draw.wav"
})

sound.Add({
	name = 			"rfb.start",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/rfb/start.wav"
})

sound.Add({
	name = 			"rfb.tap",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/rfb/tap.wav"
})

sound.Add({
	name = 			"rfb.out",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/rfb/clipout.wav"
})

sound.Add({
	name = 			"rfb.in",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/rfb/clipin.wav"
})

sound.Add({
	name = 			"qbu88.single",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/qbu88/shoot.wav"
})

sound.Add({
	name = 			"v_snip_qbu88.floor",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/qbu88/floor.wav"
})

sound.Add({
	name = 			"v_snip_qbu88.motion",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/qbu88/motion.wav"
})

sound.Add({
	name = 			"v_snip_qbu88.clipout",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/qbu88/clipout.wav"
})

sound.Add({
	name = 			"v_snip_qbu88.clipin",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/qbu88/clipin.wav"
})

sound.Add({
	name = 			"v_snip_qbu88.boltpull",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/qbu88/boltpull.wav"
})

sound.Add({
	name = 			"pecheneg.single",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/pecheneg/shoot1.wav"
})

sound.Add({
	name = 			"mw3_pkp_pecheneg.chainout",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/pecheneg/chainout.wav"
})

sound.Add({
	name = 			"mw3_pkp_pecheneg.chainin",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/pecheneg/chainin.wav"
})

sound.Add({
	name = 			"mw3_pkp_pecheneg.coverdown",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/pecheneg/coverdown.wav"
})

sound.Add({
	name = 			"mw3_pkp_pecheneg.coverup",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/pecheneg/coverup.wav"
})

sound.Add({
	name = 			"mw3_pkp_pecheneg.boxin",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/pecheneg/boxin.wav"
})

sound.Add({
	name = 			"mw3_pkp_pecheneg.boxout",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/pecheneg/boxout.wav"
})

sound.Add({
	name = 			"mw3_pkp_pecheneg.boltpull",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/pecheneg/boltpull.wav"
})

sound.Add({
	name = 			"ryrychains.single",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/fire1.wav"
})

sound.Add({
	name = 			"ryrychains.deploy",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/deploy.wav"
})

sound.Add({
	name = 			"ryrychains.button",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/button.wav"
})

sound.Add({
	name = 			"ryrychains.coverup",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/coverup.wav"
})

sound.Add({
	name = 			"ryrychains.shoulder",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/Shoulder.wav"
})

sound.Add({
	name = 			"ryrychains.chain",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/chain.wav"
})

sound.Add({
	name = 			"ryrychains.boxout",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/boxout.wav"
})

sound.Add({
	name = 			"ryrychains.boxin",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/boxin.wav"
})

sound.Add({
	name = 			"ryrychains.pocketrussle",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/PocketRussle.wav"
})

sound.Add({
	name = 			"ryrychains.hit2",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/hit2.wav"
})

sound.Add({
	name = 			"ryrychains.hit3",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/hit3.wav"
})

sound.Add({
	name = 			"ryrychains.hit1",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/hit1.wav"
})

sound.Add({
	name = 			"ryrychains.coverdown",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/coverdown.wav"
})

sound.Add({
	name = 			"ryrychains.deploy1",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/chainsaw/deploy1.wav"
})

sound.Add({
	name = 			"ballista.single",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/ballista/shoot.wav"
})

sound.Add({
	name = 			"fnb_boltback",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ballista/boltback.wav"
})

sound.Add({
	name = 			"fnb_bolt",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ballista/bolt.wav"
})

sound.Add({
	name = 			"fnb_boltforward",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ballista/boltforward.wav"
})

sound.Add({
	name = 			"fnb_foley",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ballista/foley.wav"
})

sound.Add({
	name = 			"fnb_draw",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ballista/draw.wav"
})

sound.Add({
	name = 			"fnb_clipin",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ballista/clipin.wav"
})

sound.Add({
	name = 			"fnb_clipout",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ballista/clipout.wav"
})

sound.Add({
	name = 			"fnb_handle",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/ballista/handle.wav"
})

sound.Add({
	name = 			"gm6.single",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	sound = 			"weapons/gm6/shoot.wav"
})

sound.Add({
	name = 			"gm6.draw",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/gm6/draw.wav"
})

sound.Add({
	name = 			"gm6.magin",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/gm6/magin.wav"
})

sound.Add({
	name = 			"gm6.magout",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/gm6/magout.wav"
})

sound.Add({
	name = 			"gm6.boltback",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/gm6/boltback.wav"
})

sound.Add({
	name = 			"gm6.boltforward",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/gm6/boltforward.wav"
})

sound.Add({
	name = 			"gm6.cloth",
	channel = 		CHAN_ITEM,
	volume = 		1.0,
	sound = 			"weapons/gm6/cloth.wav"
})

