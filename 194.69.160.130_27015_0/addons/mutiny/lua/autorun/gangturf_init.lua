-- oink.industries
-- lua source: addons/mutiny/lua/autorun/gangturf_init.lua
GANGTURF = GANGTURF or {}

local function LoadGangTurf()
    local files, folders = file.Find("mutiny_world/gangturf/*.lua", "LUA")

    for _, f in ipairs(files) do
        local prefix = string.sub(f, 1, 3)

        if prefix == "sh_" then
            AddCSLuaFile("mutiny_world/gangturf/" .. f)
            include("mutiny_world/gangturf/" .. f)
        elseif prefix == "sv_" then
            if SERVER then
                include("mutiny_world/gangturf/" .. f)
            end
        elseif prefix == "cl_" then
            AddCSLuaFile("mutiny_world/gangturf/" .. f)
            if CLIENT then
                include("mutiny_world/gangturf/" .. f)
            end
        end
    end
end

LoadGangTurf()

