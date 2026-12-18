-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_reactor_core/cl_init.lua
include("shared.lua")

function ENT:Initialize()
    self.GlowAmt = 0
    self.FlashPhase = 0
end

function ENT:Draw()
    local state = self:GetReactorState()

    if state == MReactor.STATE_MELTDOWN then
        self:DisableMatrix("RenderMultiply")
        self:DrawModel()
        if MReactor.UI and MReactor.UI.DrawWreck then MReactor.UI.DrawWreck(self) end
        return
    end

    local power = self:GetPowerFrac()
    local cav = self:GetCavitation()
    local alarm = self:GetAlarmLevel()
    local shake = math.Clamp(cav * 0.85 + (alarm >= 2 and 0.45 or 0) + math.max(0, power - 1) * 0.7, 0, 1)

    if shake > 0.015 then
        local t = CurTime() * 64
        local amp = shake * 0.55
        local m = Matrix()
        m:Translate(Vector(math.sin(t * 1.3) * amp, math.cos(t * 1.7) * amp, math.sin(t * 2.3) * amp * 0.4))
        m:Rotate(Angle(math.sin(t * 2.0) * shake * 0.55, 0, math.cos(t * 1.9) * shake * 0.55))
        self:EnableMatrix("RenderMultiply", m)
    else
        self:DisableMatrix("RenderMultiply")
    end

    if MReactor.UI and MReactor.UI.CoreStrip then MReactor.UI.CoreStrip(self) end

    self:DrawModel()

    if MReactor.UI then
        if MReactor.UI.CoreStripLight then MReactor.UI.CoreStripLight(self) end
        if MReactor.UI.DrawVane then MReactor.UI.DrawVane(self) end
    end
end

function ENT:Think()
    local state = self:GetReactorState()
    local wrecked = state == MReactor.STATE_MELTDOWN

    if MReactor.UI then
        if MReactor.UI.CoreSound then MReactor.UI.CoreSound(self) end
        if MReactor.UI.CoreEmit then MReactor.UI.CoreEmit(self, wrecked) end
    end

    local active = wrecked or self:GetPowerFrac() > 0.001 or state == MReactor.STATE_ONLINE
    self:SetNextClientThink(CurTime() + (active and 0.05 or 0.25))
    return true
end

function ENT:OnRemove()
    if self.HumSound then self.HumSound:Stop() end
    if self.AlarmSound then self.AlarmSound:Stop() end
    if self.CoolantSound then self.CoolantSound:Stop() end
    if self.CavSound then self.CavSound:Stop() end
    if self.FireSound then self.FireSound:Stop() end
    if self.Emitter then self.Emitter:Finish() end
    if IsValid(self.VaneModel) then self.VaneModel:Remove() end
end

