-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_reactor_panel/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Reactor Control Panel"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.Model = "models/mutiny_reactor/control_panel.mdl"
ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:SetupDataTables()
    self:NetworkVar("Entity", 0, "Reactor")
    self:NetworkVar("Int", 0, "AlarmLevel")

    if SERVER then
        self:SetAlarmLevel(0)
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

