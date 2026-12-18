-- oink.industries
-- lua source: addons/mutiny/lua/yaws/ui/elements/misc/cl_shadow.lua

local PANEL = {}

function PANEL:Init()
    self.down = false
end
function PANEL:Down()
    self.down = true
end

function PANEL:Paint(w, h)

    if(YAWS.UI.UseDarkTheme()) then return end
    YAWS.UI.DrawShadow(0, 0, w, h, self.down)
end

vgui.Register("yaws.shadow", PANEL, "DPanel")
