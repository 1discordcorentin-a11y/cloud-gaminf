-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_kidnapper/cl_init.lua
include('shared.lua')

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local PlyGetEyeTrace = PlyMeta.GetEyeTrace
local IsValid = IsValid
local LocalPlayer = LocalPlayer

SWEP.PrintName			= "Bludgeon"
SWEP.Slot				= 0
SWEP.SlotPos			= 4
SWEP.DrawAmmo			= false

local hintColor = Color(255, 255, 255, 150)
local warnColor = Color(255, 170, 90, 200)

function SWEP:DrawHUD()
local lp = LocalPlayer()
local tr = PlyGetEyeTrace(lp)

if !tr.Entity:IsValid() or EntGetPos(lp):Distance( EntGetPos(tr.Entity) ) > 200 then return end
local ent = tr.Entity

if ent:IsPlayer() then
	local wait = ent:GetNW2Float("MOHarvestUntil", 0) - CurTime()
	if wait > 0 then
		local p = ent:LocalToWorld(ent:OBBCenter()):ToScreen()
		draw.DrawText(ent:Nick(),"Trebuchet24",p.x,p.y,hintColor,1)
		draw.DrawText("Cut open recently. No good for another "..string.format("%d:%02d", math.floor(wait / 60), math.floor(wait) % 60),"Trebuchet18",p.x,p.y + 20,warnColor,1)
	end
	return
end

if ent:GetClass() != "prop_ragdoll" then return end
local owner = ent:GetNWEntity( "kidnapmod_ragowner", game.GetWorld() )
if !owner:IsValid() then return end

local p = ent:LocalToWorld(ent:OBBCenter()):ToScreen()
draw.DrawText(owner:Nick(),"Trebuchet24",p.x,p.y,hintColor,1)
draw.DrawText("RMB to move body. Drop it on your operating table","Trebuchet18",p.x,p.y + 20,hintColor,1)
end

