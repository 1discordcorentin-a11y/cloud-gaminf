-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/submodules/printers/vgui/bricks_server_gangmenu_printers_x.lua
local PANEL = {}

local MODEL = "models/ogl/ogl_bricksprinterrack.mdl"
local lastIndex = 1
local lastServer = {}
local upgradeMat

local function GUI()
    return BRICKS_SERVER.GangUI
end

local function Config()
    return BRICKS_SERVER.CONFIG.GANGPRINTERS or {}
end

local function Slots()
    return tonumber(BRICKS_SERVER.DEVCONFIG.GangPrinterSlots) or 0
end

local function PrinterKeys()
    local keys = {}
    for k in pairs(Config().Printers or {}) do
        if isnumber(k) then keys[#keys + 1] = k end
    end
    table.sort(keys)

    return keys
end

local function SortedKeys(tbl)
    local keys = {}
    for key in pairs(tbl or {}) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)

    return keys
end

local function Owned(k)
    local gang = GUI().Gang()

    return gang and (gang.Printers or {})[k] or nil
end

local function Bank()
    local gang = GUI().Gang()

    return tonumber(gang and gang.Money) or 0
end

local function GangLevel()
    return tonumber(BRICKS_SERVER.Func.GangGetLevel(LocalPlayer():GetGangID())) or 0
end

local function Short(cost)
    local bank = Bank()
    if bank >= cost then return nil end

    return GUI().Money(cost - bank) .. " short"
end

local function Pretty(name, fallback)
    name = tostring(name or fallback or "")
    if name ~= string.upper(name) or name == string.lower(name) then return name end
    if fallback and fallback ~= "" then return fallback end

    return string.upper(string.sub(name, 1, 1)) .. string.lower(string.sub(name, 2))
end

local function Icon(dev)
    if dev and type(dev.Icon) == "IMaterial" and not dev.Icon:IsError() then return dev.Icon end

    upgradeMat = upgradeMat or Material("bricks_server/gangprinter_upgrade.png", "smooth")

    return upgradeMat
end

local function Ready(page)
    local now = RealTime()
    if (page.NextSend or 0) > now then return false end
    page.NextSend = now + 0.3

    return true
end

