-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/cl/zpiz_player_cl.lua
if SERVER then return end

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

CreateConVar("zpiz_cl_draw_ui", "1", {FCVAR_ARCHIVE})

hook.Add("HUDPaint", "zpiz_PlayerInit_HUDPaint", function()
	zpiz.f.Debug("zpiz_PlayerInit_HUDPaint")

	net.Start("zpiz_Player_Initialize")
	net.SendToServer()

	hook.Remove("HUDPaint", "zpiz_PlayerInit_HUDPaint")
end)

