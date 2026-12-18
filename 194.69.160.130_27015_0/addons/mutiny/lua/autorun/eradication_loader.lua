-- oink.industries
-- lua source: addons/mutiny/lua/autorun/eradication_loader.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

    Eradication = Eradication or {}
    Eradication.Settings = Eradication.Settings or {}
    Eradication.Language = Eradication.Language or {}
    Eradication.Store = Eradication.Store or {}
    Eradication.Score = Eradication.Score or {}
    Eradication.Achievements = Eradication.Achievements or {}
    Eradication.Bounties = Eradication.Bounties or {}
    Eradication.States = { WAITING = 1, ACTIVE = 2, IDLE = 3 }

    local root, destination = "eradication/", "DATA"
    local folder_client, folder_server = "visual/", "main/"

    local files = {
        { class = "eradication_config.lua", realm = "shared" },
        { class = "eradication_language.lua", realm = "shared" },
        { class = "eradication_store.lua", realm = "server" },
        { class = "eradication_store_items.lua", realm = "shared" },
        { class = "eradication_score.lua", realm = "server" },
        { class = "eradication_core.lua", realm = "server" },
        { class = "eradication_party.lua", realm = "server" },
        { class = "eradication_achievements.lua", realm = "server" },
        { class = "eradication_bounties.lua", realm = "server" },
        { class = "erdaciation_client_functions.lua", realm = "client" },
        { class = "eradication_party_ui.lua", realm = "client" },
        { class = "eradication_screen.lua", realm = "client" },
        { class = "eradication_screen_ui.lua", realm = "client" },
        { class = "eradication_general.lua", realm = "client" },
        { class = "eradication_purge_help.lua", realm = "client" },
        { class = "eradication_leaderboards.lua", realm = "client" },
        { class = "eradication_store_ui.lua", realm = "client" },
    }

    function Eradication.Load()
        for k, v in pairs( files ) do
            if v.realm == "server" then
                if SERVER then include( root .. folder_server .. v.class ) end
            elseif v.realm == "client" then
                if SERVER then AddCSLuaFile( root .. folder_client .. v.class ) else include( root .. folder_client .. v.class ) end
            else
                if SERVER then AddCSLuaFile( root .. v.class ) include( root .. v.class ) else include( root .. v.class ) end
            end
        end
    end

    Eradication.Load()

    if not SERVER then return end

    local json_directory, root_folder = "eradication_data", "players"
    local path = json_directory .. "/" .. root_folder .. "/"

    if not file.IsDir( json_directory, "DATA" ) then file.CreateDir( json_directory .. "/" .. root_folder ) end

    hook.Add( "PlayerInitialSpawn", "Eradication.Load.ScoreData", function( target )
        if Eradication.Score[ target:SteamID() ] then return end
        if not file.Exists( path .. target:UniqueID() .. ".txt", "DATA" ) then
            file.Write( path .. target:UniqueID() .. ".txt", "0" )
        end
        if Eradication.Status == Eradication.States.ACTIVE then
            Eradication.Score[ target:SteamID() ] = {
                kills = 0, points = 0,
                saved_points = Eradication.GetSavedScore( target )
            }
            Eradication.SetupAchievements( target )
            Eradication.NetworkStatus( target, false, nil )
        end
    end )

    function Eradication.SaveScore( target )
        file.Write( path .. target:UniqueID() .. ".txt", Eradication.Score[ target:SteamID() ].saved_points )
    end

    function Eradication.GetSavedScore( target )
        local json_score = file.Read( path .. target:UniqueID() .. ".txt", "DATA" )
        if not json_score then print( "Eradication: Error getting data for " .. target:Nick() .. "." ) return end
        return json_score
    end


