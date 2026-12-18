-- oink.industries
-- lua source: addons/mutiny/lua/autorun/dupemarketplace_load.lua
local PlyMeta = FindMetaTable("Player")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

DupeMarket = DupeMarket or {}
DupeMarket.Listings = DupeMarket.Listings or {}
DupeMarket.Purchases = DupeMarket.Purchases or {}

function DupeMarket:IncludeClient(path)
	if CLIENT then
		include("dupemarketplace/" .. path .. ".lua")
	end

	if SERVER then
		AddCSLuaFile("dupemarketplace/" .. path .. ".lua")
	end
end

function DupeMarket:IncludeServer(path)
	if SERVER then
		include("dupemarketplace/" .. path .. ".lua")
	end
end

function DupeMarket:IncludeShared(path)
	self:IncludeServer(path)
	self:IncludeClient(path)
end

local function Load()
	DupeMarket:IncludeShared("config")

	DupeMarket:IncludeServer("database/database")

	DupeMarket:IncludeServer("server/sv_listings")
	DupeMarket:IncludeServer("server/sv_purchases")
	DupeMarket:IncludeServer("server/sv_spawn")
	DupeMarket:IncludeServer("server/sv_ghost")
	DupeMarket:IncludeServer("server/sv_reviews")
	DupeMarket:IncludeServer("server/sv_approval")
	DupeMarket:IncludeServer("server/sv_tool")

	DupeMarket:IncludeServer("networking/server")
	DupeMarket:IncludeClient("networking/client")

	DupeMarket:IncludeClient("ui/ui_kit")

	DupeMarket:IncludeClient("client/cl_ghost")
	DupeMarket:IncludeClient("client/cl_tool")

	DupeMarket:IncludeClient("ui/menu")
	DupeMarket:IncludeClient("ui/shop")
	DupeMarket:IncludeClient("ui/shop_card")
	DupeMarket:IncludeClient("ui/shop_detail")
	DupeMarket:IncludeClient("ui/browse_all")
	DupeMarket:IncludeClient("ui/purchases")
	DupeMarket:IncludeClient("ui/purchases_row")
	DupeMarket:IncludeClient("ui/myshop")
	DupeMarket:IncludeClient("ui/myshop_row")
	DupeMarket:IncludeClient("ui/create_listing")
	DupeMarket:IncludeClient("ui/review")
	DupeMarket:IncludeClient("ui/preview_viewer")
	DupeMarket:IncludeClient("ui/admin_queue")
	DupeMarket:IncludeClient("ui/admin_queue_row")
	DupeMarket:IncludeClient("ui/deny_popup")
	DupeMarket:IncludeClient("ui/upload_confirm")
	DupeMarket:IncludeClient("ui/edit_price_popup")

	MsgC(XeninUI.Theme.Green, "[DupeMarket] Loaded Dupe Marketplace\n")

	DupeMarket.FinishedLoading = true
	hook.Run("DupeMarket.FinishedLoading")
end

if XeninUI then
	Load()
else
	hook.Add("XeninUI.Loaded", "DupeMarket", Load)
end


