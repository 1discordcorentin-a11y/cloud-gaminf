-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_accadjust_x.lua
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local SAVE_FILE = "bricks_unboxing_acc_adjustments.json"

function PANEL:Init()
end

function PANEL:LoadAdjustments()
    local raw = file.Read(SAVE_FILE, "DATA") or "{}"
    return util.JSONToTable(raw) or {}
end

function PANEL:SaveAdjustments(data)
    file.Write(SAVE_FILE, util.TableToJSON(data, true))
end

function PANEL:DeleteAdjustment(globalKey)
    local all = self:LoadAdjustments()
    all[globalKey] = nil
    self:SaveAdjustments(all)
end

function PANEL:EncodeAdjustment(globalKey, adj)
    local parts = {}
    table.insert(parts, globalKey)
    table.insert(parts, tostring(math.Round(adj.px or 0, 2)))
    table.insert(parts, tostring(math.Round(adj.py or 0, 2)))
    table.insert(parts, tostring(math.Round(adj.pz or 0, 2)))
    table.insert(parts, tostring(math.Round(adj.ax or 0, 2)))
    table.insert(parts, tostring(math.Round(adj.ay or 0, 2)))
    table.insert(parts, tostring(math.Round(adj.az or 0, 2)))
    if adj.cr ~= nil then
        table.insert(parts, tostring(adj.cr))
        table.insert(parts, tostring(adj.cg))
        table.insert(parts, tostring(adj.cb))
    end
    return table.concat(parts, "|")
end

local function Channel(value)
    value = tonumber(value)
    if not value or value ~= value then return end
    return math.Clamp(math.Round(value), 0, 255)
end

function PANEL:DecodeAdjustment(code)
    local parts = string.Split(code, "|")
    if #parts < 7 then return nil, nil end
    local globalKey = parts[1]
    local adj = {
        px = tonumber(parts[2]) or 0,
        py = tonumber(parts[3]) or 0,
        pz = tonumber(parts[4]) or 0,
        ax = tonumber(parts[5]) or 0,
        ay = tonumber(parts[6]) or 0,
        az = tonumber(parts[7]) or 0,
        sx = 1,
        sy = 1,
        sz = 1
    }
    local r, g, b = Channel(parts[8]), Channel(parts[9]), Channel(parts[10])
    if r and g and b then
        adj.cr, adj.cg, adj.cb = r, g, b
    end
    return globalKey, adj
end

function PANEL:ImportAdjustment(code)
    local globalKey, adj = self:DecodeAdjustment(code)
    if not globalKey or not adj then
        return false, "Invalid import code"
    end
    local all = self:LoadAdjustments()
    all[globalKey] = adj
    self:SaveAdjustments(all)
    return true, globalKey
end

function PANEL:BroadcastForKey(globalKey, isReset)
    local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
    if not configItemTable or configItemTable.Type ~= "Accessory" then return end
    local accID = configItemTable.ReqInfo and configItemTable.ReqInfo[1]
    if not accID then return end
    local accData = SH_ACC:GetAccessory(accID)
    if not accData then return end
    if isReset then
        net.Start("SH_ACC_ADJUST_RESET")
            net.WriteString(accData.mdl)
        net.SendToServer()
    else
        LocalPlayer():SH_BroadcastAdjustment(accData.mdl)
    end
end

function PANEL:ApplyAdjustmentToPlayer(globalKey, adj)
    local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
    if not configItemTable then return end
    if configItemTable.Type ~= "Accessory" then return end
    local accID = configItemTable.ReqInfo and configItemTable.ReqInfo[1]
    if not accID then return end
    local accData = SH_ACC:GetAccessory(accID)
    if not accData then return end
    local mdl = accData.mdl
    LocalPlayer().SH_AccessoryAdjust = LocalPlayer().SH_AccessoryAdjust or {}
    if not adj or table.IsEmpty(adj) then
        LocalPlayer().SH_AccessoryAdjust[mdl] = nil
    else
        LocalPlayer().SH_AccessoryAdjust[mdl] = {
            px = adj.px or 0,
            py = adj.py or 0,
            pz = adj.pz or 0,
            ax = adj.ax or 0,
            ay = adj.ay or 0,
            az = adj.az or 0,
            sx = adj.sx or 1,
            sy = adj.sy or 1,
            sz = adj.sz or 1,
            cr = adj.cr,
            cg = adj.cg,
            cb = adj.cb,
            p = nil,
            a = nil,
            s = nil
        }
    end
end

