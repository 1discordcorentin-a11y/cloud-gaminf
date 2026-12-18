-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/util/sh_util.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zgw = zgw or {}

function zgw.Print(msg)
	print("[Zero´s Gold Digger] " .. msg)
end

