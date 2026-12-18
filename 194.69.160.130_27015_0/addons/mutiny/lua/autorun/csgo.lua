-- oink.industries
-- lua source: addons/mutiny/lua/autorun/csgo.lua
if CLIENT then
language.Add( "SniperPenetratedRound_ammo", ".45 Ammo" )
language.Add( "357_ammo", ".357 Ammo" )
language.Add( "HelicopterGun_ammo", "5.56mm Ammo" )
language.Add( "StriderMinigun_ammo", "7.62mm Ammo" )
language.Add( "CombineCannon_ammo", ".50 Ammo" )
language.Add( "AlyxGun_ammo", "5.7mm Ammo" )
language.Add( "9mmRound_ammo", "9mm Ammo" )
language.Add( "SniperRound_ammo", ".338 Ammo" )
language.Add( "Buckshot_ammo", "Buckshot Ammo" )
end

CreateClientConVar( "csgo_vm_hands", 0, { FCVAR_ARCHIVE, FCVAR_REPLICATED } )
CreateClientConVar( "csgo_vm_x", 1, { FCVAR_ARCHIVE, FCVAR_REPLICATED } )
CreateClientConVar( "csgo_vm_y", 1, { FCVAR_ARCHIVE, FCVAR_REPLICATED } )
CreateClientConVar( "csgo_vm_z", -1, { FCVAR_ARCHIVE, FCVAR_REPLICATED } )
CreateClientConVar( "csgo_vm_fov", 60, { FCVAR_ARCHIVE, FCVAR_REPLICATED } )
CreateClientConVar( "csgo_crosshair_red", 0, { FCVAR_ARCHIVE, FCVAR_REPLICATED } )
CreateClientConVar( "csgo_crosshair_green", 255, { FCVAR_ARCHIVE, FCVAR_REPLICATED } )
CreateClientConVar( "csgo_crosshair_blue", 0, { FCVAR_ARCHIVE, FCVAR_REPLICATED } )
CreateClientConVar( "csgo_crosshair_alpha", 255, { FCVAR_ARCHIVE, FCVAR_REPLICATED } )
hook.Add( "PopulateToolMenu", "CSGOVModel", function()
spawnmenu.AddToolMenuOption( "Options", "Counter-Strike: Global Offensive", "csgo_vm", "View Model", "", "", function( panel )
local combobox, label = panel:ComboBox( "Hands", "csgo_vm_hands" )
combobox:AddChoice( "Counter-Terrorist", 0, false )
combobox:AddChoice( "Terrorist", 1, false )
panel:AddControl( "Slider", {
Label = "View Model X",
Command = "csgo_vm_x",
Type = "Float",
Min = "-2",
Max = "2"
} )
panel:AddControl( "Slider", {
Label = "View Model Y",
Command = "csgo_vm_y",
Type = "Float",
Min = "-2",
Max = "2"
} )
panel:AddControl( "Slider", {
Label = "View Model Z",
Command = "csgo_vm_z",
Type = "Float",
Min = "-2",
Max = "2"
} )
panel:AddControl( "Slider", {
Label = "View Model FOV",
Command = "csgo_vm_fov",
Type = "Float",
Min = "54",
Max = "68"
} )
end )
spawnmenu.AddToolMenuOption( "Options", "Counter-Strike: Global Offensive", "csgo_hud", "HUD", "", "", function( panel )
panel:AddControl( "Color", {
Label = "Crosshair Color",
Red = "csgo_crosshair_red",
Green = "csgo_crosshair_green",
Blue = "csgo_crosshair_blue",
Alpha = "csgo_crosshair_alpha"
} )
end )
end )

sound.Add(
{
name = "Default_CSGO.NearlyEmpty",
channel = CHAN_ITEM,
level = 65,
volume = 0.3,
sound = "csgo/weapons/lowammo_01.wav"
} )
sound.Add(
{
name = "Weapon_CSGO.AutoSemiAutoSwitch",
channel = CHAN_ITEM,
level = 65,
sound = "csgo/weapons/auto_semiauto_switch.wav"
} )

