-- oink.industries
-- lua source: addons/mutiny/lua/autorun/autorun_safezones.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

SH_SZ = {}

include("safezones/sz_config.lua")
include("safezones/sh_shapes.lua")
include("safezones/sh_main.lua")

if (SERVER) then
	AddCSLuaFile("autorun/autorun_safezones.lua")
	AddCSLuaFile("safezones/sh_shapes.lua")
	AddCSLuaFile("safezones/sh_main.lua")
	AddCSLuaFile("safezones/cl_interface.lua")
	AddCSLuaFile("safezones/cl_main.lua")
	AddCSLuaFile("safezones/sz_config.lua")

	include("safezones/sv_main.lua")
else
	include("safezones/cl_interface.lua")
	include("safezones/cl_main.lua")
end
