-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sv/zpiz_darkrp.lua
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

hook.Add("playerBoughtCustomEntity", "zpiz_SetOwnerOnEntBuy", function(ply, enttbl, ent, price)
    if entTable[ent:GetClass()] then
        zpiz.f.SetOwnerID(ent, ply)
    end
end)

local DeletebyJobChangeTable = {
    ["zpiz_customertable"] = true,
    ["zpiz_fridge"] = true,
    ["zpiz_ingredient"] = true,
    ["zpiz_opensign"] = true,
    ["zpiz_oven"] = true,
    ["zpiz_pizza"] = true
}

local function zpiz_RemovePlayerEntities(ply)
    for k, v in pairs(ents.GetAll()) do
        if (IsValid(v) and DeletebyJobChangeTable[v:GetClass()] and ply == zpiz.f.GetOwner(v)) then
            v:Remove()
        end
    end
end

hook.Add("OnPlayerChangedTeam", "zpiz_OnPlayerChangedTeam", function(ply, before, after)
    zpiz_RemovePlayerEntities(ply)
end)

hook.Add("PlayerDisconnected", "zpiz_PlayerDisconnected", function(ply)
    zpiz_RemovePlayerEntities(ply)
end)

