-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/submodules/achievements/vgui/bricks_server_gangmenu_achievements_x.lua
local PANEL = {}

local fallbackMat = Material("bricks_server/upgrades.png", "smooth")

local function SortedKeys(tbl)
    local keys = {}
    for k in pairs(tbl or {}) do
        keys[#keys + 1] = k
    end

    table.sort(keys, function(a, b)
        if isnumber(a) and isnumber(b) then return a < b end

        return tostring(a) < tostring(b)
    end)

    return keys
end

local function Done(key)
    return BRICKS_SERVER.Func.GangGetAchievementCompleted(LocalPlayer():GetGangID(), key)
end

local function CountDone(items)
    local n = 0
    for _, item in ipairs(items) do
        if Done(item.key) then n = n + 1 end
    end

    return n
end

local function PendingClaims()
    local out = {}

    for _, v in ipairs(BRICKS_SERVER.Func.GangGenerateInbox()) do
        if v.Type == "AchievementReward" and istable(v.ReqInfo) and v.ReqInfo[1] ~= nil then
            out[tostring(v.ReqInfo[1])] = v
        end
    end

    return out
end

local function Progress(item)
    local goal = item.dev.GetGoal and tonumber(item.dev.GetGoal(item.cfg.ReqInfo or {})) or 0
    local gang = BRICKS_SERVER.GangUI.Gang()
    local progress = (gang and item.dev.GetProgress) and tonumber(item.dev.GetProgress(gang)) or 0

    return goal > 0 and math.Clamp(progress / goal, 0, 1) or 0
end

local function SortItems(items, pending)
    local rank, frac = {}, {}

    for _, item in ipairs(items) do
        if pending[tostring(item.key)] then
            rank[item] = 0
        elseif Done(item.key) then
            rank[item] = 2
        else
            rank[item] = 1
            frac[item] = Progress(item)
        end
    end

    table.sort(items, function(a, b)
        if rank[a] ~= rank[b] then return rank[a] < rank[b] end
        if rank[a] == 1 and frac[a] ~= frac[b] then return frac[a] > frac[b] end

        return tostring(a.key) < tostring(b.key)
    end)
end

local function Categories()
    local config = BRICKS_SERVER.CONFIG.GANGS.Achievements or {}
    local devAchievements = BRICKS_SERVER.DEVCONFIG.GangAchievements or {}
    local order, byName = {}, {}

    for _, key in ipairs(SortedKeys(config)) do
        local cfg = config[key]
        local name = cfg.Category or BRICKS_SERVER.Func.L("other")

        local category = byName[name]
        if not category then
            category = { name = name, items = {} }
            byName[name] = category
            order[#order + 1] = category
        end

        category.items[#category.items + 1] = {
            key = key,
            cfg = cfg,
            dev = devAchievements[cfg.Type or ""] or {},
        }
    end

    local pending = PendingClaims()
    for _, category in ipairs(order) do
        SortItems(category.items, pending)
    end

    return order, pending
end

local function Rewards(G, cfg)
    local out = {}
    local rewards = cfg.Rewards or {}

    for _, key in ipairs(SortedKeys(rewards)) do
        local dev = BRICKS_SERVER.DEVCONFIG.GangRewards[key]
        if not dev or not dev.FormatDescription then continue end

        out[#out + 1] = {
            text = G.Fit(tostring(dev.FormatDescription(rewards[key]) or ""), G.Font(13), G.S(200)),
            col = dev.Color or G.C.Muted,
        }
    end

    return out
end

local function FormatProgress(dev, progress, goal)
    if dev.Format then return tostring(dev.Format(progress, goal)) end

    return progress .. "/" .. goal
end

function PANEL:Init()
end

function PANEL:AddRow(item, claim)
    local G = BRICKS_SERVER.GangUI
    local S, jf, C = G.S, G.Font, G.C

    local cfg, dev = item.cfg, item.dev
    local name = cfg.Name or "Achievement"
    local desc = cfg.Description or BRICKS_SERVER.Func.L("noDescription")
    local goal = dev.GetGoal and tonumber(dev.GetGoal(cfg.ReqInfo or {})) or 0
    local rewards = Rewards(G, cfg)

    item.mat = fallbackMat
    if isstring(cfg.Icon) then
        BRICKS_SERVER.Func.GetImage(cfg.Icon, function(mat)
            if mat then item.mat = mat end
        end)
    end

    local row = vgui.Create("Panel")
    self.List:Add(row)
    row:Dock(TOP)
    row:SetTall(S(84))
    row:DockMargin(0, 0, S(6), S(6))

    local claimBtn
    if claim then
        local ply = LocalPlayer()
        local canClaim = (claim.ReceiverKey or "") == ply:SteamID() or ply:GangHasPermission("EditInbox")
        local notice = BRICKS_SERVER.DEVCONFIG.GangNotifications["AchievementReward"]

        claimBtn = G.Button(row, canClaim and "Claim reward" or "A leader claims it", canClaim and "confirm" or "disabled", function(s)
            if s.Sent or not notice or not notice.AcceptFunc then return end
            s.Sent = true

            notice.AcceptFunc(claim.ReqInfo, claim.Key)
            s.Label = "Claiming..."
            s:SetKind("disabled")
        end)
        claimBtn:SetSize(math.max(S(150), G.TextW(claimBtn.Label, jf(16)) + S(36)), S(36))

        row.PerformLayout = function(s, w, h)
            claimBtn:SetPos(w - S(14) - claimBtn:GetWide(), math.floor((h - claimBtn:GetTall()) / 2))
        end
    end

    row.Paint = function(s, w, h)
        G.PaintRow(s, w, h, false, false)

        local done = Done(item.key)
        local progress = 0
        if dev.GetProgress then
            local gang = G.Gang()
            if gang then progress = tonumber(dev.GetProgress(gang)) or 0 end
        end

        local frac = done and 1 or (goal > 0 and math.Clamp(progress / goal, 0, 1) or 0)

        local well = S(56)
        local wx, wy = S(14), math.floor((h - well) / 2)
        G.PaintWell(wx, wy, well, well, S(6))

        local icon = S(38)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(item.mat or fallbackMat)
        surface.DrawTexturedRect(wx + (well - icon) / 2, wy + (well - icon) / 2, icon, icon)

        local right = IsValid(claimBtn) and (claimBtn:GetX() - S(14)) or (w - S(14))
        local status = claim and "Reward ready" or (done and "Complete" or (math.floor(frac * 100) .. "%"))
        local statusY = #rewards > 0 and S(26) or h / 2

        local colW
        if done or claim then
            draw.SimpleText(status, jf(16), right, statusY, C.Green, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            colW = G.TextW(status, jf(16))
        else
            colW = G.Num(status, jf(16), right, statusY, C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local px = right
        local pillH = S(20)

        for _, reward in ipairs(rewards) do
            local pw = G.PillWidth(reward.text, jf(13))
            px = px - pw
            G.Pill(px, h - S(26) - pillH / 2, reward.text, reward.col, false, pillH, jf(13))
            px = px - S(6)
        end

        colW = math.max(colW, right - px - S(6))

        local x = wx + well + S(14)
        local maxW = math.max(S(60), right - colW - S(24) - x)

        draw.SimpleText(G.Fit(name, jf(17), maxW), jf(17), x, S(22), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(G.Fit(desc, jf(14), maxW), jf(14), x, S(42), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local cy = S(63)
        local barW = math.min(S(220), math.floor(maxW * 0.45))
        G.Bar(x, cy - S(4), barW, S(8), frac, done and C.Green or XeninUI.Theme.Accent, s)

        local tx = x + barW + S(12)
        local room = x + maxW - tx
        if room > S(30) then
            local text = done and FormatProgress(dev, goal, goal) or FormatProgress(dev, progress, goal)
            draw.SimpleText(G.Fit(text, jf(14), room), jf(14), tx, cy, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:RefreshPanel()
    local G = BRICKS_SERVER.GangUI
    local S = G.S
    if not IsValid(self.List) then return end

    self.List:Clear()
    self.Categories, self.Pending = Categories()

    if #self.Categories == 0 then
        G.Empty(self.List, "No achievements yet")
        return
    end

    for i, category in ipairs(self.Categories) do
        local items = category.items

        local section = G.Section(self.List, category.name, function()
            return CountDone(items) .. " of " .. #items .. " done"
        end, i == 1)
        section:DockMargin(0, i == 1 and 0 or S(10), S(6), S(4))

        for _, item in ipairs(items) do
            self:AddRow(item, self.Pending[tostring(item.key)])
        end
    end
end

function PANEL:FillPanel()
    local G = BRICKS_SERVER.GangUI
    local S = G.S

    G.Page(self)

    local gang = G.Gang()
    if not gang then return end

    G.Header(self, "Achievements", function()
        local total, done = 0, 0
        for _, category in ipairs(self.Categories or {}) do
            total = total + #category.items
            done = done + CountDone(category.items)
        end

        local waiting = table.Count(self.Pending or {})
        if waiting > 0 then
            return done .. " of " .. total .. " complete, " .. waiting .. (waiting == 1 and " reward to claim" or " rewards to claim")
        end

        return done .. " of " .. total .. " complete"
    end)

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

        if valuesChanged and valuesChanged["Achievements"] then
            self2:RefreshPanel()
        end
    end)

    hook.Add("BRS.Hooks.RefreshGangInbox", self, function(self2)
        if not IsValid(self2) then
            hook.Remove("BRS.Hooks.RefreshGangInbox", self2)
            return
        end

        self2:RefreshPanel()
    end)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_achievements_x", PANEL, "DPanel")

