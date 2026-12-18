-- oink.industries
-- lua source: addons/mutiny/lua/autorun/auto_includer_refund.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

if engine.ActiveGamemode() != "darkrp" then print("[REFUND] CANCELLED LOADING ADDON BECAUSE ACTIVE GAMEMODE IS NOT DARKRP") return end

if SERVER then

	AddCSLuaFile("refundsystem/config.lua")
	AddCSLuaFile("refundsystem/client/refund_menu.lua")
	AddCSLuaFile("refundsystem/chatnotify.lua")
	AddCSLuaFile("refundsystem/properties.lua")
	AddCSLuaFile("refundsystem/client/refund_admin_menu.lua")
	AddCSLuaFile("refundsystem/client/refund_skin.lua")

	include("refundsystem/config.lua")
	include("refundsystem/server/sv_core.lua")
	include("refundsystem/server/sv_compatibility.lua")
	include("refundsystem/server/sv_logging.lua")
	include("refundsystem/server/sv_config.lua")
	include("refundsystem/chatnotify.lua")
	include("refundsystem/properties.lua")

else

	include("refundsystem/config.lua")
	include("refundsystem/client/refund_menu.lua")
	include("refundsystem/chatnotify.lua")
	include("refundsystem/properties.lua")
	include("refundsystem/client/refund_admin_menu.lua")
	include("refundsystem/client/refund_skin.lua")

end
