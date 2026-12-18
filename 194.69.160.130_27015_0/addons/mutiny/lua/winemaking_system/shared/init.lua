-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/shared/init.lua
if not Winemaking then
    Winemaking = {}
end

local tEntries = {
    "Cfg",
    "Item",
    "Bottle",
    "GrapeVariety",
    "WineVariety",
    "Inventories",
    "InvSetup",
    "Leaderboard"
}

for _, sEntry in ipairs( tEntries ) do
    if not Winemaking[ sEntry ] then
        Winemaking[ sEntry ] = {}
    end
end

tEntries = nil

