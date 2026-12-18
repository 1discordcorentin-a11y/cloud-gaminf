-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_cuff_plastic.lua
-- Copyright (c) 2015 Nathan Healy

AddCSLuaFile()

SWEP.Base = "weapon_cuff_base"

SWEP.Category = "Handcuffs"
SWEP.Author = "my_hat_stinks"
SWEP.Instructions = "Toy handcuffs."

SWEP.Spawnable = true
SWEP.AdminOnly = true
SWEP.AdminSpawnable = true

SWEP.Slot = 3
SWEP.PrintName = "Plastic Handcuffs"

SWEP.CuffTime = 1.0
SWEP.CuffSound = Sound( "buttons/lever7.wav" )

SWEP.CuffMaterial = "phoenix_storms/plastic"
SWEP.CuffRope = "trails/tube"
SWEP.CuffStrength = 0.8
SWEP.CuffRegen = 0.6
SWEP.RopeLength = 0
SWEP.CuffReusable = false

SWEP.CuffBlindfold = false
SWEP.CuffGag = false

SWEP.CuffStrengthVariance = 0.4
SWEP.CuffRegenVariance = 0.1

