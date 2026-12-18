-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gang_deposit_x.lua
local PANEL = {}

local modelExists = {}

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

local function SortKeys(a, b)
    if isnumber(a) and isnumber(b) then return a < b end

    return tostring(a) < tostring(b)
end

local function InventoryItems()
    local out = {}
    if not BRICKS_SERVER.Func.IsSubModuleEnabled("essentials", "inventory") then return out end

    local inventory = LocalPlayer():BRS():GetInventory() or {}
    local keys = table.GetKeys(inventory)
    table.sort(keys, SortKeys)

    for _, key in ipairs(keys) do
        local v = inventory[key]
        if not istable(v) then continue end

        out[#out + 1] = { key = key, quantity = tonumber(v[1]) or 1, itemData = v[2] or {} }
    end

    return out
end

local function LoadoutItems()
    local out = {}

    for _, weapon in ipairs(LocalPlayer():GetWeapons()) do
        if not IsValid(weapon) then continue end

        local class = weapon:GetClass()
        local model = weapon:GetModel() or ""
        if GAMEMODE.Config.DisallowDrop[class] or model == "" then continue end

        out[#out + 1] = { key = class, quantity = 1, itemData = { "spawned_weapon", model, class } }
    end

    return out
end

local function Signature(list)
    local parts = {}

    for i, entry in ipairs(list) do
        local d = entry.itemData
        parts[i] = tostring(entry.key) .. ":" .. entry.quantity .. ":" .. tostring(d[1]) .. ":" .. tostring(d[2]) .. ":" .. tostring(d[3]) .. ":" .. tostring(d[4])
    end

    return table.concat(parts, "|")
end

local function Sources()
    local inventory, loadout = InventoryItems(), LoadoutItems()
    local sources = {}

    if #loadout > 0 then
        sources[#sources + 1] = { id = "loadout", label = "Loadout", items = loadout }
    end

    if #inventory > 0 then
        sources[#sources + 1] = { id = "inventory", label = "Inventory", items = inventory }
    end

    return sources, Signature(loadout) .. "#" .. Signature(inventory)
end

function PANEL:Init()
    local G = BRICKS_SERVER.GangUI
    local S = G.S

    self:SetSize(math.min(S(820), ScrW() - S(40)), math.min(S(600), ScrH() - S(40)))
    self:Center()
    self:SetTitle("Deposit items")
    self:MakePopup()
    self:SetAlpha(0)
    self:AlphaTo(255, 0.18, 0)

    local header = G.Header(self, "Deposit into gang storage", "Pick something to store for the whole gang")
    header:DockMargin(S(16), S(14), S(16), S(10))

    self.Body = vgui.Create("Panel", self)
    self.Body:Dock(FILL)
    self.Body:DockMargin(S(16), 0, S(16), S(16))

    self:RefreshPanel()
end

function PANEL:Deposit(source, entry)
    local G = BRICKS_SERVER.GangUI
    local name = tostring(ItemInfo(entry.itemData)[1] or "this item")

    if source == "inventory" then
        local label = entry.quantity > 1 and (name .. " x" .. entry.quantity) or name

        G.Confirm("Deposit item", "Deposit " .. label .. " from your inventory?", "Deposit", "confirm", function()
            net.Start("BRS.Net.GangDepositInventory")
                net.WriteUInt(entry.key, 10)
            net.SendToServer()
        end)

        return
    end

    G.Confirm("Deposit item", "Deposit " .. name .. " from your loadout?", "Deposit", "confirm", function()
        net.Start("BRS.Net.GangDepositLoadout")
            net.WriteString(entry.itemData[3])
        net.SendToServer()
    end)
end

function PANEL:RefreshPanel()
    local G = BRICKS_SERVER.GangUI
    local S = G.S

    local body = self.Body
    if not IsValid(body) then return end

    body:Clear()

    local sources, signature = Sources()
    self.Signature = signature

    local active
    for _, source in ipairs(sources) do
        if source.id == self.Source then active = source end
    end
    active = active or sources[1]

    if not active then
        local card = G.Card(body)
        card:Dock(FILL)
        G.Empty(card, "Nothing to deposit")
        return
    end

    self.Source = active.id

    local tabs = G.Tabs(body, sources, function()
        return self.Source
    end, function(id)
        self.Source = id
        self:RefreshPanel()
    end)
    tabs:DockMargin(0, 0, 0, S(10))

    local card = G.Card(body)
    card:Dock(FILL)
    card:DockPadding(S(12), S(12), S(6), S(12))

    local scroll = G.Scroll(card)
    local grid = Grid(scroll)
    local sourceID = active.id

    for _, entry in ipairs(active.items) do
        ItemCard(grid, scroll, entry.itemData, entry.quantity, function()
            if IsValid(self) then self:Deposit(sourceID, entry) end
        end)
    end

    grid:InvalidateLayout()
end

function PANEL:Think()
    if self.BaseClass.Think then
        self.BaseClass.Think(self)
    end

    if (self.NextPoll or 0) > RealTime() then return end
    self.NextPoll = RealTime() + 0.5

    local _, signature = Sources()
    if signature ~= self.Signature then
        self:RefreshPanel()
    end
end

vgui.Register("bricks_server_gang_deposit_x", PANEL, "XeninUI.Frame")