local function ServerUpgrades()
    local cfg = Config().ServerUpgrades or {}
    local devs = BRICKS_SERVER.DEVCONFIG.GangServerUpgradeTypes or {}
    local list = {}

    for _, key in ipairs(SortedKeys(cfg)) do
        local val, dev = cfg[key], devs[key]
        if dev and istable(val) and istable(val.Tiers) and #val.Tiers > 0 then
            list[#list + 1] = { key = key, tiers = val.Tiers, name = Pretty(val.Name, dev.Name), icon = Icon(dev) }
        end
    end

    return list
end

local function RackUpgrades()
    local cfg = Config().Upgrades or {}
    local devs = BRICKS_SERVER.DEVCONFIG.GangPrinterUpgradeTypes or {}
    local list = {}

    for _, key in ipairs(SortedKeys(cfg)) do
        local val, dev = cfg[key], devs[key]
        if not dev or not istable(val) then continue end
        if istable(val.Tiers) and #val.Tiers == 0 then continue end

        list[#list + 1] = { key = key, val = val, name = Pretty(val.Name, dev.Name), icon = Icon(dev) }
    end

    return list
end

local function ServerState(pd, i)
    local servers = (pd and pd.Servers) or {}
    if servers[i] then return "owned" end
    if i == #servers + 1 then return "next" end

    return "locked"
end

local function ServerProgress(server, upgrades)
    local cur, max = 0, 0

    for _, up in ipairs(upgrades) do
        max = max + #up.tiers
        cur = cur + math.min(#up.tiers, tonumber(server and server[up.key]) or 0)
    end

    return cur, max
end

local function UpgradeRow(parent, opts)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local height = opts.height or S(64)
    local btnH = S(36)

    local row = vgui.Create("Panel", parent)
    row:Dock(TOP)
    row:SetTall(height)
    row:DockMargin(0, 0, 0, S(8))
    row:DockPadding(0, 0, S(12), 0)
    row.St = {}

    local btn = G.Button(row, "", "disabled", function()
        if row.St.done then return end
        opts.onBuy()
    end)
    btn:Dock(RIGHT)
    btn:SetWide(opts.buttonW or S(180))
    btn:DockMargin(S(12), math.floor((height - btnH) / 2), 0, math.ceil((height - btnH) / 2))

    row.Think = function(s)
        local st = s.St
        opts.fill(st)

        local label = st.done and (st.doneText or "Maxed") or st.label
        local kind = st.done and "disabled" or st.kind

        if btn.Label ~= label then btn.Label = label end
        if btn.Kind ~= kind then btn:SetKind(kind) end
    end
    row:Think()

    row.Paint = function(s, w, h)
        local st = s.St
        G.PaintRow(s, w, h, false, false)

        local well = math.min(S(44), h - S(20))
        local wx, wy = S(10), math.floor((h - well) / 2)
        G.PaintWell(wx, wy, well, well, S(6))

        if opts.icon then
            local size = math.Round(well * 0.6)
            surface.SetDrawColor(C.Body.r, C.Body.g, C.Body.b, 255)
            surface.SetMaterial(opts.icon)
            surface.DrawTexturedRect(wx + (well - size) / 2, wy + (well - size) / 2, size, size)
        end

        local x = wx + well + S(12)
        local right = btn:GetX() - S(16)
        local top = math.floor(h / 2) - S(10)

        local status, statusCol
        if st.max and st.max > 0 then
            status = st.done and "Maxed" or ("Tier " .. (st.cur or 0) .. " of " .. st.max)
            statusCol = st.done and C.Green or C.Muted
        else
            status = st.done and (st.doneText or "Active") or "Not unlocked"
            statusCol = st.done and C.Green or C.Muted
        end

        local sw = G.TextW(status, jf(13))
        draw.SimpleText(status, jf(13), right, top, statusCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(G.Fit(opts.name, jf(16), math.max(S(40), right - x - sw - S(12))), jf(16), x, top, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local by = math.floor(h / 2) + S(6)
        if st.max and st.max > 0 then
            G.Steps(x, by, math.max(S(20), right - x), S(8), st.cur or 0, st.max, st.done and C.Green or XeninUI.Theme.Accent)
        else
            G.Bar(x, by, math.max(S(20), right - x), S(8), st.done and 1 or 0, C.Green)
        end
    end

    return row
end

function PANEL:Init()
end

function PANEL:BuildStage(parent, k)
    local G = GUI()
    local S = G.S

    local stage = vgui.Create("Panel", parent)
    stage:Dock(FILL)
    stage.Paint = function(s, w, h)
        G.PaintStage(w, h)
    end

    local mdl = vgui.Create("DModelPanel", stage)
    mdl:Dock(FILL)
    mdl:DockMargin(S(12), S(8), S(12), S(12))
    mdl:SetMouseInputEnabled(false)
    mdl:SetModel(MODEL)
    mdl:SetAmbientLight(Color(70, 70, 70))
    mdl:SetDirectionalLight(BOX_TOP, Color(215, 215, 215))
    mdl:SetDirectionalLight(BOX_FRONT, Color(170, 170, 170))
    mdl:SetDirectionalLight(BOX_RIGHT, Color(90, 90, 90))
    mdl:SetDirectionalLight(BOX_LEFT, Color(40, 40, 40))

    mdl.LayoutEntity = function(s, e)
        s:RunAnimation()
        e:SetAngles(Angle(0, (RealTime() * 14) % 360, 0))
    end

    mdl.PreDrawModel = function(s, e)
        render.ClearDepth()
        return true
    end

    mdl.PerformLayout = function(s, w, h)
        if w <= 0 or h <= 0 then return end
        G.FrameModel(s, math.max(1.15, 0.9 * h / w))
    end

    local ent = mdl.Entity
    if IsValid(ent) then
        local pd = Owned(k)

        if pd then
            local maxCooling = #((((Config().ServerUpgrades or {}).Cooling) or {}).Tiers or {})

            for key, val in pairs(pd.Servers or {}) do
                if not val then continue end

                ent:SetBodygroup(key, 1)

                local coolingBought = tonumber(val.Cooling) or 0
                if maxCooling > 0 and coolingBought >= maxCooling / 2 then
                    ent:SetBodygroup(8 + ((key - 1) * 2), 1)

                    if coolingBought >= maxCooling then
                        ent:SetBodygroup(8 + ((key - 1) * 2) + 1, 1)
                    end
                end
            end

            if pd.Upgrades and pd.Upgrades["RGB"] then
                ent:SetBodygroup(7, 1)
            end
        end

        ent:SetSequence("fanson")
        ent:SetPlaybackRate(5)
    end

    return stage
end

function PANEL:BuildRack(card, k, cfg)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local name = cfg.Name or ("Printer " .. k)
    local owned = Owned(k) ~= nil
    local slots = Slots()

    if not owned then
        local price = tonumber(cfg.Price) or 0

        local buyBar = vgui.Create("Panel", card)
        buyBar:Dock(BOTTOM)
        buyBar:SetTall(S(40))

        local buy = G.Button(buyBar, "Buy rack", "confirm", function()
            if Owned(k) then return end

            G.Confirm("Buy printer rack", "Buy " .. name .. " for " .. G.Money(price) .. " from the gang bank?", "Buy", "confirm", function()
                if Owned(k) or not G.Can("PurchasePrinters") then return end

                net.Start("BRS.Net.GangPrinterPurchase")
                    net.WriteUInt(k, 8)
                net.SendToServer()
            end)
        end)
        buy:Dock(FILL)

        buyBar.Think = function(s)
            local label, kind = "Buy rack", "confirm"

            if not G.Can("PurchasePrinters") then
                label, kind = "No permission", "disabled"
            else
                local short = Short(price)
                if short then label, kind = short, "disabled" end
            end

            if buy.Label ~= label then buy.Label = label end
            if buy.Kind ~= kind then buy:SetKind(kind) end
        end
        buyBar:Think()

        local info = vgui.Create("Panel", card)
        info:Dock(BOTTOM)
        info:SetTall(S(74))
        info:DockMargin(0, S(12), 0, S(10))
        info.Paint = function(s, w, h)
            G.Kick("Price", S(2), 0)
            G.Num(G.Money(price), jf(24), S(2), S(18), C.Green)

            if slots > 0 then
                draw.SimpleText(G.Fit("Comes with one server, room for " .. slots, jf(14), w - S(4)), jf(14), S(2), h, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            end
        end
    else
        local placeBar = vgui.Create("Panel", card)
        placeBar:Dock(BOTTOM)
        placeBar:SetTall(S(40))

        local place = G.Button(placeBar, "Place rack", "confirm", function()
            if not Owned(k) or not G.Can("PlacePrinters") then return end
            if not Ready(self) then return end

            net.Start("BRS.Net.GangPrinterPlace")
                net.WriteUInt(k, 8)
            net.SendToServer()
        end)
        place:Dock(FILL)

        placeBar.Think = function(s)
            local can = G.Can("PlacePrinters")
            local label, kind = can and "Place rack" or "No permission", can and "confirm" or "disabled"

            if place.Label ~= label then place.Label = label end
            if place.Kind ~= kind then place:SetKind(kind) end
        end
        placeBar:Think()

        local rack = RackUpgrades()
        if #rack > 0 then
            local holder = vgui.Create("Panel", card)
            holder:Dock(BOTTOM)
            holder:DockMargin(0, S(12), 0, S(4))

            G.Section(holder, "Rack upgrades", nil, true):DockMargin(0, 0, 0, S(6))

            for _, up in ipairs(rack) do
                self:RackRow(holder, k, up)
            end

            holder:SetTall(S(22) + S(6) + #rack * (S(56) + S(8)))
        end
    end

    local stage = self:BuildStage(card, k)

    return stage
end

function PANEL:RackRow(parent, k, up)
    local G = GUI()
    local S = G.S
    local key, val = up.key, up.val

    local fill, buy

    if val.Tiers then
        local tiers = val.Tiers

        fill = function(st)
            local pd = Owned(k)
            local cur = tonumber(((pd and pd.Upgrades) or {})[key]) or 0
            local max = #tiers

            st.cur, st.max = math.min(cur, max), max
            st.done = cur >= max
            st.doneText = "Maxed"
            if st.done then return end

            local cost = tonumber((tiers[cur + 1] or {}).Price) or 0

            if not G.Can("UpgradePrinters") then
                st.label, st.kind = "No permission", "disabled"
            else
                local short = Short(cost)
                st.label, st.kind = short or ("Upgrade " .. G.Money(cost)), short and "disabled" or "raised"
            end
        end

        buy = function()
            local pd = Owned(k)
            if not pd or (tonumber((pd.Upgrades or {})[key]) or 0) >= #tiers then return end
            if not Ready(self) then return end

            net.Start("BRS.Net.GangPrinterBuyUpgrade")
                net.WriteUInt(k, 8)
                net.WriteString(key)
            net.SendToServer()
        end
    else
        fill = function(st)
            local pd = Owned(k)
            local cost = tonumber(val.Price) or 0

            st.cur, st.max = nil, nil
            st.done = ((pd and pd.Upgrades) or {})[key] and true or false
            st.doneText = "Active"
            if st.done then return end

            if not G.Can("UpgradePrinters") then
                st.label, st.kind = "No permission", "disabled"
            else
                local short = Short(cost)
                st.label, st.kind = short or (val.Price and ("Unlock " .. G.Money(cost)) or "Unlock"), short and "disabled" or "raised"
            end
        end

        buy = function()
            local pd = Owned(k)
            if not pd or (pd.Upgrades or {})[key] then return end
            if not Ready(self) then return end

            net.Start("BRS.Net.GangPrinterBuyUpgrade")
                net.WriteUInt(k, 8)
                net.WriteString(key)
            net.SendToServer()
        end
    end

    return UpgradeRow(parent, { name = up.name, icon = up.icon, height = S(56), buttonW = S(170), fill = fill, onBuy = buy })
end

function PANEL:BuildTiles(card, k, upgrades)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C
    local slots = Slots()

    local bar = vgui.Create("Panel", card)
    bar:Dock(TOP)
    bar:SetTall(S(58))
    bar:DockMargin(0, 0, 0, S(12))

    local tiles = {}

    for i = 1, slots do
        local tile = vgui.Create("DButton", bar)
        tile:SetText("")
        tile.Paint = function(s, w, h)
            local pd = Owned(k)
            local state = ServerState(pd, i)
            local sel = self.ServerSel == i

            local bg = C.Row
            if sel then
                bg = XeninUI.Theme.Accent
            elseif state == "locked" then
                bg = XeninUI.Theme.Background
            end

            draw.RoundedBox(S(6), 0, 0, w, h, bg)
            if not sel then G.HoverOverlay(s, w, h, S(6)) end

            local titleCol = sel and C.Text or (state == "locked" and C.Faint or C.Body)
            draw.SimpleText("Server " .. i, jf(15), w / 2, h / 2 - S(9), titleCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local sub, subCol
            if state == "owned" then
                local cur, max = ServerProgress(pd.Servers[i], upgrades)
                if max > 0 and cur >= max then
                    sub, subCol = "Maxed", sel and C.Text or C.Green
                else
                    sub, subCol = cur .. " of " .. max, sel and C.Text or C.Muted
                end
            elseif state == "next" then
                local price = tonumber(((Config().Printers[k] or {}).ServerPrices or {})[i]) or 0
                sub, subCol = G.Money(price), sel and C.Text or C.Green
            else
                sub, subCol = "Locked", sel and C.Text or C.Faint
            end

            draw.SimpleText(G.Fit(sub, jf(13), w - S(8)), jf(13), w / 2, h / 2 + S(10), subCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        tile.DoClick = function()
            if self.ServerSel == i then return end

            surface.PlaySound("UI/buttonclick.wav")
            self.ServerSel = i
            lastServer[k] = i
            self:BuildDetail(k, upgrades)
        end

        tiles[#tiles + 1] = tile
    end

    bar.PerformLayout = function(s, w, h)
        local gap = S(6)
        local tw = math.floor((w - gap * (#tiles - 1)) / math.max(1, #tiles))

        for i, tile in ipairs(tiles) do
            local x = (i - 1) * (tw + gap)
            tile:SetPos(x, 0)
            tile:SetSize(i == #tiles and (w - x) or tw, h)
        end
    end
end

function PANEL:BuildDetail(k, upgrades)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local detail = self.Detail
    if not IsValid(detail) then return end
    detail:Clear()

    local i = self.ServerSel or 1
    local pd = Owned(k)
    local state = ServerState(pd, i)

    if state == "locked" then
        G.Empty(detail, "Server " .. i .. " is locked", "Buy server " .. (#((pd and pd.Servers) or {}) + 1) .. " first, servers unlock in order")
        return
    end

    if state == "next" then
        local price = tonumber(((Config().Printers[k] or {}).ServerPrices or {})[i]) or 0

        local box = vgui.Create("Panel", detail)
        box:Dock(FILL)
        box.Paint = function(s, w, h)
            local cy = math.floor(h / 2) - S(56)
            draw.SimpleText("Server " .. i .. " is empty", jf(20), w / 2, cy, C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Every server you add prints on its own", jf(14), w / 2, cy + S(26), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            G.Num(G.Money(price), jf(24), w / 2, cy + S(62), C.Green, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local buy = G.Button(box, "Buy server " .. i, "confirm", function()
            local current = Owned(k)
            if not current or ServerState(current, i) ~= "next" then return end

            G.Confirm("Buy server", "Buy server " .. i .. " for " .. G.Money(price) .. " from the gang bank?", "Buy", "confirm", function()
                local now = Owned(k)
                if not now or ServerState(now, i) ~= "next" or not Ready(self) then return end

                net.Start("BRS.Net.GangPrinterBuyServer")
                    net.WriteUInt(k, 8)
                    net.WriteUInt(i, 4)
                net.SendToServer()
            end)
        end)
        buy:SetSize(S(240), S(40))

        box.PerformLayout = function(s, w, h)
            buy:SetPos(math.floor((w - buy:GetWide()) / 2), math.floor(h / 2) - S(56) + S(92))
        end

        box.Think = function(s)
            local label, kind = "Buy server " .. i, "confirm"

            if not G.Can("PurchasePrinters") then
                label, kind = "No permission", "disabled"
            else
                local short = Short(price)
                if short then label, kind = short, "disabled" end
            end

            if buy.Label ~= label then buy.Label = label end
            if buy.Kind ~= kind then buy:SetKind(kind) end
        end
        box:Think()

        return
    end

    local title = vgui.Create("Panel", detail)
    title:Dock(TOP)
    title:SetTall(S(30))
    title:DockMargin(0, 0, 0, S(8))
    title.Paint = function(s, w, h)
        local current = Owned(k)
        local cur, max = ServerProgress(current and current.Servers and current.Servers[i], upgrades)

        draw.SimpleText("Server " .. i, jf(20), S(2), h / 2, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(cur .. " of " .. max .. " tiers bought", jf(14), w - S(2), h / 2, (max > 0 and cur >= max) and C.Green or C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    if #upgrades == 0 then
        G.Empty(detail, "No server upgrades set up")
        return
    end

    for _, up in ipairs(upgrades) do
        local key, tiers = up.key, up.tiers

        UpgradeRow(detail, {
            name = up.name,
            icon = up.icon,
            height = S(64),
            buttonW = S(190),
            fill = function(st)
                local current = Owned(k)
                local server = current and current.Servers and current.Servers[i]
                local cur = tonumber(server and server[key]) or 0
                local max = #tiers

                st.cur, st.max = math.min(cur, max), max
                st.done = cur >= max
                st.doneText = "Maxed"
                if st.done then return end

                local nextTier = tiers[cur + 1] or {}
                local cost = tonumber(nextTier.Price) or 0

                if not G.Can("UpgradePrinters") then
                    st.label, st.kind = "No permission", "disabled"
                elseif nextTier.Level and GangLevel() < nextTier.Level then
                    st.label, st.kind = "Needs level " .. nextTier.Level, "disabled"
                else
                    local short = Short(cost)
                    st.label, st.kind = short or ("Upgrade " .. G.Money(cost)), short and "disabled" or "raised"
                end
            end,
            onBuy = function()
                local current = Owned(k)
                local server = current and current.Servers and current.Servers[i]
                if not server or (tonumber(server[key]) or 0) >= #tiers then return end
                if not Ready(self) then return end

                net.Start("BRS.Net.GangPrinterBuyServerUpgrade")
                    net.WriteUInt(k, 8)
                    net.WriteUInt(i, 3)
                    net.WriteString(key)
                net.SendToServer()
            end,
        })
    end
end

function PANEL:DefaultServer(k, upgrades)
    local pd = Owned(k)
    local slots = Slots()
    local remembered = lastServer[k]

    if remembered and remembered >= 1 and remembered <= slots then return remembered end

    local servers = (pd and pd.Servers) or {}
    for i = 1, slots do
        if servers[i] then
            local cur, max = ServerProgress(servers[i], upgrades)
            if cur < max then return i end
        end
    end

    if #servers < slots then return #servers + 1 end

    return 1
end

function PANEL:FillPanel()
    local G = GUI()
    local S, C = G.S, G.C

    G.Page(self)

    hook.Add("BRS.Hooks.RefreshGang", self, function(self2, valuesChanged)
        if not IsValid(self2) then
            hook.Remove("BRS.Hooks.RefreshGang", self2)
            return
        end

        if valuesChanged and valuesChanged["Printers"] then
            self2:FillPanel()
        end
    end)

    local gang = G.Gang()
    if not gang then return end

    local keys = PrinterKeys()

    local header = G.Header(self, "Printers", function()
        local owned = 0
        for _, key in ipairs(keys) do
            if Owned(key) then owned = owned + 1 end
        end

        if #keys == 0 then return "Your server has no gang printers set up" end

        return "Your gang owns " .. owned .. " of " .. #keys .. (#keys == 1 and " rack" or " racks")
    end)
    header:AddStat("Gang bank", function()
        return G.Money(Bank())
    end, C.Green)

    if #keys == 0 then
        G.Empty(self, "No printers", "The server has no gang printers set up")
        return
    end

    local index = math.Clamp(self.Selected or lastIndex, 1, #keys)
    self.Selected = index
    lastIndex = index

    local k = keys[index]
    local cfg = Config().Printers[k] or {}
    local owned = Owned(k) ~= nil

    if #keys > 1 then
        local items = {}
        for i, key in ipairs(keys) do
            items[#items + 1] = { id = i, label = (Config().Printers[key] or {}).Name or ("Printer " .. i) }
        end

        local tabs = G.Tabs(self, items, function() return self.Selected end, function(id)
            self.Selected = id
            lastIndex = id
            self:FillPanel()
        end)
        tabs:DockMargin(0, 0, 0, S(10))
    end

    local body = vgui.Create("Panel", self)
    body:Dock(FILL)

    local left = G.Card(body)
    left:Dock(LEFT)
    left:DockMargin(0, 0, S(10), 0)

    G.Section(left, cfg.Name or ("Printer " .. index), function()
        return Owned(k) and "Owned" or "Not owned"
    end, true):DockMargin(0, 0, 0, S(8))

    self:BuildRack(left, k, cfg)

    local right = G.Card(body)
    right:Dock(FILL)

    body.PerformLayout = function(s, w, h)
        left:SetWide(math.Clamp(math.floor(w * 0.4), S(340), S(460)))
    end

    local upgrades = ServerUpgrades()
    local slots = Slots()

    G.Section(right, "Servers", function()
        local pd = Owned(k)
        return #((pd and pd.Servers) or {}) .. " of " .. slots .. " bought"
    end, true):DockMargin(0, 0, 0, S(8))

    if not owned then
        G.Empty(right, "Buy this rack to add servers", slots > 0 and ("It comes with one server and has room for " .. slots) or nil)
        return
    end

    if slots <= 0 then
        G.Empty(right, "This rack has no server slots")
        return
    end

    self.ServerSel = math.Clamp(self.ServerSel and self.ServerKey == k and self.ServerSel or self:DefaultServer(k, upgrades), 1, slots)
    self.ServerKey = k
    lastServer[k] = self.ServerSel

    self:BuildTiles(right, k, upgrades)

    local detail = vgui.Create("Panel", right)
    detail:Dock(FILL)
    self.Detail = detail

    self:BuildDetail(k, upgrades)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_printers_x", PANEL, "DPanel")

