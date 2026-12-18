-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/f4/cl_weaponslots.lua
local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local EntGetClass = EntMeta.GetClass
local PlyGetWeapons = PlyMeta.GetWeapons
local LocalPlayer = LocalPlayer

WeaponSlots = WeaponSlots or {}

local fontsMade = false
local function Fonts()
    if fontsMade then return end
    fontsMade = true
    XeninUI:CreateFont("WeaponSlots.SlotTitle", 18)
    XeninUI:CreateFont("WeaponSlots.ItemName", 13)
    XeninUI:CreateFont("WeaponSlots.ItemNameSmall", 10)
    XeninUI:CreateFont("WeaponSlots.Button", 16)
end

local SLOT_SPACING = 6
local MAX_WEAPONS_PER_SLOT = 10
local MAX_SLOT_SECTION = 5
local SLOTS_FILE = "weapons/weapon_slots.dat"
local DEFAULT_JOB_KEY = "_default"
local STORE_VERSION = 2

local function NewStore()
    return { version = STORE_VERSION, jobs = {} }
end

local function NormaliseStore(store)
    if not istable(store) then return NewStore() end
    if istable(store.jobs) then
        store.version = STORE_VERSION
        return store
    end

    local migrated = NewStore()
    local legacy = {}
    local any = false
    for class, info in pairs(store) do
        if isstring(class) and istable(info) and tonumber(info[1]) and tonumber(info[2]) then
            legacy[class] = { tonumber(info[1]), tonumber(info[2]) }
            any = true
        end
    end
    if any then migrated.jobs[DEFAULT_JOB_KEY] = legacy end
    return migrated
end

local function ReadStore()
    if not file.Exists(SLOTS_FILE, "DATA") then
        WeaponSlots = NewStore()
        return WeaponSlots
    end
    local data = file.Read(SLOTS_FILE, "DATA")
    WeaponSlots = NormaliseStore(data and util.JSONToTable(data))
    return WeaponSlots
end

local function GetJobKey()
    local ply = LocalPlayer()
    if not IsValid(ply) then return nil end
    if not istable(RPExtraTeams) then return nil end
    local jobTable = RPExtraTeams[ply:Team()]
    if not istable(jobTable) then return nil end
    local command = jobTable.command
    if not isstring(command) or command == "" then return nil end
    return command
end

local function GetJobLayout(jobKey)
    local layout = {}
    if not istable(WeaponSlots) or not istable(WeaponSlots.jobs) then return layout end

    local base = WeaponSlots.jobs[DEFAULT_JOB_KEY]
    if istable(base) then
        for class, info in pairs(base) do
            if istable(info) then layout[class] = info end
        end
    end

    local own = jobKey and WeaponSlots.jobs[jobKey]
    if istable(own) then
        for class, info in pairs(own) do
            if istable(info) then layout[class] = info end
        end
    end

    return layout
end

local function GetSaveBucket(jobKey)
    if not istable(WeaponSlots) then WeaponSlots = NewStore() end
    if not istable(WeaponSlots.jobs) then WeaponSlots.jobs = {} end
    local key = jobKey or DEFAULT_JOB_KEY
    WeaponSlots.jobs[key] = WeaponSlots.jobs[key] or {}
    return WeaponSlots.jobs[key]
end

local function ApplyLayout(layout)
    for class, info in pairs(layout) do
        local weaponData = weapons.GetStored(class)
        if weaponData then
            weaponData.Slot = tonumber(info[1]) or weaponData.Slot
            weaponData.SlotPos = tonumber(info[2]) or weaponData.SlotPos
        end
    end
end

local function PlaceItem(items, entry, from)
    local pos = from
    while pos <= MAX_WEAPONS_PER_SLOT and items[pos] do
        pos = pos + 1
    end
    if pos > MAX_WEAPONS_PER_SLOT then
        pos = 1
        while pos <= MAX_WEAPONS_PER_SLOT and items[pos] do
            pos = pos + 1
        end
    end
    if pos > MAX_WEAPONS_PER_SLOT then return end
    entry.slotPos = pos
    items[pos] = entry
end

