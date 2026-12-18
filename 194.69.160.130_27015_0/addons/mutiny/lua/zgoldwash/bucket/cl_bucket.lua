-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/bucket/cl_bucket.lua
if SERVER then return end
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zgw = zgw or {}
zgw.Bucket = zgw.Bucket or {}

function zgw.Bucket.Draw(Bucket)
    if zclib.Convar.Get("zclib_cl_drawui") == 1 and zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(Bucket), 300) then
        cam.Start3D2D(Bucket:LocalToWorld(Vector(0, 0, 30)), Angle(0, EntEyeAngles(LocalPlayer()).y - 90, 90), 0.1)
            draw.RoundedBox(10, -70, -45, 140, 90, zgw.default_colors["black03"])
            draw.SimpleText(Bucket:GetGoldRatio() .. "%", zclib.GetFont("zclib_font_big"), 0, -20, zgw.default_colors["gold"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(Bucket:GetDirt() .. zgw.config.UoM, zclib.GetFont("zclib_font_big"), 0, 15, zgw.default_colors["dirt"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        cam.End3D2D()
    end
end

