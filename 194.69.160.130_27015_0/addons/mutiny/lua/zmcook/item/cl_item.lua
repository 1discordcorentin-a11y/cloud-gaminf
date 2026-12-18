-- oink.industries
-- lua source: addons/mutiny/lua/zmcook/item/cl_item.lua

if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zmc = zmc or {}
zmc.Item = zmc.Item or {}

local ui_offset = Vector(0, 0, 20)
function zmc.Item.DrawName(Item,name)
    if zclib.Convar.Get("zclib_cl_drawui") ~= 1 then return end
    if zclib.Convar.Get("zmc_vfx_itemhud") ~= 1 then return end
    if zmc.config.HideItemHUD == true then return end

    if GetViewEntity() ~= LocalPlayer() then return end

    if Item.UIData and Item.UIData.Rotten == nil and Item.GetIsRotten and Item:GetIsRotten() == true then
        Item.UIData = nil
    end

    if zclib.util.InDistance(EntGetPos(Item), EntGetPos(LocalPlayer()), zmc.renderdist_item_ui) then
        if Item.UIData == nil then

            local IsRotten = nil
            if Item.GetIsRotten and Item:GetIsRotten() == true then
                name = name .. " " .. zmc.language["Spoiled"]
                IsRotten = true
            end

            local size = zclib.util.GetTextSize(name, zclib.GetFont("zclib_font_huge"))
            size = size + 50

            Item.UIData = {
                BoxSize = size,
                Name = name,
                Rotten = IsRotten
            }
        else
            cam.Start3D2D(EntGetPos(Item) + ui_offset, Angle(0, EntEyeAngles(LocalPlayer()).y - 90, 90), 0.05)
                draw.RoundedBox(16, -Item.UIData.BoxSize / 2, -40, Item.UIData.BoxSize, 80, zclib.colors["ui01"])
                draw.SimpleText(Item.UIData.Name, zclib.GetFont("zclib_font_huge"), 0, 0, zclib.colors["text01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            cam.End3D2D()
        end
    end
end

function zmc.Item.Initialize(Item)

end

function zmc.Item.Draw(Item)
    zmc.Item.DrawName(Item,zmc.Item.GetName(Item:GetItemID()))
end

