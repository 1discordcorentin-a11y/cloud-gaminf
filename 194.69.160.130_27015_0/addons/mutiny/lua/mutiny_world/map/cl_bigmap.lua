-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/map/cl_bigmap.lua
local keyCv = CreateClientConVar("mutiny_map_key", tostring(MutinyMap.Config.OpenKey or KEY_M), true, false)

local function Open(map) map.Open() end
local function Toggle(map) map.Toggle() end

function MutinyMap.BigMapOpen()
	local map = MutinyDelivery.Get("map.bigmap")
	return map ~= nil and map.IsOpen()
end

function MutinyMap.OpenBigMap()
	MutinyDelivery.Require("map.bigmap", Open)
end

function MutinyMap.CloseBigMap()
	local map = MutinyDelivery.Get("map.bigmap")
	if map then map.Close() end
end

function MutinyMap.ToggleBigMap()
	MutinyDelivery.Require("map.bigmap", Toggle)
end

hook.Add("PlayerButtonDown", "MutinyMap.OpenKey", function(ply, button)
	if not IsValid(ply) or ply ~= LocalPlayer() then return end
	if not IsFirstTimePredicted() then return end
	if button ~= keyCv:GetInt() then return end
	if gui.IsGameUIVisible() then return end
	if vgui.GetKeyboardFocus() ~= nil then return end
	if ply.IsTyping and ply:IsTyping() then return end

	MutinyMap.ToggleBigMap()
end)

hook.Add("OnPlayerChat", "MutinyMap.ChatCommand", function(ply, text)
	if ply ~= LocalPlayer() then return end

	local cmd = string.lower(string.Trim(text or ""))
	if cmd == "/map" or cmd == "!map" then
		timer.Simple(0, MutinyMap.OpenBigMap)
		return true
	end
end)

concommand.Add("mutiny_map", function()
	MutinyMap.ToggleBigMap()
end, nil, "Open or close the interactive city map.")

