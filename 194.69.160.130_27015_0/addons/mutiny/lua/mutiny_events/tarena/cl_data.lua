-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/tarena/cl_data.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local default_settings = {
	invites = true,
	sound = true,
	blocked = {},
}

hook.Add("Initialize", "tarena_userdata", function()
	if !file.Exists("tarena", "DATA") then
		file.CreateDir("tarena")
	end
	if !file.Exists("tarena/tarena_settings.txt", "DATA") then
		file.Write("tarena/tarena_settings.txt", util.TableToJSON(default_settings))
	end

	local configdata = file.Open("tarena/tarena_settings.txt", "r", "DATA")
	local config = util.JSONToTable(configdata:ReadLine())
	configdata:Close()

	tarena.playersettings = config
end)

function tarena.SaveData()
	file.Write("tarena/tarena_settings.txt", util.TableToJSON(tarena.playersettings))
end
