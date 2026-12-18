-- oink.industries
-- lua source: addons/mutiny/lua/zrush/generic/sh_vgui.lua

zrush = zrush or {}
zrush.vgui = zrush.vgui or {}

if SERVER then

    util.AddNetworkString("zrush_vgui_forceclose")
    function zrush.vgui.ForceClose(ply)
    	net.Start("zrush_vgui_forceclose")
    	net.Send(ply)
    end
else

    net.Receive("zrush_vgui_forceclose", function(len)
        zrush.vgui.Close()
    end)
end


