-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_reactor_core/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Nuclear Reactor (RBMK)"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.Model = "models/mutiny_reactor/reactor_core.mdl"
ENT.RenderGroup = RENDERGROUP_BOTH

MReactor = MReactor or {}
MReactor.WreckModels = {
    "models/mutiny_reactor/reactor_wreck_a.mdl",
    "models/mutiny_reactor/reactor_wreck_b.mdl",
    "models/mutiny_reactor/reactor_wreck_c.mdl",
}

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "ReactorState")
    self:NetworkVar("Int", 1, "AlarmLevel")
    self:NetworkVar("Int", 2, "FuelRods")
    self:NetworkVar("Float", 0, "PowerFrac")
    self:NetworkVar("Float", 1, "VoidFrac")
    self:NetworkVar("Float", 2, "Cavitation")
    self:NetworkVar("Float", 3, "CoolantFlow")
    self:NetworkVar("Float", 4, "RadLevel")

    if SERVER then
        self:SetReactorState(MReactor.STATE_OFFLINE)
        self:SetAlarmLevel(0)
        self:SetFuelRods(0)
        self:SetPowerFrac(0)
        self:SetVoidFrac(0)
        self:SetCavitation(0)
        self:SetCoolantFlow(0)
        self:SetRadLevel(0)
    end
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

