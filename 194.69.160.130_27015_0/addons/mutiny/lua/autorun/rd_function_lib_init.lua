-- oink.industries
-- lua source: addons/mutiny/lua/autorun/rd_function_lib_init.lua
RDV = RDV or {}
RDV.LIBRARY = RDV.LIBRARY or {}
RDV.LIBRARY.Mysql = RDV.LIBRARY.Mysql or {
    module = "sqlite",
    CFG = {},
}

local rootDir = "reality_development"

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

hook.Run("RDV_LIB_Loaded")
