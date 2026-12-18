-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gangmenu_upgrades_x.lua
local PANEL = {}

local fallbackMat = Material("bricks_server/upgrades.png", "smooth")

local function Entries()
    local list = {}

    for key, cfg in pairs(BRICKS_SERVER.CONFIG.GANGS.Upgrades or {}) do
        if #(cfg.Tiers or {}) <= 0 then continue end

        list[#list + 1] = {
            key = key,
            cfg = cfg,
            dev = BRICKS_SERVER.DEVCONFIG.GangUpgrades[cfg.Type or key] or {},
        }
    end

    table.sort(list, function(a, b)
        return tostring(a.key) < tostring(b.key)
    end)

    return list
end

local function GroupName(group)
    if not group then return nil end

    for _, v in pairs((BRICKS_SERVER.CONFIG.GENERAL or {}).Groups or {}) do
        if v[1] == group then return v[1] end
    end
end

local function FormatReq(dev, reqInfo)
    reqInfo = reqInfo or {}
    if dev.Format then return tostring(dev.Format(reqInfo)) end

    return tostring(reqInfo[1] or 0)
end

local function Texts(entry, tier)
    entry.texts = entry.texts or {}
    if entry.texts[tier] then return entry.texts[tier] end

    local tiers = entry.cfg.Tiers or {}
    local total = #tiers
    local shown = math.min(tier, total)

    local current = entry.cfg.Default or {}
    if tiers[shown] and tiers[shown].ReqInfo then
        current = tiers[shown].ReqInfo
    end

    local nextTier = tiers[tier + 1]

    local texts = {
        tier = "Tier " .. shown .. " of " .. total,
        now = "Now " .. FormatReq(entry.dev, current),
        nxt = nextTier and ("Next " .. FormatReq(entry.dev, nextTier.ReqInfo)) or nil,
    }
    entry.texts[tier] = texts

    return texts
end

