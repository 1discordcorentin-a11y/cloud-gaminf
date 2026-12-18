-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/shovel/cl_shovel.lua
if SERVER then return end
local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetOwner = EntMeta.GetOwner
local VecDistToSqr = VecMeta.DistToSqr
local PlyTeam = PlyMeta.Team
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zgw = zgw or {}
zgw.Shovel = zgw.Shovel or {}

function zgw.Shovel.Initialize(swep)
    swep:SetHoldType(swep.HoldType)
    swep.Wait = 1
end

function zgw.Shovel.Secondary(swep) end

function zgw.Shovel.Deploy(swep) end

function zgw.Shovel.Holster(swep)
end

function zgw.Shovel.DrawHUD(swep)
end

function zgw.Shovel.Think(swep)
end

function zgw.Shovel.Reload(swep)
end

function zgw.Shovel.Primary(swep)
    if not IsValid(swep) then return end
    if swep:GetNextPrimaryFire() > CurTime() then return end
    if not IsFirstTimePredicted() then return end

    if CurTime() < (swep.Wait or 1) then
        return
    end

    swep.Wait = CurTime() + 0.9

    if IsValid(EntGetOwner(swep)) then
        EntGetOwner(swep):SetAnimation(PLAYER_ATTACK1)
    end
end