local function SortBySavedPos(a, b)
    if a.savedPos == b.savedPos then return a.class < b.class end
    return a.savedPos < b.savedPos
end

local function SortByClass(a, b)
    return a.class < b.class
end

local function UpdateWeaponSlotsFile()
    if not file.IsDir("weapons", "DATA") then
        file.CreateDir("weapons")
    end
    file.Write(SLOTS_FILE, util.TableToJSON(WeaponSlots))
end

local FIELD = {}
AccessorFunc(FIELD, "m_backgroundColor", "BackgroundColor")

function FIELD:Init()
    self:SetText("")
    self:SetBackgroundColor(XeninUI.Theme.Primary)
    self.overlayAlpha = 0

    self.model = self:Add("DModelPanel")
    self.model:SetMouseInputEnabled(false)
    self.model:SetVisible(false)
    self.model.LayoutEntity = function() end

    self:Receiver("WeaponSlotField", function(receiver, panels, dropped)
        if not dropped then return end
        local droppedPanel = panels[1]
        if not droppedPanel or droppedPanel == self then return end
        self:OnDrop(droppedPanel)
    end)
end

function FIELD:SetItem(itemData)
    self.Item = itemData
    if itemData then
        self.model:SetModel(itemData.model)
        self.model:SetVisible(true)
        self.model:SetMouseInputEnabled(false)
        if IsValid(self.model.Entity) then
            local mn, mx = self.model.Entity:GetRenderBounds()
            local size = math.max(
                math.abs(mn.x) + math.abs(mx.x),
                math.abs(mn.y) + math.abs(mx.y),
                math.abs(mn.z) + math.abs(mx.z)
            )
            self.model:SetFOV(50)
            self.model:SetCamPos(Vector(size, size, size * 0.5))
            self.model:SetLookAt((mn + mx) * 0.5)
        end
        self:Droppable("WeaponSlotField")
    else
        self.model:SetVisible(false)
        self.m_DragSlot = nil
    end
    self:InvalidateLayout()
end

function FIELD:OnDrop(droppedPanel)
    local tempItem = self.Item
    self:SetItem(droppedPanel.Item)
    droppedPanel:SetItem(tempItem)
end

function FIELD:OnCursorEntered()
    self:Lerp("overlayAlpha", 160)
end

function FIELD:OnCursorExited()
    self:Lerp("overlayAlpha", 0)
end

function FIELD:PerformLayout(w, h)
    if not IsValid(self.model) then return end
    local nameH = self.Item and 20 or 0
    self.model:SetPos(2, 2)
    self.model:SetSize(w - 4, h - 4 - nameH)
end

function FIELD:Paint(w, h)
    XeninUI:DrawRoundedBox(6, 0, 0, w, h, self:GetBackgroundColor())

    if self.Item then
        local name = self.Item.name or ""
        local font = "WeaponSlots.ItemName"
        surface.SetFont(font)
        local tw = surface.GetTextSize(name)
        if tw >= w - 6 then
            font = "WeaponSlots.ItemNameSmall"
        end
        draw.SimpleText(name, font, w / 2, h - 3, Color(190, 190, 190), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
    end

    if self.overlayAlpha > 0.1 then
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, ColorAlpha(color_black, self.overlayAlpha))
    end
end

vgui.Register("WeaponSlotField", FIELD, "DButton")

local GRID = {}

function GRID:Init()
    self.fields = {}
end

function GRID:CreateFields(items, count)
    for _, f in pairs(self.fields) do
        if IsValid(f) then f:Remove() end
    end
    self.fields = {}

    for i = 1, count do
        local field = self:Add("WeaponSlotField")
        self.fields[i] = field
        field:SetItem(items[i] or nil)
    end

    self:InvalidateLayout(true)
end

