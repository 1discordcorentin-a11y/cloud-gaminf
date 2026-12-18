-- oink.industries
-- lua source: addons/mutiny/lua/zrush/pump/cl_pump.lua

if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zrush = zrush or {}
zrush.Pump = zrush.Pump or {}

function zrush.Pump.Initialize(Pump)
    Pump:UpdatePitch()
    Pump.UpdateSound = false
end

function zrush.Pump.Think(Pump)
    if zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(Pump), 1000) then

        local cur_state = Pump:GetState()

        zrush.util.LoopedSound(Pump, "zrush_sfx_jammed", Pump:IsJammed() == true and cur_state == ZRUSH_STATE_JAMMED, 70)
        zrush.util.LoopedSound(Pump, "zrush_sfx_pump", Pump:IsJammed() == false and cur_state == ZRUSH_STATE_PUMPING, Pump.SoundPitch)
    end
end

function zrush.Pump.OnRemove(Pump)
    Pump:StopSound("zrush_sfx_pump")
    Pump:StopSound("zrush_sfx_jammed")
    Pump:StopParticles()
end


