-- oink.industries
-- lua source: addons/mutiny/lua/zclib/generic/cl_vibrate.lua
if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zclib = zclib or {}
zclib.VibrationSystem = zclib.VibrationSystem or {}

local function RandomJiggle(Machine,boneID,intensity,Fade)
    local amount = 0.1 * intensity * Fade
    local vibrate = math.Rand(-amount, amount)
    Machine:ManipulateBonePosition(boneID, Vector(vibrate, vibrate, vibrate))
end

function zclib.VibrationSystem.Run(Machine,enabled,intensity)
    local lpPos = zclib.util.GetLocalPlayerPos()
    if not lpPos or zclib.util.InDistance(EntGetPos(Machine), lpPos, 150) == false then return end

    local Fade = 1
    if Machine.LastState ~= enabled then
        Machine.LastState = enabled
        Machine.VibrationChange = CurTime()
    end
    Fade = math.Clamp((1 / 3) * (CurTime() - Machine.VibrationChange), 0, 1)

    local rest = not enabled and Fade >= 1
    if rest and Machine.zclib_VibrationRest then return end
    Machine.zclib_VibrationRest = rest

    for boneID = 1, Machine:GetBoneCount() do
        local boneName = Machine:GetBoneName(boneID)

        if boneName and string.sub(boneName, 1, 7) == "vibrate" then
            if enabled then
                RandomJiggle(Machine,boneID,intensity,Fade)
            else
                if Fade >= 1 then
                    Machine:ManipulateBonePosition(boneID, vector_origin)
                else
                    RandomJiggle(Machine,boneID,intensity,1-Fade)
                end
            end
        end
    end
end

