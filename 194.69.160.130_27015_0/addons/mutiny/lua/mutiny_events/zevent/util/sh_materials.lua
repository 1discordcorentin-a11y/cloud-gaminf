-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/util/sh_materials.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

AddCSLuaFile()
zpn = zpn or {}
zpn.default_materials = zpn.default_materials or {}
zpn.default_materials["zpn_candy_small"] = Material("materials/zerochain/zpn/ui/zpn_candy_small.png", "smooth")
zpn.default_materials["zpn_candy_medium"] = Material("materials/zerochain/zpn/ui/zpn_candy_medium.png", "smooth")
zpn.default_materials["zpn_candy_large"] = Material("materials/zerochain/zpn/ui/zpn_candy_large.png", "smooth")
zpn.default_materials["zpn_thunder"] = Material("materials/zerochain/zpn/ui/zpn_thunder.png", "smooth")
zpn.default_materials["zcb_shopinterface_item_selection"] = Material("materials/zerochain/zpn/ui/zcb_shopinterface_item_selection.png", "smooth")

zpn.default_colors = zpn.default_colors or {}
zpn.default_colors["red01"] = Color(175, 59, 75)
zpn.default_colors["green01"] = Color(125, 165, 97)
zpn.default_colors["green02"] = Color(125, 165, 97)

zpn.default_colors["white02"] = Color(255, 255, 255, 50)
zpn.default_colors["white03"] = Color(255, 255, 255, 100)
zpn.default_colors["white04"] = Color(200, 200, 200, 255)
zpn.default_colors["white05"] = Color(255, 255, 255, 5)

zpn.default_colors["violett01"] = Color(171, 81, 201, 50)
zpn.default_colors["violett02"] = Color(71, 63, 100, 255)
zpn.default_colors["violett03"] = Color(152, 103, 197, 255)
zpn.default_colors["violett04"] = Color(18, 18, 21, 255)

zpn.default_materials["zpn_mask"] = Material("materials/zerochain/zpn/ui/mask.png", "smooth")


