-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_colsheet_ranks_x.lua
local PANEL = {}

AccessorFunc(PANEL, "ActiveButton", "ActiveButton")

function PANEL:Init()
    local G = BRICKS_SERVER.GangUI
    local S = G.S

    self.Navigation = vgui.Create("Panel", self)
    self.Navigation:Dock(LEFT)
    self.Navigation:SetWide(S(250))
    self.Navigation:DockPadding(S(12), S(12), S(6), S(12))
    self.Navigation.Paint = function(s, w, h)
        G.PaintCard(w, h)
    end

    self.List = G.Scroll(self.Navigation)

    self.Content = vgui.Create("Panel", self)
    self.Content:Dock(FILL)
    self.Content:DockMargin(S(10), 0, 0, 0)

    self.Items = {}
end

function PANEL:UseButtonOnlyStyle()
    self.ButtonOnly = true
end

function PANEL:AddSheet(label, panel, color)
    if not IsValid(panel) then return end

    local G = BRICKS_SERVER.GangUI
    local S, jf, C = G.S, G.Font, G.C

    local Sheet = {}
    Sheet.Button = vgui.Create("DButton")
    self.List:Add(Sheet.Button)
    Sheet.Button.Target = panel
    Sheet.Button:Dock(TOP)
    Sheet.Button:DockMargin(0, 0, S(6), S(6))
    Sheet.Button:SetText("")
    Sheet.Button:SetTall(S(40))
    Sheet.Button.Paint = function(s, w, h)
        local selected = s.m_bSelected
        G.PaintRow(s, w, h, selected)

        local col = (isfunction(color) and color()) or color or XeninUI.Theme.Accent
        local dot = S(10)
        local x = S(12)
        draw.RoundedBox(dot / 2, x, math.floor((h - dot) / 2), dot, dot, col)

        local text = (isfunction(label) and label()) or label
        local tx = x + dot + S(10)
        draw.SimpleText(G.Fit(text, jf(15), w - tx - S(12)), jf(15), tx, h / 2, selected and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    Sheet.Button.DoClick = function()
        self:SetActiveButton(Sheet.Button)
    end

    Sheet.Button.label = (isfunction(label) and label()) or label

    Sheet.Panel = panel
    Sheet.Panel:SetParent(self.Content)
    Sheet.Panel:SetVisible(false)

    if self.ButtonOnly then
        Sheet.Button:SizeToContents()
    end

    table.insert(self.Items, Sheet)

    if not IsValid(self.ActiveButton) then
        self:SetActiveButton(Sheet.Button)
    end

    return Sheet
end

function PANEL:Think()
    for _, v in pairs(self.Items) do
        if v.Think then
            v.Think()
        end
    end
end

function PANEL:SetActiveButton(active)
    if self.ActiveButton == active then return end

    local previous = self.ActiveButton
    if IsValid(previous) then
        if IsValid(previous.Target) then
            previous.Target:SetVisible(false)
        end

        previous:SetSelected(false)
        previous:SetToggle(false)
    end

    self.ActiveButton = active
    active.Target:SetVisible(true)
    active:SetSelected(true)
    active:SetToggle(true)

    if active.onLoad then
        active.onLoad()
    end

    self.Content:InvalidateLayout()
end

function PANEL:SetActiveSheet(sheetLabel)
    if not sheetLabel then return end

    for _, v in pairs(self.Items) do
        if v.Button and v.Button.label and v.Button.label == sheetLabel then
            self:SetActiveButton(v.Button)
            break
        end
    end
end

function PANEL:ClearSheets()
    self.Items = {}
    self.ActiveButton = nil
    self.List:Clear()
    self.Content:Clear()
end

derma.DefineControl("bricks_server_colsheet_ranks_x", "", PANEL, "Panel")

