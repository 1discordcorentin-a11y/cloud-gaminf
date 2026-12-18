-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_player_x.lua
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end
local function jf(n) return "JobCreator:" .. math.Clamp(math.Round(n * (ScrH() / 1080)), 4, 100) end
local function theme(n, a) return BRICKS_SERVER.Func.GetTheme(n, a) end

local ACCENT = Color(158, 53, 210)
local TEXT = Color(220, 220, 220)
local MUTED = Color(150, 150, 150)
local FAINT = Color(105, 105, 105)
local SPAWN = Color(60, 150, 255)
local RENTED = Color(210, 150, 40)
local STAGE = Color(24, 24, 24)
local OUTFIT_FILE = "bricks_unboxing_outfits.txt"
local SEND_GAP = 0.35
local MAX_WEAPONS = 5

local SLOT_DEFS = {
    { "head", "Head", "SH_SLOT_HEAD" },
    { "eyes", "Eyes", "SH_SLOT_EYES" },
    { "mouth", "Mouth", "SH_SLOT_MOUTH" },
    { "back", "Back", "SH_SLOT_BACK" },
    { "neck", "Neck", "SH_SLOT_NECK" },
}

local Q = BRS_LOADOUT_NETQ or { items = {}, scheduled = false, last = 0 }
BRS_LOADOUT_NETQ = Q

local schedule

local function pump()
    Q.scheduled = false

    if SysTime() < Q.last + SEND_GAP - 0.01 then
        schedule()
        return
    end

    local item = table.remove(Q.items, 1)
    if not item then return end

    net.Start(item[1])
        net.WriteString(item[2])
    net.SendToServer()
    Q.last = SysTime()

    if #Q.items > 0 then schedule() end
end

schedule = function()
    if Q.scheduled then return end
    Q.scheduled = true
    timer.Simple(math.max(0, Q.last + SEND_GAP - SysTime()), pump)
end

