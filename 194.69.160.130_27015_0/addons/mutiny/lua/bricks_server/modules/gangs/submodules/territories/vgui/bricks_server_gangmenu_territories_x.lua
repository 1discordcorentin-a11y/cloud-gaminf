-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/submodules/territories/vgui/bricks_server_gangmenu_territories_x.lua
local PANEL = {}

local FALLBACK_ICON = "https://cdn.mty.gg/1AjWKkj.png"

local posCache, posCacheAt = {}, 0
local lastKey

local function GUI()
    return BRICKS_SERVER.GangUI
end

local function Config()
    return BRICKS_SERVER.CONFIG.GANGS.Territories or {}
end

local function Territories()
    local list = {}
    for key, cfg in pairs(Config()) do
        list[#list + 1] = { key = key, cfg = cfg }
    end

    table.sort(list, function(a, b)
        return string.lower(tostring(a.cfg.Name or a.key)) < string.lower(tostring(b.cfg.Name or b.key))
    end)

    return list
end

local function TerritoryName(key)
    local cfg = Config()[key]

    return (cfg and cfg.Name) or ("Territory " .. tostring(key))
end

local function WarTerritory()
    if GANGTURF and GANGTURF.State and GANGTURF.State.status ~= GANGTURF_INACTIVE and GANGTURF.State.targetTerritory then
        return GANGTURF:GetBricksTerritory(GANGTURF.State.targetTerritory)
    end
end

local function StateOf(key)
    return (BRS_GANG_TERRITORIES or {})[key] or {}
end

local function Holder(state)
    if not state.Claimed then return nil end

    return (BRICKS_SERVER_GANGS or {})[state.GangID or 0]
end

local function IsMine(state)
    local gangID = LocalPlayer():GetGangID()

    return state.Claimed and gangID > 0 and state.GangID == gangID
end

local function HeldFor(state)
    local since = tonumber(state.ClaimedAt)
    if not since then return nil end

    return GUI().Duration(math.max(60, os.time() - since))
end

local function FlagPos(key)
    local now = RealTime()
    if now - posCacheAt > 1 then
        posCacheAt = now
        posCache = {}

        for _, e in ipairs(ents.FindByClass("bricks_server_territory")) do
            if IsValid(e) and e.GetTerritoryKey then
                local k = e:GetTerritoryKey()
                if k then posCache[k] = e:GetPos() end
            end
        end
    end

    local g = GetGlobal2Vector("BRS.TerritoryPos." .. tostring(key), vector_origin)
    if g:LengthSqr() > 1 then return g end

    if posCache[key] then return posCache[key] end

    if GANGTURF and GANGTURF.GetGangturfFromBricks and GANGTURF.GetTerritory then
        local id = GANGTURF:GetGangturfFromBricks(key)
        local zone = id and GANGTURF:GetTerritory(id)
        if zone and isvector(zone.pos) then return zone.pos end
    end
end

local function Distance(key)
    local p = FlagPos(key)
    local ply = LocalPlayer()
    if not p or not IsValid(ply) then return nil end

    local units = ply:GetPos():Distance(p)
    if MutinyMap and MutinyMap.FormatDistance then return MutinyMap.FormatDistance(units) end

    return math.Round(units * 0.01905) .. "m"
end

local function StateColor(key)
    local C = GUI().C
    if WarTerritory() == key then return C.Orange end

    local state = StateOf(key)
    if IsMine(state) then return C.Green end
    if state.Claimed then return C.Red end

    return C.Muted
end

local function PotOf(key)
    local turfID = GANGTURF and GANGTURF.GetGangturfFromBricks and GANGTURF:GetGangturfFromBricks(key)
    if not turfID or not GANGTURF.GetTerritoryPot then return nil end

    return tonumber(GANGTURF:GetTerritoryPot(turfID)) or 0
end

local SHORT = { { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }

local function ShortMoney(n)
    n = math.max(0, math.floor(tonumber(n) or 0))

    for _, unit in ipairs(SHORT) do
        if n >= unit[1] then
            local v = n / unit[1]
            local text = v >= 100 and tostring(math.floor(v)) or string.format("%.1f", math.floor(v * 10) / 10)

            return "$" .. string.gsub(text, "%.0$", "") .. unit[2]
        end
    end

    return "$" .. n
end

local function Rewards(cfg)
    local list = {}

    for key, val in pairs(cfg.Rewards or {}) do
        local devConfig = BRICKS_SERVER.DEVCONFIG.GangRewards[key]
        if not devConfig or not devConfig.FormatDescription then continue end

        local text = tostring(devConfig.FormatDescription(val) or "")
        if text == "" then continue end

        list[#list + 1] = { text, devConfig.Color or GUI().C.Body }
    end

    table.sort(list, function(a, b) return a[1] < b[1] end)

    return list
end

local function Waypointed(key)
    if not MutinyMap or not MutinyMap.GetWaypoint then return false end

    local wp = MutinyMap.GetWaypoint()
    local p = FlagPos(key)

    return wp ~= nil and isvector(wp.pos) and p ~= nil and wp.pos:DistToSqr(p) < 4
end

function PANEL:Init()
end

function PANEL:Select(key)
    if key == nil then return end

    self.SelectedKey = key
    lastKey = key

    if IsValid(self.HolderIcon) then
        local holder = Holder(StateOf(key))
        self.HolderIcon.Inner:SetIconURL((holder and holder.Icon) or FALLBACK_ICON)
    end
end

function PANEL:DefaultKey(list)
    for _, entry in ipairs(list) do
        if entry.key == lastKey then return lastKey end
    end

    local best, bestDist
    local ply = LocalPlayer()

    for _, entry in ipairs(list) do
        local p = FlagPos(entry.key)
        if p and IsValid(ply) then
            local d = ply:GetPos():DistToSqr(p)
            if not bestDist or d < bestDist then
                best, bestDist = entry.key, d
            end
        end
    end

    return best or (list[1] and list[1].key)
end

function PANEL:AddRow(entry)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C
    local key = entry.key
    local state = StateOf(key)
    local holder = Holder(state)

    if state.Claimed and not holder then
        BRICKS_SERVER.Func.RequestTerritoryGangs()
    end

    local row = vgui.Create("DButton")
    self.List:Add(row)
    row:Dock(TOP)
    row:SetTall(S(56))
    row:DockMargin(0, 0, S(6), S(6))
    row:SetText("")

    local icon = G.GangIcon(row, (holder and holder.Icon) or FALLBACK_ICON, S(38))
    icon:SetPos(S(9), S(9))

    row.Paint = function(s, w, h)
        local sel = self.SelectedKey == key
        G.PaintRow(s, w, h, sel)

        local st = StateOf(key)
        local right = w - S(12)

        local dist = Distance(key)
        if dist then
            draw.SimpleText(dist, jf(13), right, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            right = right - math.max(G.TextW(dist, jf(13)), G.TextW("888m", jf(13))) - S(10)
        end

        local pot = PotOf(key)
        if pot then
            local label = "Pot " .. ShortMoney(pot)
            local pw = G.PillWidth(label)
            G.Pill(right - pw, h / 2 - S(10), label, pot > 0 and C.Gold or C.Faint, false)
            right = right - pw - S(8)
        end

        if WarTerritory() == key then
            local pw = G.PillWidth("Turf war")
            G.Pill(right - pw, h / 2 - S(10), "Turf war", C.Orange, true)
            right = right - pw - S(8)
        end

        local x = S(58)
        local maxW = math.max(S(40), right - x)

        draw.SimpleText(G.Fit(entry.cfg.Name or TerritoryName(key), jf(16), maxW), jf(16), x, h / 2 + S(1), sel and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)

        local sub, subCol
        if IsMine(st) then
            local held = HeldFor(st)
            sub, subCol = held and ("Yours for " .. held) or "Yours", C.Green
        elseif st.Claimed then
            local h2 = Holder(st)
            sub, subCol = (h2 and h2.Name) or "Another gang", C.Second
        else
            sub, subCol = "Unclaimed", C.Faint
        end

        draw.SimpleText(G.Fit(sub, jf(13), maxW), jf(13), x, h / 2 + S(3), subCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    row.DoClick = function()
        if self.SelectedKey == key then return end

        surface.PlaySound("UI/buttonclick.wav")
        self:Select(key)
    end

    return row
end

function PANEL:RefreshList()
    local G = GUI()
    local S = G.S

    if not IsValid(self.List) then return end
    self.List:Clear()

    local mine, others, free = {}, {}, {}

    for _, entry in ipairs(Territories()) do
        local state = StateOf(entry.key)
        if IsMine(state) then
            mine[#mine + 1] = entry
        elseif state.Claimed then
            others[#others + 1] = entry
        else
            free[#free + 1] = entry
        end
    end

    local first = true
    local function Section(title, items)
        if #items == 0 then return end

        G.Section(self.List, title, tostring(#items), first):DockMargin(0, first and 0 or S(10), S(6), S(4))
        first = false

        for _, entry in ipairs(items) do
            self:AddRow(entry)
        end
    end

    Section("Your gang", mine)
    Section("Held by other gangs", others)
    Section("Unclaimed", free)

    if first then
        G.Empty(self.List, "No territories on this map")
    end

    if IsValid(self.HolderIcon) and self.SelectedKey then
        local holder = Holder(StateOf(self.SelectedKey))
        self.HolderIcon.Inner:SetIconURL((holder and holder.Icon) or FALLBACK_ICON)
    end
end

function PANEL:BuildMap(parent)
    local G = GUI()
    local S = G.S

    local stage = G.MapView(parent, {
        id = "territories",
        focus = function()
            return self.SelectedKey and FlagPos(self.SelectedKey) or nil
        end,
        markers = function()
            local out = {}

            for _, entry in ipairs(Territories()) do
                local p = FlagPos(entry.key)
                if p then
                    out[#out + 1] = {
                        key = entry.key,
                        pos = p,
                        color = StateColor(entry.key),
                        label = entry.cfg.Name or TerritoryName(entry.key),
                        selected = entry.key == self.SelectedKey,
                    }
                end
            end

            return out
        end,
        onPick = function(key)
            if key == self.SelectedKey then return end

            surface.PlaySound("UI/buttonclick.wav")
            self:Select(key)
        end,
    })
    stage:Dock(FILL)
    stage:DockMargin(0, 0, 0, S(12))

    return stage
end

function PANEL:BuildInfo(parent)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local info = vgui.Create("Panel", parent)
    info:Dock(BOTTOM)
    info:SetTall(S(172))

    local actions = vgui.Create("Panel", info)
    actions:Dock(BOTTOM)
    actions:SetTall(S(40))

    local waypoint = G.Button(actions, "Set waypoint", "confirm", function()
        local key = self.SelectedKey
        local p = key and FlagPos(key)
        if not p or not MutinyMap or not MutinyMap.SetWaypoint then return end

        if Waypointed(key) then
            MutinyMap.ClearWaypoint()
        else
            MutinyMap.SetWaypoint(p, TerritoryName(key) .. " flag")
        end
    end)
    waypoint:Dock(LEFT)
    waypoint:SetWide(S(200))

    actions.Think = function(s)
        local key = self.SelectedKey
        local label, kind

        if not key or not FlagPos(key) or not MutinyMap or not MutinyMap.SetWaypoint then
            label, kind = "No location yet", "disabled"
        elseif Waypointed(key) then
            label, kind = "Clear waypoint", "secondary"
        else
            label, kind = "Set waypoint", "confirm"
        end

        if waypoint.Label ~= label then waypoint.Label = label end
        if waypoint.Kind ~= kind then waypoint:SetKind(kind) end
    end

    actions.Paint = function(s, w, h)
        local key = self.SelectedKey
        local dist = key and Distance(key)
        if dist then
            draw.SimpleText(dist .. " away", jf(14), w - S(2), h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    local holderIcon = G.GangIcon(info, FALLBACK_ICON, S(44))
    holderIcon:SetPos(0, S(40))
    self.HolderIcon = holderIcon

    info.Paint = function(s, w, h)
        local key = self.SelectedKey
        if not key then return end

        local cfg = Config()[key] or {}
        local st = StateOf(key)
        local right = w - S(2)

        if WarTerritory() == key then
            local pw = G.PillWidth("Turf war live")
            G.Pill(right - pw, S(4), "Turf war live", C.Orange, true)
            right = right - pw - S(10)
        end

        draw.SimpleText(G.Fit(cfg.Name or TerritoryName(key), jf(22), math.max(S(60), right)), jf(22), 0, S(14), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local tx = S(44) + S(12)
        local holder = Holder(st)
        local line1, line2, col2

        if IsMine(st) then
            line1 = (holder and holder.Name) or "Your gang"
            local held = HeldFor(st)
            line2, col2 = held and ("Your gang has held it for " .. held) or "Your gang holds it", C.Green
        elseif st.Claimed then
            line1 = (holder and holder.Name) or "Another gang"
            local held = HeldFor(st)
            line2, col2 = held and ("Held for " .. held) or "Holds this territory", C.Muted
        else
            line1 = "Nobody holds it"
            line2, col2 = "Capture the flag to claim it", C.Muted
        end

        draw.SimpleText(G.Fit(line1, jf(16), w - tx), jf(16), tx, S(62) + S(1), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(G.Fit(line2, jf(13), w - tx), jf(13), tx, S(62) + S(3), col2, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local ry = S(104)
        G.Kick("Pays", 0, ry, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local rx = G.TextW("PAYS", jf(14)) + S(12)
        local rewards = Rewards(cfg)

        if #rewards == 0 then
            draw.SimpleText("Nothing", jf(13), rx, ry, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            rx = rx + G.TextW("Nothing", jf(13)) + S(10)
        else
            for _, reward in ipairs(rewards) do
                local room = w - rx - S(120)
                if room < S(60) then break end

                local label = G.Fit(reward[1], jf(13), room - S(16))
                rx = rx + G.Pill(rx, ry - S(10), label, reward[2], false) + S(6)
            end

            local every = tonumber(cfg.RewardTime) or 0
            if every > 0 then
                local text = "every " .. BRICKS_SERVER.Func.FormatWordTime(every)
                draw.SimpleText(G.Fit(text, jf(13), math.max(S(40), w - rx)), jf(13), rx + S(2), ry, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end

        local pot = PotOf(key) or 0
        if pot > 0 then
            G.Num("Tax pot " .. G.Money(pot), jf(14), w - S(2), ry, C.Gold, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    return info
end

function PANEL:FillPanel()
    local G = GUI()
    local S, C = G.S, G.C

    G.Page(self)
    self.List = nil
    self.HolderIcon = nil

    local header = G.Header(self, "Territories", function()
        local gangID = LocalPlayer():GetGangID()
        local held, total = 0, 0

        for key in pairs(Config()) do
            total = total + 1

            local st = StateOf(key)
            if st.Claimed and gangID > 0 and st.GangID == gangID then held = held + 1 end
        end

        if total == 0 then return nil end

        return "Your gang holds " .. held .. " of " .. total
    end)

    local war = header:AddStat("Turf war", function()
        local key = WarTerritory()

        return key and TerritoryName(key) or ""
    end, C.Orange)
    war:SetVisible(WarTerritory() ~= nil)

    header.Think = function(s)
        local on = WarTerritory() ~= nil
        if war:IsVisible() == on then return end

        war:SetVisible(on)
        if on then war:Think() end
        s:InvalidateLayout()
    end

    local list = Territories()
    if #list == 0 then
        G.Empty(self, "No territories on this map")
        return
    end

    local body = vgui.Create("Panel", self)
    body:Dock(FILL)

    local left = G.Card(body)
    left:Dock(LEFT)
    left:DockMargin(0, 0, S(10), 0)
    left:DockPadding(S(12), S(12), S(6), S(12))

    self.List = G.Scroll(left)

    local right = G.Card(body)
    right:Dock(FILL)

    body.PerformLayout = function(s, w, h)
        left:SetWide(math.Clamp(math.floor(w * 0.38), S(320), S(420)))
    end

    self:BuildInfo(right)
    self:BuildMap(right)

    self.SelectedKey = self:DefaultKey(list)
    lastKey = self.SelectedKey

    self:RefreshList()
    self:Select(self.SelectedKey)

    hook.Add("BRS.Hooks.RefreshGangTerritories", self, function(self2)
        if not IsValid(self2) then
            hook.Remove("BRS.Hooks.RefreshGangTerritories", self2)
            return
        end

        self2:RefreshList()
    end)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_territories_x", PANEL, "DPanel")

