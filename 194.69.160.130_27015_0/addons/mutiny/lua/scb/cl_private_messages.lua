-- oink.industries
-- lua source: addons/mutiny/lua/scb/cl_private_messages.lua
if SCB_LOADED then return end

local scb = scb
local SUI = scb.SUI
local language = scb.language

scb.blocked_players = scb.blocked_players or {}
scb.block_cooldowns = scb.block_cooldowns or {}

local BLOCK_COOLDOWN_TIME = 600
local BLOCKED_FILE = "scb/my_blocked.txt"

local function save_blocked_local()
	file.Write(BLOCKED_FILE, util.TableToJSON(scb.blocked_players))
end

local function load_blocked_local()
	if file.Exists(BLOCKED_FILE, "DATA") then
		scb.blocked_players = util.JSONToTable(file.Read(BLOCKED_FILE, "DATA")) or {}
	end
end

load_blocked_local()

function scb.toggle_block_player(steamid)
	local now = CurTime()
	local cd = scb.block_cooldowns[steamid]
	if cd and cd > now then
		local remaining = math.ceil(cd - now)
		local mins = math.floor(remaining / 60)
		local secs = remaining % 60
		local time_str = mins > 0 and (mins .. "m " .. secs .. "s") or (secs .. "s")
		chat.AddText("{blue MUTINY PM |} You must wait " .. time_str .. " before changing block status for this player.")
		return
	end

	if scb.blocked_players[steamid] then
		scb.blocked_players[steamid] = nil
	else
		scb.blocked_players[steamid] = true
	end

	scb.block_cooldowns[steamid] = now + BLOCK_COOLDOWN_TIME

	net.Start("SCB.ToggleBlockPlayer")
		net.WriteString(steamid)
		net.WriteBool(scb.blocked_players[steamid] == true)
	net.SendToServer()

	save_blocked_local()

	local ply = player.GetBySteamID64(steamid)
	local name = IsValid(ply) and ply:Nick() or steamid
	if scb.blocked_players[steamid] then
		chat.AddText("{blue MUTINY PM |} " .. name .. " has been blocked.")
	else
		chat.AddText("{blue MUTINY PM |} " .. name .. " has been unblocked.")
	end
end

function scb.is_blocked(steamid)
	return scb.blocked_players[steamid] == true
end

net.Receive("SCB.SendBlockedList", function()
	local length = net.ReadUInt(16)
	local compressed = net.ReadData(length)
	local json = util.Decompress(compressed)
	if not json then return end
	local list = util.JSONToTable(json)
	if not list then return end
	scb.blocked_players = list
	save_blocked_local()
end)

net.Receive("SCB.PMBlocked", function()
	chat.AddText("{blue MUTINY PM |} That player has blocked you.")
end)

hook.Add("loadCustomDarkRPItems", "SCB.PMReceiver", function()
	local function pmHearFunc(ply, text)
		if not isstring(text[2]) then return false end
		local search = string.lower(tostring(text[2]))
		local nick = string.lower(ply:Nick())
		local rpname = ply.getDarkRPVar and ply:getDarkRPVar("rpname")
		rpname = rpname and string.lower(rpname) or nick
		return string.find(nick, search, 1, true) ~= nil or
			string.find(rpname, search, 1, true) ~= nil or
			(ply.SteamName and string.find(string.lower(ply:SteamName()), search, 1, true) ~= nil) or
			string.lower(ply:SteamID()) == search
	end
	DarkRP.addChatReceiver("/pm", "PM", pmHearFunc)
	DarkRP.addChatReceiver("!pm", "PM", pmHearFunc)
end)

