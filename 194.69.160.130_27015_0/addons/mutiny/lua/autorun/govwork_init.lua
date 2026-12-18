-- oink.industries
-- lua source: addons/mutiny/lua/autorun/govwork_init.lua
GovWork = GovWork or {}

local function AddFile(File, dir)
    local fileSide = string.lower(string.Left(File, 3))
    if SERVER and fileSide == "sv_" then
        include(dir .. File)
    elseif fileSide == "sh_" then
        if SERVER then
            AddCSLuaFile(dir .. File)
        end
        include(dir .. File)
    elseif fileSide == "cl_" then
        if SERVER then
            AddCSLuaFile(dir .. File)
        elseif CLIENT then
            include(dir .. File)
        end
    end
end

local function IncludeDir(dir)
    dir = dir .. "/"
    local files, dirs = file.Find(dir .. "*", "LUA")
    for _, v in ipairs(files) do
        if string.EndsWith(v, ".lua") then
            AddFile(v, dir)
        end
    end
    for _, v in ipairs(dirs) do
        IncludeDir(dir .. v)
    end
end

if CLIENT then
    hook.Add("XeninUI.Loaded", "GovWork", function()
        IncludeDir("mutiny_jobs/govwork")
    end)
else
    IncludeDir("mutiny_jobs/govwork")
end

