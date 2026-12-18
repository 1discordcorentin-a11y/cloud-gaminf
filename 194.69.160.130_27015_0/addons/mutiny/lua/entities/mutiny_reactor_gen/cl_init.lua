-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_reactor_gen/cl_init.lua
include("shared.lua")

local glowMat = Material("sprites/light_glow02_add")

function ENT:Initialize()
    self._rotAng = 0
end

function ENT:Draw()
    local running = self:GetTurnedOn()
    local distress = self:GetDistress()

    local shake = math.Clamp((running and 0.22 or 0) + distress * 0.6, 0, 1)
    if shake > 0.02 then
        local t = CurTime() * 64
        local amp = shake * 0.5
        local m = Matrix()
        m:Translate(Vector(math.sin(t * 1.9) * amp, math.cos(t * 1.5) * amp, math.sin(t * 2.6) * amp * 0.6))
        self:EnableMatrix("RenderMultiply", m)
    else
        self:DisableMatrix("RenderMultiply")
    end

    self:DrawModel()

    self:DrawStatus(running, distress)
end

function ENT:DrawStatus(running, distress)
    if not (MReactor.UI and MReactor.UI.WorldReadout) then return end

    local bound = IsValid(self:GetBoundPump())

    local status, sub, tone, flash
    if distress > 0.4 then
        status, sub, tone, flash = "OVERLOAD", nil, "trip", true
    elseif running then
        status, sub, tone = "RUNNING", bound and "WIRED" or "NOT WIRED", bound and "ok" or "warn"
    else
        status, tone = "STOPPED", "idle"
    end

    MReactor.UI.WorldReadout(self, {
        title = "DIESEL GENERATOR",
        status = status,
        sub = sub,
        tone = tone,
        flash = flash,
        keys = {
            { key = "E", text = running and "stop" or "start" },
            { key = "CROUCH + E", text = bound and "unwire" or "wire to pump" },
        },
    })
end

function ENT:Think()
    local running = self:GetTurnedOn()
    local distress = self:GetDistress()

    if MReactor.UI and MReactor.UI.MachineEmit then
        MReactor.UI.MachineEmit(self, running, distress, true)
    end

    self:SetNextClientThink(CurTime() + (running and 0.06 or 0.3))
    return true
end

function ENT:OnRemove()
    if self.Emitter then self.Emitter:Finish() end
    if IsValid(self.GenRotor) then self.GenRotor:Remove() end
end