sound.Add(
{
name = "CSGO_c4.initiate",
channel = CHAN_STATIC,
level = 80,
volume = 0.8,
sound = "csgo/weapons/c4/c4_initiate.wav"
} )
sound.Add(
{
name = "CSGO_c4.keypressquiet",
channel = CHAN_STATIC,
level = 40,
volume = 0.22,
sound = { "csgo/weapons/c4/key_press1.wav",
"csgo/weapons/c4/key_press2.wav",
"csgo/weapons/c4/key_press3.wav",
"csgo/weapons/c4/key_press4.wav",
"csgo/weapons/c4/key_press5.wav",
"csgo/weapons/c4/key_press6.wav",
"csgo/weapons/c4/key_press7.wav" }
} )
sound.Add(
{
name = "CSGO_c4.plant",
channel = CHAN_ITEM,
level = 80,
volume = 0.6,
sound = "csgo/weapons/c4/c4_plant.wav"
} )
sound.Add(
{
name = "CSGO_c4.explode",
channel = CHAN_WEAPON,
level = 140,
volume = 1.0,
sound = "csgo/weapons/c4/c4_explode1.wav"
} )
sound.Add(
{
name = "CSGO_c4.draw",
channel = CHAN_ITEM,
level = 60,
volume = 0.2,
sound = "csgo/weapons/c4/c4_draw.wav"
} )
sound.Add(
{
name = "CSGO_c4.PlantSound",
channel = CHAN_STATIC,
level = 140,
volume = 1.0,
sound = "csgo/weapons/c4/c4_beep2.wav"
} )
sound.Add(
{
name = "CSGO_c4.ExplodeWarning",
channel = CHAN_STATIC,
level = 140,
volume = 1.0,
sound = "csgo/UI/arm_bomb.wav"
} )
sound.Add(
{
name = "CSGO_c4.ExplodeTriggerTrip",
channel = CHAN_STATIC,
level = 140,
volume = 1.0,
sound = "csgo/items/nvg_on.wav"
} )
sound.Add(
{
name = "CSGO_c4.DisarmStart",
channel = CHAN_WEAPON,
level = 60,
sound = "csgo/weapons/c4/c4_disarmstart.wav"
} )
sound.Add(
{
name = "CSGO_c4.DisarmFinish",
channel = CHAN_WEAPON,
level = 60,
sound = "csgo/weapons/c4/c4_disarmfinish.wav"
} )

sound.Add(
{
name = "MutinyComp.BombPlanted",
channel = CHAN_STATIC,
level = 75,
volume = 1.0,
sound = "radio/bombpl.wav"
} )
sound.Add(
{
name = "MutinyComp.BombDefused",
channel = CHAN_STATIC,
level = 0,
volume = 1.0,
sound = "radio/bombdef.wav"
} )
sound.Add(
{
name = "MutinyComp.TerroristsWin",
channel = CHAN_STATIC,
level = 0,
volume = 1.0,
sound = "radio/terwin.wav"
} )
sound.Add(
{
name = "MutinyComp.CounterTerroristsWin",
channel = CHAN_STATIC,
level = 0,
volume = 1.0,
sound = "radio/ctwin.wav"
} )

sound.Add(
{
name = "CSGO_Decoy.PullPin_Grenade",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/decoy/pinpull.wav"
} )
sound.Add(
{
name = "CSGO_Decoy.PullPin_Grenade_Start",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/decoy/pinpull_start.wav"
} )
sound.Add(
{
name = "CSGO_Decoy.Draw",
channel = CHAN_ITEM,
level = 65,
volume = 0.5,
sound = "csgo/weapons/decoy/decoy_draw.wav"
} )
sound.Add(
{
name = "CSGO_Decoy.Throw",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/decoy/grenade_throw.wav"
} )

sound.Add(
{
name = "CSGO_Flashbang.PullPin_Grenade",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/flashbang/pinpull.wav"
} )
sound.Add(
{
name = "CSGO_Flashbang.PullPin_Grenade_Start",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/flashbang/pinpull_start.wav"
} )
sound.Add(
{
name = "CSGO_Flashbang.Explode",
channel = CHAN_WEAPON,
level = 140,
sound = { "csgo/weapons/flashbang/flashbang_explode1.wav",
"csgo/weapons/flashbang/flashbang_explode2.wav" }
} )
sound.Add(
{
name = "CSGO_Flashbang.Bounce",
channel = CHAN_ITEM,
level = 75,
volume = 0.6,
sound = "csgo/weapons/flashbang/grenade_hit1.wav"
} )
sound.Add(
{
name = "CSGO_Flashbang.Draw",
channel = CHAN_ITEM,
level = 65,
volume = 0.5,
sound = "csgo/weapons/flashbang/flashbang_draw.wav"
} )
sound.Add(
{
name = "CSGO_Flashbang.Throw",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/flashbang/grenade_throw.wav"
} )

