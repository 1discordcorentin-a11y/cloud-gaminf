-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_storage_popup_x.lua
local LocalPlayer = LocalPlayer
local IsValid = IsValid

local STORAGE_CAPACITY = 1000
local MAX_BATCH = 200

BRS_STORAGE = BRS_STORAGE or {}
BRS_STORAGE.Names = BRS_STORAGE.Names or {}
BRS_STORAGE.Counts = BRS_STORAGE.Counts or {}
BRS_STORAGE.Values = BRS_STORAGE.Values or {}
BRS_STORAGE.Pending = BRS_STORAGE.Pending or {}
BRS_STORAGE.UnitData = BRS_STORAGE.UnitData or {}
BRS_STORAGE.LastDataRequest = BRS_STORAGE.LastDataRequest or {}
BRS_STORAGE.RequestSerial = BRS_STORAGE.RequestSerial or 0
BRS_STORAGE.UXVersion = 2026120301

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Accent = Color(158, 53, 210),
    Red = Color(230, 58, 64),
    Panel = Color(41, 41, 41),
    Row = Color(49, 49, 49),
    Well = Color(30, 30, 30),
    Track = Color(255, 255, 255, 20),
    Grip = Color(70, 70, 70),
    GripDown = Color(90, 90, 90),
}

local function S(n) return math.Round(n * ScrH() / 1080) end
local function F(n) return "JobCreator:" .. math.Clamp(math.Round(n * ScrH() / 1080), 12, 100) end

local function Inventory()
    local ply = LocalPlayer()
    return IsValid(ply) and ply:GetUnboxingInventory() or {}
end

local function Notify(message, success)
    BRICKS_SERVER.Func.CreateTopNotification(message, 4, success and BRICKS_SERVER.DEVCONFIG.BaseThemes.Green or BRICKS_SERVER.DEVCONFIG.BaseThemes.Red)
end

local function PopupFor(unitKey)
    local popup = BRS_STORAGE.OpenPopup
    if IsValid(popup) and popup.key == unitKey then return popup end
end

local function PopupStatus(unitKey, message, failed)
    local popup = PopupFor(unitKey)
    if popup then
        popup.statusText = message
        popup.statusFailed = failed or false
    end
end

local function MutationPending()
    return BRS_STORAGE.MutationRequest and BRS_STORAGE.Pending[BRS_STORAGE.MutationRequest] ~= nil
end

local function FinishRequest(request)
    if not request.ack or (request.ok and not request.data) then return end
    BRS_STORAGE.Pending[request.id] = nil
    timer.Remove("BRS.Storage.Request." .. request.id)
    if BRS_STORAGE.MutationRequest == request.id then BRS_STORAGE.MutationRequest = nil end
    local popup = PopupFor(request.unit)
    if popup and (popup.loadingRequest == request.id or (request.action ~= "open" and not popup.loadingRequest)) then
        if popup.loadingRequest == request.id then popup.loadingRequest = nil end
        popup.loading = false
        PopupStatus(request.unit, (request.ok and request.action == "open") and "" or request.message, not request.ok)
    end
    if not request.ok or (request.action ~= "open" and not popup) then Notify(request.message, request.ok) end
    if request.ok and request.onSent then pcall(request.onSent) end
end

local function BeginRequest(action, unitKey, onSent)
    if action ~= "open" and MutationPending() then
        Notify("Please wait for your current storage transfer to finish.", false)
        return nil
    end
    BRS_STORAGE.RequestSerial = BRS_STORAGE.RequestSerial % 4294967295 + 1
    local id = BRS_STORAGE.RequestSerial
    local request = { id = id, action = action, unit = unitKey, onSent = onSent }
    BRS_STORAGE.Pending[id] = request
    if action ~= "open" then BRS_STORAGE.MutationRequest = id end
    local labels = { open = "Loading storage...", deposit = "Storing items...", mass = "Storing selected items...", withdraw = "Taking items out...", withdrawmass = "Taking items out...", rename = "Renaming storage..." }
    PopupStatus(unitKey, labels[action] or "Working...", false)
    timer.Create("BRS.Storage.Request." .. id, 10, 1, function()
        if BRS_STORAGE.Pending[id] ~= request then return end
        BRS_STORAGE.Pending[id] = nil
        if BRS_STORAGE.MutationRequest == id then BRS_STORAGE.MutationRequest = nil end
        local message = request.ack and request.ok and "Transfer confirmed, but storage is still refreshing. Refresh to see the latest contents."
            or "Storage has not replied yet. Refresh to check the latest contents before trying again."
        local popup = PopupFor(unitKey)
        if popup and (popup.loadingRequest == id or (action ~= "open" and not popup.loadingRequest)) then
            if popup.loadingRequest == id then popup.loadingRequest = nil end
            popup.loading = false
            PopupStatus(unitKey, message, true)
        end
        Notify(message, false)
    end)
    return request
end

local function ValidAmount(value, available)
    local amount = tonumber(value)
    return amount and amount == amount and amount ~= math.huge and amount >= 1 and amount == math.floor(amount)
        and amount <= math.min(65535, available) and amount or nil
end

local function RequestUnit(unitKey)
    local request = BeginRequest("open", unitKey)
    local popup = PopupFor(unitKey)
    if popup then
        popup.loading = true
        popup.loadingRequest = request.id
    end
    net.Start("BRS.Net.StorageOpen")
        net.WriteString(unitKey)
        net.WriteUInt(request.id, 32)
    net.SendToServer()
end