local function send(name, key)
    Q.items[#Q.items + 1] = { name, key }
    schedule()
end

local function queueIdle()
    return #Q.items == 0 and not Q.scheduled
end

local function inv() return LocalPlayer():GetUnboxingInventory() or {} end
local function invData() return LocalPlayer():GetUnboxingInventoryData() or {} end
local function itemConfig(key) return BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(key) end
local function isBooster(key) return string.StartWith(key, "BC_") end
local function isRented(key) return string.StartWith(key, "RENTED_") end
local function isPet(cfg) return cfg and (cfg.Type == "Pet" or cfg.Type == "GrowthPet") end
local function boosterActive(key) return LocalPlayer():IsBoosterCardActive(key) == true end
local function itemEquipped(key) return LocalPlayer():UnboxingIsItemEquipped(key) == true end

local function isPermWeapon(key, cfg)
    if not (cfg and string.StartWith(key, "ITEM_")) then return false end
    if cfg.Type == "PermWeapon" then return true end
    return cfg.Type == "SpecialPermWeapon" and cfg.Name ~= "Rocket Boots" and cfg.Name ~= "Spiderman Gun"
end

local function rarityIndex(cfg)
    local _, idx = BRICKS_SERVER.Func.GetRarityInfo(cfg.Rarity or "")
    return idx or 0
end

local function accessorySlots()
    local out = {}
    for i, d in ipairs(SLOT_DEFS) do
        out[i] = { id = d[1], name = d[2], bit = _G[d[3]] }
    end
    return out
end

local function accessorySlotsOf(key)
    local out = {}
    local cfg = itemConfig(key)
    if not (cfg and cfg.Type == "Accessory" and cfg.ReqInfo and SH_ACC) then return out end

    local acc = SH_ACC:GetAccessory(cfg.ReqInfo[1])
    if not (acc and acc.slots) then return out end

    for _, def in ipairs(accessorySlots()) do
        if def.bit and bit.band(acc.slots, def.bit) > 0 then
            out[#out + 1] = def.id
        end
    end
    return out
end

local function snapshot()
    local inventory, data = inv(), invData()
    local st = { weapons = {}, accessories = {}, pet = nil, default = data.DefaultBoosterCard, accessoryBySlot = {} }

    for key in pairs(inventory) do
        if (isBooster(key) or isRented(key)) and (boosterActive(key) or (isRented(key) and itemEquipped(key))) then
            local cfg = itemConfig(key)
            if not (cfg and cfg.Type == "StatKnife") then
                st.weapons[#st.weapons + 1] = key
            end
        end
    end

    for key, d in pairs(data) do
        if istable(d) and d.Equipped and inventory[key] and not isRented(key) then
            local cfg = itemConfig(key)
            if cfg then
                if isPermWeapon(key, cfg) then
                    st.weapons[#st.weapons + 1] = key
                elseif cfg.Type == "Accessory" then
                    st.accessories[#st.accessories + 1] = key
                elseif isPet(cfg) then
                    st.pet = key
                end
            end
        end
    end

    table.sort(st.weapons, function(a, b)
        local da, db = a == st.default, b == st.default
        if da ~= db then return da end
        local ra, rb = isRented(a), isRented(b)
        if ra ~= rb then return rb end
        return a < b
    end)

    for _, key in ipairs(st.accessories) do
        for _, id in ipairs(accessorySlotsOf(key)) do
            st.accessoryBySlot[id] = key
        end
    end

    return st
end

local function readOutfits()
    local raw = file.Read(OUTFIT_FILE, "DATA")
    local t = raw and util.JSONToTable(raw)
    return istable(t) and t or {}
end

local function writeOutfits(t)
    file.Write(OUTFIT_FILE, util.TableToJSON(t, true))
end

local function sortedNames(t)
    local names = {}
    for n in pairs(t) do names[#names + 1] = n end
    table.sort(names, function(a, b) return string.lower(a) < string.lower(b) end)
    return names
end

local function fitText(text, font, maxW)
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxW then return text end
    local out = text
    while #out > 1 and surface.GetTextSize(out .. "...") > maxW do
        out = string.sub(out, 1, -2)
    end
    return out .. "..."
end

function PANEL:Init()
    self.Slots = {}
    self.Inflight = {}
    self.View = "loadout"
end

function PANEL:FillPanel()
    self:Clear()
    self.Slots = {}
    self.Inflight = {}
    self.View = "loadout"

    local pad = Scale(16)
    self:DockPadding(pad, pad, pad, pad)

    self.F = {
        section = jf(14),
        name = jf(18),
        sub = jf(13),
        label = jf(13),
        pill = jf(13),
        plus = jf(30),
        row = jf(15),
        rowsub = jf(12),
        search = jf(15),
        empty = jf(15),
    }

    self:BuildHeader()

    self.Body = self:Add("Panel")
    self.Body:Dock(FILL)

    self:BuildLoadoutView()

    self.SlotsView = self.Body:Add("Panel")
    self.SlotsView:Dock(FILL)
    self.SlotsView:SetVisible(false)

    self:SetView("loadout")

    hook.Add("BRS.Hooks.FillUnboxingInventory", self, function() self:QueueRefresh() end)
    hook.Add("BRS.Hooks.InventoryDataUpdated", self, function() self:QueueRefresh() end)

    self:QueueRefresh()
end

function PANEL:OnSwitchedTo()
    if IsValid(self.Body) then self:QueueRefresh() end
end

function PANEL:QueueRefresh()
    if self.RefreshPending then return end
    self.RefreshPending = true

    timer.Simple(0.05, function()
        if not IsValid(self) then return end
        self.RefreshPending = nil
        self:Refresh()
    end)
end

function PANEL:Send(name, key)
    local id = name .. "|" .. key
    if self.Inflight[id] then return false end
    self.Inflight[id] = true
    send(name, key)
    return true
end

function PANEL:SetPending(slot, on)
    slot.Pending = on or nil
    if IsValid(slot.Card) then slot.Card:SetMouseInputEnabled(not on) end
    if IsValid(slot.Btn) then slot.Btn:SetVisible(slot.Key == nil and not on) end
end

function PANEL:ArmFallback(delay)
    self.FallbackSeq = (self.FallbackSeq or 0) + 1
    local seq = self.FallbackSeq

    timer.Simple(delay or 1.5, function()
        if not IsValid(self) or self.FallbackSeq ~= seq then return end

        if not queueIdle() then
            self:ArmFallback(#Q.items * SEND_GAP + 1.2)
            return
        end

        self.Inflight = {}
        self:Refresh()
        for _, slot in ipairs(self.Slots) do self:SetPending(slot, false) end
        self:Reconcile()
    end)
end

function PANEL:Reconcile()
    local outfit = self.PendingOutfit
    self.PendingOutfit = nil
    if outfit then
        self:LoadOutfit(outfit, true)
        return
    end

    for _, slot in ipairs(self.Slots) do
        local want = slot.Want
        slot.Want = nil
        if want and slot.Key ~= want and queueIdle() then
            self:Pick(slot, want, true)
        end
    end
end

function PANEL:BuildHeader()
    local F = self.F

    local header = self:Add("Panel")
    header:Dock(TOP)
    header:SetTall(Scale(30))
    header:DockMargin(0, 0, 0, Scale(12))
    self.Header = header

    local function pill(view, label, width)
        local b = header:Add("DButton")
        b:Dock(LEFT)
        b:SetWide(width)
        b:DockMargin(0, 0, Scale(8), 0)
        b:SetText("")
        b.A = 0
        b.Paint = function(s, w, h)
            s.A = Lerp(FrameTime() * 12, s.A, s:IsHovered() and 1 or 0)
            if self.View == view then
                draw.RoundedBox(h / 2, 0, 0, w, h, ACCENT)
                draw.SimpleText(label, F.pill, w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                return
            end

            draw.RoundedBox(h / 2, 0, 0, w, h, XeninUI.Theme.Navbar)
            if s.A > 0.01 then
                draw.RoundedBox(h / 2, 0, 0, w, h, ColorAlpha(color_white, 10 * s.A))
            end
            draw.SimpleText(label, F.pill, w / 2, h / 2, s.A > 0.5 and TEXT or MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        b.DoClick = function() self:SetView(view) end
        return b
    end

    pill("loadout", "Equipment", Scale(110))
    pill("slots", "Weapon Slots", Scale(130))
end

function PANEL:SetView(view)
    self.View = view
    if IsValid(self.LoadoutView) then self.LoadoutView:SetVisible(view == "loadout") end
    if IsValid(self.SlotsView) then self.SlotsView:SetVisible(view == "slots") end
    if IsValid(self.Body) then self.Body:InvalidateLayout(true) end

    if view == "slots" and IsValid(self.SlotsView) and not IsValid(self.WeaponSlots) and vgui.GetControlTable("F4Menu.WeaponSlots") then
        self.SlotsView:InvalidateLayout(true)
        self.WeaponSlots = self.SlotsView:Add("F4Menu.WeaponSlots")
        self.WeaponSlots:Dock(FILL)
        self.SlotsView:InvalidateLayout(true)
    end
end

function PANEL:Section(parent, text)
    local F = self.F

    local pnl = parent:Add("Panel")
    pnl:Dock(TOP)
    pnl:SetTall(Scale(22))
    pnl:DockMargin(0, 0, 0, Scale(8))
    pnl.Text = string.upper(text)
    pnl.Paint = function(s, w, h)
        draw.SimpleText(s.Text, F.section, Scale(2), h / 2, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if s.Right then
            draw.SimpleText(s.Right, F.label, w - Scale(2) - (s.RightInset or 0), h / 2, MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
    return pnl
end

function PANEL:Grid(parent)
    local grid = parent:Add("Panel")
    grid:Dock(TOP)
    grid.Slots = {}
    grid.PerformLayout = function(s, w, h)
        if #s.Slots == 0 or w <= 0 then return end

        local gap = Scale(8)
        local cols = math.Clamp(math.floor((w + gap) / (Scale(104) + gap)), 3, 4)
        local cw = math.floor((w - gap * (cols - 1)) / cols)
        local ch = math.floor(cw * 1.4)
        if s.MaxTall and ch > s.MaxTall then
            ch = s.MaxTall
            cw = math.floor(ch / 1.4)
        end

        for i, slot in ipairs(s.Slots) do
            local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
            slot:SetPos(col * (cw + gap), row * (ch + gap))
            slot:SetSize(cw, ch)
        end

        local rows = math.ceil(#s.Slots / cols)
        local tall = rows * ch + (rows - 1) * gap
        if s:GetTall() ~= tall then s:SetTall(tall) end
    end
    return grid
end

function PANEL:MakeSlot(grid, def)
    local F = self.F

    local slot = grid:Add("Panel")
    slot.Def = def
    slot.A = 0
    slot.Paint = function(s, w, h)
        if s.Key then
            if s.Caption then
                draw.SimpleText(s.Caption[1], F.label, w / 2, h - Scale(9), s.Caption[2], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            return
        end

        s.A = Lerp(FrameTime() * 10, s.A, (IsValid(s.Btn) and s.Btn:IsHovered()) and 1 or 0)
        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Background)
        if s.A > 0.01 then
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, 10 * s.A))
        end
        draw.SimpleText("+", F.plus, w / 2, def.label and h * 0.42 or h * 0.5, ColorAlpha(color_white, 60 + 120 * s.A), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        if def.label then
            draw.SimpleText(string.upper(def.label), F.label, w / 2, h - Scale(14), MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
    slot.PaintOver = function(s, w, h)
        if not s.Pending then return end
        draw.RoundedBox(4, 0, 0, w, h, Color(20, 20, 20, 170))
        XeninUI:DrawLoadingCircle(w / 2, h / 2, Scale(28), color_white)
    end
    slot.PerformLayout = function(s, w, h)
        if IsValid(s.Card) then s.Card:SetSize(w, s.Caption and (h - Scale(20)) or h) end
        if IsValid(s.Btn) then s.Btn:SetSize(w, h) end
    end

    slot.Btn = slot:Add("DButton")
    slot.Btn:SetText("")
    slot.Btn.Paint = function() end
    slot.Btn.DoClick = function() self:OpenSelector(slot) end

    grid.Slots[#grid.Slots + 1] = slot
    self.Slots[#self.Slots + 1] = slot
    return slot
end

function PANEL:SetSlotItem(slot, key, opts)
    opts = opts or {}

    local sig = tostring(key)
    if opts.caption then sig = sig .. "|c:" .. opts.caption[1] end
    for _, ind in ipairs(opts.indicators or {}) do sig = sig .. "|i:" .. ind[1] end

    if slot.Sig == sig and (key == nil or IsValid(slot.Card)) then return end
    slot.Sig = sig

    if IsValid(slot.Card) then
        slot.Card:Remove()
        slot.Card = nil
    end

    slot.Key = key
    slot.Caption = key and opts.caption or nil
    if IsValid(slot.Btn) then slot.Btn:SetVisible(key == nil and not slot.Pending) end
    if not key then return end

    local card = slot:Add("bricks_server_unboxingmenu_itemslot_x")
    card:SetSize(slot:GetWide(), slot.Caption and (slot:GetTall() - Scale(20)) or slot:GetTall())
    card:FillPanel(key, 1, self:SlotActions(slot, key))
    for _, ind in ipairs(opts.indicators or {}) do
        card:AddIndicator(ind[1], ind[2])
    end
    if slot.Pending then card:SetMouseInputEnabled(false) end
    slot.Card = card
end

function PANEL:SlotActions(slot, key)
    local def = slot.Def
    local actions = {}
    local rented = isRented(key)

    if not rented then
        actions[#actions + 1] = { "Swap", function() self:OpenSelector(slot) end }
    end

    if def.kind == "weapon" then
        local cfg = itemConfig(key)
        if cfg and cfg.BoosterData then
            actions[#actions + 1] = { "Inspect", function() self:Inspect(key, cfg) end }
        end

        if isBooster(key) then
            local isDefault = invData().DefaultBoosterCard == key
            actions[#actions + 1] = { isDefault and "Remove as Default" or "Set as Default Spawn", function()
                if self:Send("BRS.Net.SetDefaultBoosterCard", isDefault and "" or key) then
                    self:SetPending(slot, true)
                    self:ArmFallback()
                end
            end }
        end
    end

    actions[#actions + 1] = { "Unequip", function() self:Unequip(slot, key) end }

    return actions
end

function PANEL:Unequip(slot, key)
    local def = slot.Def
    local sent = false

    if isRented(key) then
        sent = self:Send("BRS.Net.RentUnequip", key)
    elseif def.kind == "weapon" then
        if isBooster(key) then
            if boosterActive(key) then sent = self:Send("BRS.Net.EquipBoostercard", key) end
        elseif itemEquipped(key) then
            sent = self:Send("BRS.Net.UnEquipUnboxingItem", key)
        end
    elseif def.kind == "accessory" then
        if itemEquipped(key) then
            sent = self:Send("BRS.Net.AccUnEquipUnboxingItem", key)
            if sent then
                for _, other in ipairs(self.Slots) do
                    if other ~= slot and other.Key == key then self:SetPending(other, true) end
                end
            end
        end
    elseif def.kind == "pet" then
        if itemEquipped(key) then sent = self:Send("BRS.Net.PetUnEquipUnboxingItem", key) end
    end

    if not sent then return end
    self:SetPending(slot, true)
    self:ArmFallback()
end

function PANEL:Inspect(key, cfg)
    if IsValid(self.popoutPanel) then self.popoutPanel:Remove() end

    self.popoutPanel = TDLib("bricks_server_unboxingmenu_boosterview_popup_x", self)
    self.popoutPanel:SetPos(0, 0)
    self.popoutPanel:SetSize(self:GetWide(), self:GetTall())
    self.popoutPanel:FillPanel(cfg, false, true, key)
    self.popoutPanel:CreatePopout()
end

function PANEL:BuildLoadoutView()
    local view = self.Body:Add("Panel")
    view:Dock(FILL)
    self.LoadoutView = view

    self.Left = view:Add("Panel")
    self.Center = view:Add("Panel")
    self.Right = view:Add("Panel")

    local pad = Scale(12)
    for _, column in ipairs({ self.Left, self.Center, self.Right }) do
        column:DockPadding(pad, pad, pad, pad)
        column.Paint = function(s, w, h)
            draw.RoundedBox(8, 0, 0, w, h, XeninUI.Theme.Navbar)
        end
    end

    view.PerformLayout = function(s, w, h)
        local gap = Scale(12)
        local side = math.floor(w * 0.29)
        local center = w - side * 2 - gap * 2

        self.Left:SetPos(0, 0)
        self.Left:SetSize(side, h)
        self.Center:SetPos(side + gap, 0)
        self.Center:SetSize(center, h)
        self.Right:SetPos(side + gap + center + gap, 0)
        self.Right:SetSize(side, h)

        local maxTall = math.max(Scale(60), math.floor((h - Scale(104)) / 3))
        for _, grid in ipairs({ self.WeaponGrid, self.AccessoryGrid, self.PetGrid }) do
            if IsValid(grid) and grid.MaxTall ~= maxTall then
                grid.MaxTall = maxTall
                grid:InvalidateLayout()
            end
        end
    end

    self.WeaponSection = self:Section(self.Left, "Weapons")
    self.WeaponGrid = self:Grid(self.Left)
    for i = 1, MAX_WEAPONS do
        self:MakeSlot(self.WeaponGrid, { kind = "weapon", index = i, label = "Weapon " .. i })
    end

    self.OutfitSection = self:Section(self.Left, "Outfits")
    self.OutfitSection:DockMargin(0, Scale(12), 0, Scale(8))
    self:BuildSaveButton(self.OutfitSection)

    self.OutfitList = self.Left:Add("bricks_server_scrollpanel_bar")
    self.OutfitList:Dock(FILL)

    self:BuildPreview()

    self:Section(self.Right, "Accessories")
    self.AccessoryGrid = self:Grid(self.Right)
    for _, def in ipairs(accessorySlots()) do
        self:MakeSlot(self.AccessoryGrid, { kind = "accessory", id = def.id, label = def.name })
    end

    local petSection = self:Section(self.Right, "Pet")
    petSection:DockMargin(0, Scale(12), 0, Scale(8))
    self.PetGrid = self:Grid(self.Right)
    self:MakeSlot(self.PetGrid, { kind = "pet" })
end

function PANEL:BuildSaveButton(section)
    local F = self.F

    surface.SetFont(F.label)
    local tw = surface.GetTextSize("Save")

    section:SetTall(Scale(24))

    local b = section:Add("DButton")
    b:Dock(RIGHT)
    b:SetWide(tw + Scale(28))
    b:SetText("")
    b.A = 0
    b.Paint = function(s, w, h)
        s.A = Lerp(FrameTime() * 10, s.A, s:IsHovered() and 1 or 0)
        draw.RoundedBox(h / 2, 0, 0, w, h, XeninUI.Theme.Background)
        if s.A > 0.01 then
            draw.RoundedBox(h / 2, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Green, 170 * s.A))
        end
        draw.SimpleText("Save", F.label, w / 2, h / 2, s.A > 0.5 and color_white or XeninUI.Theme.Green, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    b.DoClick = function() self:SaveOutfitPrompt() end

    section.RightInset = b:GetWide() + Scale(5)
end

function PANEL:BuildPreview()
    local F = self.F

    local card = self.Center

    local head = card:Add("Panel")
    head:Dock(TOP)
    head:SetTall(Scale(56))
    head:DockMargin(Scale(2), 0, Scale(2), 0)

    local avatarSize = Scale(36)
    local avatar = head:Add("bricks_server_circle_avatar")
    avatar:SetSteamID(LocalPlayer():SteamID64() or "0", 64)

    head.PerformLayout = function(s, w, h)
        avatar:SetSize(avatarSize, avatarSize)
        avatar:SetPos(0, math.floor((h - avatarSize) / 2))
    end
    head.Paint = function(s, w, h)
        local ply = LocalPlayer()
        local x = avatarSize + Scale(10)

        XeninUI:DrawShadowText(ply:Nick(), F.name, x, h / 2 - Scale(1), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM, 1, 150)

        local lvl = ply.GetLevel and ply:GetLevel()
        local prestige = ply.GetPrestige and ply:GetPrestige() or 0
        local sub = lvl and ("Level " .. lvl) or ""
        if prestige > 0 then
            sub = "Prestige " .. prestige .. "   " .. sub
        end
        draw.SimpleText(sub, F.sub, x, h / 2 + Scale(1), MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    local stage = card:Add("Panel")
    stage:Dock(FILL)
    stage:DockMargin(0, Scale(4), 0, 0)
    stage.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, STAGE)
    end
    self.Stage = stage

    self.ModelPanel = stage:Add("DModelPanel")
    self.ModelPanel:Dock(FILL)
    self.ModelPanel:SetFOV(45)
    self.ModelPanel.Angles = Angle(0, 0, 0)
    self.PetCycle = 0

    self:SyncPreviewModel(true)

    self.ModelPanel.LayoutEntity = function(panel, ent)
        if not IsValid(ent) then return end

        if panel.Dragging then
            local mx = gui.MouseX()
            panel.Angles = panel.Angles - Angle(0, (panel.PressX or mx) - mx, 0)
            panel.PressX = mx
        end

        ent:SetAngles(panel.Angles)
    end

    self.ModelPanel.OnMousePressed = function(panel)
        panel.PressX = gui.MouseX()
        panel.Dragging = true
        panel:MouseCapture(true)
    end

    self.ModelPanel.OnMouseReleased = function(panel)
        panel.Dragging = false
        panel:MouseCapture(false)
    end

    self.ModelPanel.PostDrawModel = function(panel, ent)
        if SH_ACC then
            SH_ACC:DrawAccessories(ent, LocalPlayer(), true)
        end

        if not IsValid(self.PetEntity) then return end

        local playerPos = ent:GetPos()
        local playerAng = ent:GetAngles()

        local offset = Vector(-25, 12, 0)
        offset:Rotate(playerAng)

        self.PetEntity:SetPos(playerPos + offset)
        self.PetEntity:SetAngles(Angle(0, playerAng.yaw, 0))

        if self.PetData and self.PetData.Sequences then
            local seqData = self.PetData.Sequences.Walk or (self.PetData.Sequences.Idle and self.PetData.Sequences.Idle[1])
            if seqData and seqData.Name then
                self.PetEntity:SetSequence(seqData.Name)
                self.PetCycle = (self.PetCycle + FrameTime() * (seqData.Speed or 1)) % 1
                self.PetEntity:SetCycle(self.PetCycle)
            end
        end

        self.PetEntity:SetupBones()
        self.PetEntity:DrawModel()
    end
end

function PANEL:SyncPreviewModel(force)
    if not IsValid(self.ModelPanel) then return end

    local ply = LocalPlayer()
    local model = ply:GetModel()
    if not force and self.PreviewModel == model then return end
    self.PreviewModel = model

    self.ModelPanel:SetModel(model)

    local ent = self.ModelPanel.Entity
    if not IsValid(ent) then return end

    ent:SetSkin(ply:GetSkin())
    for _, bg in ipairs(ply:GetBodyGroups() or {}) do
        ent:SetBodygroup(bg.id, ply:GetBodygroup(bg.id))
    end

    local mn, mx = ent:GetRenderBounds()
    local size = 0
    size = math.max(size, math.abs(mn.x) + math.abs(mx.x))
    size = math.max(size, math.abs(mn.y) + math.abs(mx.y))
    size = math.max(size, math.abs(mn.z) + math.abs(mx.z))
    self.ModelPanel:SetCamPos(Vector(size * 1.3, size * 0.5, size * 0.5))
    self.ModelPanel:SetLookAt((mn + mx) * 0.5)
end

function PANEL:UpdatePetDisplay(petKey)
    if self.PetKey == petKey and (petKey == nil or IsValid(self.PetEntity)) then return end
    self.PetKey = petKey

    if IsValid(self.PetEntity) then
        self.PetEntity:Remove()
    end
    self.PetEntity = nil
    self.PetData = nil

    if not petKey then return end

    local cfg = itemConfig(petKey)
    if not (cfg and isPet(cfg) and cfg.ReqInfo) then return end

    local petData = DPets and DPets.List and DPets.List[cfg.ReqInfo[1]]
    if not (petData and petData.Model) then return end

    self.PetEntity = ClientsideModel(petData.Model, RENDERGROUP_OTHER)
    if not IsValid(self.PetEntity) then
        self.PetEntity = nil
        return
    end

    self.PetEntity:SetNoDraw(true)
    self.PetData = petData
    self.PetCycle = 0

    local seqData = petData.Sequences and petData.Sequences.Idle and petData.Sequences.Idle[1]
    if seqData and seqData.Name then
        self.PetEntity:SetSequence(seqData.Name)
    end
end

function PANEL:OnRemove()
    if IsValid(self.PetEntity) then
        self.PetEntity:Remove()
    end
end

function PANEL:Refresh()
    if not IsValid(self.WeaponGrid) then return end

    local st = snapshot()
    self.State = st

    self:InvalidateLayout(true)
    if IsValid(self.Body) then self.Body:InvalidateLayout(true) end
    if IsValid(self.LoadoutView) then self.LoadoutView:InvalidateLayout(true) end
    if IsValid(self.Left) then self.Left:InvalidateLayout(true) end
    if IsValid(self.Right) then self.Right:InvalidateLayout(true) end
    for _, grid in ipairs({ self.WeaponGrid, self.AccessoryGrid, self.PetGrid }) do
        if IsValid(grid) then grid:InvalidateLayout(true) end
    end

    local idle = queueIdle()

    for _, slot in ipairs(self.Slots) do
        local def = slot.Def
        local key, opts

        if def.kind == "weapon" then
            key = st.weapons[def.index]
            if key then
                opts = {}
                if key == st.default then opts.indicators = { { "default", SPAWN } } end
                if isRented(key) then opts.caption = { "RENTED", RENTED } end
            end
        elseif def.kind == "accessory" then
            key = st.accessoryBySlot[def.id]
            if key then opts = { caption = { string.upper(def.label), MUTED } } end
        elseif def.kind == "pet" then
            key = st.pet
        end

        self:SetSlotItem(slot, key, opts)
        if idle then self:SetPending(slot, false) end
    end

    if not idle then
        timer.Simple(#Q.items * SEND_GAP + 0.8, function()
            if IsValid(self) then self:QueueRefresh() end
        end)
    end

    self.WeaponSection.Right = math.min(#st.weapons, MAX_WEAPONS) .. " / " .. MAX_WEAPONS

    self:SyncPreviewModel(false)
    self:UpdatePetDisplay(st.pet)
    self:RefreshOutfits()
end

function PANEL:RefreshOutfits()
    local list = self.OutfitList
    if not IsValid(list) then return end

    local F = self.F
    list:Clear()

    local outfits = readOutfits()
    local names = sortedNames(outfits)

    if #names == 0 then
        local empty = list:Add("Panel")
        empty:Dock(TOP)
        empty:SetTall(Scale(44))
        empty.Paint = function(s, w, h)
            draw.SimpleText("No saved outfits", F.empty, w / 2, h / 2, FAINT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    for _, name in ipairs(names) do
        local outfit = outfits[name] or {}
        local summary = string.format("%d weapons / %d accessories%s", #(outfit.weapons or {}), #(outfit.accessories or {}), outfit.pet and " / pet" or "")

        local row = list:Add("DButton")
        row:Dock(TOP)
        row:SetTall(Scale(46))
        row:DockMargin(0, 0, 0, Scale(6))
        row:SetText("")
        row.A = 0
        row.Paint = function(s, w, h)
            s.A = Lerp(FrameTime() * 10, s.A, s:IsHovered() and 1 or 0)
            draw.RoundedBox(6, 0, 0, w, h, theme(2))
            if s.A > 0.01 then
                draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(color_white, 8 * s.A))
            end

            local x = Scale(10)
            local maxW = w - x - Scale(10)
            if s.FitW ~= maxW then
                s.FitW = maxW
                s.FitName = fitText(name, F.row, maxW)
                s.FitSummary = fitText(summary, F.rowsub, maxW)
            end

            draw.SimpleText(s.FitName, F.row, x, h / 2 - Scale(1), TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            draw.SimpleText(s.FitSummary, F.rowsub, x, h / 2 + Scale(1), MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
        row.DoClick = function() self:OutfitMenu(name) end
        row.DoRightClick = function() self:OutfitMenu(name) end
    end
end

function PANEL:OutfitMenu(name)
    local dropdown = XeninUI:DropdownPopup(gui.MousePos())
    dropdown:AddChoice("Load", function() if IsValid(self) then self:LoadOutfit(name) end end, color_white, XeninUI.Theme.Green)
    dropdown:AddChoice("Rename", function() if IsValid(self) then self:RenameOutfit(name) end end, color_white, ACCENT)
    dropdown:AddChoice("Delete", function() if IsValid(self) then self:DeleteOutfit(name) end end, color_white, XeninUI.Theme.Red)
end

function PANEL:PromptName(title, text, default, acceptLabel, callback)
    local q = TDLib("XeninUI.Query")
    q:SetSize(ScrW(), ScrH())
    q:SetCustomWidth(math.max(380, Scale(380)))
    q:SetBackgroundHeight(math.max(200, Scale(200)))
    q:SetTitle(title)
    q:SetText(text)
    q:SetInput(default or "", "Outfit name", false)
    q:SetAccept(acceptLabel, function(_, _, value)
        if IsValid(self) then callback(value) end
    end)
    q:SetDecline("Cancel", function() end)
    q:MakePopup()

    local entry = q.background and q.background.input and q.background.input.textentry
    if IsValid(entry) then
        entry:RequestFocus()
        entry.OnEnter = function()
            if IsValid(q) then q.background.accept:DoClick() end
        end
    end
end

function PANEL:CurrentOutfit()
    local st = snapshot()
    local weapons = {}
    for _, key in ipairs(st.weapons) do
        if not isRented(key) then weapons[#weapons + 1] = key end
    end

    return {
        name = "Outfit",
        timestamp = os.time(),
        primary_weapon = st.default,
        weapons = weapons,
        accessories = st.accessories,
        pet = st.pet,
    }
end

function PANEL:SaveOutfitPrompt()
    self:PromptName("Save Outfit", "Name this outfit", "", "Save", function(name)
        name = string.Trim(name or "")
        if name == "" then return end
        name = string.sub(name, 1, 32)

        local outfits = readOutfits()
        local function commit()
            if not IsValid(self) then return end
            local outfit = self:CurrentOutfit()
            outfit.name = name
            outfits[name] = outfit
            writeOutfits(outfits)
            self:RefreshOutfits()
        end

        if outfits[name] then
            XeninUI:SimpleQuery("Overwrite Outfit", "'" .. name .. "' already exists. Overwrite it?", "Overwrite", commit, "Cancel")
        else
            commit()
        end
    end)
end

function PANEL:RenameOutfit(name)
    self:PromptName("Rename Outfit", "New name for '" .. name .. "'", name, "Rename", function(newName)
        newName = string.Trim(newName or "")
        if newName == "" or newName == name then return end
        newName = string.sub(newName, 1, 32)

        local outfits = readOutfits()
        local outfit = outfits[name]
        if not outfit then return end

        local function commit()
            if not IsValid(self) then return end
            outfit.name = newName
            outfits[newName] = outfit
            outfits[name] = nil
            writeOutfits(outfits)
            self:RefreshOutfits()
        end

        if outfits[newName] then
            XeninUI:SimpleQuery("Overwrite Outfit", "'" .. newName .. "' already exists. Overwrite it?", "Overwrite", commit, "Cancel")
        else
            commit()
        end
    end)
end

function PANEL:DeleteOutfit(name)
    XeninUI:SimpleQuery("Delete Outfit", "Delete '" .. name .. "'?", "Delete", function()
        if not IsValid(self) then return end
        local outfits = readOutfits()
        outfits[name] = nil
        writeOutfits(outfits)
        self:RefreshOutfits()
    end, "Cancel")
end

function PANEL:LoadOutfit(name, retry)
    local outfit = readOutfits()[name]
    if not outfit then return end

    local inventory = inv()
    local st = snapshot()
    local sent = 0
    local function s(msg, key)
        if self:Send(msg, key) then sent = sent + 1 end
    end

    local want, have = {}, {}
    for _, key in ipairs(outfit.weapons or {}) do
        if inventory[key] and not isRented(key) then want[key] = true end
    end
    for _, key in ipairs(st.weapons) do have[key] = true end

    local wantAcc = {}
    for _, key in ipairs(outfit.accessories or {}) do
        if inventory[key] then wantAcc[key] = true end
    end

    local count = 0
    for _, key in ipairs(st.weapons) do
        if want[key] or isRented(key) then
            count = count + 1
        elseif isBooster(key) then
            if boosterActive(key) then s("BRS.Net.EquipBoostercard", key) end
        elseif itemEquipped(key) then
            s("BRS.Net.UnEquipUnboxingItem", key)
        end
    end

    for _, key in ipairs(st.accessories) do
        if not wantAcc[key] and itemEquipped(key) then s("BRS.Net.AccUnEquipUnboxingItem", key) end
    end

    for _, key in ipairs(outfit.weapons or {}) do
        if want[key] and not have[key] and count < MAX_WEAPONS then
            count = count + 1
            if isBooster(key) then
                if not boosterActive(key) then s("BRS.Net.EquipBoostercard", key) end
            elseif not itemEquipped(key) then
                s("BRS.Net.EquipUnboxingItem", key)
            end
        end
    end

    for _, key in ipairs(outfit.accessories or {}) do
        if wantAcc[key] and not itemEquipped(key) then s("BRS.Net.AccEquipUnboxingItem", key) end
    end

    local pet = outfit.pet
    if pet and inventory[pet] then
        if st.pet ~= pet then s("BRS.Net.PetEquipUnboxingItem", pet) end
    elseif st.pet then
        s("BRS.Net.PetUnEquipUnboxingItem", st.pet)
    end

    local default = outfit.primary_weapon
    if default and want[default] and st.default ~= default then
        s("BRS.Net.SetDefaultBoosterCard", default)
    end

    if sent == 0 then return end
    if not retry then self.PendingOutfit = name end

    for _, slot in ipairs(self.Slots) do self:SetPending(slot, true) end
    self:ArmFallback(#Q.items * SEND_GAP + 1.2)
end

function PANEL:SelectorItems(def, current, search)
    local inventory = inv()
    local items = {}

    for key in pairs(inventory) do
        if key ~= current and not isRented(key) then
            local cfg = itemConfig(key)
            if cfg then
                local ok, slots = false, nil

                if def.kind == "weapon" then
                    if isBooster(key) then
                        ok = not boosterActive(key)
                    elseif isPermWeapon(key, cfg) then
                        ok = not itemEquipped(key)
                    end
                elseif def.kind == "accessory" then
                    if cfg.Type == "Accessory" and not itemEquipped(key) then
                        slots = accessorySlotsOf(key)
                        ok = table.HasValue(slots, def.id)
                    end
                elseif def.kind == "pet" then
                    ok = isPet(cfg) and not itemEquipped(key)
                end

                if ok and (search == "" or string.find(string.lower(cfg.Name or ""), search, 1, true)) then
                    items[#items + 1] = { key = key, cfg = cfg, rarity = rarityIndex(cfg), slots = slots }
                end
            end
        end
    end

    table.sort(items, function(a, b)
        if a.rarity ~= b.rarity then return a.rarity > b.rarity end
        return (a.cfg.Name or "") < (b.cfg.Name or "")
    end)

    return items
end

function PANEL:OpenSelector(slot)
    if slot.Pending then return end

    local def = slot.Def
    local current = slot.Key
    local F = self.F

    local title = "Select Weapon"
    if def.kind == "accessory" then
        title = "Select " .. def.label
    elseif def.kind == "pet" then
        title = "Select Pet"
    end

    local popup = vgui.Create("XeninUI.Frame")
    popup:SetSize(math.floor(math.min(ScrW(), math.ceil(ScrH() * 16 / 9)) * 0.6), math.floor(ScrH() * 0.7))
    popup:Center()
    popup:MakePopup()
    popup:SetTitle(title)
    popup:SetAlpha(0)
    popup:AlphaTo(255, 0.18, 0)

    local pad = Scale(16)

    local search = popup:Add("XeninUI.TextEntry")
    search:Dock(TOP)
    search:SetTall(Scale(38))
    search:DockMargin(pad, Scale(10), pad, Scale(10))
    search:SetPlaceholder("Search...")
    search:SetFont(F.search)
    search:SetUpdateOnType(true)

    local scroll = popup:Add("bricks_server_scrollpanel_bar")
    scroll:Dock(FILL)
    scroll:DockMargin(pad, 0, pad, pad)

    local canvasW = popup:GetWide() - pad * 2 - 10
    local gap = Scale(10)
    local cols = math.max(2, math.floor((canvasW + gap) / (Scale(150) + gap)))
    local slotW = math.floor((canvasW - (cols - 1) * gap) / cols)
    local slotH = math.floor(slotW * 1.45)

    local grid = scroll:Add("DIconLayout")
    grid:Dock(TOP)
    grid:SetSpaceX(gap)
    grid:SetSpaceY(gap)

    local empty = scroll:Add("Panel")
    empty:Dock(TOP)
    empty:SetTall(Scale(80))
    empty:SetVisible(false)
    empty.Paint = function(s, w, h)
        draw.SimpleText("Nothing to equip", F.empty, w / 2, h / 2, FAINT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local function refresh()
        grid:Clear()

        local items = self:SelectorItems(def, current, string.lower(search:GetText() or ""))
        empty:SetVisible(#items == 0)

        for _, item in ipairs(items) do
            local card = grid:Add("bricks_server_unboxingmenu_itemslot_x")
            card:SetSize(slotW, slotH)
            card:FillPanel(item.key, 1, function()
                if IsValid(popup) then popup:Remove() end
                if IsValid(self) then self:Pick(slot, item.key) end
            end)

            if item.slots and #item.slots > 1 then
                local parts = {}
                for i, id in ipairs(item.slots) do parts[i] = string.upper(id) end
                card:AddTag(table.concat(parts, " + "), Color(30, 30, 30), MUTED)
            end
        end
    end

    search.OnValueChange = function() refresh() end
    refresh()
end

function PANEL:Pick(slot, key, retry)
    local def = slot.Def
    local current = slot.Key
    if current == key then return end
    if not retry then slot.Want = key end

    local sent = 0
    local function s(msg, k)
        if self:Send(msg, k) then sent = sent + 1 end
    end

    if def.kind == "weapon" then
        if current and not isRented(current) then
            if isBooster(current) then
                if boosterActive(current) then s("BRS.Net.EquipBoostercard", current) end
            elseif itemEquipped(current) then
                s("BRS.Net.UnEquipUnboxingItem", current)
            end
        end

        if isBooster(key) then
            if not boosterActive(key) then s("BRS.Net.EquipBoostercard", key) end
        elseif not itemEquipped(key) then
            s("BRS.Net.EquipUnboxingItem", key)
        end
    elseif def.kind == "accessory" then
        local bySlot = self.State and self.State.accessoryBySlot or {}
        local conflicts = {}

        for _, id in ipairs(accessorySlotsOf(key)) do
            local other = bySlot[id]
            if other and other ~= key then conflicts[other] = true end
        end
        if current and current ~= key then conflicts[current] = true end

        for other in pairs(conflicts) do
            if itemEquipped(other) then
                s("BRS.Net.AccUnEquipUnboxingItem", other)
                for _, o in ipairs(self.Slots) do
                    if o.Key == other then self:SetPending(o, true) end
                end
            end
        end

        if not itemEquipped(key) then s("BRS.Net.AccEquipUnboxingItem", key) end
    elseif def.kind == "pet" then
        if not itemEquipped(key) then s("BRS.Net.PetEquipUnboxingItem", key) end
    end

    if sent == 0 then return end

    self:SetPending(slot, true)
    self:ArmFallback(#Q.items * SEND_GAP + 1.2)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_player_x", PANEL, "DPanel")

