-- oink.industries
-- lua source: addons/mutiny/lua/autorun/zgw_load.lua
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

            NicePrint("// Loaded " .. string.sub(v, 1, 38) .. string.rep(" ", 38 - v:len()) .. " //")
        end
    end

    for _, v in ipairs(files) do
        if string.sub(v, 1, 3) == "cl_" then
            if CLIENT then
                include(path .. "/" .. v)
                NicePrint("// Loaded " .. string.sub(v, 1, 38) .. string.rep(" ", 38 - v:len()) .. " //")
            else
                AddCSLuaFile(path .. "/" .. v)
            end
        elseif string.sub(v, 1, 3) == "sv_" then
            include(path .. "/" .. v)
            NicePrint("// Loaded " .. string.sub(v, 1, 38) .. string.rep(" ", 38 - v:len()) .. " //")
        end
    end
end

local function Initialize()
	NicePrint(" ")
	NicePrint("///////////////////////////////////////////////////")
	NicePrint("////////////// Zero´s Gold Digger //////////////////")
	NicePrint("///////////////////////////////////////////////////")
	NicePrint("//                                               //")

	PreLoadFile("zgoldwash/sh_zgw_config.lua")
    if SERVER then include("zgoldwash/sv_zgw_hooks.lua") end

	LoadFiles("zgoldwash/util")
	LoadFiles("zgoldwash/util/player")

	LoadFiles("zgoldwash/map")
	LoadFiles("zgoldwash/lantern")
	LoadFiles("zgoldwash/sieve")
	LoadFiles("zgoldwash/shovel")
	LoadFiles("zgoldwash/bucket")
	LoadFiles("zgoldwash/jar")
	LoadFiles("zgoldwash/rubbermat")
	LoadFiles("zgoldwash/goldwasher")
	NicePrint("//                                               //")
	NicePrint("///////////////////////////////////////////////////")
	NicePrint("///////////////////////////////////////////////////")

	if DebugPrint == false then
		if SERVER then
			MsgC(Color(84, 150, 197), "Zeros Gold Digger - Loaded\n")
		else
			MsgC(Color(193, 193, 98), "Zeros Gold Digger - Loaded\n")
		end
	end
end

timer.Simple(0, function()
    if zclib == nil then
        local function Warning(ply, msg)
            if DarkRP and DarkRP.notify then
                DarkRP.notify(ply, 1, 8, msg)
            else
                ply:ChatPrint(MutinyChat.Format("Gold Mining", msg))
            end
        end

        MsgC(Color(255, 0, 0), "[Zero´s Gold Digger] > Zeros Lua Libary not found!")
        MsgC(Color(255, 0, 0), "https://steamcommunity.com/sharedfiles/filedetails/?id=2532060111")

        if CLIENT then
            surface.PlaySound("common/warning.wav")
        end

        if SERVER then
            for k, v in ipairs(player.GetAll()) do
                if IsValid(v) then
                    Warning(v, "[Zero´s Gold Digger] > Zeros Lua Libary not found!")
                    Warning(v, "https://steamcommunity.com/sharedfiles/filedetails/?id=2532060111")
                end
            end
        end

        return
    end

    Initialize()
end)

