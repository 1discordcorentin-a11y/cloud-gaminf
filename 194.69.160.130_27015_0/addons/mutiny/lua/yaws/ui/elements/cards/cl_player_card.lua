-- oink.industries
-- lua source: addons/mutiny/lua/yaws/ui/elements/cards/cl_player_card.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local draw_RoundedBox = draw.RoundedBox
local draw_SimpleText = draw.SimpleText

local PANEL = {}

AccessorFunc(PANEL, "name", "Name")

function PANEL:Init()
    self.name = ""
    self.steamid = ""

    self.avatarPanel = vgui.Create("yaws.round_avatar", self)
    self.avatarPanel:SetMouseInputEnabled(false)

    self:SetText("")

    self.sideShadow = vgui.Create("yaws.shadow", self:GetParent())
    self.bottomShadow = vgui.Create("yaws.shadow", self:GetParent())
    self.bottomShadow:Down()
end

function PANEL:SetPlayer(ply)
    self.name = ply:Name()
    self.steamid = ply:SteamID64()

    self.avatarPanel:SetPlayer(ply, 128)
end
function PANEL:SetOfflinePlayer(sid, data)
    self.name = data.name
    self.steamid = sid

    self.avatarPanel:SetSteamID(sid, 128)
end

function PANEL:PerformLayout(w, h)
    self.avatarPanel:Dock(LEFT)
    self.avatarPanel:DockMargin(h * 0.125, h * 0.125, h * 0.125, h * 0.125)
    self.avatarPanel:SetWidth(self.avatarPanel:GetTall())

    self:LayoutShadows(w, h)
end

function PANEL:LayoutShadows(w, h)
    local x,y = self:GetPos()
    y = y + self:GetParent():GetY()

    if(IsValid(self.sideShadow)) then
        self.sideShadow:SetPos(x + w, y)
        self.sideShadow:SetSize(3, h)
    end

    if(IsValid(self.bottomShadow)) then
        self.bottomShadow:SetPos(x, y + h)
        self.bottomShadow:SetSize(w + 1, 3)
    end
end

function PANEL:Paint(w, h)
    local colors = YAWS.UI.ColorScheme()

    draw.RoundedBox(0, 0, 0, w, h, colors['player_card_bg'])

    draw.SimpleText(self.name, YAWS.UI.ScaleFont(self.name, (w - h), 7, 9), h, h * 0.39, colors['text_header'], 0, 1)
    draw.SimpleText(util.SteamIDFrom64(self.steamid or ""), "yaws.7", h, h * 0.61, colors["text_main"], 0, 1)

end

vgui.Register("yaws.player_card", PANEL, "DButton")
