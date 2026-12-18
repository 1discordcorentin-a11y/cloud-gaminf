-- oink.industries
-- lua source: addons/mutiny/lua/onyx/ui/elements/cl_frame_header.lua
local PANEL = {}

function PANEL:Init()
    self.colorBG = onyx:Config('colors.secondary')

    self.lblText = self:Add('onyx.Label')

    self:SetTitle('Title')
end

function PANEL:PerformLayout(w, h)
    self.lblText:SetSize(w, h)

end

function PANEL:Paint(w, h)
    draw.RoundedBoxEx(8, 0, 0, w, h, self.colorBG, true, true)
end

function PANEL:SetTitle(text)
    self.lblText:SetText(text)
end

onyx.gui.Register('onyx.Frame.Header', PANEL)

