-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_reactor_gen/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Reactor Diesel Generator"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.Model = "models/mutiny_reactor/reactor_generator.mdl"
ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:SetupDataTables()
    self:NetworkVar("Bool", 0, "TurnedOn")
    self:NetworkVar("Entity", 0, "BoundPump")
    self:NetworkVar("Float", 0, "Distress")

    if SERVER then
        self:SetTurnedOn(false)
        self:SetDistress(0)
    end
end

function ENT:IsRunning()
    return self:GetTurnedOn()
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

