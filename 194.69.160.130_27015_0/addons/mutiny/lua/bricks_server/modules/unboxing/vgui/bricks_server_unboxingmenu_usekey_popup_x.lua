-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_usekey_popup_x.lua
local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()
end

function PANEL:CreatePopout(keyItemID)
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()
    self.popoutWide, self.popoutTall = self.panelWide * 0.5, self.panelTall * 0.8

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.mainPanel = TDLib("XeninUI.Panel", self.popoutPanel)
    self.mainPanel:Stick(FILL)

    self.closeButton = vgui.Create("DButton", self.mainPanel)
    self.closeButton:Dock(BOTTOM)
    self.closeButton:SetTall(Scale(40))
    self.closeButton:SetText("")
    self.closeButton:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    local changeAlpha = 0
    self.closeButton.Paint = function(s, w, h)
        if not s:IsDown() and s:IsHovered() then
            changeAlpha = math.Clamp(changeAlpha + 10, 0, 255)
        else
            changeAlpha = math.Clamp(changeAlpha - 10, 0, 255)
        end
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(5))
        surface.SetAlphaMultiplier(changeAlpha / 255)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(4))
        surface.SetAlphaMultiplier(1)
        BRICKS_SERVER.Func.DrawClickCircle(s, w, h, BRICKS_SERVER.Func.GetTheme(4), 8)
        draw.SimpleText(BRICKS_SERVER.Func.L("close"), "BRS_X_Unboxing_18", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.closeButton.DoClick = self.popoutPanel.ClosePopout
end

function PANEL:FillPanel(keyItemID, keyTable)
    if not keyItemID or not keyTable or not keyTable.Rarity then return end

    self.keyItemID = keyItemID
    self.keyRarity = keyTable.Rarity

    local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(keyTable.Rarity)
    local rarityColor = BRICKS_SERVER.Func.GetRarityColor(rarityInfo)

    self.rarityBack = TDLib("bricks_server_raritybox", self.mainPanel)
    self.rarityBack:Stick(TOP)
    self.rarityBack:SetTall(Scale(80))
    self.rarityBack:DockMargin(Scale(25), Scale(25), Scale(25), Scale(10))
    self.rarityBack:SetRarityName(keyTable.Rarity or "")
    self.rarityBack:SetCornerRadius(4)

    local panelCol = Color(49, 49, 49, 240)
    self.panelInfo = TDLib("XeninUI.Panel", self.rarityBack)
    self.panelInfo:Stick(FILL)
    self.panelInfo:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.panelInfo.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, panelCol)
    end

    self.itemDisplay = TDLib("bricks_server_unboxing_itemdisplay_x", self.panelInfo)
    self.itemDisplay:SetPos(Scale(-10), Scale(-10))
    self.itemDisplay:SetSize(Scale(80), Scale(80))
    self.itemDisplay:SetIconSizeAdjust(0.75)
    self.itemDisplay:SetItemData("KEY", keyTable)
    self.itemDisplay:SetAmbientLight(color_black)

    self.itemName = TDLib("DPanel", self.panelInfo)
    self.itemName:Stick(FILL)
    self.itemName:DockMargin(Scale(80), 0, 0, 0)
    self.itemName.Paint = function(s, w, h)
        draw.SimpleText(keyTable.Name or "Key", "BRS_X_Unboxing_22", w / 2, h / 3, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Locks rarity: " .. (keyTable.Rarity or "?"), "BRS_X_Unboxing_18", w / 2, h / 3 * 2, rarityColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local listPanel = TDLib("XeninUI.Panel", self.mainPanel)
    listPanel:Stick(FILL)
    listPanel:DockMargin(Scale(25), 0, Scale(25), Scale(10))
    listPanel:DockPadding(0, Scale(30), 0, 0)
    listPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
        draw.RoundedBoxEx(4, 0, 0, w, Scale(30), BRICKS_SERVER.Func.GetTheme(3, 125), true, true, false, false)
        draw.SimpleText("USE ON A CASE (locks " .. keyTable.Rarity .. " roll):", "BRS_X_Unboxing_18", w / 2, Scale(15), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local scroll = TDLib("XeninUI.ScrollPanel", listPanel)
    scroll:Stick(FILL)

    local grid = TDLib("DIconLayout", scroll)
    grid:Stick(FILL)
    grid:SetSpaceY(Scale(10))
    grid:SetSpaceX(Scale(10))
    grid:DockPadding(Scale(4), Scale(4), Scale(4), Scale(4))

    local lp = LocalPlayer()
    local inv = (lp.GetUnboxingInventory and lp:GetUnboxingInventory()) or {}
    local entries = {}
    for k, amt in pairs(inv) do
        if amt < 1 then continue end
        if string.sub(k, 1, 5) ~= "CASE_" then continue end
        local caseKey = tonumber(string.sub(k, 6))
        if not caseKey then continue end
        local rarities = BRICKS_SERVER.UNBOXING.Func.GetCaseRarities(caseKey)
        if not rarities[keyTable.Rarity] then continue end
        local caseCfg = BRICKS_SERVER.CONFIG.UNBOXING.Cases[caseKey]
        if not caseCfg then continue end
        local _, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(caseCfg.Rarity or "")
        entries[#entries + 1] = { caseKey = caseKey, globalKey = k, cfg = caseCfg, amount = amt, rarityKey = rarityKey or 0 }
    end

    table.SortByMember(entries, "rarityKey", false)

    if #entries == 0 then
        local empty = TDLib("DPanel", scroll)
        empty:Stick(TOP)
        empty:SetTall(Scale(60))
        empty.Paint = function(s, w, h)
            draw.SimpleText("No compatible cases in your inventory.", "BRS_X_Unboxing_18", w / 2, h / 2, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    local slotSize = Scale(95)
    for _, entry in ipairs(entries) do
        local slot = grid:Add("bricks_server_unboxingmenu_itemslot_x")
        slot:SetSize(slotSize, slotSize * 1.2)
        slot.themeNum = 1
        slot:FillPanel(entry.globalKey, entry.amount, {
            { "Use Key on this Case", function()
                self.popoutPanel:ClosePopout()
                local parent = self:GetParent() or self
                local view = TDLib("bricks_server_unboxingmenu_caseview_popup_x", parent)
                view:SetPos(0, 0)
                view:SetSize(parent:GetWide(), parent:GetTall())
                view:CreatePopout()
                view:FillPanel(entry.caseKey, false, true, false, true, self.keyItemID)
            end },
        })
    end
end

function PANEL:Paint(w, h) end

vgui.Register("bricks_server_unboxingmenu_usekey_popup_x", PANEL, "DPanel")

