-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/util/sh_sounds.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

sound.Add({
	name = "zgw_water_looped",
	channel = CHAN_STATIC,
	volume = 0.1,
	level = 65,
	pitch = {100, 100},
	sound = {"ambient/water/water_flow_loop1.wav"}
})

sound.Add({
	name = "zgw_sieve_looped",
	channel = CHAN_STATIC,
	volume = 0.2,
	level = 65,
	pitch = {100, 100},
	sound = {"zgw/zgw_sieve_looped.wav"}
})

sound.Add({
	name = "zgw_water_splash",
	channel = CHAN_STATIC,
	volume = 0.1,
	level = 65,
	pitch = {100, 100},
	sound = {"ambient/water/water_splash1.wav", "ambient/water/water_splash2.wav", "ambient/water/water_splash3.wav"}
})

sound.Add({
	name = "zgw_pump_looped",
	channel = CHAN_STATIC,
	volume = 0.1,
	level = 65,
	pitch = {100, 100},
	sound = {"ambient/machines/city_ventpump_loop1.wav"}
})

sound.Add({
	name = "zgw_change_water",
	channel = CHAN_STATIC,
	volume = 1,
	level = 65,
	pitch = {90, 105},
	sound = {"buttons/lever7.wav"}
})

sound.Add({
	name = "zgw_dirt_loosen",
	channel = CHAN_STATIC,
	volume = 1,
	level = 65,
	pitch = {100, 100},
	sound = {"ambient/materials/rock4.wav"}
})

sound.Add({
	name = "zgw_hit",
	channel = CHAN_STATIC,
	volume = 0.5,
	level = 65,
	pitch = {100, 100},
	sound = {"physics/concrete/concrete_impact_hard1.wav", "physics/concrete/concrete_impact_hard2.wav", "physics/concrete/concrete_impact_hard3.wav"}
})

sound.Add({
	name = "zgw_unfold",
	channel = CHAN_STATIC,
	volume = 1,
	level = 75,
	pitch = {100, 100},
	sound = {"zgw/zgw_lantern_unfold.wav"}
})

sound.Add({
	name = "zgw_cash",
	channel = CHAN_STATIC,
	volume = 1,
	level = 75,
	pitch = {100, 100},
	sound = {"zgw/zgw_cash01.wav"}
})

sound.Add({
	name = "zgw_burn",
	channel = CHAN_STATIC,
	volume = 0.2,
	level = 65,
	pitch = {100, 100},
	sound = {"ambient/fire/fire_small1.wav"}
})

sound.Add({
	name = "zgw_armor_break",
	channel = CHAN_STATIC,
	volume = 1,
	level = 65,
	pitch = {100, 100},
	sound = {"physics/metal/metal_box_break1.wav", "physics/metal/metal_box_break2.wav"}
})

sound.Add({
	name = "zgw_add_mat",
	channel = CHAN_STATIC,
	volume = 1,
	level = 65,
	pitch = {100, 100},
	sound = {"physics/metal/paintcan_impact_soft1.wav"}
})

sound.Add({
	name = "zgw_remove_mat",
	channel = CHAN_STATIC,
	volume = 1,
	level = 65,
	pitch = {100, 100},
	sound = {"physics/cardboard/cardboard_box_impact_soft1.wav", "physics/cardboard/cardboard_box_impact_soft2.wav", "physics/cardboard/cardboard_box_impact_soft3.wav", "physics/cardboard/cardboard_box_impact_soft4.wav"}
})