local function RequestValues(unitKey)
    local entry = BRS_STORAGE.Values[unitKey]
    if entry and CurTime() - entry.time < 60 then return end
    BRS_STORAGE.Values[unitKey] = { time = CurTime(), values = entry and entry.values or {} }
    net.Start("BRS.Net.StorageValues")
        net.WriteString(unitKey)
    net.SendToServer()
end

local function CountContents(contents)
    local total = 0
    if istable(contents) then
        for _, amount in pairs(contents) do
            total = total + (tonumber(amount) or 0)
        end
    end
    return total
end

function BRS_STORAGE.IsStorable(itemKey)
    if not isstring(itemKey) then return false end
    if itemKey == "NAMETAG" then return false end
    if string.sub(itemKey, 1, 8) == "STORAGE_" then return false end
    if string.sub(itemKey, 1, 7) == "RENTED_" then return false end
    if not BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(itemKey) then return false end
    return true
end

local function RememberUnit(unitKey)
    BRS_STORAGE.LastUnit = unitKey
    cookie.Set("brs_storage_last", unitKey)
end

local function OwnedUnits()
    if BRS_STORAGE.LastUnit == nil then BRS_STORAGE.LastUnit = cookie.GetString("brs_storage_last", "") end
    local units = {}
    for key, amount in pairs(Inventory()) do
        if (tonumber(amount) or 0) > 0 and string.sub(key, 1, 8) == "STORAGE_" then
            local data = BRS_STORAGE.UnitData[key]
            local used = tonumber(BRS_STORAGE.Counts[key]) or (data and CountContents(data.contents))
            units[#units + 1] = { key = key, name = BRS_STORAGE.Names[key] or "Storage Unit", used = used, capacity = data and tonumber(data.capacity) or STORAGE_CAPACITY }
        end
    end
    local last = BRS_STORAGE.LastUnit
    table.sort(units, function(a, b)
        if (a.key == last) ~= (b.key == last) then return a.key == last end
        if a.name ~= b.name then return a.name < b.name end
        return a.key < b.key
    end)
    return units
end

local function UnitFree(unit)
    return unit.used and (unit.capacity - unit.used) or nil
end

local function PickUnit(units, x, y, onPick)
    if #units == 0 then
        Notify("You do not own any storage units. Buy one from the scrap store.", false)
        return
    end
    local function choose(unit)
        local free = UnitFree(unit)
        if free and free <= 0 then Notify(unit.name .. " is full.", false) return end
        onPick(unit)
    end
    if #units == 1 then choose(units[1]) return end
    local dropdown = XeninUI:DropdownPopup(x, y)
    for _, unit in ipairs(units) do
        local free = UnitFree(unit)
        local label = unit.used and (unit.name .. "   " .. string.Comma(unit.used) .. " / " .. string.Comma(unit.capacity)) or unit.name
        dropdown:AddChoice(label, function() choose(unit) end, (free and free <= 0) and C.Faint or color_white, C.Accent)
    end
end

local function AmountMenu(x, y, max, verb, title, onPick)
    if max <= 1 then onPick(1) return end
    local function ask()
        BRICKS_SERVER.Func.StringRequest(title, "How many? Up to " .. string.Comma(max) .. ".", tostring(max), function(text)
            local n = ValidAmount(text, max)
            if not n then Notify("Enter a whole number from 1 to " .. max .. ".", false) return end
            onPick(n)
        end, function() end, verb, "Cancel", true)
    end
    local dropdown = XeninUI:DropdownPopup(x, y)
    dropdown:AddChoice(verb .. " 1", function() onPick(1) end, color_white, C.Accent)
    dropdown:AddChoice(verb .. " all (" .. string.Comma(max) .. ")", function() onPick(max) end, color_white, C.Accent)
    dropdown:AddChoice("Choose amount", ask, color_white, C.Accent)
end

local function SendDeposit(unitKey, globalKey, amount)
    if not ValidAmount(amount, tonumber(Inventory()[globalKey]) or 0) then
        Notify("Enter a whole number within the amount you currently own.", false)
        return
    end
    local request = BeginRequest("deposit", unitKey)
    if not request then return end
    RememberUnit(unitKey)
    net.Start("BRS.Net.StorageDeposit")
        net.WriteString(unitKey)
        net.WriteString(globalKey)
        net.WriteUInt(amount, 16)
        net.WriteUInt(request.id, 32)
    net.SendToServer()
end

local function DepositToUnit(unit, globalKey, x, y)
    if MutationPending() then Notify("Please wait for your current storage transfer to finish.", false) return end
    local have = tonumber(Inventory()[globalKey]) or 0
    if have < 1 then Notify("This item is no longer in your inventory.", false) return end
    local free = UnitFree(unit)
    local max = math.min(have, free or have, 65535)
    AmountMenu(x, y, max, "Send", "Send to " .. unit.name, function(n)
        SendDeposit(unit.key, globalKey, n)
    end)
end

local function SendMassDeposit(unitKey, keys, fullStacks, onSent)
    local current, amounts, available = {}, {}, Inventory()
    for _, key in ipairs(keys) do
        local have = tonumber(available[key]) or 0
        if BRS_STORAGE.IsStorable(key) and have > 0 and #current < 100 then
            current[#current + 1] = key
            amounts[#current] = fullStacks and math.min(have, 65535) or 1
        end
    end
    if #current == 0 then Notify("None of the selected items are still available to store.", false) return end
    local request = BeginRequest("mass", unitKey, onSent)
    if not request then return end
    RememberUnit(unitKey)
    net.Start("BRS.Net.StorageDepositMass")
        net.WriteString(unitKey)
        net.WriteUInt(#current, 8)
        for i = 1, #current do
            net.WriteString(current[i])
        end
        net.WriteUInt(request.id, 32)
        for i = 1, #current do
            net.WriteUInt(amounts[i], 16)
        end
    net.SendToServer()
end

function BRS_STORAGE.OpenMassSendPicker(keys, onSent)
    local storable = {}
    for _, k in ipairs(keys or {}) do
        if BRS_STORAGE.IsStorable(k) then storable[#storable + 1] = k end
    end
    if #storable == 0 then
        Notify("None of the selected items can be stored.", false)
        return
    end

    local x, y = gui.MousePos()
    PickUnit(OwnedUnits(), x, y, function(unit)
        local inv, total, stacks = Inventory(), 0, 0
        for _, k in ipairs(storable) do
            local have = tonumber(inv[k]) or 0
            if have > 0 then total, stacks = total + have, stacks + 1 end
        end
        if total <= stacks then SendMassDeposit(unit.key, storable, false, onSent) return end
        local dropdown = XeninUI:DropdownPopup(x, y)
        dropdown:AddChoice("Store full stacks (" .. string.Comma(total) .. ")", function() SendMassDeposit(unit.key, storable, true, onSent) end, color_white, C.Accent)
        dropdown:AddChoice("Store one of each (" .. string.Comma(stacks) .. ")", function() SendMassDeposit(unit.key, storable, false, onSent) end, color_white, C.Accent)
    end)
end

function BRS_STORAGE.OpenSendPicker(globalKey)
    if not BRS_STORAGE.IsStorable(globalKey) then return end
    local x, y = gui.MousePos()
    PickUnit(OwnedUnits(), x, y, function(unit)
        DepositToUnit(unit, globalKey, x, y)
    end)
end

local GROUPS = {
    { id = "all", title = "All items" },
    { id = "weapons", title = "Weapons", types = { BoosterCard = true, PermWeapon = true, SpecialPermWeapon = true, Weapon = true } },
    { id = "knives", title = "Knives", types = { StatKnife = true } },
    { id = "skins", title = "Skins", types = { EasySkin = true } },
    { id = "pets", title = "Pets", types = { Pet = true, GrowthPet = true } },
    { id = "accessories", title = "Accessories", types = { Accessory = true } },
    { id = "charms", title = "Charms", types = { Charm = true } },
    { id = "crystals", title = "Crystals", types = { Crystal = true } },
    { id = "spraycans", title = "Spray Cans", types = { SprayCan = true } },
    { id = "cases", title = "Cases" },
    { id = "other", title = "Other" },
}
local GROUP_INDEX = {}
for index, group in ipairs(GROUPS) do GROUP_INDEX[group.id] = index end

local SORTS = {
    { id = "rarity", title = "Highest rarity" },
    { id = "rarity_low", title = "Lowest rarity" },
    { id = "value", title = "Highest value" },
    { id = "name", title = "Name" },
    { id = "type", title = "Type" },
    { id = "recent", title = "Recently added" },
    { id = "amount", title = "Largest stacks" },
}
local SORT_TITLE = {}
for _, sort in ipairs(SORTS) do SORT_TITLE[sort.id] = sort.title end

local function GroupOf(configItemTable)
    if configItemTable.Items then return "cases" end
    for _, group in ipairs(GROUPS) do
        if group.types and group.types[configItemTable.Type or ""] then return group.id end
    end
    return "other"
end

local rarityRanks = {}
local function RarityRank(rarity)
    rarity = rarity or ""
    local rank = rarityRanks[rarity]
    if not rank then
        local _, key = BRICKS_SERVER.Func.GetRarityInfo(rarity)
        rank = rarity == "Antique" and 0 or (tonumber(key) or 0)
        rarityRanks[rarity] = rank
    end
    return rank
end

local function FitText(text, font, width)
    surface.SetFont(font)
    if surface.GetTextSize(text) <= width then return text end
    while #text > 0 and surface.GetTextSize(text .. "...") > width do
        text = string.sub(text, 1, -2)
    end
    return text .. "..."
end

local function PillPaint(s, w, h)
    local enabled = s:IsEnabled()
    local accent = s.storageAccent and s.storageAccent() or false
    s.storageHover = Lerp(math.min(FrameTime() * 12, 1), s.storageHover or 0, (enabled and s:IsHovered()) and 1 or 0)
    draw.RoundedBox(S(4), 0, 0, w, h, accent and C.Accent or C.Row)
    if s.storageHover > 0.02 then draw.RoundedBox(S(4), 0, 0, w, h, Color(255, 255, 255, math.Round(10 * s.storageHover))) end
    local text = isfunction(s.storageLabel) and s.storageLabel() or s.storageLabel
    draw.SimpleText(FitText(text, F(15), w - S(12)), F(15), w / 2, h / 2, (not enabled and C.Faint) or (accent and C.Text) or C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function Pill(parent, dock, wide, label, onClick, accent)
    local button = vgui.Create("DButton", parent)
    button:Dock(dock)
    button:DockMargin(dock == RIGHT and S(8) or 0, 0, dock == LEFT and S(8) or 0, 0)
    button:SetWide(wide)
    button:SetText("")
    button.storageLabel = label
    button.storageAccent = accent
    button.Paint = PillPaint
    button.DoClick = onClick
    return button
end

local PANEL = {}

function PANEL:Init()
    self.storageUXVersion = BRS_STORAGE.UXVersion
    self.key = nil
    self.unitName = "Storage Unit"
    self.contents = {}
    self.instanceData = {}
    self.added = {}
    self.capacity = STORAGE_CAPACITY
    self.used = 0
    self.loaded = false
    self.statusText = "Loading storage..."
    self.list = {}
    self.info = {}
    self.cells = {}
    self.cellCount = 0
    self.selected = {}
    self.selectedCount = 0
    self.selectMode = false
    self.searchText = ""
    self.groupFilter = "all"
    self.groupCounts = {}
    self.sortMode = cookie.GetString("brs_storage_sort", "rarity")
    if not SORT_TITLE[self.sortMode] then self.sortMode = "rarity" end
end

function PANEL:FillPanel(globalKey)
    self.key = globalKey
    self.unitName = BRS_STORAGE.Names[globalKey] or "Storage Unit"
end

function PANEL:Busy()
    return (MutationPending() or self.loading) and true or false
end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()
    self.popoutWide = math.min(math.Clamp(self.panelWide * 0.6, S(640), S(980)), self.panelWide - S(20))
    self.popoutTall = self.panelTall * 0.9

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Panel)
    end
    self.popoutPanel.OnRemove = function()
        if BRS_STORAGE.OpenPopup == self then BRS_STORAGE.OpenPopup = nil end
        self:Remove()
    end

    BRS_STORAGE.OpenPopup = self

    local pad = S(16)
    self.mainPanel = vgui.Create("DPanel", self.popoutPanel)
    self.mainPanel:Dock(FILL)
    self.mainPanel:DockPadding(pad, pad, pad, pad)
    self.mainPanel.Paint = function() end

    self.header = vgui.Create("DPanel", self.mainPanel)
    self.header:Dock(TOP)
    self.header:SetTall(S(54))
    self.header.Paint = function(s, w, h) self:PaintHeader(w, h) end

    self.renameButton = Pill(self.header, RIGHT, S(96), "Rename", function() self:Rename() end)
    self.renameButton:DockMargin(S(8), S(11), 0, S(11))

    self.toolbar = vgui.Create("DPanel", self.mainPanel)
    self.toolbar:Dock(TOP)
    self.toolbar:DockMargin(0, S(10), 0, 0)
    self.toolbar:SetTall(S(36))
    self.toolbar.Paint = function() end

    self.selectButton = Pill(self.toolbar, RIGHT, S(92), function() return self.selectMode and "Cancel" or "Select" end, function() self:SetSelectMode(not self.selectMode) end, function() return self.selectMode end)
    self.sortButton = Pill(self.toolbar, RIGHT, S(150), function() return SORT_TITLE[self.sortMode] or "Sort" end, function(s) self:OpenSortMenu(s) end)
    self.groupButton = Pill(self.toolbar, RIGHT, S(140), function()
        local index = GROUP_INDEX[self.groupFilter]
        return index and GROUPS[index].title or "All items"
    end, function(s) self:OpenGroupMenu(s) end, function() return self.groupFilter ~= "all" end)

    self.search = vgui.Create("XeninUI.TextEntry", self.toolbar)
    self.search:Dock(FILL)
    self.search:SetBackgroundColor(C.Row)
    self.search:SetRounded(S(4))
    self.search:SetPlaceholder("Search")
    self.search:SetFont(F(16))
    self.search:SetUpdateOnType(true)
    self.search.OnValueChange = function(_, text)
        if not IsValid(self) then return end
        self.searchText = text or ""
        self:BuildList(true)
    end

    self.footer = vgui.Create("DPanel", self.mainPanel)
    self.footer:Dock(BOTTOM)
    self.footer:DockMargin(0, S(10), 0, 0)
    self.footer:SetTall(S(36))
    self.footer.Paint = function(s, w, h) self:PaintFooter(w, h) end

    self.closeButton = Pill(self.footer, RIGHT, S(96), "Close", function()
        if IsValid(self.popoutPanel) then self.popoutPanel.ClosePopout() end
    end)
    self.refreshButton = Pill(self.footer, RIGHT, S(96), "Refresh", function()
        if self:Busy() then return end
        RequestUnit(self.key)
    end)
    self.takeButton = Pill(self.footer, RIGHT, S(170), function()
        return "Take out " .. string.Comma(self:SelectedItems())
    end, function() self:TakeSelected() end, function() return self.selectedCount > 0 end)
    self.clearButton = Pill(self.footer, RIGHT, S(96), function()
        return self.selectedCount > 0 and "Clear" or "Select all"
    end, function()
        if self.selectedCount > 0 then self:ClearSelection() else self:SelectAll() end
    end)

    self.well = vgui.Create("DPanel", self.mainPanel)
    self.well:Dock(FILL)
    self.well:DockMargin(0, S(10), 0, 0)
    self.well:DockPadding(S(10), S(10), S(6), S(10))
    self.well.Paint = function(s, w, h) draw.RoundedBox(S(4), 0, 0, w, h, C.Well) end
    self.well.OnVScroll = function() self:PlaceSlots() end
    self.well.OnMouseWheeled = function(_, delta) return self.vbar:OnMouseWheeled(delta) end

    self.vbar = vgui.Create("bricks_server_dvscrollbar", self.well)
    self.vbar:Dock(RIGHT)
    self.vbar:DockMargin(S(6), 0, 0, 0)
    self.vbar:SetWide(S(6))
    self.vbar.backColor = C.Well
    self.vbar.barColor = C.Grip
    self.vbar.barDownColor = C.GripDown

    self.view = vgui.Create("DPanel", self.well)
    self.view:Dock(FILL)
    self.view.Paint = function(s, w, h) self:PaintView(w, h) end
    self.view.PerformLayout = function() self:LayoutGrid() end
    self.view.OnMouseWheeled = function(_, delta) return self.vbar:OnMouseWheeled(delta) end

    self.busyButtons = { self.renameButton, self.refreshButton, self.takeButton }
    self:SetSelectMode(false)

    if BRS_STORAGE.UnitData[self.key] then self:RefreshContents(BRS_STORAGE.UnitData[self.key]) end
    RequestUnit(self.key or "")
    if self.sortMode == "value" then RequestValues(self.key or "") end
end

function PANEL:PaintHeader(w, h)
    local textW = w - S(104)
    draw.SimpleText(FitText(self.unitName or "Storage Unit", F(22), textW), F(22), 0, S(2), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    local used = self.loaded and self.used or tonumber(BRS_STORAGE.Counts[self.key or ""])
    if not used then return end
    local capacity = self.capacity or STORAGE_CAPACITY
    local full = used >= capacity
    local y = h - S(12)
    surface.SetFont(F(14))
    local labelW = surface.GetTextSize("Stored")
    draw.SimpleText("Stored", F(14), 0, y, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    local barX, barW, barH = labelW + S(10), S(140), S(6)
    draw.RoundedBox(barH / 2, barX, y - barH / 2, barW, barH, C.Track)
    local frac = math.Clamp(used / math.max(capacity, 1), 0, 1)
    if frac > 0 then draw.RoundedBox(barH / 2, barX, y - barH / 2, math.max(barH, barW * frac), barH, full and C.Red or C.Accent) end
    draw.SimpleText(string.Comma(used) .. " / " .. string.Comma(capacity), F(14), barX + barW + S(10), y, full and C.Red or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function PANEL:PaintFooter(w, h)
    local buttonsW = 0
    for _, button in ipairs(self.footer:GetChildren()) do
        if button:IsVisible() then buttonsW = buttonsW + button:GetWide() + S(8) end
    end
    local text, color
    if self.selectMode then
        text = self.selectedCount > 0 and (string.Comma(self.selectedCount) .. " selected") or "Pick items to take out"
        color = C.Body
    else
        text = self.statusText or ""
        color = self.statusFailed and C.Red or C.Muted
    end
    if text == "" then return end
    draw.SimpleText(FitText(text, F(14), w - buttonsW - S(8)), F(14), 0, h / 2, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function PANEL:PaintView(w, h)
    if #self.list > 0 then return end
    if not self.loaded then
        local expected = tonumber(BRS_STORAGE.Counts[self.key or ""])
        if self.loading and self.cols and expected ~= 0 then
            local tiles = math.min(expected or self.cols * 2, self.cols * math.ceil(h / self.pitch))
            for i = 0, tiles - 1 do
                draw.RoundedBox(S(4), (i % self.cols) * (self.slotW + self.gap), math.floor(i / self.cols) * self.pitch, self.slotW, self.slotH, C.Row)
            end
            return
        end
        self:PaintMessage(w, h, self.loading and "Loading storage..." or "Storage could not be loaded.", not self.loading and "Use Refresh to try again." or nil)
        return
    end
    if self.used <= 0 then
        self:PaintMessage(w, h, "This storage unit is empty.", "Send items here from your inventory.")
    else
        self:PaintMessage(w, h, "No items match.", nil)
    end
end

function PANEL:PaintMessage(w, h, heading, sub)
    local y = h / 2
    if sub then
        draw.SimpleText(heading, F(18), w / 2, y - S(2), C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(sub, F(14), w / 2, y + S(2), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    else
        draw.SimpleText(heading, F(18), w / 2, y, C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:Think()
    local busy = self:Busy()
    if busy ~= self.storageBusy then
        self.storageBusy = busy
        for _, button in ipairs(self.busyButtons or {}) do
            if IsValid(button) then button:SetEnabled(not busy) end
        end
    end
end

function PANEL:Rename()
    if self:Busy() then return end
    BRICKS_SERVER.Func.StringRequest("Rename Storage Unit", "Enter a new name for this storage unit.", self.unitName or "Storage Unit", function(text)
        if not IsValid(self) then return end
        local request = BeginRequest("rename", self.key)
        if not request then return end
        net.Start("BRS.Net.StorageRename")
            net.WriteString(self.key or "")
            net.WriteString(string.sub(text or "", 1, 32))
            net.WriteUInt(request.id, 32)
        net.SendToServer()
    end, function() end, "Rename", "Cancel", false, 32)
end

function PANEL:OpenSortMenu(button)
    local x, y = button:LocalToScreen(0, button:GetTall())
    local dropdown = XeninUI:DropdownPopup(x - 12, y - 12)
    for _, sort in ipairs(SORTS) do
        dropdown:AddChoice(sort.title, function()
            if not IsValid(self) then return end
            self.sortMode = sort.id
            cookie.Set("brs_storage_sort", sort.id)
            if sort.id == "value" then RequestValues(self.key or "") end
            self:BuildList(true)
        end, self.sortMode == sort.id and C.Text or C.Body, C.Accent)
    end
end

function PANEL:OpenGroupMenu(button)
    local x, y = button:LocalToScreen(0, button:GetTall())
    local dropdown = XeninUI:DropdownPopup(x - 12, y - 12)
    for _, group in ipairs(GROUPS) do
        local count = group.id == "all" and (self.totalStacks or 0) or (self.groupCounts[group.id] or 0)
        if group.id == "all" or count > 0 then
            dropdown:AddChoice(group.title .. " (" .. string.Comma(count) .. ")", function()
                if not IsValid(self) then return end
                self.groupFilter = group.id
                self:BuildList(true)
            end, self.groupFilter == group.id and C.Text or C.Body, C.Accent)
        end
    end
end

function PANEL:ItemInfo(key)
    local info = self.info[key]
    if info then return info end
    local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(key)
    if not configItemTable then return nil end
    local name = configItemTable.Name or key
    local inst = self.instanceData[key]
    local nametag = istable(inst) and isstring(inst.Nametag) and inst.Nametag or ""
    info = {
        name = string.lower(name),
        search = string.lower(name .. " " .. (configItemTable.Rarity or "") .. " " .. nametag),
        rarity = RarityRank(configItemTable.Rarity),
        group = GroupOf(configItemTable),
    }
    self.info[key] = info
    return info
end

function PANEL:SortList(list)
    local info, contents, added, mode = self.info, self.contents, self.added, self.sortMode
    local values = (BRS_STORAGE.Values[self.key or ""] or {}).values or {}
    local function byName(a, b)
        local ia, ib = info[a], info[b]
        if ia.name ~= ib.name then return ia.name < ib.name end
        return a < b
    end
    local function byRarity(a, b)
        local ra, rb = info[a].rarity, info[b].rarity
        if ra ~= rb then return ra > rb end
        return byName(a, b)
    end
    local compare = byRarity
    if mode == "rarity_low" then
        compare = function(a, b)
            local ra, rb = info[a].rarity, info[b].rarity
            if ra ~= rb then return ra < rb end
            return byName(a, b)
        end
    elseif mode == "name" then
        compare = byName
    elseif mode == "type" then
        compare = function(a, b)
            local ga, gb = GROUP_INDEX[info[a].group] or 99, GROUP_INDEX[info[b].group] or 99
            if ga ~= gb then return ga < gb end
            return byRarity(a, b)
        end
    elseif mode == "recent" then
        compare = function(a, b)
            local ta, tb = tonumber(added[a]) or 0, tonumber(added[b]) or 0
            if ta ~= tb then return ta > tb end
            return byRarity(a, b)
        end
    elseif mode == "amount" then
        compare = function(a, b)
            local na, nb = tonumber(contents[a]) or 0, tonumber(contents[b]) or 0
            if na ~= nb then return na > nb end
            return byRarity(a, b)
        end
    elseif mode == "value" then
        compare = function(a, b)
            local va, vb = (tonumber(values[a]) or 0) * (tonumber(contents[a]) or 0), (tonumber(values[b]) or 0) * (tonumber(contents[b]) or 0)
            if va ~= vb then return va > vb end
            return byRarity(a, b)
        end
    end
    table.sort(list, compare)
end

function PANEL:BuildList(resetScroll)
    local query = string.lower(string.Trim(self.searchText or ""))
    local group = self.groupFilter
    local list, counts, total = {}, {}, 0
    for key, amount in pairs(self.contents) do
        if (tonumber(amount) or 0) > 0 then
            local info = self:ItemInfo(key)
            if info then
                total = total + 1
                counts[info.group] = (counts[info.group] or 0) + 1
                if (group == "all" or info.group == group) and (query == "" or string.find(info.search, query, 1, true)) then
                    list[#list + 1] = key
                end
            end
        end
    end
    self.groupCounts, self.totalStacks = counts, total
    self:SortList(list)
    self.list = list
    if resetScroll and IsValid(self.vbar) then self.vbar:SetScroll(0) end
    self:LayoutGrid()
end

function PANEL:RefreshContents(data)
    if not IsValid(self) or not IsValid(self.view) then return end

    local previous = self.contents
    self.unitName = data.name or "Storage Unit"
    self.contents = istable(data.contents) and data.contents or {}
    self.instanceData = istable(data.instanceData) and data.instanceData or {}
    self.added = istable(data.added) and data.added or {}
    self.capacity = tonumber(data.capacity) or STORAGE_CAPACITY
    self.used = CountContents(self.contents)
    self.loaded = true

    for key in pairs(self.info) do
        if previous[key] ~= self.contents[key] then self.info[key] = nil end
    end
    for key, slot in pairs(self.cells) do
        local amount = tonumber(self.contents[key]) or 0
        if amount <= 0 or not IsValid(slot) then
            if IsValid(slot) then slot:Remove() end
            self.cells[key] = nil
            self.cellCount = self.cellCount - 1
        elseif (util.TableToJSON(self.instanceData[key] or {}) or "") ~= slot.storageMeta then
            slot.storageDirty = true
        end
    end
    for key in pairs(self.selected) do
        if (tonumber(self.contents[key]) or 0) <= 0 then self.selected[key] = nil end
    end
    self.selectedCount = table.Count(self.selected)

    self:BuildList(false)
end

function PANEL:LayoutGrid()
    if not IsValid(self.view) then return end
    if IsValid(self.popoutPanel) and (self.popoutPanel:GetWide() < self.popoutWide - 1 or self.popoutPanel:GetTall() < self.popoutTall - 1) then return end
    local w, h = self.view:GetSize()
    if w < S(100) or h < S(60) then return end
    local gap = S(8)
    local cols = math.max(2, math.floor((w + gap) / (math.max(150, S(130)) + gap)))
    local slotW = math.floor((w - (cols - 1) * gap) / cols)
    local slotH = math.floor(slotW * 1.25)
    if slotW ~= self.slotW or slotH ~= self.slotH then
        for _, slot in pairs(self.cells) do
            if IsValid(slot) then slot:SetSize(slotW, slotH) end
        end
    end
    self.cols, self.slotW, self.slotH, self.gap, self.pitch = cols, slotW, slotH, gap, slotH + gap
    self.cellCap = math.max(24, (math.ceil(h / self.pitch) + 3) * cols * 2)
    self.contentH = math.max(0, math.ceil(#self.list / cols) * self.pitch - gap)
    self.vbar:SetUp(h, self.contentH)
    self.vbar:SetScroll(self.vbar:GetScroll())
    self:PlaceSlots()
end

function PANEL:SlotFor(key, wanted)
    local slot = self.cells[key]
    local amount = tonumber(self.contents[key]) or 0
    if IsValid(slot) and not slot.storageDirty then
        if slot.storageAmount ~= amount then
            if slot.storageAmount > 1 then slot:RemoveTag(string.Comma(slot.storageAmount) .. "X") end
            if amount > 1 then slot:AddTag(string.Comma(amount) .. "X") end
            slot.storageAmount = amount
        end
        self:SyncSelectedTag(slot, key)
        return slot
    end

    if not IsValid(slot) then
        slot = nil
        if self.cellCount >= (self.cellCap or 24) then
            local oldKey, oldSeen
            for cellKey, cell in pairs(self.cells) do
                if not wanted[cellKey] and IsValid(cell) and (not oldSeen or (cell.storageSeen or 0) < oldSeen) then
                    oldKey, oldSeen = cellKey, cell.storageSeen or 0
                end
            end
            if oldKey then
                slot = self.cells[oldKey]
                self.cells[oldKey] = nil
            end
        end
        if not slot then
            slot = vgui.Create("bricks_server_unboxingmenu_itemslot_x", self.view)
            self.cellCount = self.cellCount + 1
        end
        self.cells[key] = slot
    end

    local inst = self.instanceData[key]
    slot:SetSize(self.slotW, self.slotH)
    slot.LazyDisplay = true
    slot.themeNum = 1
    slot:SetInstanceDataOverride(istable(inst) and inst or {})
    slot:FillPanel(key, amount, function()
        if IsValid(self) then self:OnSlotClick(key) end
    end)
    slot.storageKey = key
    slot.storageAmount = amount
    slot.storageMeta = util.TableToJSON(inst or {}) or ""
    slot.storageDirty = nil
    slot.storageSelectedTag = nil
    self:SyncSelectedTag(slot, key)
    return slot
end

function PANEL:SyncSelectedTag(slot, key)
    local selected = self.selected[key] and true or nil
    if selected == slot.storageSelectedTag then return end
    if selected then slot:AddTag("Selected", C.Accent, C.Text, true) else slot:RemoveTag("Selected") end
    slot.storageSelectedTag = selected
end

function PANEL:PlaceSlots()
    local list, cols = self.list, self.cols
    if not cols or not IsValid(self.view) then return end
    local scroll = math.Round(self.vbar:GetScroll())
    local viewH = self.view:GetTall()
    local firstRow = math.max(0, math.floor(scroll / self.pitch) - 1)
    local lastRow = math.floor((scroll + viewH) / self.pitch) + 1
    local first, last = firstRow * cols + 1, math.min(#list, (lastRow + 1) * cols)

    local wanted = {}
    for i = first, last do wanted[list[i]] = true end
    for key, slot in pairs(self.cells) do
        if not wanted[key] and IsValid(slot) and slot.storageShown then
            slot:SetVisible(false)
            slot.storageShown = false
        end
    end

    self.placeTick = (self.placeTick or 0) + 1
    for i = first, last do
        local key = list[i]
        local slot = self:SlotFor(key, wanted)
        local index = i - 1
        slot:SetPos((index % cols) * (self.slotW + self.gap), math.floor(index / cols) * self.pitch - scroll)
        if not slot.storageShown then
            slot:SetVisible(true)
            slot.storageShown = true
        end
        slot.storageSeen = self.placeTick
    end
end

function PANEL:OnSlotClick(key)
    if self.selectMode then self:ToggleSelected(key) return end
    if self:Busy() then return end
    local amount = tonumber(self.contents[key]) or 0
    if amount < 1 then return end
    local x, y = gui.MousePos()
    AmountMenu(x, y, math.min(amount, 65535), "Take out", "Take Out Items", function(n)
        if not IsValid(self) then return end
        local stored = tonumber(self.contents[key]) or 0
        if n > stored then Notify("That quantity is no longer in this storage unit.", false) return end
        self:TakeOut({ { key, n } })
    end)
end

function PANEL:TakeOut(entries, onSent)
    if #entries == 0 or self:Busy() then return end
    local single = #entries == 1
    local request = BeginRequest(single and "withdraw" or "withdrawmass", self.key, onSent)
    if not request then return end
    if single then
        net.Start("BRS.Net.StorageWithdraw")
            net.WriteString(self.key or "")
            net.WriteString(entries[1][1])
            net.WriteUInt(entries[1][2], 16)
            net.WriteUInt(request.id, 32)
        net.SendToServer()
        return
    end
    net.Start("BRS.Net.StorageWithdrawMass")
        net.WriteString(self.key or "")
        net.WriteUInt(#entries, 8)
        for _, entry in ipairs(entries) do
            net.WriteString(entry[1])
            net.WriteUInt(entry[2], 16)
        end
        net.WriteUInt(request.id, 32)
    net.SendToServer()
end

function PANEL:SelectedItems()
    local total = 0
    for key in pairs(self.selected) do total = total + (tonumber(self.contents[key]) or 0) end
    return total
end

function PANEL:SetSelectMode(on)
    self.selectMode = on
    if not on then self:ClearSelection() end
    if IsValid(self.takeButton) then self.takeButton:SetVisible(on) end
    if IsValid(self.clearButton) then self.clearButton:SetVisible(on) end
    if IsValid(self.refreshButton) then self.refreshButton:SetVisible(not on) end
    if IsValid(self.footer) then self.footer:InvalidateLayout() end
end

function PANEL:ToggleSelected(key)
    if self.selected[key] then
        self.selected[key] = nil
    elseif self.selectedCount >= MAX_BATCH then
        Notify("You can take out " .. MAX_BATCH .. " stacks at a time.", false)
        return
    else
        self.selected[key] = true
    end
    self.selectedCount = table.Count(self.selected)
    local slot = self.cells[key]
    if IsValid(slot) then self:SyncSelectedTag(slot, key) end
end

function PANEL:ClearSelection()
    self.selected = {}
    self.selectedCount = 0
    for key, slot in pairs(self.cells) do
        if IsValid(slot) then self:SyncSelectedTag(slot, key) end
    end
end

function PANEL:SelectAll()
    for i = 1, math.min(#self.list, MAX_BATCH) do self.selected[self.list[i]] = true end
    self.selectedCount = table.Count(self.selected)
    for key, slot in pairs(self.cells) do
        if IsValid(slot) then self:SyncSelectedTag(slot, key) end
    end
end

function PANEL:TakeSelected()
    if self.selectedCount <= 0 or self:Busy() then return end
    local entries = {}
    for _, key in ipairs(self.list) do
        local amount = tonumber(self.contents[key]) or 0
        if self.selected[key] and amount > 0 then entries[#entries + 1] = { key, math.min(amount, 65535) } end
    end
    for key in pairs(self.selected) do
        local amount = tonumber(self.contents[key]) or 0
        if amount > 0 and #entries < MAX_BATCH then
            local listed = false
            for _, entry in ipairs(entries) do if entry[1] == key then listed = true break end end
            if not listed then entries[#entries + 1] = { key, math.min(amount, 65535) } end
        end
    end
    self:TakeOut(entries, function()
        if IsValid(self) then self:SetSelectMode(false) end
    end)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_storage_popup_x", PANEL, "DPanel")

net.Receive("BRS.Net.StorageList", function()
    BRS_STORAGE.Names = net.ReadTable() or {}
    BRS_STORAGE.Counts = net.ReadTable() or {}
end)

net.Receive("BRS.Net.StorageResult", function()
    local id = net.ReadUInt(32)
    local action, unitKey = net.ReadString(), net.ReadString()
    local ok, moved, skipped, message = net.ReadBool(), net.ReadUInt(16), net.ReadUInt(8), net.ReadString()
    local request = BRS_STORAGE.Pending[id]
    if not request or request.action ~= action or request.unit ~= unitKey or request.ack then return end
    request.ack, request.ok = true, ok
    request.moved, request.skipped = moved, skipped
    request.message = message ~= "" and message or (ok and "Storage updated." or "Storage could not be updated. Please refresh and try again.")
    FinishRequest(request)
end)

express.Receive("BRS.Net.StorageData", function(data)
    if not istable(data) or not isstring(data.key) or not istable(data.contents) then return end
    local id = tonumber(data.requestId) or 0
    local request = BRS_STORAGE.Pending[id]
    if request and request.unit == data.key then request.data = true end
    local latest = BRS_STORAGE.LastDataRequest[data.key] or 0
    if latest == 0 or (id > 0 and (id - latest) % 4294967295 < 2147483647.5) then
        if id > 0 then BRS_STORAGE.LastDataRequest[data.key] = id end
        local previousData = BRS_STORAGE.UnitData[data.key]
        local previousName = previousData and previousData.name or BRS_STORAGE.Names[data.key]
        local name = data.name or "Storage Unit"
        BRS_STORAGE.Names[data.key] = name
        BRS_STORAGE.Counts[data.key] = CountContents(data.contents)
        BRS_STORAGE.UnitData[data.key] = data
        if previousName and previousName ~= name and IsValid(BRS_OpenInventoryPanel) and BRS_OpenInventoryPanel.FillInventory then
            BRS_OpenInventoryPanel:FillInventory()
        end
        local popup = PopupFor(data.key)
        if popup then popup:RefreshContents(data) end
    end
    if request and request.unit == data.key then FinishRequest(request) end
end)

express.Receive("BRS.Net.StorageValueData", function(data)
    if not istable(data) or not isstring(data.key) then return end
    BRS_STORAGE.Values[data.key] = { time = CurTime(), values = istable(data.values) and data.values or {} }
    local popup = PopupFor(data.key)
    if popup and popup.sortMode == "value" then popup:BuildList(false) end
end)

local previousPopup = BRS_STORAGE.OpenPopup
if not IsValid(previousPopup) and IsValid(BRS_OpenInventoryPanel) then previousPopup = BRS_OpenInventoryPanel.popoutPanel end
if IsValid(previousPopup) and isstring(previousPopup.key) and string.sub(previousPopup.key, 1, 8) == "STORAGE_"
    and isfunction(previousPopup.RefreshContents) and previousPopup.storageUXVersion ~= BRS_STORAGE.UXVersion then
    BRS_STORAGE.OpenPopup = nil
    if IsValid(previousPopup.popoutPanel) then previousPopup.popoutPanel:Remove() end
    if IsValid(previousPopup) then previousPopup:Remove() end
    Notify("Storage has been updated. Reopen your storage unit to use the new layout.", true)
end

