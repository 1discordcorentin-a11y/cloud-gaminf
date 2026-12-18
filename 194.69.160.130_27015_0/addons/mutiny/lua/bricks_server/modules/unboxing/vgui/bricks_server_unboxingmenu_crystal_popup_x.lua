-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_crystal_popup_x.lua
local PANEL = {}
local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end
local placeholderCol = Color(49, 49, 49, 110)

function PANEL:Init()
end

function PANEL:CreatePopout()
    self:SetVisible(true)
    if IsValid(self.closeButton) then
        self.closeButton:SetVisible(true)
    end
end

function PANEL:FillPanel(crystalGlobalKey, crystalConfig)
    self.crystalGlobalKey = crystalGlobalKey
    self.crystalType = BRS_CRYSTALS.TypeFromGlobalKey(crystalGlobalKey)
    if not self.crystalType then
        self.invalid = true
        return
    end
    BRS_CRYSTAL_POPUP = self

    local key = self.crystalType
    local crystalName = BRS_CRYSTALS.GetName(key)
    local crystalCol = BRS_CRYSTALS.GetColor(key)
    local typeCfg = BRS_CRYSTALS.GetType(key)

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
        draw.SimpleText("X", "BRS_X_Unboxing_20", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.closeButton.DoClick = function()
        self:Remove()
    end

    self.header = TDLib("DPanel", self.sidePanel)
    self.header:Dock(TOP)
    self.header:SetTall(Scale(74))
    self.header:DockMargin(Scale(15), Scale(50), Scale(15), Scale(10))
    self.header.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
        draw.RoundedBoxEx(8, 0, 0, 4, h, crystalCol, true, false, true, false)

        local gem = Scale(46)
        BRS_CRYSTALS.DrawArt(key, Scale(12), h / 2 - gem / 2, gem, 255)

        draw.SimpleText("Apply " .. crystalName, "BRS_X_Unboxing_24", Scale(12) + gem + Scale(12), h / 2 - Scale(11), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local desc = "Gives a gun the " .. BRS_CRYSTALS.GetPrefix(key) .. " prefix. " .. (typeCfg and typeCfg.description or "")
        draw.SimpleText(desc, "BRS_X_Unboxing_14", Scale(12) + gem + Scale(12), h / 2 + Scale(13), Color(170, 170, 178), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local owned = (BRS_UNBOXING_INVENTORY or {})[crystalGlobalKey] or 0
        draw.SimpleText("Owned: " .. owned, "BRS_X_Unboxing_14", w - Scale(15), h / 2 - Scale(11), crystalCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(BRS_CRYSTALS.GetRarity(key), "BRS_X_Unboxing_14", w - Scale(15), h / 2 + Scale(13), crystalCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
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

    self:LoadWeapons()
end

function PANEL:LoadWeapons()
    self.grid:Clear()

    local inventory = BRS_UNBOXING_INVENTORY or {}
    local weapons = {}

    for globalKey, amount in pairs(inventory) do
        if amount < 1 then continue end
        if not string.StartWith(globalKey, "BC_") then continue end

        local configItem = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
        if not configItem or configItem.Type ~= "BoosterCard" then continue end

        local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(configItem.Rarity or "")
        table.insert(weapons, {rarityKey, globalKey, amount, configItem.Name})
    end

    table.SortByMember(weapons, 1, false)

    if #weapons == 0 then
        local empty = self.grid:Add("DPanel")
        empty:SetSize(self.sidePanel:GetWide() - Scale(60), Scale(120))
        empty.Paint = function(s, w, h)
            draw.SimpleText("You have no unboxed guns to apply this to.", "BRS_X_Unboxing_18", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        self.grid:SetTall(Scale(120))
        return
    end

    self.rowPitch = self.slotSize * 1.45 + self.spacing
    self.grid:SetTall((math.ceil(#weapons / self.slotsWide) * self.rowPitch) - self.spacing)

    self.pending = {}
    for i, wep in ipairs(weapons) do
        local slot = self.grid:Add("bricks_server_unboxingmenu_itemslot_x")
        slot:SetSize(self.slotSize, self.slotSize * 1.45)
        slot.Paint = function(s, w, h)
            draw.RoundedBox(4, 0, 0, w, h, placeholderCol)
        end
        table.insert(self.pending, { slot, wep[2], wep[3], wep[4], math.floor((i - 1) / self.slotsWide) * self.rowPitch })
    end
end

function PANEL:Think()
    local pending = self.pending
    if not pending or #pending == 0 or not IsValid(self.scrollPanel) then return end

    local scroll = self.scrollPanel.VBar:GetScroll()
    local viewTop = scroll - self.rowPitch
    local viewBottom = scroll + self.scrollPanel:GetTall() + self.rowPitch

    local budget = 2
    local i = 1
    while i <= #pending and budget > 0 do
        local e = pending[i]
        if e[5] >= viewTop and e[5] <= viewBottom then
            self:FillWeaponSlot(e[1], e[2], e[3], e[4])
            table.remove(pending, i)
            budget = budget - 1
        else
            i = i + 1
        end
    end

    if budget > 0 and #pending > 0 then
        local e = table.remove(pending, 1)
        self:FillWeaponSlot(e[1], e[2], e[3], e[4])
    end
end

function PANEL:FillWeaponSlot(slotBack, globalKey, amount, weaponName)
    if not IsValid(slotBack) then return end

    local pnl = self
    local key = self.crystalType
    local existing = BRS_CRYSTALS.GetForKey(globalKey)

    local actions = {}
    table.insert(actions, {"Apply " .. BRS_CRYSTALS.GetName(key), function()
        local count = (BRS_UNBOXING_INVENTORY or {})[pnl.crystalGlobalKey] or 0
        if count < 1 then
            BRICKS_SERVER.Func.CreateTopNotification("You don't have any of that crystal left.", 3, XeninUI.Theme.Red)
            return
        end

        local text = "Your " .. (weaponName or "gun") .. " will become the " .. BRS_CRYSTALS.DisplayName(weaponName or "gun", key) .. "."
        if existing then
            text = text .. " Its " .. BRS_CRYSTALS.GetName(existing) .. " will be destroyed."
        end

        XeninUI:SimpleQuery("Apply Crystal", text, "Apply", function()
            net.Start("BRS.Net.ApplyCrystal")
                net.WriteString(pnl.crystalGlobalKey)
                net.WriteString(globalKey)
            net.SendToServer()

            timer.Simple(0, function()
                if IsValid(pnl) then pnl:Remove() end
            end)
        end, "Cancel")
    end})

    slotBack.Paint = function() end
    slotBack:FillPanel(globalKey, amount, actions)

    if LocalPlayer():IsBoosterCardActive(globalKey) then
        slotBack:AddIndicator("equipped", Color(0, 255, 0))
    end
end

function PANEL:Paint(w, h)
end

function PANEL:OnRemove()
    if BRS_CRYSTAL_POPUP == self then BRS_CRYSTAL_POPUP = nil end
end

vgui.Register("bricks_server_unboxingmenu_crystal_popup_x", PANEL, "DPanel")

hook.Add("BRS.Hooks.InventoryDataUpdated", "BRS.CrystalPopup.RefreshWeapons", function()
    local p = BRS_CRYSTAL_POPUP
    if not IsValid(p) or not IsValid(p.grid) then return end
    p:LoadWeapons()
end)

