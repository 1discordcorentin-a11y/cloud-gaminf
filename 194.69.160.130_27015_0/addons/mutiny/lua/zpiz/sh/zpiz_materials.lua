-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sh/zpiz_materials.lua
AddCSLuaFile()
zpiz = zpiz or {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zpiz.default_materials = zpiz.default_materials or {}

zpiz.default_materials["zpiz_button"] = Material("materials/zerochain/zpizmak/ui/zpizmak_button.png", "smooth")
zpiz.default_materials["zpiz_circle"] = Material("materials/zerochain/zpizmak/ui/zpizmak_circle.png", "smooth")
zpiz.default_materials["zpiz_ingredient_top"] = Material("materials/zerochain/zpizmak/ui/zpizmak_ingredient_top.png", "smooth")
zpiz.default_materials["zpiz_arrow"] = Material("materials/zerochain/zpizmak/ui/zpizmak_arrow.png", "smooth")
zpiz.default_materials["zpiz_clock_base"] = Material("materials/zerochain/zpizmak/ui/zpizmak_clock_base.png", "smooth")
zpiz.default_materials["zpiz_clock_pointer"] = Material("materials/zerochain/zpizmak/ui/zpizmak_clock_pointer.png", "smooth")

zpiz.default_materials["zpiz_square"] = Material("materials/zerochain/zpizmak/ui/zpizmak_square.png", "smooth")
zpiz.default_materials["zpiz_ui_panel"] = Material("materials/zerochain/zpizmak/ui/zpizmak_ui_panel.png", "smooth")
zpiz.default_materials["zpiz_button02"] = Material("materials/zerochain/zpizmak/ui/zpizmak_button02.png", "smooth")

zpiz.default_colors = zpiz.default_colors or {}

zpiz.default_colors["white01"] = Color(255, 255, 255, 255)

zpiz.default_colors["grey01"] = Color(240, 240, 240, 255)
zpiz.default_colors["grey02"] = Color(200, 200, 200, 255)

zpiz.default_colors["black01"] = Color(5, 5, 5, 255)
zpiz.default_colors["black02"] = Color(0, 0, 0, 100)
zpiz.default_colors["black03"] = Color(0, 0, 0, 200)
zpiz.default_colors["black04"] = Color(0, 0, 0)

zpiz.default_colors["red01"] = Color(160, 0, 0)

zpiz.default_colors["green01"] = Color(34, 197, 34, 255)

zpiz.default_colors["brown01"] = Color(200, 150, 119)
zpiz.default_colors["brown02"] = Color(91, 61, 43)
zpiz.default_colors["brown03"] = Color(48, 32, 23)

zpiz.default_colors["brown04"] =Color(238, 207, 167)
zpiz.default_colors["brown05"] =Color(192, 125, 46)