function PANEL:FillPanel()
    self:Clear()
    local gridWide = self.panelWide
    self.slotsWide = math.max(1, math.floor(gridWide / BRICKS_SERVER.Func.ScreenScale(260)))
    self.spacing = Scale(10)
    self.slotSize = 0.78 * (gridWide - ((self.slotsWide - 1) * self.spacing)) / self.slotsWide
    local backButtonCol = Color(40, 40, 40, 200)
    self.topBar = TDLib("XeninUI.Panel", self)
    self.topBar:Dock(TOP)
    self.topBar:DockMargin(Scale(25), Scale(10), Scale(25), Scale(10))
    self.topBar:SetTall(Scale(50))
    self.topBar.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
        draw.SimpleText("My Accessory Adjustments", "BRS_X_Unboxing_20", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.importButton = TDLib("DButton", self.topBar)
    self.importButton:Dock(RIGHT)
    self.importButton:DockMargin(Scale(10), Scale(8), Scale(10), Scale(8))
    self.importButton:SetWide(Scale(100))
    self.importButton:SetText("")
    self.importButton.Alpha = 0
    self.importButton.Paint = function(s, w, h)
        s.Alpha = Lerp(FrameTime() * 15, s.Alpha, s:IsHovered() and 255 or 0)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Green, 150))
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Green, s.Alpha))
        draw.SimpleText("Import", "BRS_X_Unboxing_14", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.importButton.DoClick = function()
        self:ShowImportPopup()
    end
    self.scrollPanel = TDLib("bricks_server_scrollpanel_bar", self)
    self.scrollPanel:Dock(FILL)
    self.scrollPanel:DockMargin(Scale(25), Scale(10), Scale(25), Scale(25))
    self.grid = TDLib("DIconLayout", self.scrollPanel)
    self.grid:Dock(TOP)
    self.grid:SetSpaceY(self.spacing)
    self.grid:SetSpaceX(self.spacing)
    self:FillAdjustments()
    hook.Add("BRS.Hooks.FillUnboxingInventory", self, function()
        if IsValid(self) then
            self:FillAdjustments()
        end
    end)
end

function PANEL:FillAdjustments()
    self.grid:Clear()
    local adjustments = self:LoadAdjustments()
    local sortedItems = {}
    for globalKey, adj in pairs(adjustments) do
        local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
        if configItemTable then
            local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo(configItemTable.Rarity or "")
            table.insert(sortedItems, {rarityKey, globalKey, adj, configItemTable})
        end
    end
    table.SortByMember(sortedItems, 1, false)
    if #sortedItems == 0 then
        local emptyPanel = TDLib("DPanel", self.grid)
        emptyPanel:SetSize(self.panelWide - Scale(60), Scale(200))
        emptyPanel.Paint = function(s, w, h)
            draw.SimpleText("No accessory adjustments saved yet", "BRS_X_Unboxing_20", w / 2, h / 2 - Scale(15), Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Edit an accessory from your inventory to create adjustments", "BRS_X_Unboxing_14", w / 2, h / 2 + Scale(15), Color(100, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end
    self.grid:SetTall((math.ceil(#sortedItems / self.slotsWide) * (self.slotSize * 1.45 + self.spacing)) - self.spacing)
    for _, item in ipairs(sortedItems) do
        local globalKey = item[2]
        local adj = item[3]
        local configItemTable = item[4]
        self:AddAdjustmentSlot(globalKey, adj, configItemTable)
    end
end

function PANEL:AddAdjustmentSlot(globalKey, adj, configItemTable)
    local slotBack = self.grid:Add("bricks_server_unboxingmenu_itemslot_x")
    slotBack:SetSize(self.slotSize, self.slotSize * 1.45)
    local actions = {
        {"Edit", function()
            self:OpenEditor(globalKey, configItemTable)
        end},
        {"Export", function()
            local code = self:EncodeAdjustment(globalKey, adj)
            SetClipboardText(code)
            BRICKS_SERVER.Func.CreateTopNotification("Export code copied to clipboard!", 3, XeninUI.Theme.Green)
        end},
        {"Apply Now", function()
            self:ApplyAdjustmentToPlayer(globalKey, adj)
            self:BroadcastForKey(globalKey)
            BRICKS_SERVER.Func.CreateTopNotification("Adjustment applied!", 2, XeninUI.Theme.Accent)
        end},
        {"Delete", function()
            XeninUI:SimpleQuery("Delete Adjustment", "Are you sure you want to delete this adjustment for " .. configItemTable.Name .. "?", "Delete", function()
                self:DeleteAdjustment(globalKey)
                self:ApplyAdjustmentToPlayer(globalKey, nil)
                self:BroadcastForKey(globalKey, true)
                BRICKS_SERVER.Func.CreateTopNotification("Adjustment deleted!", 2, XeninUI.Theme.Red)
                self:FillAdjustments()
            end, "Cancel")
        end}
    }
    slotBack:FillPanel(globalKey, 1, actions)
    slotBack:AddTopInfo("Adjusted", Color(100, 200, 255, 150), color_white)
    local hasOwned = LocalPlayer():GetUnboxingInventory()[globalKey]
    if hasOwned then
        slotBack:AddTopInfo("Owned", Color(0, 255, 0, 100), color_white)
    end
end

function PANEL:OpenEditor(globalKey, configItemTable)
    local parent = self:GetParent()
    local popoutPanel = vgui.Create("bricks_server_unboxingmenu_accadjust_editor_popup_x", parent)
    popoutPanel:SetPos(0, 0)
    popoutPanel:SetSize(self.panelWide, parent:GetTall())
    popoutPanel:CreatePopout()
    popoutPanel:FillPanel(globalKey, configItemTable)
    popoutPanel.popoutPanel.OnRemove = function()
        popoutPanel:Remove()
        if IsValid(self) then
            self:FillAdjustments()
        end
    end
end

function PANEL:ShowImportPopup()
    local parent = self:GetParent()
    local popupBack = TDLib("DPanel", parent)
    popupBack:SetPos(0, 0)
    popupBack:SetSize(parent:GetWide(), parent:GetTall())
    popupBack.Paint = function(s, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0, 200))
    end
    local popupW, popupH = Scale(500), Scale(200)
    local popup = TDLib("XeninUI.Panel", popupBack)
    popup:SetSize(popupW, popupH)
    popup:SetPos((popupBack:GetWide() - popupW) / 2, (popupBack:GetTall() - popupH) / 2)
    popup.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    local titleBar = TDLib("DPanel", popup)
    titleBar:Dock(TOP)
    titleBar:SetTall(Scale(40))
    titleBar.Paint = function(s, w, h)
        draw.RoundedBoxEx(8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1), true, true, false, false)
        draw.SimpleText("Import Adjustment", "BRS_X_Unboxing_18", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    local contentPanel = TDLib("XeninUI.Panel", popup)
    contentPanel:Dock(FILL)
    contentPanel:DockMargin(Scale(20), Scale(20), Scale(20), Scale(20))
    local textEntry = TDLib("XeninUI.TextEntry", contentPanel)
    textEntry:Dock(TOP)
    textEntry:SetTall(Scale(40))
    textEntry:SetPlaceholder("Paste import code here...")
    textEntry:SetFont("BRS_X_Unboxing_14")
    textEntry:SetTextColor(color_white)
    local buttonPanel = TDLib("XeninUI.Panel", contentPanel)
    buttonPanel:Dock(BOTTOM)
    buttonPanel:SetTall(Scale(40))
    buttonPanel:DockMargin(0, Scale(10), 0, 0)
    local importBtn = TDLib("DButton", buttonPanel)
    importBtn:Dock(LEFT)
    importBtn:SetWide(popupW / 2 - Scale(30))
    importBtn:SetText("")
    importBtn.Alpha = 0
    importBtn.Paint = function(s, w, h)
        s.Alpha = Lerp(FrameTime() * 20, s.Alpha, s:IsHovered() and 255 or 0)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Green, 150))
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Green, s.Alpha))
        draw.SimpleText("Import", "BRS_X_Unboxing_16", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    importBtn.DoClick = function()
        local code = textEntry:GetText()
        if code == "" then
            BRICKS_SERVER.Func.CreateTopNotification("Please enter an import code!", 3, XeninUI.Theme.Red)
            return
        end
        local success, result = self:ImportAdjustment(code)
        if success then
            local all = self:LoadAdjustments()
            self:ApplyAdjustmentToPlayer(result, all[result])
            self:BroadcastForKey(result)
            BRICKS_SERVER.Func.CreateTopNotification("Adjustment imported successfully!", 3, XeninUI.Theme.Green)
            popupBack:Remove()
            self:FillAdjustments()
        else
            BRICKS_SERVER.Func.CreateTopNotification(result or "Import failed!", 3, XeninUI.Theme.Red)
        end
    end
    local cancelBtn = TDLib("DButton", buttonPanel)
    cancelBtn:Dock(RIGHT)
    cancelBtn:SetWide(popupW / 2 - Scale(30))
    cancelBtn:SetText("")
    cancelBtn.Alpha = 0
    cancelBtn.Paint = function(s, w, h)
        s.Alpha = Lerp(FrameTime() * 20, s.Alpha, s:IsHovered() and 255 or 0)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(5))
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(BRICKS_SERVER.Func.GetTheme(4), s.Alpha))
        draw.SimpleText("Cancel", "BRS_X_Unboxing_16", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    cancelBtn.DoClick = function()
        popupBack:Remove()
    end
end

function PANEL:OnSizeChanged(w, h)
    if not IsValid(self.grid) then return end
    self.relayoutAt = SysTime() + 0.15
end

function PANEL:Think()
    if not self.relayoutAt or SysTime() < self.relayoutAt then return end
    self.relayoutAt = nil

    local gridWide = self:GetWide()
    if gridWide <= 0 then return end

    local slotsWide = math.max(1, math.floor(gridWide / BRICKS_SERVER.Func.ScreenScale(260)))
    local slotSize = 0.78 * (gridWide - ((slotsWide - 1) * self.spacing)) / slotsWide
    if slotsWide == self.slotsWide and math.abs(slotSize - self.slotSize) < 0.5 then return end

    self.panelWide, self.slotsWide, self.slotSize = gridWide, slotsWide, slotSize
    self:FillAdjustments()
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_accadjust_x", PANEL, "DPanel")

