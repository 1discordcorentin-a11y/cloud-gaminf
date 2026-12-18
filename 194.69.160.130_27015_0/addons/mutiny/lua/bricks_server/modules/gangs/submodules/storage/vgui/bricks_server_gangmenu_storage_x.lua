-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/submodules/storage/vgui/bricks_server_gangmenu_storage_x.lua
local PANEL = {}

local modelExists = {}

local function MaxSlots()
    local info = BRICKS_SERVER.Func.GangGetUpgradeInfo(LocalPlayer():GetGangID(), "StorageSlots")

    return tonumber(info and info[1]) or 0
end

local function HasModel(path)
    if not isstring(path) or path == "" then return false end

    if modelExists[path] == nil then
        modelExists[path] = file.Exists(path, "GAME")
    end

    return modelExists[path]
end

local function ItemInfo(itemData)
    local cfg = BRICKS_SERVER.Func.GetInvTypeCFG(itemData[1] or "")
    local getInfo = cfg.GetInfo or BRICKS_SERVER.DEVCONFIG.INVENTORY.DefaultEntFuncs.GetInfo

    return getInfo(itemData) or {}
end

local function RarityColor(rarity)
    local C = BRICKS_SERVER.GangUI.C
    if not rarity then return C.Body end

    local info = BRICKS_SERVER.Func.GetRarityInfo(rarity)
    if not info or info[2] == "Rainbow" then return C.Text end

    return BRICKS_SERVER.Func.GetRarityColor(info) or C.Body
end

local function WellRect(w, h)
    local S = BRICKS_SERVER.GangUI.S
    local pad = S(8)

    return pad, pad, w - pad * 2, math.max(0, h - pad - S(34))
end

local function ModelPanel(parent, itemData)
    local mdl = vgui.Create("DModelPanel", parent)
    mdl:SetMouseInputEnabled(false)
    mdl:SetModel(itemData[2])
    mdl:SetFOV(50)
    mdl:SetAmbientLight(Color(70, 70, 70))
    mdl:SetDirectionalLight(BOX_TOP, Color(215, 215, 215))
    mdl:SetDirectionalLight(BOX_FRONT, Color(170, 170, 170))
    mdl:SetDirectionalLight(BOX_RIGHT, Color(90, 90, 90))
    mdl:SetDirectionalLight(BOX_LEFT, Color(40, 40, 40))
    mdl.LayoutEntity = function() end

    local cfg = BRICKS_SERVER.Func.GetInvTypeCFG(itemData[1] or "")
    local display = cfg.ModelDisplay or BRICKS_SERVER.DEVCONFIG.INVENTORY.DefaultEntFuncs.ModelDisplay
    display(mdl, itemData)

    return mdl
end

