-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/tarena/config.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

tarena.config.lang = "en"

tarena.config.admincommand = "!arenaadmin"

tarena.config.adminaccess = {
	["director"] = true,
	["superadmin"] = true,
}

tarena.config.models = {
	"models/player/arctic.mdl",
	"models/player/leet.mdl",
	"models/player/phoenix.mdl",
	"models/player/urban.mdl",
}

tarena.config.retrievedata = 60

tarena.config.design = {
	font = "Roboto",

	roundcorners = 6,

	bgcolor = Color(0, 0, 0, 240),
	bgblur = true,

	headercolor = Color(0, 165, 135),
	headertextcolor = Color(255, 255, 255),
	headerborder = true,

	primarycolor = Color(0, 0, 0, 100),
	secondarycolor = Color(255, 255, 255, 2),

	buttoncolor = Color(255, 255, 255, 2),
	buttonhover = Color(255, 255, 255, 2),

	closehover = Color(0, 0, 0, 50),
}

function tarena.GetUserGroup(ply)
	return ply:GetUserGroup()
end

function tarena.GetSecondaryUserGroup(ply)
	return ply:GetUserGroup()
end

function tarena.CheckGamemode()
	return DarkRP
end

function tarena.FormatCurrency(num)
	return DarkRP.formatMoney(num)
end

function tarena.CanAfford(ply, amt)
	return ply:canAfford(amt)
end

if SERVER then
	function tarena.AddCurrency(ply, amt)
		return ply:addMoney(amt, "Tournament Arena")
	end
end

