-- oink.industries
-- lua source: addons/mutiny/lua/vgui/bvgui/blankpanel.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

derma.DefineControl("bVGUI.BlankPanel", nil, {})
