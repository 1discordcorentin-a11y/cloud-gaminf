-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_candy_stash/cl_init.lua
include("shared.lua")

function ENT:Initialize()
    self:SetNextClientThink(CurTime())
end

function ENT:Think()
    local cfg = zpn and zpn.config and zpn.config.Stash
    if not cfg then return end

    local light = cfg.Light
    local dl = DynamicLight(self:EntIndex())
    if dl then
        local pos = self:GetPos()
        dl.Pos = Vector(pos.x, pos.y, pos.z + light.Height)
        dl.r = light.Color.r
        dl.g = light.Color.g
        dl.b = light.Color.b
        dl.Brightness = light.Brightness
        dl.Decay = 0
        dl.Size = light.Size
        dl.DieTime = CurTime() + light.Interval * 3
    end

    self:SetNextClientThink(CurTime() + light.Interval)
    return true
end

function ENT:Draw()
    self:DrawModel()
end