local function Info(entry, gang)
    local cfg, dev = entry.cfg, entry.dev
    local tiers = cfg.Tiers or {}
    local info = { total = #tiers, unlimited = dev.Unlimited and true or false }

    if info.unlimited then
        info.tier = BRICKS_SERVER.Func.GangGetUpgradeBought(LocalPlayer():GetGangID(), entry.key) and 1 or 0
        info.completed = info.tier == 1
    else
        info.tier = (gang and gang.Upgrades and gang.Upgrades[entry.key]) or 0
        info.completed = info.tier >= info.total
    end

    local nextTier = tiers[info.tier + 1]

    if info.unlimited then
        info.level, info.group = cfg.Level, cfg.Group
    elseif nextTier then
        info.level, info.group = nextTier.Level, nextTier.Group
    end

    info.price = cfg.Price or (nextTier and nextTier.Price) or 0
    info.frac = info.total > 0 and math.Clamp(info.tier / info.total, 0, 1) or 0

    return info
end

local function State(G, entry, gang)
    local info = Info(entry, gang)

    if info.completed then
        return "disabled", info.unlimited and "Owned" or "Maxed", info
    end

    if not G.Can("PurchaseUpgrades") then
        return "disabled", "No permission", info
    end

    if info.level and ((gang and gang.Level) or 0) < info.level then
        return "disabled", "Needs level " .. info.level, info
    end

    local short = info.price - ((gang and gang.Money) or 0)
    if short > 0 then
        return "disabled", G.Money(short) .. " short", info
    end

    return "confirm", info.unlimited and "Buy" or "Upgrade", info
end

local function Segment(G, text, col, x, y, limit)
    local room = limit - x
    if room < G.S(30) then return limit end

    local font = G.Font(14)
    local fitted = G.Fit(text, font, room)
    draw.SimpleText(fitted, font, x, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    return x + G.TextW(fitted, font) + G.S(16)
end

function PANEL:Init()
end

function PANEL:AddRow(entry)
    local G = BRICKS_SERVER.GangUI
    local S, jf, C = G.S, G.Font, G.C

    local cfg = entry.cfg
    local name = cfg.Name or BRICKS_SERVER.Func.L("gangNewUpgrade")
    local desc = cfg.Description or BRICKS_SERVER.Func.L("noDescription")

    entry.mat = fallbackMat
    if isstring(cfg.Icon) then
        BRICKS_SERVER.Func.GetImage(cfg.Icon, function(mat)
            if mat then entry.mat = mat end
        end)
    end

    local row = vgui.Create("Panel")
    self.List:Add(row)
    row:Dock(TOP)
    row:SetTall(S(92))
    row:DockMargin(0, 0, S(6), S(6))
    row:DockPadding(0, S(28), S(16), S(28))

    local btn = G.Button(row, "Upgrade", "disabled", function()
        local kind, _, info = State(G, entry, G.Gang())
        if kind ~= "confirm" then return end

        local text
        if info.unlimited then
            text = "Buy " .. name .. " for " .. G.Money(info.price) .. " from the gang bank?"
        else
            text = "Buy " .. name .. " tier " .. (info.tier + 1) .. " for " .. G.Money(info.price) .. " from the gang bank?"
        end

        G.Confirm("Buy upgrade", text, "Buy", "confirm", function()
            net.Start("BRS.Net.GangUpgrade")
                net.WriteString(entry.key)
            net.SendToServer()
        end)
    end)
    btn:Dock(RIGHT)
    btn:SetWide(S(130))

    row.Think = function(s)
        local kind, label, info = State(G, entry, G.Gang())
        s.Info = info

        if btn.Kind ~= kind then btn:SetKind(kind) end

        if btn.Label ~= label then
            btn.Label = label

            local want = math.max(S(130), G.TextW(label, jf(16)) + S(36))
            if btn:GetWide() ~= want then
                btn:SetWide(want)
                s:InvalidateLayout()
            end
        end
    end
    row:Think()

    row.Paint = function(s, w, h)
        G.PaintRow(s, w, h, false, false)

        local info = s.Info
        if not info then return end

        local well = S(60)
        local wx, wy = S(16), math.floor((h - well) / 2)
        G.PaintWell(wx, wy, well, well, S(6))

        local icon = S(40)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(entry.mat or fallbackMat)
        surface.DrawTexturedRect(wx + (well - icon) / 2, wy + (well - icon) / 2, icon, icon)

        local right = btn:GetX() - S(16)

        if not info.completed then
            local group = GroupName(info.group)
            local priceY = group and (h / 2 - S(9)) or h / 2
            local pw = G.Num(G.Money(info.price), jf(16), right, priceY, C.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

            if group then
                local note = "Needs " .. group
                draw.SimpleText(note, jf(13), right, h / 2 + S(11), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                pw = math.max(pw, G.TextW(note, jf(13)))
            end

            right = right - pw - S(24)
        end

        local x = wx + well + S(14)
        local maxW = math.max(S(60), right - x)

        draw.SimpleText(G.Fit(name, jf(17), maxW), jf(17), x, S(24), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(G.Fit(desc, jf(14), maxW), jf(14), x, S(46), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local cy = S(70)

        if info.unlimited then
            draw.SimpleText(info.completed and "Owned" or "Not owned", jf(14), x, cy, info.completed and C.Green or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return
        end

        local texts = Texts(entry, info.tier)
        local limit = x + maxW
        local tx = x

        if info.total > 1 then
            local barW = math.min(S(200), math.floor(maxW * 0.38))
            G.Steps(x, cy - S(4), barW, S(8), math.min(info.tier, info.total), info.total, info.completed and C.Green or XeninUI.Theme.Accent)
            tx = x + barW + S(12)
        end

        tx = Segment(G, texts.tier, C.Muted, tx, cy, limit)
        tx = Segment(G, texts.now, C.Body, tx, cy, limit)

        if texts.nxt then
            Segment(G, texts.nxt, C.Green, tx, cy, limit)
        end
    end
end

function PANEL:RefreshPanel()
    local G = BRICKS_SERVER.GangUI
    if not IsValid(self.List) then return end

    self.List:Clear()

    local entries = Entries()
    if #entries == 0 then
        G.Empty(self.List, "No upgrades available")
        return
    end

    for _, entry in ipairs(entries) do
        self:AddRow(entry)
    end
end

function PANEL:FillPanel()
    local G = BRICKS_SERVER.GangUI
    local S, C = G.S, G.C

    G.Page(self)

    local gang = G.Gang()
    if not gang then return end

    local header = G.Header(self, "Upgrades", "Spend the gang bank on permanent perks")
    header:AddStat("Gang bank", function()
        local g = G.Gang() or gang
        return G.Money(g.Money or 0)
    end, C.Green)

    local card = G.Card(self)
    card:Dock(FILL)
    card:DockPadding(S(12), S(12), S(6), S(12))

    self.List = G.Scroll(card)
    self:RefreshPanel()

    hook.Add("BRS.Hooks.RefreshGang", self, function(self2, valuesChanged)
        if not IsValid(self2) then
            hook.Remove("BRS.Hooks.RefreshGang", self2)
            return
        end

        if valuesChanged and valuesChanged["Upgrades"] then
            self2:RefreshPanel()
        end
    end)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_upgrades_x", PANEL, "DPanel")

