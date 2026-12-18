-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_nuke_device/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Nuclear Device"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.Model = "models/failure/mk6/mk6.mdl"
ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:SetupDataTables()
    self:NetworkVar("Bool", 0, "Armed")
end

function ENT:CanProperty(ply, prop)
    return prop == "remover" and ply:IsSuperAdmin()
end

function ENT:CanTool(ply)
    return ply:IsSuperAdmin()
end

function ENT:CanDrive()
    return false
end

function ENT:PhysgunPickup(ply, ent)
    return false
end

function ENT:GravGunPickupAllowed(ply, ent)
    return false
end

function ENT:GravGunPunt(ply, ent)
    return false
end

