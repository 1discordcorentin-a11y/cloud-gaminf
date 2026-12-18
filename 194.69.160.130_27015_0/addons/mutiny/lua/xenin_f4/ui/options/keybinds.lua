-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/options/keybinds.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local S = MutinyUI.M

local PANEL = {}

F4Menu:CreateFont("F4Menu.Keybinds.Title", 22)
F4Menu:CreateFont("F4Menu.Keybinds.Item", 16)
F4Menu:CreateFont("F4Menu.Keybinds.Key", 14)
F4Menu:CreateFont("F4Menu.Keybinds.Derma", 11, 500, {font = "Tahoma"})

function PANEL:Init()
    self:DockPadding(S(16), S(16), S(16), S(16))

    self.Title = self:Add("DLabel")
    self.Title:Dock(TOP)
    self.Title:SetTall(S(40))
    self.Title:SetText("Manage Keybinds")
    self.Title:SetFont("F4Menu.Keybinds.Title")
    self.Title:SetTextColor(color_white)
    self.Title:SetContentAlignment(5)

    self.Desc = self:Add("DLabel")
    self.Desc:Dock(TOP)
    self.Desc:DockMargin(0, 0, 0, S(16))
    self.Desc:SetTall(S(30))
    self.Desc:SetText("View and manage all your item keybinds")
    self.Desc:SetFont("F4Menu.Keybinds.Key")
    self.Desc:SetTextColor(Color(180, 180, 180))
    self.Desc:SetContentAlignment(5)
    self.Desc:SetWrap(true)
    self.Desc:SetAutoStretchVertical(true)

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)
    self.Scroll.VBar:SetWide(S(8))

    self:RefreshBinds()
end

function PANEL:RefreshBinds()
    self.Scroll:Clear()

    local binds = F4Menu.KeybindManager:GetAllBinds()
    local hasBinds = false

    for itemId, keyCode in pairs(binds) do
        hasBinds = true

        local itemType, itemName = string.match(itemId, "^(.+):(.+)$")
        if itemType and itemName then
            self:AddBindRow(itemType, itemName, keyCode)
        end
    end

    if not hasBinds then
        local noBinds = self.Scroll:Add("DLabel")
        noBinds:Dock(TOP)
        noBinds:SetTall(S(60))
        noBinds:SetText("No keybinds set. Use the keyboard icon on items to set keybinds.")
        noBinds:SetFont("F4Menu.Keybinds.Item")
        noBinds:SetTextColor(Color(150, 150, 150))
        noBinds:SetContentAlignment(5)
    end
end

function PANEL:AddBindRow(itemType, itemName, keyCode)
    local row = self.Scroll:Add("DPanel")
    row:Dock(TOP)
    row:DockMargin(0, 0, S(8), S(8))
    row:SetTall(S(50))
    row.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Primary)
    end

    local name = row:Add("DLabel")
    name:Dock(LEFT)
    name:DockMargin(S(16), 0, 0, 0)
    name:SetWide(S(300))
    name:SetText(itemName .. " (" .. itemType .. ")")
    name:SetFont("F4Menu.Keybinds.Item")
    name:SetTextColor(Color(220, 220, 220))
    name:SetContentAlignment(4)

    local key = row:Add("DPanel")
    key:Dock(LEFT)
    key:DockMargin(S(16), S(10), 0, S(10))
    key:SetWide(S(100))
    key.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)
        draw.SimpleText(input.GetKeyName(keyCode), "F4Menu.Keybinds.Key", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local edit = row:Add("XeninUI.Button")
    edit:Dock(RIGHT)
    edit:DockMargin(0, S(10), S(10), S(10))
    edit:SetWide(S(80))
    edit:SetText("Edit")
    edit:SetFont("F4Menu.Keybinds.Derma")
    edit.DoClick = function()
        local popup = vgui.Create("F4Menu.KeybindPopup")
        popup:SetItem(itemName, itemType)
        popup.OnConfirm = function(newKey)
            if newKey then
                local itemId = itemType .. ":" .. itemName
                F4Menu.KeybindManager:SetBind(itemId, newKey)
            else
                local itemId = itemType .. ":" .. itemName
                F4Menu.KeybindManager:RemoveBind(itemId)
            end
            self:RefreshBinds()
        end
    end

    local remove = row:Add("XeninUI.Button")
    remove:Dock(RIGHT)
    remove:DockMargin(0, S(10), S(10), S(10))
    remove:SetWide(S(80))
    remove:SetText("Remove")
    remove:SetFont("F4Menu.Keybinds.Derma")
    remove:SetColor(XeninUI.Theme.Red)
    remove.DoClick = function()
        local itemId = itemType .. ":" .. itemName
        F4Menu.KeybindManager:RemoveBind(itemId)
        self:RefreshBinds()
    end
end

function PANEL:OnSwitchedTo()
    self:RefreshBinds()
end

vgui.Register("F4Menu.Options.Keybinds", PANEL)
