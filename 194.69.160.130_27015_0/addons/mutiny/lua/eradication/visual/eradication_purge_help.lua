-- oink.industries
-- lua source: addons/mutiny/lua/eradication/visual/eradication_purge_help.lua

    local PlyMeta = FindMetaTable("Player")
    local EntMeta = FindMetaTable("Entity")

    local IsValid = IsValid
    local CurTime = CurTime
    local pairs = pairs
    local ipairs = ipairs

    local scr_w, scr_h = ScrW(), ScrH()

    local MESSAGE = Eradication.Language.HELP_UI

    local feature_list = {
        { icon = Eradication.Materials.GUN, header = MESSAGE.GUN_ICON_HEADER, footer = MESSAGE.GUN_ICON_DESCRIPTION },
        { icon = Eradication.Materials.LOOT, header = MESSAGE.ACHIEVEMENT_ICON_HEADER, footer = MESSAGE.ACHIEVEMENT_ICON_DESCRIPTION },
        { icon = Eradication.Materials.REWARDS, header = MESSAGE.REWARDS_ICON_HEADER, footer = MESSAGE.REWARDS_ICON_DESCRIPTION }
    }

    net.Receive( "Eradication.Purge.Help", function()

        if MutinyComp and MutinyComp.MatchActive then return end

        if GANGTURF and GANGTURF.IsLocalPlayerInInstance and GANGTURF:IsLocalPlayerInInstance() then return end

        local frame = vgui.Create( "DFrame" )
        frame:SetSize( scr_w * 0.4, scr_h * 0.45 )
        frame:Center()
        frame:SetTitle( "" )
        frame:SetDraggable( false )
        frame:ShowCloseButton( false )
        frame:MakePopup()
        frame.Paint = function( me, w, h )

            Eradication.DrawRoundedBox( 6, 0, 0, w, h, Eradication.Colors.background )
            Eradication.DrawRoundedBox( 6, 0, 0, w, scr_h * 0.054, Eradication.Colors.header )

            Eradication.DrawText( MESSAGE.HEADER, "Eradication.Font.30", scr_w * 0.011, scr_h * 0.011, Eradication.Colors.white, TEXT_ALIGN_LEFT )
        end

        local close_button = Eradication.CreateButton( frame, frame:GetWide() / 2 - 145 / 2, frame:GetTall() - 55, 145, 40, "Eradication.Font.25", "Okay, got it." )
        close_button.Paint = function( me, w, h )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h, Eradication.Colors.ui_green )
        end
        close_button.DoClick = function( me, w, h ) frame:Close() end

        local panel_dock = vgui.Create( "DPanelList", frame )
        panel_dock:SetSize( frame:GetWide() - 40, frame:GetTall() - 140 )
        panel_dock:SetPos( scr_w * 0.011, scr_h * 0.065 )
        panel_dock:EnableHorizontal( true )
        panel_dock:SetSpacing( 10 )

        for k, v in pairs( feature_list ) do
            local side_panel = vgui.Create( "DPanel" )
            side_panel:SetSize( panel_dock:GetWide() / 3 - 10, frame:GetTall() - 30 )
            side_panel.Paint = function( me, w, h )
                local title_w = surface.GetTextSize( v.header )
                Eradication.DrawRect( 0, 0, w, h, Eradication.Colors.border )
                Eradication.DrawText( v.header, "Eradication.Font.30", w / 2, scr_h * 0.006, Eradication.Colors.white )
                Eradication.DrawRect( w / 2 - title_w / 2, scr_h * 0.041, title_w, 3, Eradication.Colors.white )

                Eradication.DrawTexture( v.icon, w / 2 - 64 / 2, scr_h * 0.049, 64, 64, Eradication.Colors.white )
                Eradication.DrawRect( w / 2 - title_w / 2, scr_h * 0.112, title_w, 3, Eradication.Colors.white )
            end

            local info_label = vgui.Create( "DLabel", side_panel )
            info_label:SetPos( 10, scr_h * 0.12 )
            info_label:SetFont( "Eradication.Font.20" )
            info_label:SetSize( side_panel:GetWide() - 10, side_panel:GetTall() )
            info_label:SetContentAlignment( 7 )
            info_label:SetText( v.footer )
            info_label:SetWrap( true )

            panel_dock:AddItem( side_panel )
        end
    end )
