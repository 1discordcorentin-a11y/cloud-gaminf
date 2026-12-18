-- oink.industries
-- lua source: addons/mutiny/lua/eradication/visual/eradication_leaderboards.lua

    local PlyMeta = FindMetaTable("Player")
    local EntMeta = FindMetaTable("Entity")

    local IsValid = IsValid
    local CurTime = CurTime
    local pairs = pairs
    local ipairs = ipairs

    local hoverObject = nil
    Eradication.Panel = nil
    local scr_w, scr_h = ScrW(), ScrH()

    local MESSAGE = Eradication.Language.LEADERBOARD
    local Config = Eradication.Settings

    local function DrawCircleText( x, y, txt, col )
        Eradication.DrawIcon( Eradication.Materials.CIRCLE_LARGE, x, y, col, 32, 32 )
        Eradication.DrawText( txt, "Eradication.Font.21", x + 15, y + 3, Eradication.Colors.white )
    end

    local function DrawHexText( x, y, txt, col )
        Eradication.DrawIcon( Eradication.Materials.HEX, x, y, col, 22, 22 )
        Eradication.DrawText( txt, txt > 99 and "Eradication.Font.17" or "Eradication.Font.18", x + 10, txt > 99 and y + 2 or y + 1, Eradication.Colors.white )
    end

    local function CreatePanelHover( parent, object, txt )
        surface.SetFont( "Eradication.Font.20" )
        local size_w, size_h = surface.GetTextSize( txt )
        local x, y = object:GetPos()
        hoverObject = vgui.Create( "DPanel", parent )
        hoverObject:SetSize( size_w + 12, size_h )
        hoverObject:SetPos( scr_w * 0.207 + x + scr_w * 0.01, y + scr_h * 0.12 )
        hoverObject.Paint = function( me, w, h )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h, Color( 19, 22, 31 ) )
            Eradication.DrawText( txt, "Eradication.Font.20", 5, -2, Eradication.Colors.white, TEXT_ALIGN_LEFT )
        end
    end

    local function GetAchievementCount( v )
        local i = 0
        for k, v in pairs( Eradication.Achievements[ v:SteamID() ] or {} ) do
            if v.stat >= v.goal then
                i = i + 1
            end
        end
        return i
    end

    function Eradication.ChatAlert( override )
        local message = net.ReadString()
        if not message then message = override end
        MutinyChat.AddText("Purge",  Eradication.Settings.Chat_Prefix_Color, Eradication.Settings.Chat_Prefix, Eradication.Settings.Chat_Text_Color, message or "Message failed." )
    end
    net.Receive( "Eradication.Chat.Alert", Eradication.ChatAlert )

    function Eradication.CreateLeaderboard()
        local self = LocalPlayer()
        local leaderboard = vgui.Create( "DFrame" )
        leaderboard:SetSize( scr_w * 0.49, scr_h * 0.5 )
        leaderboard:SetTitle( "" )
        leaderboard:SetVisible( true )
        leaderboard:ShowCloseButton( false )
        leaderboard:Center()

        local text_y = scr_h * 0.051

        leaderboard.Paint = function( me, w, h )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h, Eradication.Colors.background )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h / 11, Eradication.Colors.header )
            Eradication.DrawText( MESSAGE.HEADER, "Eradication.Font.30", scr_w * 0.01, scr_h * 0.0065, Eradication.Colors.white, TEXT_ALIGN_LEFT )

            Eradication.DrawText( MESSAGE.RANK_HEADER, "Eradication.Font.25", scr_w * 0.021, text_y, Eradication.Colors.white )
            Eradication.DrawText( MESSAGE.NAME_HEADER, "Eradication.Font.25", scr_w * 0.09, text_y, Eradication.Colors.white )
            Eradication.DrawText( MESSAGE.ACHIEVEMENTS_HEADER, "Eradication.Font.25", scr_w * 0.215, text_y, Eradication.Colors.white )
            Eradication.DrawText( MESSAGE.PURGE_HEADER, "Eradication.Font.25", w / 2 + scr_w * 0.1, text_y, Eradication.Colors.white )
            Eradication.DrawText( MESSAGE.POINTS_HEADER, "Eradication.Font.25", w - scr_w * 0.04, text_y, Eradication.Colors.white )
        end

        local player_list = vgui.Create( "DPanelList", leaderboard )
        player_list:SetPos( scr_w * 0.005, scr_h * 0.085 )
        player_list:SetSize( leaderboard:GetWide() - scr_w * 0.02, leaderboard:GetTall() - scr_h * 0.095 )
        player_list:SetSpacing( 4 )
        player_list:EnableVerticalScrollbar( true )
        Eradication.PaintBar( player_list, nil, nil, Eradication.Colors.list )

        local users = player.GetAll()

        table.sort( users, function( a, b )
            if not Eradication.Score[ a:SteamID() ] or not Eradication.Score[ b:SteamID() ] then return false end
            return Eradication.Score[ a:SteamID() ].points > Eradication.Score[ b:SteamID() ].points
        end )

        local objects = {}

        for k, v in pairs( users ) do
            local player_row = vgui.Create( "DPanel", player_list )
            player_row:SetSize( player_list:GetWide(), scr_h * 0.037 )
            local kills = Eradication.Score[ v:SteamID() ] and Eradication.Score[ v:SteamID() ].kills or 0
            local score = Eradication.Score[ v:SteamID() ] and string.Comma( Eradication.Score[ v:SteamID() ].points ) or 0
            player_row.Paint = function( me, w, h )
                Eradication.DrawRoundedBox( 8, 0, 0, w, h, Eradication.Colors.dark_list )

                DrawCircleText( scr_w * 0.006, scr_h * 0.004, k, k == 1 and Eradication.Colors.gold or k == 2 and Eradication.Colors.silver or k == 3 and Eradication.Colors.bronze or Eradication.Colors.black  )
                Eradication.DrawText( kills, "Eradication.Font.25", w / 2 + scr_w * 0.104, scr_h * 0.005, Eradication.Colors.white )
                Eradication.DrawText( score, "Eradication.Font.25", w - scr_w * 0.025, scr_h * 0.005, Eradication.Colors.white )
            end

            local size = GetAchievementCount( v )

            local player_name = vgui.Create( "DLabel", player_row )
            player_name:SetFont( "Eradication.Font.22" )
            player_name:SetPos( scr_w * 0.0283, -1 )
            player_name:SetContentAlignment( 5 )
            player_name:SetSize( scr_w * 0.115, player_row:GetTall() )
            player_name:SetText( v:Nick() )

            local achievement_list = vgui.Create( "DPanelList", player_row )
            achievement_list:SetSize( scr_w * 0.10, scr_h * 0.032 )
            achievement_list:SetPos( scr_w * 0.207 - ( size < 8 and size or 5 ) * 22 / 2, scr_h * 0.008 )
            achievement_list:SetSpacing( 3 )
            achievement_list:EnableHorizontal( true )

            for x, o in pairs( Eradication.Achievements[ v:SteamID() ] or {} ) do
                if o.stat >= o.goal then
                    local object = vgui.Create( "DPanel", achievement_list )
                    object:SetSize( 22, 22 )
                    object.Paint = function( me, w, h )
                        DrawHexText( 0, 0, o.goal, o.col )
                    end

                    object.data = o

                    table.insert( objects, object )

                    achievement_list:AddItem( object )

                end
            end

            local hasAnyHover = false
            for k, v in pairs( objects ) do
                if IsValid( v ) then
                    v.Think = function( me )
                        if me:IsHovered() and not hasAnyHover then
                            hasAnyHover = true
                            CreatePanelHover( leaderboard, v, v.data.txt )
                        else
                            local hasHover = false
                            for x, o in pairs( objects ) do
                                if o:IsHovered() then hasHover = true end
                            end
                            if not hasHover and hoverObject then
                                hoverObject:Remove()
                                hasAnyHover = false
                            end
                        end
                    end
                end
            end

            player_list:AddItem( player_row )
        end
        Eradication.Panel = leaderboard
    end

    net.Receive( "Eradication.Leaderboard.Open", function()
        Eradication.Achievements = net.ReadTable()
        Eradication.Score = net.ReadTable()
        if not Eradication.Panel then
            Eradication.CreateLeaderboard()
        end
    end )