sound.Add(
{
name = "Weapon_CSGO_Glock.Single",
channel = CHAN_STATIC,
level = 85,
volume = 0.8,
pitch = { 98, 101 },
sound = { "csgo/weapons/glock18/glock_01.wav",
"csgo/weapons/glock18/glock_01.wav" }
} )
sound.Add(
{
name = "Weapon_CSGO_Glock.Clipout",
channel = CHAN_ITEM,
level = 65,
volume = { 0.5, 0.7 },
pitch = { 98, 101 },
sound = "csgo/weapons/glock18/glock_clipout.wav"
} )
sound.Add(
{
name = "Weapon_CSGO_Glock.Clipin",
channel = CHAN_ITEM,
level = 65,
volume = { 0.5, 0.7 },
pitch = { 98, 101 },
sound = "csgo/weapons/glock18/glock_clipin.wav"
} )
sound.Add(
{
name = "Weapon_CSGO_Glock.Draw",
channel = CHAN_ITEM,
level = 65,
volume = { 0.3, 0.5 },
pitch = { 98, 101 },
sound = "csgo/weapons/glock18/glock_draw.wav"
} )
sound.Add(
{
name = "Weapon_CSGO_Glock.Sliderelease",
channel = CHAN_ITEM,
level = 65,
volume = { 0.5, 0.7 },
pitch = { 98, 101 },
sound = "csgo/weapons/glock18/glock_sliderelease.wav"
} )
sound.Add(
{
name = "Weapon_CSGO_Glock.Slideback",
channel = CHAN_ITEM,
level = 65,
volume = { 0.5, 0.7 },
pitch = { 98, 101 },
sound = "csgo/weapons/glock18/glock_slideback.wav"
} )
sound.Add(
{
name = "Weapon_CSGO_Glock.WeaponMove1",
channel = CHAN_ITEM,
level = 65,
volume = 0.15,
sound = "csgo/weapons/movement1.wav"
} )
sound.Add(
{
name = "Weapon_CSGO_Glock.WeaponMove3",
channel = CHAN_ITEM,
level = 65,
volume = 0.15,
sound = "csgo/weapons/movement3.wav"
} )

sound.Add(
{
name = "CSGO_HEGrenade.PullPin_Grenade",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/hegrenade/pinpull.wav"
} )
sound.Add(
{
name = "CSGO_HEGrenade.PullPin_Grenade_Start",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/hegrenade/pinpull_start.wav"
} )
sound.Add(
{
name = "CSGO_HEGrenade.Bounce",
channel = CHAN_ITEM,
level = 75,
volume = 0.6,
sound = "csgo/weapons/hegrenade/he_bounce-1.wav"
} )
sound.Add(
{
name = "CSGO_HEGrenade.Throw",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/hegrenade/grenade_throw.wav"
} )
sound.Add(
{
name = "CSGO_HEGrenade.Draw",
channel = CHAN_ITEM,
level = 65,
volume = 0.5,
sound = "csgo/weapons/hegrenade/he_draw.wav"
} )
sound.Add(
{
name = "CSGO_BaseGrenade.Explode",
channel = CHAN_WEAPON,
level = 140,
sound = { "csgo/weapons/hegrenade/explode3.wav",
"csgo/weapons/hegrenade/explode4.wav",
"csgo/weapons/hegrenade/explode5.wav" }
} )

sound.Add(
{
name = "CSGO_IncGrenade.Bounce",
channel = CHAN_ITEM,
level = 75,
volume = 0.6,
sound = "csgo/weapons/incgrenade/inc_grenade_bounce-1.wav"
} )
sound.Add(
{
name = "CSGO_IncGrenade.PullPin_Grenade_Start",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/incgrenade/pinpull_start.wav"
} )
sound.Add(
{
name = "CSGO_IncGrenade.PullPin_Grenade",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/incgrenade/pinpull.wav"
} )
sound.Add(
{
name = "CSGO_IncGrenade.Draw",
channel = CHAN_ITEM,
level = 65,
volume = 0.5,
sound = "csgo/weapons/incgrenade/inc_grenade_draw.wav"
} )
sound.Add(
{
name = "CSGO_IncGrenade.Throw",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/incgrenade/inc_grenade_throw.wav"
} )
sound.Add(
{
name = "CSGO_Inferno.Start_IncGrenade",
channel = CHAN_WEAPON,
level = 95,
sound = { "csgo/weapons/incgrenade/inc_grenade_detonate_1.wav",
"csgo/weapons/incgrenade/inc_grenade_detonate_2.wav",
"csgo/weapons/incgrenade/inc_grenade_detonate_3.wav" }
} )

