-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/pets/sh_dpets.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

DPets = DPets or {}
DPets.ConVars = DPets.ConVars or {}

if SERVER then
	DPets.ConVars.Disabled = CreateConVar("dpets_disabled", 0, FCVAR_ARCHIVE)

	return
end

DPets.ConVars.DisableRandomIdle = CreateConVar("dpets_disablerandomidle", 0, FCVAR_ARCHIVE)
DPets.ConVars.HidePets = CreateConVar("dpets_hide", 0, FCVAR_ARCHIVE)
DPets.ConVars.Pet = CreateConVar("dpets_curpet", "", FCVAR_ARCHIVE)
DPets.ConVars.PetName = CreateConVar("dpets_petname", "", FCVAR_ARCHIVE)

DPets.Funny = {
	Jumping = 1,
	Spinning = 2,
	RunningAround = 3
}

DPets.AFKtime = 5

DPets.List = {

}

