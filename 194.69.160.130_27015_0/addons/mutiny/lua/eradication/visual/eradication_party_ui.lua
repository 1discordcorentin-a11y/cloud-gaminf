-- oink.industries
-- lua source: addons/mutiny/lua/eradication/visual/eradication_party_ui.lua

    local PlyMeta = FindMetaTable("Player")
    local EntMeta = FindMetaTable("Entity")

    local IsValid = IsValid
    local CurTime = CurTime
    local pairs = pairs
    local ipairs = ipairs

    local scr_w, scr_h = ScrW(), ScrH()

    local response = false

    Eradication.Party = Eradication.Party or {}

    local MESSAGE = Eradication.Language.PARTY

    local function SwitchButtons( tbl, value )
        for k, v in pairs( tbl ) do
            if IsValid( v ) then v:SetVisible( value ) end
        end
    end

    function Eradication.IsInParty( target, owner )
        for k, v in pairs( Eradication.Party ) do
            if owner and owner ~= v.root then continue end
            for x, o in pairs( v.members ) do
                if o == target then return true end
            end
        end
        return false
    end

    function Eradication.OwnsParty( target )
        return Eradication.Party[ target:SteamID() ]
    end

    function Eradication.GetPossiblePlayers( onlyInParty, owner )
        local players, self = {}, LocalPlayer()
        for k, v in pairs( player.GetAll() ) do
            if not IsValid( v ) then continue end
            if v == self then continue end
            if onlyInParty then

                if not Eradication.IsInParty( v, self ) then continue end
                table.insert( players, v )
            else

                if Eradication.OwnsParty( v ) or Eradication.IsInParty( v ) then continue end
                table.insert( players, v )
            end
        end
        return players
    end

    function Eradication.CreateFriendUI( frame, dock, exit )
        local self, users = LocalPlayer(), Eradication.GetPossiblePlayers()
        local size = #users
        dock:Clear()

        local player_list = vgui.Create( "DPanelList", frame )
        player_list:SetPos( scr_w * 0.011, scr_h * 0.086 )
        player_list:SetSize( dock:GetWide(), dock:GetTall() - scr_h * 0.03 )
        player_list:SetSpacing( 2 )
        player_list:EnableVerticalScrollbar( true )
        Eradication.PaintBar( player_list, nil, nil, Eradication.Colors.list )
        player_list.Paint = function( me, w, h )
            Eradication.DrawRect( 0, 0, w, h, Eradication.Colors.border )
            if size == 0 then
                Eradication.DrawText( MESSAGE.SERVER_EMPTY, "Eradication.Font.25", w / 2, h / 2 - scr_h * 0.01, Eradication.Colors.white )
            end
        end
        local back_button = Eradication.CreateIconObject( dock, Eradication.Materials.BACK, 0, scr_h * 0.019, 32, 32, true, function()

        end, Eradication.Colors.white )

        local info_label = vgui.Create( "DLabel", dock )
        info_label:SetPos( scr_w * 0.023, -12 )
        info_label:SetFont( "Eradication.Font.25" )
        info_label:SetSize( dock:GetWide() - 10, dock:GetTall() / 3 )
        info_label:SetText( MESSAGE.GO_BACK )

        for k, v in pairs( users ) do

            local pnl = vgui.Create( "DPanel" )
            pnl:SetSize( player_list:GetWide(), scr_h * 0.041 )
            local name = v:Nick()
            pnl.Paint = function( me, w, h )
                Eradication.DrawRect( 0, 0, w, h, Eradication.Colors.list )
                Eradication.DrawText( name, "Eradication.Font.28", scr_w * 0.025, scr_h * 0.006, Eradication.Colors.white, TEXT_ALIGN_LEFT )
            end

            local icon = vgui.Create( "AvatarImage", pnl )
            icon:SetPos( scr_w * 0.003, pnl:GetTall() / 2 - 32 / 2 )
            icon:SetSize( 32, 32 )
            icon:SetPlayer( v, 32 )

            local invite_button = Eradication.CreateIconObject( pnl, Eradication.Materials.INVITE, pnl:GetWide() - scr_w * 0.015 - 32 / 2, pnl:GetTall() / 2 - 32 / 2, 32, 32, true, function()

            end, Eradication.Colors.white )

            invite_button.DoClick = function()
                net.Start( "Eradication.Party.Invite" )
                    net.WriteString( v:SteamID() )
                net.SendToServer()
            end

            player_list:AddItem( pnl )
        end

        back_button.DoClick = function()
            info_label:Remove()
            player_list:Remove()
            back_button:Remove()
            dock:Clear()
            Eradication.CreatePartyUI( frame, dock, exit )
        end

    end

    function Eradication.CreatePartySettings( frame, dock, exit )
        local self = LocalPlayer()
        local tbl = Eradication.Party[ self:SteamID() ]

        dock:Clear()

        local users = Eradication.GetPossiblePlayers( true )
        local size = #users

        local player_list = vgui.Create( "DPanelList", frame )
        player_list:SetPos( scr_w * 0.02, scr_h * 0.14 )
        player_list:SetSize( frame:GetWide() - scr_w * 0.04, scr_h * 0.138 )
        player_list:SetSpacing( 2 )
        player_list:EnableVerticalScrollbar( true )
        Eradication.PaintBar( player_list, nil, nil, Eradication.Colors.list )
        player_list.Paint = function( me, w, h )
            Eradication.DrawRect( 0, 0, w, h, Eradication.Colors.border )
            if size == 0 then
                Eradication.DrawText( MESSAGE.PARTY_EMPTY, "Eradication.Font.25", w / 2, h / 2 - scr_h * 0.01, Eradication.Colors.white )
            end
        end

        local info_label = vgui.Create( "DLabel", dock )
        info_label:SetPos( scr_w * 0.028, -12 )
        info_label:SetFont( "Eradication.Font.25" )
        info_label:SetSize( dock:GetWide() - 10, dock:GetTall() / 3 )
        info_label:SetText( MESSAGE.GO_BACK )

        local invite_state = vgui.Create( "DCheckBoxLabel", dock )
        invite_state:SetPos( scr_w * 0.01, scr_h * 0.067 )
        invite_state:SetFont( "Eradication.Font.22" )
        invite_state:SetText( MESSAGE.PARTY_INVITE_ONLY )
        invite_state:SetChecked( tbl.invite_only )

        invite_state.OnChange = function( me )
            net.Start( "Eradication.Modify.State" )
                net.WriteBool( me:GetChecked() )
            net.SendToServer()
            tbl.invite_only = me:GetChecked()
        end

        for k, v in pairs( users ) do

            local pnl = vgui.Create( "DPanel" )
            pnl:SetSize( player_list:GetWide(), scr_h * 0.041 )
            local name = v:Nick()
            pnl.Paint = function( me, w, h )
                Eradication.DrawRect( 0, 0, w, h, Eradication.Colors.list )
                Eradication.DrawText( name, "Eradication.Font.28", scr_w * 0.025, scr_h * 0.006, Eradication.Colors.white, TEXT_ALIGN_LEFT )
            end

            local icon = vgui.Create( "AvatarImage", pnl )
            icon:SetPos( scr_w * 0.003, pnl:GetTall() / 2 - 32 / 2 )
            icon:SetSize( 32, 32 )
            icon:SetPlayer( v, 32 )

            local kick_button = Eradication.CreateIconObject( pnl, Eradication.Materials.KICK, pnl:GetWide() - scr_w * 0.015 - 32 / 2, pnl:GetTall() / 2 - 32 / 2, 32, 32, true, function()

            end, Eradication.Colors.white )

            kick_button.DoClick = function()
                net.Start( "Eradication.Handle.Kick" )
                    net.WriteEntity( v )
                    net.WriteBool( true )
                net.SendToServer()
            end

            player_list:AddItem( pnl )
        end

        local back_button = Eradication.CreateIconObject( dock, Eradication.Materials.BACK, scr_w * 0.007, scr_h * 0.019, 32, 32, true, function()

        end, Eradication.Colors.white )

        local delete_party = Eradication.CreateButton( frame, dock:GetWide() / 2 - 145 / 2, frame:GetTall() - 48, 145, 40, "Eradication.Font.24", "Disband Party" )
        delete_party.Paint = function( me, w, h )
            local color = Eradication.ConvertColour( Eradication.Colors.dark_red, 10 )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h, me:IsHovered() and color or Eradication.Colors.dark_red )
        end
        delete_party.DoClick = function()
            net.Start( "Eradication.Party.Disband" )
            net.SendToServer()
            frame:Close()
        end

        back_button.DoClick = function()
            invite_state:Remove()
            info_label:Remove()
            player_list:Remove()
            back_button:Remove()
            SwitchButtons( { delete_party }, false  )
            Eradication.CreatePartyUI( frame, dock, exit )
        end

        dock:AddItem( panel )
    end

    function Eradication.CreatePartyUI( frame, dock, exit )
        local self = LocalPlayer()
        dock:Clear()

        local panel = vgui.Create( "DPanel", dock )
        panel:SetSize( dock:GetWide(), dock:GetTall() )

        local inner_pos_y = scr_h * 0.08

        panel.Paint = function( me, w, h )
            local tbl = Eradication.Party[ self:SteamID() ]
            if not tbl then return end
            local title_w = surface.GetTextSize( "Party Details" )

            Eradication.DrawText( MESSAGE.PARTY_CREATED_HEADER, "Eradication.Font.27", w / 2, scr_h * 0.035, Eradication.Colors.ui_green )
            Eradication.DrawRoundedBox( 6, scr_w * 0.02, inner_pos_y, w - scr_w * 0.04, scr_h * 0.138, Eradication.Colors.border )
            Eradication.DrawText( MESSAGE.PARTY_INFORMATION_HEADER, "Eradication.Font.27", w / 2, inner_pos_y + scr_h * 0.0018, Eradication.Colors.white )
            Eradication.DrawRect( scr_w * 0.02, inner_pos_y + scr_h * 0.036, w - scr_w * 0.042, 3, Eradication.Colors.white )
            Eradication.DrawText( MESSAGE.LISTING_HEADER .. tbl.header, "Eradication.Font.23", scr_w * 0.025, inner_pos_y + scr_h * 0.045, Eradication.Colors.white, TEXT_ALIGN_LEFT )
            Eradication.DrawText( MESSAGE.STATUS_HEADER .. ( tbl.invite_only and "Invite Only" or "Open" ), "Eradication.Font.23", scr_w * 0.025, inner_pos_y + scr_h * 0.078, Eradication.Colors.white, TEXT_ALIGN_LEFT )
            Eradication.DrawText( MESSAGE.CONNECTED_USERS .. ( #tbl.members ) .. "/" .. tbl.max_slots, "Eradication.Font.23", scr_w * 0.025, inner_pos_y + scr_h * 0.11, Eradication.Colors.white, TEXT_ALIGN_LEFT )
        end

        local invite_button = Eradication.CreateButton( frame, ( frame:GetWide() / 2 - 145 / 2 ) - 145 / 2, frame:GetTall() - 64, 145, 40, "Eradication.Font.24", "Invite Friends" )
        invite_button.Paint = function( me, w, h )
            local color = Eradication.ConvertColour( Eradication.Colors.ui_green, 20 )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h, me:IsHovered() and color or Eradication.Colors.ui_green )
        end

        local edit_party = Eradication.CreateButton( frame, ( frame:GetWide() / 2 - 145 / 2 ) + 145 / 2 + 10, frame:GetTall() - 64, 145, 40, "Eradication.Font.24", "Party Settings" )
        edit_party.Paint = function( me, w, h )
            local color = Eradication.ConvertColour( Eradication.Colors.orange, 10 )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h, me:IsHovered() and color or Eradication.Colors.orange )
        end

        edit_party.DoClick = function()
            SwitchButtons( { invite_button, edit_party }, false )
            Eradication.CreatePartySettings( frame, dock, exit )
        end

        invite_button.DoClick = function()
            SwitchButtons( { invite_button, edit_party }, false )
            Eradication.CreateFriendUI( frame, dock, exit )
        end

        dock:AddItem( panel )

    end

    function Eradication.CreatePartyListings( frame, dock, exit )
        local self = LocalPlayer()
        local hasPressed = false
        dock:Clear()

        local tbl = Eradication.Party

        local party_list = vgui.Create( "DPanelList", frame )
        party_list:SetPos( scr_w * 0.02, scr_h * 0.09 )
        party_list:SetSize( frame:GetWide() - scr_w * 0.04, scr_h * 0.21 )
        party_list:SetSpacing( 2 )
        party_list:EnableVerticalScrollbar( true )
        Eradication.PaintBar( party_list, nil, nil, Eradication.Colors.list )
        party_list.Paint = function( me, w, h ) Eradication.DrawRect( 0, 0, w, h, Eradication.Colors.border ) end

        local back_button = Eradication.CreateIconObject( dock, Eradication.Materials.BACK, scr_w * 0.009, scr_h * 0.019, 32, 32, true, function()

        end, Eradication.Colors.white )

        back_button.DoClick = function()
            frame:Close()
            Eradication.CreatePartyMenu()
        end

        local info_label = vgui.Create( "DLabel", dock )
        info_label:SetPos( scr_w * 0.031, -12 )
        info_label:SetFont( "Eradication.Font.25" )
        info_label:SetSize( dock:GetWide() - 10, dock:GetTall() / 3 )
        info_label:SetText( MESSAGE.GO_BACK )

        for k, v in pairs( tbl ) do
            local size = #v.members
            local name = v.header
            local pnl = vgui.Create( "DPanel" )
            pnl:SetSize( party_list:GetWide(), scr_h * 0.052 )
            pnl.Paint = function( me, w, h )
                Eradication.DrawRect( 0, 0, w, h, Eradication.Colors.list )
                Eradication.DrawText( name, "Eradication.Font.21", scr_w * 0.033, scr_h * 0.004, Eradication.Colors.white, TEXT_ALIGN_LEFT )
                Eradication.DrawText( MESSAGE.CONNECTED_USERS .. size .. "/4", "Eradication.Font.21", scr_w * 0.033, scr_h * 0.024, Eradication.Colors.white, TEXT_ALIGN_LEFT )
                if v.invite_only then
                    Eradication.DrawTexture( Eradication.Materials.LOCK, pnl:GetWide() - 30, pnl:GetTall() / 2 - 35 / 2, 16, 16, Eradication.Colors.ui_red )
                    Eradication.DrawText( MESSAGE.PARTY_INVITE_ONLY, "Eradication.Font.19", pnl:GetWide() - 10, pnl:GetTall() / 2, Eradication.Colors.ui_red, TEXT_ALIGN_RIGHT )
                end
            end

            local icon = vgui.Create( "AvatarImage", pnl )
            icon:SetPos( scr_w * 0.002, pnl:GetTall() / 2 - 52 / 2 )
            icon:SetSize( 52, 52 )
            icon:SetPlayer( v.root, 52 )

            if v.invite_only then party_list:AddItem( pnl ) continue end

            local request_to_join = Eradication.CreateButton( pnl, pnl:GetWide() - 140, pnl:GetTall() / 2 - 35 / 2, 130, 35, "Eradication.Font.24", "Join Party" )

            request_to_join.Paint = function( me, w, h )
                local color = Eradication.ConvertColour( Eradication.Colors.ui_green, 25 )
                Eradication.DrawRoundedBox( 6, 0, 0, w, h, me:IsHovered() and color or Eradication.Colors.ui_green )
            end

            request_to_join.DoClick = function( me )
                if not hasPressed then
                    size = size + 1
                    hasPressed = true
                end
                net.Start( "Eradication.Party.Join" )
                    net.WriteEntity( v.root )
                net.SendToServer()
            end
            party_list:AddItem( pnl )
        end

    end

    function Eradication.CreateInformationSheet( base, center_parent )
        local party_name = Eradication.LocalParty.header or "Unknown"
        local sheet = vgui.Create( "DPanel", center_parent )
        sheet:SetSize( center_parent:GetWide(), center_parent:GetTall() )
        sheet.Paint = function( me, w, h )

            Eradication.DrawText( "You are in " .. party_name, "Eradication.Font.27", w / 2, scr_h * 0.035, Eradication.Colors.ui_red )
        end

        local info_label = vgui.Create( "DLabel", sheet )
        info_label:SetPos( 10, scr_h * 0.08 )
        info_label:SetFont( "Eradication.Font.25" )
        info_label:SetSize( center_parent:GetWide() - 10, center_parent:GetTall() )
        info_label:SetContentAlignment( 7 )
        info_label:SetText( "You are apart of someone else's Party, if you would like to create your own Party then please click Leave Party below.\n\nYou will be able to view Party Listings, or create your own Party once you leave." )
        info_label:SetWrap( true )

        local leave_party = Eradication.CreateButton( base, base:GetWide() / 2 - 160 / 2, base:GetTall() - 70, 160, 55, "Eradication.Font.26", "Leave Party" )
        leave_party.Paint = function( me, w, h )
            local color = Eradication.ConvertColour( Eradication.Colors.dark_red, 10 )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h, me:IsHovered() and color or Eradication.Colors.dark_red )
        end

        leave_party.DoClick = function( me )
            net.Start( "Eradication.Handle.Leave" )
                net.WriteEntity( Eradication.LocalParty.root )
            net.SendToServer()
            base:Close()
        end

        center_parent:AddItem( sheet )
    end

    function Eradication.CreatePartyMenu()
        local self = LocalPlayer()
        local frame = vgui.Create( "DFrame" )
        frame:SetSize( scr_w * 0.3, scr_h * 0.33 )
        frame:Center()
        frame:SetTitle( "" )
        frame:SetDraggable( false )
        frame:ShowCloseButton( false )
        frame:MakePopup()

        frame.Paint = function( me, w, h )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h, Eradication.Colors.background )
            Eradication.DrawRoundedBox( 6, 0, 0, w, scr_h * 0.04, Eradication.Colors.header )
            Eradication.DrawText( MESSAGE.PURGE_HEADER, "Eradication.Font.30", scr_w * 0.011, 3, Eradication.Colors.white, TEXT_ALIGN_LEFT )
        end

        local exit = Eradication.CreateIconObject( frame, Eradication.Materials.CIRCLE, frame:GetWide() - scr_w * 0.015, 6.5 + 16 / 2, 16, 16, true, function()
            frame:Close()
        end )

        local center_parent = vgui.Create( "DPanelList", frame )
        center_parent:SetSize( frame:GetWide() - 40, frame:GetTall() - 70 )
        center_parent:SetPos( scr_w * 0.011, scr_h * 0.03 )

        local initial_panel = vgui.Create( "DPanel", center_parent )
        initial_panel:SetSize( center_parent:GetWide(), center_parent:GetTall() )
        initial_panel.Paint = function( me, w, h )
            if not Eradication.Party[ self:SteamID() ] and not Eradication.UserInParty then
                Eradication.DrawText( MESSAGE.NOT_IN_PARTY, "Eradication.Font.27", w / 2, scr_h * 0.035, Eradication.Colors.ui_red )
            end
        end
        if Eradication.Party[ self:SteamID() ] then

            Eradication.CreatePartyUI( frame, center_parent, exit )
            return
        elseif Eradication.UserInParty then
            Eradication.CreateInformationSheet( frame, center_parent )
            return
        end
        local info_label = vgui.Create( "DLabel", initial_panel )
        info_label:SetPos( 10, scr_h * 0.08 )
        info_label:SetFont( "Eradication.Font.25" )
        info_label:SetSize( center_parent:GetWide() - 10, center_parent:GetTall() )
        info_label:SetContentAlignment( 7 )
        info_label:SetText( MESSAGE.INFO_STRING )
        info_label:SetWrap( true )

        local create_button = Eradication.CreateButton( frame, frame:GetWide() / 2 - ( 150 * 2 / 2 ), frame:GetTall() - 64, 150, 40, "Eradication.Font.24", "Create Party" )
        create_button.Paint = function( me, w, h )
            local color = Eradication.ConvertColour( Eradication.Colors.ui_green, 25 )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h, me:IsHovered() and color or Eradication.Colors.ui_green )
        end
        local join_button = Eradication.CreateButton( frame, ( frame:GetWide() / 2 ) + 5, frame:GetTall() - 64, 150, 40, "Eradication.Font.24", "Join Party" )
        join_button.Paint = function( me, w, h )
            local color = Eradication.ConvertColour( Eradication.Colors.ui_green, 25 )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h, me:IsHovered() and color or Eradication.Colors.ui_green )
        end
        create_button.DoClick = function( me )
            if not Eradication.Party[ self:SteamID() ] then
                if Eradication.IsInParty( self ) then return end
                Eradication.Party[ self:SteamID() ] = {
                    header = self:Nick() .. "'s Party", invite_only = true, max_slots = 4,
                    members = { self }, root = self
                }
                Eradication.LocalParty = Eradication.Party[ self:SteamID() ]
                SwitchButtons( { create_button, join_button }, false )
                Eradication.CreatePartyUI( frame, center_parent, exit )
            end
            net.Start( "Eradication.Party.Build" )
            net.SendToServer()
        end

        join_button.DoClick = function()
            Eradication.CreatePartyListings( frame, center_parent, exit )
            SwitchButtons( { create_button, join_button }, false )
        end

        center_parent:AddItem( initial_panel )
    end

    net.Receive( "Eradication.Purge.Party", function()
        Eradication.Party = net.ReadTable()
        Eradication.CreatePartyMenu()
    end )

