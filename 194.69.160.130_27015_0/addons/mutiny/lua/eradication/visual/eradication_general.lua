-- oink.industries
-- lua source: addons/mutiny/lua/eradication/visual/eradication_general.lua

    local PlyMeta = FindMetaTable("Player")
    local EntMeta = FindMetaTable("Entity")

    local IsValid = IsValid
    local CurTime = CurTime
    local pairs = pairs
    local ipairs = ipairs

    local scr_w, scr_h = ScrW(), ScrH()

    function Eradication.ChatAlert( override )
        local message = net.ReadString()
        if not message then message = override end
        MutinyChat.AddText("Purge",  Eradication.Settings.Chat_Prefix_Color, Eradication.Settings.Chat_Prefix, Eradication.Settings.Chat_Text_Color, message or "Message failed." )
    end
    net.Receive( "Eradication.Chat.Alert", Eradication.ChatAlert )

    function Eradication.PlaySound()
        local sound = net.ReadString()
        surface.PlaySound( sound )
    end
    net.Receive( "Eradication.Send.Sound", Eradication.PlaySound )

    hook.Add( "OnPlayerChat", "Purge.DisableEnablePurgeChat", function( ply, strText, bTeam, bDead )
        if LocalPly == nil then
            LocalPly = LocalPlayer()
        end
        if ply != LocalPly then return end

        strText = string.lower( strText )

        if strText == string.lower("!disablepurgechat") or strText == string.lower("/disablepurgechat") then
            LocalPly:setDarkRP("PurgeChatTog", true)
            LocalPly:ChatPrint(MutinyChat.Format("Purge",  "{blue MUTINY: } Purge Chat {red Disabled}" ))
            return true
        end

        if strText == string.lower("!enablepurgechat") or strText == string.lower("/enablepurgechat") then
            LocalPly:setDarkRP("PurgeChatTog", false)
            LocalPly:ChatPrint(MutinyChat.Format("Purge",  "{blue MUTINY: } Purge Chat {green Enabled}" ))
            return true
        end
    end )
