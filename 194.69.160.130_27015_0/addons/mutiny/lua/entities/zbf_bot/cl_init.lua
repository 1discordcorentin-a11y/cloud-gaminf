-- oink.industries
-- lua source: addons/mutiny/lua/entities/zbf_bot/cl_init.lua
include("shared.lua")
local CurTime = CurTime

function ENT:Initialize()
    if (not zbf) then return end
    zbf.Bot.Initialize(self)
end

function ENT:Draw()
    if (not zbf) then return end
    zbf.Bot.OnDraw(self)
end

function ENT:OnRemove()
    if (not zbf) then return end
    zbf.Bot.OnRemove(self)
end

function ENT:Think()
    if (not zbf) then return end
    zbf.Bot.OnThink(self)
    self:SetNextClientThink(CurTime() + 5)
    return true
end


