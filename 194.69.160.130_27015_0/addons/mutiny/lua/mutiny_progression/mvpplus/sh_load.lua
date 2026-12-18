-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/mvpplus/sh_load.lua
MVPPlus = MVPPlus or {}
MVPPlus.PlayerData = MVPPlus.PlayerData or {}

function MVPPlus:IncludeClient(path)
    if CLIENT then
        include("mutiny_progression/mvpplus/" .. path .. ".lua")
    end
    if SERVER then
        AddCSLuaFile("mutiny_progression/mvpplus/" .. path .. ".lua")
    end
end

function MVPPlus:IncludeServer(path)
    if SERVER then
        include("mutiny_progression/mvpplus/" .. path .. ".lua")
    end
end

function MVPPlus:IncludeShared(path)
    self:IncludeServer(path)
    self:IncludeClient(path)
end

if SERVER then
    MVPPlus:IncludeShared("sh_init")
    MVPPlus:IncludeServer("sv_core")
    MVPPlus:IncludeServer("sv_sam_limits")
    MVPPlus:IncludeClient("cl_sam_limits")
    MVPPlus:IncludeClient("cl_effects")
    MVPPlus:IncludeClient("cl_menu")
    MVPPlus:IncludeClient("cl_chat")

    MsgC(Color(158, 53, 210), "[MVP+] ", color_white, "Loaded MVP+ (server)\n")

    MVPPlus.FinishedLoading = true
    hook.Run("MVPPlus.FinishedLoading")
else
    local function ClientLoad()
        if MVPPlus.FinishedLoading then return end

        MVPPlus:IncludeShared("sh_init")
        MVPPlus:IncludeClient("cl_sam_limits")
        MVPPlus:IncludeClient("cl_effects")
        MVPPlus:IncludeClient("cl_menu")
        MVPPlus:IncludeClient("cl_chat")

        MsgC(Color(158, 53, 210), "[MVP+] ", color_white, "Loaded MVP+ Menu\n")

        MVPPlus.FinishedLoading = true
        hook.Run("MVPPlus.FinishedLoading")
    end

    if XeninUI then
        ClientLoad()
    else
        hook.Add("XeninUI.Loaded", "MVPPlus", ClientLoad)
    end
end

