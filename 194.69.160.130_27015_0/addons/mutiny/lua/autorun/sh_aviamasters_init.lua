-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_aviamasters_init.lua
Aviamasters = Aviamasters or {}
Aviamasters.Config = Aviamasters.Config or {}
Aviamasters.Currencies = Aviamasters.Currencies or {}
Aviamasters.Database = Aviamasters.Database or {}

local FILES = {
    "essentials/config_wrapper", "essentials/currency", "essentials/physics",
    "currencies/credits", "currencies/darkrp",
    "configuration/config", "database/database", "networking/wire",
    "essentials/aviamasters", "essentials/planes2",
}

local function Load()
    if SERVER then
        for _, path in ipairs(FILES) do include("mutiny_casino/aviamasters/" .. path .. ".lua") end
    end
    Aviamasters.FinishedLoading = true
    hook.Run("Aviamasters.FinishedLoading")
end

if XeninUI then
    Load()
else
    hook.Add("XeninUI.Loaded", "Aviamasters", Load)
end

