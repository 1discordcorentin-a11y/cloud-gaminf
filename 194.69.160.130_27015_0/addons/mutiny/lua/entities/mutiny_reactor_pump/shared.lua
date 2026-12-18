-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_reactor_pump/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Reactor Coolant Pump"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.Model = "models/mutiny_reactor/reactor_pump.mdl"
ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:SetupDataTables()
    self:NetworkVar("Entity", 0, "BoundCore")
    self:NetworkVar("Int", 0, "PumpLoop")
    self:NetworkVar("Float", 0, "Distress")

    if SERVER then
        self:SetPumpLoop(0)
        self:SetDistress(0)
    end
end

function ENT:IsPowered()
    for _, g in ipairs(ents.FindByClass("mutiny_reactor_gen")) do
        if IsValid(g) and g:GetBoundPump() == self and g:GetTurnedOn() then
            return true
        end
    end
    return false
end

function ENT:IsServing()
    return IsValid(self:GetBoundCore()) and self:IsPowered()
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

