-- oink.industries
-- lua source: addons/mutiny/lua/autorun/rdv_spawns_init.lua
timer.Simple(0, function()
    local VALID = RDV.LIBRARY.RegisterProduct("Spawns", {})

    RDV.SPAWNS = RDV.SPAWNS or {
        CFG = {},
        LIST = {},
        LANG = {
            LIST = {}
        },
    }

    local rootDir = "rdv_spawns"

    local function AddFile(File, dir)
        local fileSide = string.lower(string.Left(File , 3))

        if SERVER and fileSide == "sv_" then
            include(dir..File)
        elseif fileSide == "sh_" then
            if SERVER then
                AddCSLuaFile(dir..File)
            end
            include(dir..File)
        elseif fileSide == "cl_" then
            if SERVER then
                AddCSLuaFile(dir..File)
            elseif CLIENT then
                include(dir..File)
            end
        end
    end

    local function IncludeDir(dir)
        dir = dir .. "/"
        local File, Directory = file.Find(dir.."*", "LUA")

        for k, v in ipairs(File) do
            if string.EndsWith(v, ".lua") then
                AddFile(v, dir)
            end
        end

        for k, v in ipairs(Directory) do
            IncludeDir(dir..v)
        end

    end
    IncludeDir(rootDir)

    local PATH = "rdv/spawns/rdv_spawns_"..game.GetMap()..".json"

    if file.Exists(PATH, "DATA") then
        local JSON = file.Read(PATH, "DATA")

        RDV.SPAWNS.LIST = util.JSONToTable(JSON)

        MsgC("["..RDV.SPAWNS.CFG.Prefix.Appension.."] Spawns Successfully Added for '"..game.GetMap().."'\n")
    end
end)
