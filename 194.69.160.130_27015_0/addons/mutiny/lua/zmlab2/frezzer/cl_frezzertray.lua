-- oink.industries
-- lua source: addons/mutiny/lua/zmlab2/frezzer/cl_frezzertray.lua
if not CLIENT then return end
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntLocalToWorld = EntMeta.LocalToWorld
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local TRAY_OFFSET = Vector(0, 0, 0.5)
local TRAY_ANGLE = Angle(0, 180, 0)

zmlab2 = zmlab2 or {}
zmlab2.FrezzerTray = zmlab2.FrezzerTray or {}

function zmlab2.FrezzerTray.Initialize(FrezzerTray)

end

function zmlab2.FrezzerTray.Draw(FrezzerTray)
    if zmlab2.config.Frezzer.Tray_DisplayState and zclib.util.InDistance(EntGetPos(LocalPlayer()),EntGetPos(FrezzerTray), 1000) and zclib.Convar.Get("zmlab2_cl_drawui") == 1 then

        local state = FrezzerTray:GetProcessState()
        if state ~= 1 and state ~= 2 then return end

        cam.Start3D2D(EntLocalToWorld(FrezzerTray, TRAY_OFFSET), FrezzerTray:LocalToWorldAngles(TRAY_ANGLE), 0.5)
            if state == 1 then
                surface.SetDrawColor(color_white)
                surface.SetMaterial(zclib.Materials.Get("icon_box01"))
                surface.DrawTexturedRectRotated(0, 0, 20, 20, 0)

                surface.SetDrawColor(color_white)
                surface.SetMaterial(zclib.Materials.Get("icon_cold"))
                surface.DrawTexturedRectRotated(0, 0, 15, 15, 0)
            elseif state == 2 then
                surface.SetDrawColor(color_white)
                surface.SetMaterial(zclib.Materials.Get("icon_box01"))
                surface.DrawTexturedRectRotated(0, 0, 20, 20, 0)

                surface.SetDrawColor(color_white)
                surface.SetMaterial(zclib.Materials.Get("icon_breaking"))
                surface.DrawTexturedRectRotated(0, 0, 15, 15, 0)
            end
        cam.End3D2D()
    end
end

