-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/cooking/sh_load.lua
local ROOT = "mutiny_fishing/cooking/"
local SH = { "sh_config.lua" }
local CL = { "cl_visuals.lua", "cl_net.lua" }
local SV = { "sv_inventory.lua", "sv_buyer.lua", "sv_cooking.lua" }

for _, name in ipairs(SH) do
    if SERVER then AddCSLuaFile(ROOT .. name) end
    include(ROOT .. name)
end

for _, name in ipairs(CL) do
    if SERVER then AddCSLuaFile(ROOT .. name) else include(ROOT .. name) end
end

if SERVER then
    for _, name in ipairs(SV) do include(ROOT .. name) end
end

local function isFisherman(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if TEAM_FISHERMAN and ply:Team() == TEAM_FISHERMAN then return true end
    local extras = JobCreator and JobCreator.JobCache and JobCreator.JobCache[ply:Team()]
    if not istable(extras) then return false end
    for _, id in ipairs(extras) do
        if id == "Fisherman" then return true end
    end
    return false
end

hook.Add("loadCustomDarkRPItems", "MFC.CookerShop", function()
    if not DarkRP or not DarkRP.createEntity then return end
    DarkRP.createCategory({
        name = "Fishing",
        categorises = "entities",
        startExpanded = true,
        color = Color(81, 191, 255),
        canSee = isFisherman,
        sortOrder = 20
    })
    DarkRP.createEntity("Fish Smoker", {
        ent = "mutiny_fish_cooker",
        model = MUTINY_FISH_COOKING.Config.CookerModel,
        price = MUTINY_FISH_COOKING.Config.CookerPrice,
        max = MUTINY_FISH_COOKING.Config.MaxCookers,
        cmd = "buyfishsmoker",
        category = "Fishing",
        customCheck = isFisherman,
        CustomCheckFailMsg = "Only Fishermen can buy a Fish Smoker."
    })
end)

