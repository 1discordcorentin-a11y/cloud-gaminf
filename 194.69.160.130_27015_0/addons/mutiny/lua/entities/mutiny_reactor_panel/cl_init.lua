-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_reactor_panel/cl_init.lua
include("shared.lua")

function ENT:Initialize()
    self.FlashPhase = 0
    self.ScreenGlow = 0
end

function ENT:Draw()
    self:DrawModel()
    if MReactor.UI and MReactor.UI.DrawPanel then
        MReactor.UI.DrawPanel(self)
    end
end

function ENT:Think()
    if MReactor.UI and MReactor.UI.PanelSound then
        MReactor.UI.PanelSound(self)
    end
    self:SetNextClientThink(CurTime() + 0.2)
    return true
end

function ENT:OnRemove()
    if self.AlarmSound then self.AlarmSound:Stop() end
end

