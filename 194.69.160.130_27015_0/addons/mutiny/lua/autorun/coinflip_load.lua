-- oink.industries
-- lua source: addons/mutiny/lua/autorun/coinflip_load.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Coinflip = Coinflip or {}
Coinflip.Database = {}
Coinflip.Games = Coinflip.Games or {}

function Coinflip:IncludeClient(path)
	if (CLIENT) then
		include("coinflip/" .. path .. ".lua")
	end

	if (SERVER) then
		AddCSLuaFile("coinflip/" .. path .. ".lua")
	end
end

function Coinflip:IncludeServer(path)
	if (SERVER) then
		include("coinflip/" .. path .. ".lua")
	end
end

function Coinflip:IncludeShared(path)
	self:IncludeServer(path)
	self:IncludeClient(path)
end

local function Load()
	Coinflip:IncludeShared("lang/main")
	Coinflip:IncludeShared("essentials/config_wrapper")
	Coinflip:IncludeShared("essentials/currency")
	Coinflip:IncludeShared("essentials/i18n")

	local currencies = file.Find("coinflip/currencies/*.lua", "LUA")
	for i, v in pairs(currencies) do

		Coinflip:IncludeShared("currencies/" .. v:sub(1, v:len() - 4))
	end

	Coinflip:IncludeShared("configuration/config")

	Coinflip:IncludeServer("database/database")

	Coinflip:IncludeClient("networking/client")
	Coinflip:IncludeServer("networking/server")

	Coinflip:IncludeServer("essentials/proof")
	Coinflip:IncludeServer("essentials/coinflip")

	Coinflip:IncludeClient("ui/menu")
	Coinflip:IncludeClient("ui/games")
	Coinflip:IncludeClient("ui/games_row")
	Coinflip:IncludeClient("ui/games_create")
	Coinflip:IncludeClient("ui/games_flip")

	Coinflip:IncludeClient("ui/history")
	Coinflip:IncludeClient("ui/history_row")

	MsgC(XeninUI.Theme.Green, "[CF] Loaded Coinflip\n")

	Coinflip.FinishedLoading = true

	hook.Run("Coinflip.FinishedLoading")
end

if (XeninUI) then
	Load()
else
	hook.Add("XeninUI.Loaded", "Coinflip", Load)
end