local function Grid(scroll)
    local S = BRICKS_SERVER.GangUI.S

    local grid = vgui.Create("Panel")
    scroll:Add(grid)
    grid:Dock(TOP)
    grid:DockMargin(0, 0, S(6), 0)
    grid.Cards = {}
    grid.PerformLayout = function(s, w, h)
        local gap = S(8)
        local cols = math.max(1, math.floor((w + gap) / (S(150) + gap)))
        local cw = math.max(1, math.floor((w - gap * (cols - 1)) / cols))
        local ch = math.Round(cw * 1.25)

        for i, card in ipairs(s.Cards) do
            if not IsValid(card) then continue end

            local col = (i - 1) % cols
            local row = math.floor((i - 1) / cols)
            card:SetPos(col * (cw + gap), row * (ch + gap))
            card:SetSize(cw, ch)
        end

        local rows = math.ceil(#s.Cards / cols)
        local tall = rows > 0 and (rows * ch + (rows - 1) * gap) or 0

        if h ~= tall then
            s:SetTall(tall)
            if IsValid(scroll) then scroll:InvalidateLayout() end
        end
    end

    return grid
end

local function ItemCard(grid, scroll, itemData, quantity, onClick)
    local G = BRICKS_SERVER.GangUI
    local S, jf, C = G.S, G.Font, G.C

    local info = ItemInfo(itemData)
    local name = tostring(info[1] or "Unknown")
    local nameCol = RarityColor(info[3])
    local hasModel = HasModel(itemData[2])
    local tag = quantity > 1 and ("x" .. quantity) or nil

    local card = vgui.Create("DButton", grid)
    card:SetText("")
    card:SetCursor(onClick and "hand" or "arrow")
    grid.Cards[#grid.Cards + 1] = card

    card.Paint = function(s, w, h)
        local x, y, ww, wh = WellRect(w, h)

        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
        G.PaintWell(x, y, ww, wh, S(6))

        if not hasModel then
            draw.SimpleText("No preview", jf(13), x + ww / 2, y + wh / 2, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        draw.SimpleText(G.Fit(name, jf(15), w - S(16)), jf(15), w / 2, y + wh + (h - y - wh) / 2, nameCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if onClick then
            G.HoverOverlay(s, w, h, S(6))
        end
    end

    card.PaintOver = function(s, w, h)
        if not tag then return end

        local x, y, ww = WellRect(w, h)
        G.Pill(x + ww - G.PillWidth(tag) - S(6), y + S(6), tag, C.Body, false)
    end

    card.PerformLayout = function(s, w, h)
        if not IsValid(s.Model) then return end

        local x, y, ww, wh = WellRect(w, h)
        s.Model:SetPos(x + S(4), y + S(4))
        s.Model:SetSize(math.max(1, ww - S(8)), math.max(1, wh - S(8)))
    end

    card.Think = function(s)
        if not hasModel then return end
        if (s.NextGate or 0) > RealTime() then return end
        s.NextGate = RealTime() + 0.15

        local h = s:GetTall()
        local _, sy = s:LocalToScreen(0, 0)
        local _, ly = scroll:LocalToScreen(0, 0)
        local inside = h > 1 and sy + h > ly - h and sy < ly + scroll:GetTall() + h

        if inside and not IsValid(s.Model) then
            s.Model = ModelPanel(s, itemData)
            s:InvalidateLayout(true)
        elseif not inside and IsValid(s.Model) then
            s.Model:Remove()
            s.Model = nil
        end
    end

    card.DoClick = function(s)
        if onClick then onClick(s) end
    end

    return card
end

local function EmptySlot(grid)
    local G = BRICKS_SERVER.GangUI

    local slot = vgui.Create("Panel", grid)
    grid.Cards[#grid.Cards + 1] = slot
    slot.Paint = function(s, w, h)
        G.PaintWell(0, 0, w, h, G.S(6))
        draw.SimpleText("Empty", G.Font(14), w / 2, h / 2, G.C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    return slot
end

local function SlotActions(slot, itemData, quantity)
    local G = BRICKS_SERVER.GangUI
    local cfg = BRICKS_SERVER.Func.GetInvTypeCFG(itemData[1] or "")
    local options = {}

    options[#options + 1] = { "Drop", function()
        net.Start("BRS.Net.GangStorageDrop")
            net.WriteUInt(1, 8)
            net.WriteUInt(slot, 10)
        net.SendToServer()
    end }

    if cfg.OnUse then
        options[#options + 1] = { "Use", function()
            net.Start("BRS.Net.GangStorageUse")
                net.WriteUInt(slot, 10)
            net.SendToServer()
        end, G.C.Green }
    end

    if cfg.CanDropMultiple and quantity > 1 then
        options[#options + 1] = { "Drop all", function()
            net.Start("BRS.Net.GangStorageDrop")
                net.WriteUInt(math.min(quantity, 255), 8)
                net.WriteUInt(slot, 10)
            net.SendToServer()
        end }
    end

    G.Menu(options)
end

function PANEL:Init()
end

function PANEL:BuildGrid()
    local G = BRICKS_SERVER.GangUI
    local S = G.S

    local scroll = self.Scroll
    if not IsValid(scroll) then return end

    scroll:Clear()

    local gang = G.Gang()
    local storage = (gang and gang.Storage) or {}
    local slots = MaxSlots()

    if slots <= 0 then
        G.Empty(scroll, "No storage slots", "Buy slots in Upgrades", S(160))
        return
    end

    local grid = Grid(scroll)
    local canWithdraw = G.Can("WithdrawItem")

    for i = 1, slots do
        local entry = storage[i]

        if entry then
            local itemData = entry[2] or {}
            local quantity = tonumber(entry[1]) or 1

            ItemCard(grid, scroll, itemData, quantity, canWithdraw and function()
                SlotActions(i, itemData, quantity)
            end or nil)
        else
            EmptySlot(grid)
        end
    end

    grid:InvalidateLayout()
end

function PANEL:FillPanel()
    local G = BRICKS_SERVER.GangUI
    local S = G.S

    G.Page(self)

    local gang = G.Gang()
    if not gang then return end

    local header = G.Header(self, "Storage", function()
        local g = G.Gang() or gang
        return table.Count(g.Storage or {}) .. " of " .. MaxSlots() .. " slots used"
    end)

    if G.Can("DepositItem") then
        header:AddButton("Deposit items", "confirm", function()
            if IsValid(BRICKS_SERVER_GANGDEPOSIT) then
                BRICKS_SERVER_GANGDEPOSIT:Remove()
            end

            BRICKS_SERVER_GANGDEPOSIT = vgui.Create("bricks_server_gang_deposit_x")
        end)
    end

    local card = G.Card(self)
    card:Dock(FILL)
    card:DockPadding(S(12), S(12), S(6), S(12))

    self.Scroll = G.Scroll(card)

    function self.RefreshPanel()
        if IsValid(self) then self:BuildGrid() end
    end

    self:BuildGrid()

    hook.Add("BRS.Hooks.RefreshGang", self, function(self2, valuesChanged)
        if not IsValid(self2) then
            hook.Remove("BRS.Hooks.RefreshGang", self2)
            return
        end

        if valuesChanged and (valuesChanged["Storage"] or valuesChanged["Upgrades"]) then
            self2:BuildGrid()
        end
    end)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_storage_x", PANEL, "DPanel")

