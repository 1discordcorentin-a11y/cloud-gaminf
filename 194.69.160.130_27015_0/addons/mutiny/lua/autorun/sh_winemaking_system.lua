-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_winemaking_system.lua
local function loadSH( sPath )
    if SERVER then
        AddCSLuaFile( "winemaking_system/" .. sPath )
        include( "winemaking_system/" .. sPath )
    end
    if CLIENT then
        include( "winemaking_system/" .. sPath )
    end
end

local function loadSV( sPath )
    if SERVER then
        include( "winemaking_system/" .. sPath )
    end
end

local function loadCL( sPath )
    if SERVER then
        AddCSLuaFile( "winemaking_system/" .. sPath )
    end
    if CLIENT then
        include( "winemaking_system/" .. sPath )
    end
end

hook.Add( "OnGamemodeLoaded", "Winemaking_OnGamemodeLoaded", function()
    if not TLib then
        if SERVER then
            MsgC( Color( 0, 255, 0 ), "[TLib] ", color_white, "Winemaking System ", Color( 255, 0, 0 ), "[Not loaded]\n" )
            MsgC( Color( 255, 0, 0 ), "TLib not found on this server!\nPlease install TLib and restart your server.\n" )
        end

        hook.Remove( "OnGamemodeLoaded", "Winemaking_OnGamemodeLoaded" )
        return
    end

    local bSV = SERVER
    if bSV then MsgC( Color( 0, 255, 0 ), "[Winemaking System] ", color_white, "Initialization...\n" ) end

    loadSH( "shared/init.lua" )
    loadSH( "sh_config.lua" )
    loadSH( "sh_types.lua" )

    if bSV then MsgC( Color( 0, 255, 0 ), "[Winemaking System] ", color_white, "Formatting config...\n" ) end
    loadSH( "shared/vars.lua" )

    loadSH( "shared/i18n/en.lua" )

    loadSV( "sv_config.lua" )

    loadSH( "shared/util.lua" )
    loadSH( "shared/functions.lua" )

    loadSV( "server/init.lua" )
    loadSV( "server/util.lua" )
    loadSV( "server/functions.lua" )
    loadSV( "server/hooks.lua" )

    loadCL( "client/init.lua" )
    loadCL( "client/functions.lua" )
    loadCL( "client/hooks.lua" )
    loadCL( "client/libraries/derma.lua" )

    loadCL( "client/vgui/bucket.lua" )
    loadCL( "client/vgui/editor.lua" )
    loadCL( "client/vgui/inspector.lua" )
    loadCL( "client/vgui/leaderboard.lua" )
    loadCL( "client/vgui/crate.lua" )
    loadCL( "client/vgui/receiver.lua" )
    loadCL( "client/vgui/shop.lua" )

    if bSV then
        MsgC( Color( 0, 255, 0 ), "[Winemaking System] ", color_white, "Successfully loaded!\n\n" )
    end

    loadSH, loadSV, loadCL = nil, nil, nil
    hook.Remove( "OnGamemodeLoaded", "Winemaking_OnGamemodeLoaded" )
end )

