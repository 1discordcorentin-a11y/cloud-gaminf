-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/rubbermat/cl_rubbermat.lua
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
zgw.RubberMat = zgw.RubberMat or {}

function zgw.RubberMat.Draw(RubberMat)
    if zclib.Convar.Get("zclib_cl_drawui") == 1 and zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(RubberMat), 300) then
        local gold = RubberMat:GetGold()

        if gold >= (zgw.config.RubberMat.MaxGold * 0.9) then
            local size = 0.1 + 0.1 * math.abs(math.sin(CurTime() * 2))
            cam.Start3D2D(RubberMat:LocalToWorld(Vector(0, 0, 10)), Angle(0, EntEyeAngles(LocalPlayer()).y - 90, 90), size)
                draw.SimpleText("!", zclib.GetFont("zclib_world_font_giant"), 0, 15, zgw.default_colors["red01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            cam.End3D2D()
        end

        if gold > 0 and not IsValid(RubberMat:GetParent()) then
            cam.Start3D2D(RubberMat:LocalToWorld(Vector(0, 0, 1.5)), RubberMat:LocalToWorldAngles(Angle(0, 0, 0)), 0.05)
                surface.SetDrawColor(zgw.default_colors["white03"])
                surface.SetMaterial(zgw.default_materials["circle"])
                surface.DrawTexturedRect(-100, -100, 200, 200)
            cam.End3D2D()
        end
    end
end

