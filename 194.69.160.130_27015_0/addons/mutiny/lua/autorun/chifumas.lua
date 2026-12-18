-- oink.industries
-- lua source: addons/mutiny/lua/autorun/chifumas.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

PIXEL = PIXEL or {}
MUTINY = MUTINY or {}

local function loadScript()
    if CHIFUMAS_LOADED then return end
    include("chifumas/init.lua")

    if SERVER then
        AddCSLuaFile("chifumas/init.lua")
    end
end

hook.Add("PIXEL.UI.FullyLoaded", "MUTINY.HUD.LoadScript", loadScript)

if PIXEL.UI then
    loadScript()
end
