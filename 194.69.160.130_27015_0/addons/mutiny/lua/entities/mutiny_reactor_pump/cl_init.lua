-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_reactor_pump/cl_init.lua
include("shared.lua")

local glowMat = Material("sprites/light_glow02_add")

function ENT:Initialize()
    self._rotAng = 0
end

function ENT:Draw()
    local serving = self:IsServing()
    local distress = self:GetDistress()

    local shake = math.Clamp((serving and 0.18 or 0) + distress * 0.7, 0, 1)
    if shake > 0.02 then
        local t = CurTime() * 70
        local amp = shake * 0.4
        local m = Matrix()
        m:Translate(Vector(math.sin(t * 1.7) * amp, math.cos(t * 1.3) * amp, math.sin(t * 2.1) * amp * 0.5))
        self:EnableMatrix("RenderMultiply", m)
    else
        self:DisableMatrix("RenderMultiply")
    end

    self:DrawModel()

    self:DrawStatus(serving, distress)
end

function ENT:DrawStatus(serving, distress)
    if not (MReactor.UI and MReactor.UI.WorldReadout) then return end

    local loop = self:GetPumpLoop()
    local bound = IsValid(self:GetBoundCore())
    local powered = self:IsPowered()

    local status, sub, tone, flash
    if distress > 0.35 then
        status, sub, tone, flash = "CAVITATION", "LOOP " .. loop, "trip", true
    elseif serving then
        status, sub, tone = "RUNNING", "LOOP " .. loop, "ok"
    elseif bound then
        status, sub, tone = powered and "STANDBY" or "NO POWER", "LOOP " .. loop, "warn"
    else
        status, tone = "NOT WIRED", "idle"
    end

    MReactor.UI.WorldReadout(self, {
        title = "COOLANT PUMP",
        status = status,
        sub = sub,
        tone = tone,
        flash = flash,
        keys = bound and {
            { key = "E", text = "reconnect" },
            { key = "CROUCH + E", text = "disconnect" },
        } or {
            { key = "E", text = "connect to reactor" },
        },
    })
end

function ENT:Think()
    local serving = self:IsServing()
    local distress = self:GetDistress()

    if MReactor.UI and MReactor.UI.MachineEmit then
        MReactor.UI.MachineEmit(self, serving, distress, false)
    end

    self:SetNextClientThink(CurTime() + (serving and 0.06 or 0.3))
    return true
end

function ENT:OnRemove()
    if self.Emitter then self.Emitter:Finish() end
    if IsValid(self.PumpRotor) then self.PumpRotor:Remove() end
end

