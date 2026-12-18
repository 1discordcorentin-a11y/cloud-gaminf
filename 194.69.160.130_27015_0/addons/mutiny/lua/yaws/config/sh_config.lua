-- oink.industries
-- lua source: addons/mutiny/lua/yaws/config/sh_config.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

YAWS.ManualConfig.FullPerms['superadmin'] = true

YAWS.ManualConfig.Immunes['superadmin'] = true

YAWS.ManualConfig.Command = "!warn"

YAWS.ManualConfig.PagnationCount = 15

YAWS.ManualConfig.ClientNetDebug = false

YAWS.ManualConfig.ServerNetDebug = false

YAWS.ManualConfig.SupressAsyncTraces = false