function GRID:PerformLayout(w, h)
    local children = self.fields
    if #children == 0 then return end

    local cols = math.floor((w + SLOT_SPACING) / (90 + SLOT_SPACING))
    cols = math.Clamp(cols, 1, MAX_WEAPONS_PER_SLOT)
    local slotW = math.floor((w - SLOT_SPACING * (cols - 1)) / cols)
    local slotH = slotW

    local x, y = 0, 0
    for i, child in ipairs(children) do
        if not IsValid(child) then continue end
        child:SetPos(x * (slotW + SLOT_SPACING), y * (slotH + SLOT_SPACING))
        child:SetSize(slotW, slotH)
        x = x + 1
        if x >= cols then
            x = 0
            y = y + 1
        end
    end

    local rows = math.ceil(#children / math.max(cols, 1))
    self:SetTall(rows * (slotH + SLOT_SPACING) - SLOT_SPACING)
end

vgui.Register("WeaponSlotsGrid", GRID, "Panel")

local PANEL = {}

function PANEL:Init()
    Fonts()
    self:DockPadding(16, 16, 16, 16)
    self:LoadWeaponSlots()

    self:CreateButtons()

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)
    self.Scroll:DockMargin(0, 0, 0, 0)

    self.SlotGrids = {}
    for i = 0, MAX_SLOT_SECTION do
        self:CreateSlotSection(i)
    end
end

