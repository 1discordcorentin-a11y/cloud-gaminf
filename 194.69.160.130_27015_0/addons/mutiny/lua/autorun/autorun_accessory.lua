-- oink.industries
-- lua source: addons/mutiny/lua/autorun/autorun_accessory.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

SH_ACC = {}

_SH_ACC_VERSION = "1.0.5"

if (SERVER) then
	AddCSLuaFile("autorun/autorun_accessory.lua")
	AddCSLuaFile("accessory/cl_accessory.lua")
	AddCSLuaFile("accessory/cl_interface.lua")
	AddCSLuaFile("accessory/cl_notify.lua")
	AddCSLuaFile("accessory/cl_editor.lua")
	AddCSLuaFile("accessory/cl_obj_player_extend.lua")
	AddCSLuaFile("accessory/sh_obj_player_extend.lua")
	AddCSLuaFile("accessory/accessory_addons.lua")
	AddCSLuaFile("accessory/accessory_list.lua")
	AddCSLuaFile("accessory/accessory_offsets.lua")
	AddCSLuaFile("accessory/accessory_config.lua")

	include("accessory/sv_accessory.lua")
	include("accessory/sv_database.lua")
	include("accessory/sv_obj_player_extend.lua")
else
	include("accessory/cl_accessory.lua")
	include("accessory/cl_interface.lua")
	include("accessory/cl_notify.lua")
	include("accessory/cl_editor.lua")
	include("accessory/cl_obj_player_extend.lua")

	include("accessory/accessory_offsets.lua")
end

include("accessory/accessory_addons.lua")
include("accessory/accessory_list.lua")
include("accessory/accessory_config.lua")
include("accessory/sh_obj_player_extend.lua")

if (SERVER) then
	resource.AddWorkshop("881305303")
end
