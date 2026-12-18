-- oink.industries
-- lua source: addons/mutiny/lua/eradication/visual/eradication_store_ui.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

    local scr_w, scr_h  = ScrW(), ScrH()

    local item_background = Color( 16, 17, 22, 60 )
    local item_foreground = Color( 32, 36, 45, 200 )

    local MESSAGE = Eradication.Language.STORE

    function Eradication.BuildPurgeStore()
        local balance = net.ReadInt( 32 )
        local items = net.ReadTable()
        local self = LocalPlayer()

        local purge_store = vgui.Create( "DFrame" )
        purge_store:SetSize( scr_w * 0.6, scr_h * 0.6 )
        purge_store:SetTitle( "" )
        purge_store:SetVisible( true )
        purge_store:ShowCloseButton( false )
        purge_store:SetDraggable( false )
        purge_store:Center()
        purge_store:MakePopup()

        local text_y = scr_h * 0.051

        purge_store.Paint = function( me, w, h )
            Eradication.DrawRoundedBox( 6, 0, 0, w, h, Eradication.Colors.background )
            Eradication.DrawRoundedBox( 6, 0, 0, w, scr_h * 0.054, Eradication.Colors.header )
            Eradication.DrawText( MESSAGE.STORE_HEADER, "Eradication.Font.30", scr_w * 0.01, scr_h * 0.011, Eradication.Colors.white, TEXT_ALIGN_LEFT )
            Eradication.DrawText( string.format( MESSAGE.STORE_BALANCE, ( string.Comma( balance ) ) ), "Eradication.Font.25", w / 2, scr_h * 0.064, Eradication.Colors.white )
        end

        local exit = Eradication.CreateIconObject( purge_store, Eradication.Materials.CIRCLE, purge_store:GetWide() - scr_w * 0.015, scr_h * 0.054 / 2 - 16 / 2, 16, 16, true, function()
            purge_store:Close()
        end )

        local store_items_list = vgui.Create( "DPanelList", purge_store )
        store_items_list:SetSpacing( 4 )
        store_items_list:SetSize( purge_store:GetWide() - 40, purge_store:GetTall() - 125 )
        store_items_list:SetPos( scr_w * 0.011, scr_h * 0.1 )
        store_items_list:EnableHorizontal( true )
        store_items_list:EnableVerticalScrollbar( true )
        Eradication.PaintBar( store_items_list, nil, nil, Eradication.Colors.list )

        local selection, parents = 0, {}
        for k, v in pairs( items ) do

            local item_panel = vgui.Create( "DPanel", store_items_list )
            item_panel:SetSize( store_items_list:GetWide() / 4 - 7, scr_h * 0.24 )

            local panel_height = scr_h * 0.066
            item_panel.Paint = function( me, w, h )
                Eradication.DrawRoundedBox( 6, 0, 0, w, h, item_background )
                Eradication.DrawRoundedBox( 6, 0, 3, w, scr_h * 0.03, item_foreground )
                Eradication.DrawRoundedBox( 6, 0, h - panel_height, w, panel_height, item_foreground )
                Eradication.DrawText( string.Comma( v.price ) .. " Points", "Eradication.Font.23", w / 2, scr_h * 0.0055, Eradication.Colors.download_green )
                Eradication.DrawText( v.weapon_name, "Eradication.Font.23", w / 2, h - scr_h * 0.059, Eradication.Colors.white )
                Eradication.DrawText( v.description, "Eradication.Font.21", w / 2, h - scr_h * 0.03, Eradication.Colors.white )
            end

            local item_model = vgui.Create( 'DModelPanel', item_panel )
            item_model:SetSize( scr_w * 0.1, scr_h * 0.135 )
            item_model:SetPos( item_panel:GetWide() / 2 - item_model:GetWide() / 2, scr_h * 0.045 )
            item_model:SetMouseInputEnabled( false )
            item_model:SetAnimated( true )
            item_model:SetModel( v.model )

            item_model.LayoutEntity = function() return end
            local mn, mx = item_model.Entity:GetRenderBounds()
            local size = 0
            size = math.max( size, math.abs(mn.x) + math.abs(mx.x) )

            local vec = ( mn + mx ) * 0.55
            item_model:SetCamPos( Vector( size, size, size ) )
            item_model:SetLookAt( Vector( vec.x, vec.y, vec.z ) )
            item_model:SetFOV( v.fov )

            local model_parent = vgui.Create( "DPanel", item_panel )
            model_parent:SetPos( 0, scr_h * 0.035 )
            model_parent:SetSize( item_panel:GetWide(), scr_h * 0.14 )
            model_parent.Paint = function( me, w, h )
                local flash = Color( 174 + math.abs( math.sin( CurTime() * 3 ) * 81 ), 30, 30, 170 )
                Eradication.DrawRoundedBox( 6, 0, 0, w, h, item_background )
                if me:IsHovered() then
                    Eradication.DrawText( MESSAGE.STORE_SUBHEADER, "Eradication.Font.21", w / 2, h - scr_h * 0.025, flash )
                end
            end

            model_parent.OnMousePressed = function()
                net.Start( "Eradication.Store.Purchase" )
                    net.WriteInt( k, 8 )
                net.SendToServer()
                purge_store:Close()
            end

            table.insert( parents, model_parent )
            store_items_list:AddItem( item_panel )
        end

    end
    net.Receive( "Eradication.Send.Store", Eradication.BuildPurgeStore )
