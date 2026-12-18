-- oink.industries
-- lua source: addons/mutiny/lua/autorun/autorun_bluesdecals.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

if SERVER then
    AddCSLuaFile("bluesdecals/client/blues_decals.lua")
else
    include("bluesdecals/client/blues_decals.lua")

end