function PANEL:CreateSlotSection(slotNumber)
    local container = self.Scroll:Add("Panel")
    container:Dock(TOP)
    container:DockMargin(0, 0, 0, 12)

    local header = container:Add("Panel")
    header:Dock(TOP)
    header:SetTall(28)
    header.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBoxEx(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Primary, 180), true, true, false, false)
        draw.SimpleText("Slot " .. (slotNumber + 1), "WeaponSlots.SlotTitle", 12, h / 2, Color(210, 210, 210), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local body = container:Add("Panel")
    body:Dock(TOP)
    body.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBoxEx(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Primary, 100), false, false, true, true)
    end

    local grid = body:Add("WeaponSlotsGrid")
    grid:Dock(TOP)
    grid:DockMargin(8, 8, 8, 8)
    grid.SlotNumber = slotNumber

    local weaponList = self:GetWeaponsInSlot(slotNumber)
    local layout = self.Layout or {}
    local items = {}
    local placed = {}
    local unplaced = {}

    for _, wep in ipairs(weaponList) do
        if not wep then continue end
        local class = EntGetClass(wep)
        local info = layout[class]
        local savedPos = info and tonumber(info[2])
        local entry = {
            class = class,
            model = wep.WorldModel or "models/props_lab/clipboard.mdl",
            name = wep:GetPrintName() or class,
            weapon = wep
        }

        if savedPos and savedPos >= 1 and savedPos <= MAX_WEAPONS_PER_SLOT then
            entry.savedPos = math.floor(savedPos)
            placed[#placed + 1] = entry
        else
            unplaced[#unplaced + 1] = entry
        end
    end

    table.sort(placed, SortBySavedPos)
    table.sort(unplaced, SortByClass)

    for _, entry in ipairs(placed) do
        PlaceItem(items, entry, entry.savedPos)
    end
    for _, entry in ipairs(unplaced) do
        PlaceItem(items, entry, 1)
    end

    for pos = 1, MAX_WEAPONS_PER_SLOT do
        if not items[pos] then items[pos] = false end
    end

    grid:CreateFields(items, MAX_WEAPONS_PER_SLOT)

    timer.Simple(0, function()
        if not IsValid(grid) or not IsValid(body) or not IsValid(container) then return end
        grid:InvalidateLayout(true)
        local gridH = grid:GetTall()
        body:SetTall(gridH + 16)
        container:SetTall(28 + gridH + 16)
        container:InvalidateLayout(true)
    end)

    self.SlotGrids[slotNumber] = grid
end

function PANEL:CreateButtons()
    local buttonPanel = self:Add("Panel")
    buttonPanel:Dock(BOTTOM)
    buttonPanel:SetTall(40)
    buttonPanel:DockMargin(0, 8, 0, 0)

    local saveButton = buttonPanel:Add("XeninUI.ButtonV2")
    saveButton:Dock(RIGHT)
    saveButton:SetWide(160)
    saveButton:DockMargin(8, 0, 0, 0)
    saveButton:SetText("Save Changes")
    saveButton:SetFont("WeaponSlots.Button")
    saveButton:SetSolidColor(XeninUI.Theme.Accent)
    saveButton:SetRoundness(6)
    saveButton.DoClick = function()
        self:SaveWeaponSlots()
        notification.AddLegacy("Weapon slots updated. Respawn to apply changes.", NOTIFY_GENERIC, 5)
    end

    local resetButton = buttonPanel:Add("XeninUI.ButtonV2")
    resetButton:Dock(RIGHT)
    resetButton:SetWide(140)
    resetButton:SetText("Reset Slots")
    resetButton:SetFont("WeaponSlots.Button")
    resetButton:SetSolidColor(Color(180, 60, 60))
    resetButton:SetRoundness(6)
    resetButton.DoClick = function()
        XeninUI:SimpleQuery("Reset Confirmation", "Are you sure you want to reset weapon slots?", "Yes", function()
            self:ResetWeaponSlots()
        end, "No")
    end
end

function PANEL:GetWeaponsInSlot(slotNumber)
    local layout = self.Layout or {}
    local result = {}
    for _, wep in ipairs(PlyGetWeapons(LocalPlayer())) do
        if not IsValid(wep) then continue end
        local info = layout[EntGetClass(wep)]
        local savedSlot = info and tonumber(info[1])
        local section = wep.Slot or 0
        if savedSlot and savedSlot >= 0 and savedSlot <= MAX_SLOT_SECTION then
            section = math.floor(savedSlot)
        end
        if section == slotNumber then
            result[#result + 1] = wep
        end
    end
    return result
end

function PANEL:SaveWeaponSlots()
    local bucket = GetSaveBucket(self.JobKey)

    for slotNumber, grid in pairs(self.SlotGrids) do
        for pos, field in ipairs(grid.fields) do
            if not IsValid(field) then continue end
            local item = field.Item
            if not item or not item.weapon then continue end
            bucket[item.class] = { slotNumber, pos }
            local weaponData = weapons.GetStored(item.class)
            if weaponData then
                weaponData.Slot = slotNumber
                weaponData.SlotPos = pos
            end
        end
    end

    self.Layout = GetJobLayout(self.JobKey)
    UpdateWeaponSlotsFile()
end

function PANEL:LoadWeaponSlots()
    ReadStore()
    self.JobKey = GetJobKey()
    self.Layout = GetJobLayout(self.JobKey)
    ApplyLayout(self.Layout)
end

function PANEL:ResetWeaponSlots()
    WeaponSlots = NewStore()
    if file.Exists(SLOTS_FILE, "DATA") then
        file.Delete(SLOTS_FILE)
    end
    self.Layout = {}
    notification.AddLegacy("Weapon slots have been reset. Relog to apply changes.", NOTIFY_GENERIC, 5)

    for slotNumber, grid in pairs(self.SlotGrids) do
        local weaponList = self:GetWeaponsInSlot(slotNumber)
        local entries = {}
        for _, wep in ipairs(weaponList) do
            if not wep then continue end
            local class = EntGetClass(wep)
            entries[#entries + 1] = {
                class = class,
                model = wep.WorldModel or "models/props_lab/clipboard.mdl",
                name = wep:GetPrintName() or class,
                weapon = wep
            }
        end
        table.sort(entries, SortByClass)

        local items = {}
        for index, entry in ipairs(entries) do
            entry.slotPos = index
            items[index] = entry
        end
        for pos = 1, MAX_WEAPONS_PER_SLOT do
            if not items[pos] then items[pos] = false end
        end
        grid:CreateFields(items, MAX_WEAPONS_PER_SLOT)
    end
end

vgui.Register("F4Menu.WeaponSlots", PANEL, "EditablePanel")

hook.Add("InitPostEntity", "WeaponSlots.Load", function()
    ReadStore()
    ApplyLayout(GetJobLayout(GetJobKey()))

    local lastTeam
    timer.Create("WeaponSlots.JobWatch", 1, 0, function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        local current = ply:Team()
        if current == lastTeam then return end
        lastTeam = current
        ApplyLayout(GetJobLayout(GetJobKey()))
    end)
end)

hook.Add("F4MenuTabs", "AddWeaponSlotsTab", function(tabs)
    tabs:AddTab("Weapon Slots", "F4Menu.WeaponSlots", "icon16/gun.png")
end)

