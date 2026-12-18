-- oink.industries
-- lua source: addons/mutiny/lua/autorun/0_gcore_init.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

if (SERVER) then
    AddCSLuaFile("includes/modules/pon.lua")
    AddCSLuaFile("libs/netstream2.lua")

    AddCSLuaFile("derma/gframe.lua")
    AddCSLuaFile("derma/gscrollbar.lua")
    AddCSLuaFile("derma/gscrollpanel.lua")

    AddCSLuaFile("libs/sh_gcore.lua")

end

require("pon")
include("libs/netstream2.lua")
include("libs/sh_gcore.lua")

if (CLIENT) then
    include("derma/gframe.lua")
    include("derma/gscrollbar.lua")
    include("derma/gscrollpanel.lua")
end
