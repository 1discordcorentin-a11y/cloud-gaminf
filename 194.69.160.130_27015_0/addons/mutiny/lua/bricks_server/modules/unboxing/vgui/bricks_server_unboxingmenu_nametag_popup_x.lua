-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_nametag_popup_x.lua
if not BRS_CUSTOMISATION then include("bricks_server/modules/unboxing/shared/sh_customisation.lua") end
local PANEL = { CustomisationVersion = 20261007 }
local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()
end

function PANEL:CreatePopout()
    self:SetVisible(true)
    if IsValid(self.closeButton) then
        self.closeButton:SetVisible(true)
    end
end

function PANEL:FillPanel()
    self.background = TDLib("DPanel", self)
    self.background:SetSize(self:GetWide(), self:GetTall())
    self.background.Paint = function(s, w, h)
        BRICKS_SERVER.Func.DrawBlur(s, 4, 2)
        draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0, 200))
    end

    self.sidePanel = TDLib("DPanel", self)
    self.sidePanel:SetSize(self:GetWide() * 0.85, self:GetTall() * 0.85)
    self.sidePanel:Center()
    self.sidePanel.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
    end

    self.closeButton = TDLib("DButton", self)
    self.closeButton:SetSize(Scale(40), Scale(40))
    local x, y = self.sidePanel:GetPos()
    self.closeButton:SetPos(x + self.sidePanel:GetWide() - Scale(50), y + Scale(10))
    self.closeButton:SetText("")
    self.closeButton:SetVisible(true)
    self.closeButton.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, s:IsHovered() and BRICKS_SERVER.DEVCONFIG.BaseThemes.Red or BRICKS_SERVER.Func.GetTheme(2))
        draw.SimpleText("✕", "BRS_X_Unboxing_20", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.closeButton.DoClick = function()
        self:Remove()
    end

    local nametagCount = (BRS_UNBOXING_INVENTORY or {})["NAMETAG"] or 0

    self.header = TDLib("DPanel", self.sidePanel)
    self.header:Dock(TOP)
    self.header:SetTall(Scale(50))
    self.header:DockMargin(Scale(15), Scale(50), Scale(15), Scale(10))
    self.header.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
        draw.SimpleText("Apply Nametag", "BRS_X_Unboxing_24", Scale(15), h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Nametags: " .. ((BRS_UNBOXING_INVENTORY or {}).NAMETAG or 0), "BRS_X_Unboxing_14", w - Scale(15), h / 2, Color(255, 170, 50), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local gridWide = self.sidePanel:GetWide() - Scale(30)
    self.slotsWide = math.max(1, math.floor(gridWide / BRICKS_SERVER.Func.ScreenScale(260)))
    self.spacing = Scale(10)
    self.slotSize = 0.78 * (gridWide - ((self.slotsWide - 1) * self.spacing)) / self.slotsWide

    self.scrollPanel = TDLib("bricks_server_scrollpanel_bar", self.sidePanel)
    self.scrollPanel:Stick(FILL)
    self.scrollPanel:DockMargin(Scale(25), Scale(10), Scale(25), Scale(25))

    self.grid = TDLib("DIconLayout", self.scrollPanel)
    self.grid:Stick(TOP)
    self.grid:SetSpaceY(self.spacing)
    self.grid:SetSpaceX(self.spacing)

    local search = TDLib("XeninUI.TextEntry", self.sidePanel)
    search:Dock(TOP)
    search:SetZPos(1)
    search:SetTall(Scale(38))
    search:DockMargin(Scale(25), 0, Scale(25), Scale(8))
    search:SetPlaceholder("Search weapons...")
    search:SetFont("BRS_X_Unboxing_18")
    search:SetTextColor(color_white)
    search:SetUpdateOnType(true)
    local pnl = self
    search.OnValueChange = function(_, text)
        pnl.weaponSearch = string.Trim(text or "")
        pnl.searchAt = RealTime() + 0.15
    end
    self.Think = function()
        if pnl.searchAt and RealTime() >= pnl.searchAt then
            pnl.searchAt = nil
            pnl:LoadWeapons()
        end
    end
    self:LoadWeapons()
end

function PANEL:LoadWeapons()
    self.grid:Clear()

    local inventory = BRS_UNBOXING_INVENTORY or {}
    local invData = BRS_UNBOXING_INVENTORYDATA or {}
    local weapons = {}

    for globalKey, amount in pairs(inventory) do
        if amount < 1 then continue end

        local configItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
        if not configItem then continue end
        local filter = string.lower(self.weaponSearch or "")
        if filter ~= "" and not string.find(string.lower(configItem.Name or ""), filter, 1, true) then continue end

        local isWeapon = false
        if string.StartWith(globalKey, "BC_") and configItem.Type == "BoosterCard" then
            isWeapon = true
        elseif string.StartWith(globalKey, "ITEM_") and (configItem.Type == "PermWeapon" or configItem.Type == "SpecialPermWeapon") then
            isWeapon = true
        end

        if not isWeapon then continue end

        local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(configItem.Rarity or "")
        table.insert(weapons, {rarityKey, globalKey, amount, configItem.Name})
    end

    table.sort(weapons, function(a, b)
        if a[1] ~= b[1] then return a[1] > b[1] end
        return (a[4] or "") < (b[4] or "")
    end)
    if #weapons == 0 then
        local empty = self.grid:Add("DLabel")
        empty:SetSize(self.sidePanel:GetWide() - Scale(70), Scale(70))
        empty:SetFont("BRS_X_Unboxing_18")
        empty:SetTextColor(Color(185, 190, 200))
        empty:SetText("No eligible weapons available.")
        empty:SetContentAlignment(5)
    end

    self.grid:SetTall(math.max(0, math.ceil(#weapons / self.slotsWide) * (self.slotSize * 1.45 + self.spacing) - self.spacing))

    for _, wep in ipairs(weapons) do
        local globalKey = wep[2]
        local amount = wep[3]
        self:AddWeaponSlot(globalKey, amount)
    end
end

function PANEL:AddWeaponSlot(globalKey, amount)
    local actions = {}
    local nametag = (BRS_UNBOXING_INVENTORYDATA or {})[globalKey] and (BRS_UNBOXING_INVENTORYDATA or {})[globalKey].Nametag or nil
    local pnl = self

    table.insert(actions, {"Apply Nametag", function()
        local count = (BRS_UNBOXING_INVENTORY or {})["NAMETAG"] or 0
        if count < 1 then
            BRICKS_SERVER.Func.CreateTopNotification("You don't have any nametags!", 3, XeninUI.Theme.Red)
            return
        end

        BRICKS_SERVER.Func.StringRequest("Apply Nametag", "Use 1 nametag to set a name (up to 24 characters):", nametag or "", function(text)
            if not IsValid(pnl) or pnl.applyPending then return end
            local name = BRS_CUSTOMISATION.SanitizeName(text)
            if not name or name == nametag then return end

            BRS_CUSTOMISATION.Request(pnl, "nametag", globalKey, function()
                net.WriteString(globalKey)
                net.WriteString(name)
            end)
        end, function() end, "Apply", "Cancel", false)
    end})

    if nametag then
        table.insert(actions, {"Remove Nametag", function()
            if pnl.applyPending then return end
            XeninUI:SimpleQuery("Remove Nametag", "Remove this name? The nametag item will not be returned.", "Remove", function()
                if not IsValid(pnl) then return end
                BRS_CUSTOMISATION.Request(pnl, "remove_nametag", globalKey, function()
                    net.WriteString(globalKey)
                end)
            end, "Cancel", function() end)
        end})
    end

    local slotBack = self.grid:Add("bricks_server_unboxingmenu_itemslot_x")
    slotBack:SetSize(self.slotSize, self.slotSize * 1.45)
    BRS_CUSTOMISATION.DeferSlot(self, slotBack, function()
    slotBack:FillPanel(globalKey, amount, actions)

    if nametag then
        slotBack:AddTopInfo("\"" .. nametag .. "\"", Color(255, 170, 50), color_white)
    end

    end)

    return slotBack
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_nametag_popup_x", PANEL, "DPanel")

