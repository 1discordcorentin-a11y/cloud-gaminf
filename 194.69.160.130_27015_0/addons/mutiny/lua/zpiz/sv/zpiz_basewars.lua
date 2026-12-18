-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sv/zpiz_basewars.lua
if not SERVER then return end

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local entTable = {
    ["zpiz_customertable"] = true,
    ["zpiz_opensign"] = true,
    ["zpiz_oven"] = true,
    ["zpiz_fridge"] = true
}

hook.Add("BaseWars_PlayerBuyEntity", "zpiz_basewars_SetOwnerOnEntBuy", function(ply, ent)
    if entTable[ent:GetClass()] then
        zpiz.f.SetOwnerID(ent, ply)
    end
end)

