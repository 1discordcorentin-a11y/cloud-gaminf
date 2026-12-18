-- oink.industries
-- lua source: gamemodes/darkrp/gamemode/modules/banker/sh_init.lua
local plyMeta = FindMetaTable("Player")
plyMeta.isBanker = fn.Compose{fn.Curry(fn.GetValue, 2)("banker"), plyMeta.getJobTable}

