-- oink.industries
-- lua source: addons/mutiny/lua/zmlab2/extinguisher/cl_extinguisher.lua
if not CLIENT then return end
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local EntGetClass = EntMeta.GetClass
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zmlab2 = zmlab2 or {}
zmlab2.Extinguisher = zmlab2.Extinguisher or {}

net.Receive("zmlab2_Extinguisher_Use", function(len, ply)
    zclib.Debug_Net("zmlab2_Extinguisher_Use", len)
    local Tent = net.ReadEntity()
    if not IsValid(Tent) then return end

    zclib.PointerSystem.Start(Tent,function()

        zclib.PointerSystem.Data.MainColor = zmlab2.colors["blue01"]

        zclib.PointerSystem.Data.ActionName = zmlab2.language["Extinguish"]

    end,function()

        net.Start("zmlab2_Extinguisher_Use")
        net.WriteEntity(zclib.PointerSystem.Data.Target)
        net.WriteEntity(Tent)
        net.SendToServer()

        zclib.PointerSystem.Stop()
    end,function()

        if IsValid(zclib.PointerSystem.Data.HitEntity) and EntGetClass(zclib.PointerSystem.Data.HitEntity) ~= "zmlab2_tent" then
            zclib.PointerSystem.Data.Target = zclib.PointerSystem.Data.HitEntity
        else
            zclib.PointerSystem.Data.Target = nil
        end

        if IsValid(zclib.PointerSystem.Data.PreviewModel) then
            if IsValid(zclib.PointerSystem.Data.Target) then
                zclib.PointerSystem.Data.PreviewModel:SetColor(zclib.PointerSystem.Data.MainColor)
                zclib.PointerSystem.Data.PreviewModel:SetPos(EntGetPos(zclib.PointerSystem.Data.Target))
                zclib.PointerSystem.Data.PreviewModel:SetAngles(EntGetAngles(zclib.PointerSystem.Data.Target))
                zclib.PointerSystem.Data.PreviewModel:SetModel(zclib.PointerSystem.Data.Target:GetModel())
                zclib.PointerSystem.Data.PreviewModel:SetNoDraw(false)
            else
                zclib.PointerSystem.Data.PreviewModel:SetNoDraw(true)
            end
        end
    end)
end)

