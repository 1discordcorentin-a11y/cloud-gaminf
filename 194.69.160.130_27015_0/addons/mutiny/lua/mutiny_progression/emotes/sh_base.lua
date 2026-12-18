-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/emotes/sh_base.lua
if SERVER then
    local mounted = game.MountGMA("addons/mutiny_emotes_dynabase.gma")
    if not mounted then ErrorNoHalt("[MUTINY Emotes] DynaBase server dependency is missing.\n") return end
end
if not file.Exists("wos/dynabase/loader/loader.lua", "LUA") then ErrorNoHalt("[MUTINY Emotes] Animation loader is missing.\n") return end
if not wOS or not wOS.DynaBase or not wOS.DynaBase.RegisterSource then
    if SERVER then AddCSLuaFile("wos/dynabase/loader/loader.lua") end
    include("wos/dynabase/loader/loader.lua")
elseif not wOS.DynaBase.Registers["MUTINY Emotes 1"] then
    if SERVER then AddCSLuaFile("wos/dynabase/registers/mutiny_emotes.lua") end
    include("wos/dynabase/registers/mutiny_emotes.lua")
end
if SERVER then
    concommand.Remove("wos_dynabase_debug_reloadfixedmodels")
    concommand.Remove("wos_dynabase_fixconflicts")
end