sound.Add(
{
name = "Weapon_CSGO_Knife.Deploy",
channel = CHAN_WEAPON,
level = 65,
volume = 0.1,
sound = "csgo/weapons/knife/knife_deploy1.wav"
} )
sound.Add(
{
name = "Weapon_CSGO_Knife.Hit",
channel = CHAN_WEAPON,
level = 65,
volume = 0.6,
sound = { "csgo/weapons/knife/knife_hit1.wav",
"csgo/weapons/knife/knife_hit2.wav",
"csgo/weapons/knife/knife_hit3.wav",
"csgo/weapons/knife/knife_hit4.wav" }
} )
sound.Add(
{
name = "Weapon_CSGO_Knife.HitWall",
channel = CHAN_WEAPON,
level = 65,
volume = 0.6,
sound = { "csgo/weapons/knife/knife_hit_01.wav",
"csgo/weapons/knife/knife_hit_02.wav",
"csgo/weapons/knife/knife_hit_03.wav",
"csgo/weapons/knife/knife_hit_04.wav",
"csgo/weapons/knife/knife_hit_05.wav" }
} )
sound.Add(
{
name = "Weapon_CSGO_Knife.Slash",
channel = CHAN_WEAPON,
level = 65,
volume = { 0.1, 0.6 },
pitch = { 97, 105 },
sound = { "csgo/weapons/knife/knife_slash1.wav",
"csgo/weapons/knife/knife_slash2.wav" }
} )
sound.Add(
{
name = "Weapon_CSGO_Knife.Stab",
channel = CHAN_WEAPON,
level = 65,
volume = 0.6,
sound = "csgo/weapons/knife/knife_stab.wav"
} )
sound.Add(
{
name = "Weapon_CSGO_Knife.WeaponMove1",
channel = CHAN_ITEM,
level = 65,
volume = 0.25,
sound = "csgo/weapons/movement1.wav"
} )
sound.Add(
{
name = "Weapon_CSGO_Knife.WeaponMove3",
channel = CHAN_ITEM,
level = 65,
volume = 0.25,
sound = "csgo/weapons/movement3.wav"
} )

sound.Add(
{
name = "CSGO_MolotovGrenade.Throw",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/molotov/grenade_throw.wav"
} )
sound.Add(
{
name = "CSGO_Molotov.Throw",
channel = CHAN_STATIC,
level = 65,
sound = "csgo/weapons/molotov/fire_ignite_2.wav"
} )
sound.Add(
{
name = "CSGO_Molotov.Draw",
channel = CHAN_ITEM,
level = 65,
volume = 0.5,
sound = "csgo/weapons/molotov/molotov_draw.wav"
} )
sound.Add(
{
name = "CSGO_Molotov.IdleLoop",
channel = CHAN_WEAPON,
level = 75,
volume = 0.6,
sound = "csgo/weapons/molotov/fire_idle_loop_1.wav"
} )
sound.Add(
{
name = "CSGO_Inferno.Start",
channel = CHAN_WEAPON,
level = 95,
sound = { "csgo/weapons/molotov/molotov_detonate_1.wav",
"csgo/weapons/molotov/molotov_detonate_2.wav",
"csgo/weapons/molotov/molotov_detonate_3.wav" }
} )
sound.Add(
{
name = "CSGO_Inferno.FadeOut",
channel = CHAN_WEAPON,
level = 95,
volume = 0.1,
sound = "csgo/weapons/molotov/fire_loop_fadeout_01.wav"
} )
sound.Add(
{
name = "CSGO_Inferno.Loop",
channel = CHAN_AUTO,
level = 75,
volume = 0.5,
sound = "csgo/weapons/molotov/fire_loop_1.wav"
} )

sound.Add(
{
name = "CSGO_SmokeGrenade.PullPin_Grenade",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/smokegrenade/pinpull.wav"
} )
sound.Add(
{
name = "CSGO_SmokeGrenade.PullPin_Grenade_Start",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/smokegrenade/pinpull_start.wav"
} )
sound.Add(
{
name = "CSGO_SmokeGrenade.Bounce",
channel = CHAN_ITEM,
level = 75,
volume = 0.6,
sound = "csgo/weapons/smokegrenade/grenade_hit1.wav"
} )
sound.Add(
{
name = "CSGO_BaseSmokeEffect.Sound",
channel = CHAN_WEAPON,
level = 85,
sound = "csgo/weapons/smokegrenade/smoke_emit.wav"
} )
sound.Add(
{
name = "CSGO_SmokeGrenade.Draw",
channel = CHAN_ITEM,
level = 65,
volume = 0.5,
sound = "csgo/weapons/smokegrenade/smokegrenade_draw.wav"
} )
sound.Add(
{
name = "CSGO_SmokeGrenade.Throw",
channel = CHAN_WEAPON,
level = 65,
sound = "csgo/weapons/smokegrenade/grenade_throw.wav"
} )

sound.Add(
{
name = "Weapon_CSGO_Taser.Single",
channel = CHAN_WEAPON,
level = 93,
volume = 0.6,
sound = "csgo/weapons/taser/taser_shoot.wav"
} )
sound.Add(
{
name = "Weapon_CSGO_Taser.Hit",
channel = CHAN_WEAPON,
level = 93,
volume = 0.6,
sound = "csgo/weapons/taser/taser_hit.wav"
} )
sound.Add(
{
name = "Weapon_CSGO_Taser.Draw",
channel = CHAN_ITEM,
level = 65,
volume = 0.1,
sound = "csgo/weapons/taser/taser_draw.wav"
} )

