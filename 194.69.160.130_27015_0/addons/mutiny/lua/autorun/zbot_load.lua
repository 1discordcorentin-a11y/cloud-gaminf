-- oink.industries
-- lua source: addons/mutiny/lua/autorun/zbot_load.lua
local DebugPrint = false

local function NicePrint(txt)
    if DebugPrint == false then return end

    if SERVER then
        MsgC(Color(84, 150, 197), txt .. "\n")
    else
        MsgC(Color(193, 193, 98), txt .. "\n")
    end
end

local function PreLoadFile(path)
	if CLIENT then
		include(path)
	else
		AddCSLuaFile(path)
		include(path)
	end
end

local function LoadFiles(path)
	local files, _ = file.Find(path .. "/*", "LUA")

	for _, v in ipairs(files) do
		if string.sub(v, 1, 3) == "sh_" then
			if CLIENT then
				include(path .. "/" .. v)
			else
				AddCSLuaFile(path .. "/" .. v)
				include(path .. "/" .. v)
			end
			NicePrint("// Loaded " .. string.sub(v,1,38) .. string.rep(" ", 38 - v:len()) .. " //")
		end
	end

	for _, v in ipairs(files) do
		if string.sub(v, 1, 3) == "cl_" then
			if CLIENT then
				include(path .. "/" .. v)
				NicePrint("// Loaded " .. string.sub(v,1,38) .. string.rep(" ", 38 - v:len()) .. " //")
			else
				AddCSLuaFile(path .. "/" .. v)
			end
		elseif string.sub(v, 1, 3) == "sv_" then
			include(path .. "/" .. v)
			NicePrint("// Loaded " .. string.sub(v,1,38) .. string.rep(" ", 38 - v:len()) .. " //")
		end
	end
end

local function Initialize()
	NicePrint(" ")
	NicePrint("///////////////////////////////////////////////////")
	NicePrint("//////////////// Zero´s BotNet ///////////////////")
	NicePrint("///////////////////////////////////////////////////")
	NicePrint("//                                               //")
	PreLoadFile("zbot/sh_zbf_main_config.lua")

	LoadFiles("zbot/languages")

	PreLoadFile("zbot/util/sh_materials.lua")
	PreLoadFile("zbot/bot/sh_bot_error.lua")
	LoadFiles("zbot/jobs")
	LoadFiles("zbot/generic")

	PreLoadFile("zbot/sh_zbf_job_config_illegal.lua")
	PreLoadFile("zbot/sh_zbf_job_config_botnet.lua")
	PreLoadFile("zbot/sh_zbf_job_config_neuro.lua")
	PreLoadFile("zbot/sh_zbf_job_config_legal.lua")
	PreLoadFile("zbot/sh_zbf_job_config_cyberdef.lua")

	PreLoadFile("zbot/sh_zbf_bot_config.lua")
	LoadFiles("zbot/util")
	LoadFiles("zbot/util/player")

	LoadFiles("zbot/rack")
	LoadFiles("zbot/bot")
	LoadFiles("zbot/controller")
	LoadFiles("zbot/vault")
	LoadFiles("zbot/usb")
	LoadFiles("zbot/wallet")
	LoadFiles("zbot/atm")
	LoadFiles("zbot/sign")

	PreLoadFile("zbot/sh_zbf_hooks.lua")

	NicePrint("//                                               //")
	NicePrint("///////////////////////////////////////////////////")
	NicePrint("///////////////////////////////////////////////////")

	if DebugPrint == false then
		if SERVER then
			MsgC(Color(84, 150, 197), "Zeros BotNet - Loaded\n")
		else
			MsgC(Color(193, 193, 98), "Zeros BotNet - Loaded\n")
		end
	end
end

PreLoadFile("zbot/util/cl_settings.lua")

timer.Simple(0,function()

	if zclib == nil then
		local function Warning(ply, msg)
			if DarkRP and DarkRP.notify then
				DarkRP.notify(ply, 1, 8, msg)
			else
				ply:ChatPrint(MutinyChat.Format("Botnet", msg))
			end
		end

		MsgC(Color(255, 0, 0), "[Zero´s BotNet] > Zeros Lua Libary not found!")
		MsgC(Color(255, 0, 0), "https://steamcommunity.com/sharedfiles/filedetails/?id=2532060111")

		if CLIENT then
			surface.PlaySound( "common/warning.wav" )
		end

		if SERVER then
			for k,v in ipairs(player.GetAll()) do
				if IsValid(v) then
					Warning(v, "[Zero´s BotNet] > Zeros Lua Libary not found!")
					Warning(v, "https://steamcommunity.com/sharedfiles/filedetails/?id=2532060111")
				end
			end
		end
		return
	end

	Initialize()
end)

