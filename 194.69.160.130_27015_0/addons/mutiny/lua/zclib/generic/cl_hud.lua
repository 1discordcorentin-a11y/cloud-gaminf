-- oink.industries
-- lua source: addons/mutiny/lua/zclib/generic/cl_hud.lua
if SERVER then return end
local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local EntEyeAngles = EntMeta.EyeAngles
local PlyInVehicle = PlyMeta.InVehicle
local PlyGetVehicle = PlyMeta.GetVehicle
local LocalPlayer = LocalPlayer
local IsValid = IsValid

zclib = zclib or {}
zclib.HUD = zclib.HUD or {}

function zclib.HUD.GetLookAngles()
    local ang = Angle(0, EntEyeAngles(LocalPlayer()).y - 90, 90)
    if PlyInVehicle(LocalPlayer()) then
        local veh = PlyGetVehicle(LocalPlayer())
        if IsValid(veh) then
            local _, vang = veh:GetVehicleViewPosition(0)
            ang = Angle(0, vang.y - 90, 90)
        end
    end
    return ang
end

