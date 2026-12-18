-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_fuel_rod/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Nuclear Fuel Rod"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.Model = "models/mutiny_reactor/fuel_rod.mdl"
ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:SetupDataTables()
    self:NetworkVar("Float", 0, "Burn")
    self:NetworkVar("Float", 1, "Iodine")
    self:NetworkVar("Float", 2, "Xenon")
    self:NetworkVar("Float", 3, "Plutonium")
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

