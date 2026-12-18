-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/ui/credits_wallet.lua
UnifiedGambling = UnifiedGambling or {}
UnifiedGambling.Credits = UnifiedGambling.Credits or {}
UnifiedGambling.Wallet = UnifiedGambling.Wallet or {}

local C, W = UnifiedGambling.Credits, UnifiedGambling.Wallet

local SETMODE_SPACING = 0.6
local PENDING_TIMEOUT = 3

W.CurrentMode = W.CurrentMode or "cash"
W.CreditBalanceValue = W.CreditBalanceValue or 0
W.State = W.State or {
    enabled = false,
    depositsOpen = false,
    withdrawalsOpen = false,
    gamesOpen = false,
    pvpOpen = false,
    frozen = false,
    winnings = 0,
    poolCount = 0,
    priceVersion = 0,
}

function W.Mode()
    return W.CurrentMode == "credits" and "credits" or "cash"
end

function W.Balance(ply)
    return W.CreditBalanceValue or 0
end

function W.CanAfford(ply, n)
    n = tonumber(n)
    if not n or n ~= n or n < 0 or n == math.huge then return false end
    return W.Balance() >= n
end

function W.Winnings()
    return tonumber(W.State.winnings) or 0
end

function W.Withdrawable()
    return math.max(0, math.min(W.Winnings(), W.Balance()))
end

function W.InPlay()
    return W.State.inPlay == true
end

function W.XeninCurrencyId()
    return C.XeninId[W.Mode()] or "DarkRP"
end

function W.Pending()
    return W.PendingUntil ~= nil and CurTime() < W.PendingUntil
end

local function sendSetMode(mode, quiet)
    if util.NetworkStringToID("UnifiedGambling.Credits.SetMode") == 0 then return false end
    local now = CurTime()
    if not quiet and W.LastSetModeSent and now < W.LastSetModeSent + SETMODE_SPACING then return false end
    W.LastSetModeSent = now
    W.PendingUntil = now + PENDING_TIMEOUT
    net.Start("UnifiedGambling.Credits.SetMode")
        net.WriteBool(mode == "credits")
        net.WriteBool(quiet == true)
    net.SendToServer()
    return true
end

function W.SetMode(mode)
    if mode ~= "cash" and mode ~= "credits" then return end
    if W.Pending() or mode == W.Mode() then return end
    if mode == "credits" and W.StateReceived and not W.State.enabled then return end
    sendSetMode(mode)
end

function W.OnHubOpened()
    if util.NetworkStringToID("UnifiedGambling.Credits.Sync") == 0 then return end
    net.Start("UnifiedGambling.Credits.Sync")
    net.SendToServer()
end

function W.OnHubClosed()
    if W.Mode() ~= "credits" then return end
    sendSetMode("cash", true)
end

local function hubShowing()
    local frame = UnifiedGambling.Frame
    return IsValid(frame) and frame:IsVisible()
end

local function finite(n)
    n = tonumber(n) or 0
    if n ~= n or n == math.huge or n == -math.huge then return 0 end
    return n
end

net.Receive("UnifiedGambling.Credits.State", function()
    local modeId = net.ReadUInt(2)
    local balance = finite(net.ReadDouble())
    local winnings = math.max(0, math.floor(finite(net.ReadDouble())))
    local enabled = net.ReadBool()
    local depositsOpen = net.ReadBool()
    local withdrawalsOpen = net.ReadBool()
    local gamesOpen = net.ReadBool()
    local pvpOpen = net.ReadBool()
    local frozen = net.ReadBool()
    local poolCount = net.ReadUInt(32)
    local priceVersion = net.ReadUInt(32)
    local inPlay = net.ReadBool()

    local mode = modeId == 1 and "credits" or "cash"
    local old = W.Mode()

    local s = W.State
    s.enabled = enabled
    s.depositsOpen = depositsOpen
    s.withdrawalsOpen = withdrawalsOpen
    s.gamesOpen = gamesOpen
    s.pvpOpen = pvpOpen
    s.frozen = frozen
    s.winnings = winnings
    s.inPlay = inPlay
    s.poolCount = poolCount
    s.priceVersion = priceVersion

    W.CurrentMode = mode
    W.CreditBalanceValue = balance
    W.StateReceived = true

    if W.PendingUntil and W.LastSetModeSent then
        local spacing = W.LastSetModeSent + SETMODE_SPACING
        W.PendingUntil = CurTime() < spacing and spacing or nil
    else
        W.PendingUntil = nil
    end

    if mode ~= old then
        hook.Run("UnifiedGambling.CurrencyChanged", mode, old)
        if hubShowing() and UnifiedGambling.Notify then
            local U = UnifiedGambling.UI
            UnifiedGambling.Notify(mode == "credits" and "Now playing with Credits" or "Now playing with Cash", "generic", 3, mode == "credits" and U and U.Highlight or nil)
        end
    end
    hook.Run("UnifiedGambling.CreditsChanged", balance, winnings)
end)

local CUI = UnifiedGambling.CreditsUI or {}
UnifiedGambling.CreditsUI = CUI

local S = MutinyUI.M

local function ui() return UnifiedGambling.UI or {} end

local COL_SHADOW = Color(0, 0, 0, 120)
local COL_POPOVER = Color(54, 54, 54)
local COL_DIM = Color(0, 0, 0, 170)
local COL_DARK_TEXT = Color(28, 28, 28)
local COL_DISABLED = Color(58, 58, 58)
local COL_DONE = Color(46, 204, 113)

CUI.Types = {
    { id = 0, key = "all", label = "All" },
    { id = 1, key = "guns", label = "Guns" },
    { id = 2, key = "knives", label = "Knives" },
    { id = 3, key = "perms", label = "Perms" },
    { id = 4, key = "pets", label = "Pets" },
    { id = 5, key = "cosmetics", label = "Cosmetics" },
    { id = 6, key = "crystals", label = "Crystals" },
}

local TYPE_OF = {
    BoosterCard = 1,
    StatKnife = 2,
    PermWeapon = 3, SpecialPermWeapon = 3, Weapon = 3,
    Pet = 4, GrowthPet = 4,
    Accessory = 5, Charm = 5, SprayCan = 5, EasySkin = 5,
    Crystal = 6,
}

local TYPE_SINGULAR = { [1] = "Gun", [2] = "Knife", [3] = "Perm", [4] = "Pet", [5] = "Cosmetic", [6] = "Crystal" }

function CUI.TypeId(itemType)
    return TYPE_OF[itemType or ""] or 0
end

function CUI.TypeName(id)
    return TYPE_SINGULAR[id] or "Item"
end

local REASON_TEXT = {
    not_item = "This item cannot be deposited",
    not_accepted = "This item cannot be deposited",
    antique = "Antique items stay in your inventory",
    storage_rented = "Storage and rented items cannot be deposited",
    collateral = "Locked as loan collateral",
    default_booster = "Your default spawn gun cannot be deposited",
    booster_loading = "Gun status is still loading, try again in a moment",
    legacy_key = "Old item format, ask staff to convert it",
    no_price = "No price yet for this item",
    price_stale = "Prices are being updated, try again soon",
    too_cheap = "Worth too little to deposit",
    too_new = "Too new to deposit",
    out_of_spec = "These stats look wrong, ask staff to check it",
    crystal_unpriced = "This crystal has no price yet",
    base_cap_week = "You have deposited this item too often this week",
    pool_full = "The pool already has enough of these",
    redeposit_cooldown = "You withdrew this recently, it is on cooldown",
    daily_cap = "You reached the daily deposit limit",
    whole_stack = "Customised stacks deposit as a whole stack",
    trade_active = "Finish your trade first",
    trade_banned = "You are trade banned",
    frozen = "Your credits are on hold, ask staff",
    in_arena = "Leave the arena first",
    inventory_loading = "Your inventory is still loading",
    db_busy = "Inventory sync is busy, try again in a moment",
    busy = "Finishing your last request",
    playthrough = "Wager more to unlock Withdraw",
    disabled = "Deposits are closed right now",
}

local REASON_TAG = {
    not_item = "Locked", not_accepted = "Locked",
    antique = "Antique", storage_rented = "Storage", collateral = "Collateral",
    default_booster = "Default gun", booster_loading = "Loading", legacy_key = "Old item",
    no_price = "No price", price_stale = "Updating", too_cheap = "Too cheap", too_new = "Too new",
    out_of_spec = "Check stats", crystal_unpriced = "No price", base_cap_week = "Weekly limit",
    pool_full = "Pool full", redeposit_cooldown = "Cooldown", daily_cap = "Daily limit",
    whole_stack = "Whole stack", trade_active = "Trading", trade_banned = "Trade ban",
    frozen = "On hold", in_arena = "In arena", inventory_loading = "Loading", db_busy = "Busy",
    busy = "Busy", playthrough = "Locked", disabled = "Closed",
    mint_budget = "Full today", account_loading = "Loading", bad_stats = "Check stats",
    duplicate = "Duplicate", not_owned = "Changed",
}

CUI.GlobalReasons = {
    price_stale = true, disabled = true, inventory_loading = true, db_busy = true, busy = true,
    frozen = true, trade_active = true, trade_banned = true, in_arena = true, daily_cap = true,
    booster_loading = true, mint_budget = true, account_loading = true,
}

local function playerSafe(text)
    return isstring(text) and text ~= "" and not string.find(string.lower(text), "booster", 1, true)
end

function CUI.ReasonText(code)
    local r = UnifiedGambling.Credits.Reasons
    local text = istable(r) and r[code]
    if playerSafe(text) then return text end
    if REASON_TEXT[code] then return REASON_TEXT[code] end
    return "This item cannot be deposited right now"
end

function CUI.ReasonTag(code)
    if REASON_TAG[code] then return REASON_TAG[code] end
    local s = UnifiedGambling.Credits.ShortReason
    local text = istable(s) and s[code]
    if playerSafe(text) then return text end
    return "Locked"
end

function CUI.Cfg(name, fallback)
    local cfg = UnifiedGambling.Credits.Config
    local v = istable(cfg) and tonumber(cfg[name]) or nil
    if not v or v ~= v then return fallback end
    return v
end

function CUI.Fmt(n)
    return W.Format(n, "credits")
end

function CUI.Short(n)
    return W.Short(n, "credits")
end

function CUI.Finite(v)
    v = tonumber(v)
    if not v or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end

function CUI.Int(v)
    v = CUI.Finite(v)
    return v and math.floor(v) or nil
end

function CUI.Fit(text, font, maxW)
    text = tostring(text or "")
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxW then return text end
    local lo, hi = 0, #text
    while lo < hi do
        local mid = math.ceil((lo + hi) / 2)
        if surface.GetTextSize(string.sub(text, 1, mid) .. "...") <= maxW then
            lo = mid
        else
            hi = mid - 1
        end
    end
    return string.sub(text, 1, lo) .. "..."
end

function CUI.Wrap(text, font, maxW)
    surface.SetFont(font)
    local lines, line = {}, ""
    for word in string.gmatch(tostring(text or ""), "%S+") do
        local test = line == "" and word or (line .. " " .. word)
        if line ~= "" and surface.GetTextSize(test) > maxW then
            lines[#lines + 1] = line
            line = word
        else
            line = test
        end
    end
    if line ~= "" then lines[#lines + 1] = line end
    return lines
end

function CUI.TextW(text, font)
    surface.SetFont(font)
    return (surface.GetTextSize(tostring(text or "")))
end

function CUI.Coin(x, y, size, col)
    local U = ui()
    if U.DrawGameIcon then U.DrawGameIcon("credits_coin", x, y, size, nil, col or U.Coin or U.Highlight) end
end

function CUI.DrawAmount(text, font, x, cy, col, align, coinCol)
    surface.SetFont(font)
    local tw, th = surface.GetTextSize(text)
    local cs = math.max(S(10), math.floor(th * 0.72))
    local gap = math.max(S(4), math.floor(cs * 0.4))
    local total = cs + gap + tw
    local left = x
    if align == TEXT_ALIGN_RIGHT then
        left = x - total
    elseif align == TEXT_ALIGN_CENTER then
        left = x - total / 2
    end
    left = math.floor(left)
    CUI.Coin(left, math.floor(cy - cs / 2), cs, coinCol)
    draw.SimpleText(text, font, left + cs + gap, cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    return total, left
end

function CUI.AmountW(text, font)
    surface.SetFont(font)
    local tw, th = surface.GetTextSize(text)
    local cs = math.max(S(10), math.floor(th * 0.72))
    return cs + math.max(S(4), math.floor(cs * 0.4)) + tw
end

function CUI.WinningsHelp()
    return "Winnings", {
        "Winnings are the part of your credit balance you won in the games. They are not a second balance.",
        "Only your winnings can be withdrawn as items. The rest of your credits are for playing.",
        "Losing bets come out of your winnings first, so they go down while you keep playing.",
        "While a credits game is still in play your winnings are locked. They unlock as soon as the round finishes.",
    }, 320
end

function CUI.RarityColor(rarity)
    local F = BRICKS_SERVER and BRICKS_SERVER.Func
    if not F or not F.GetRarityInfo or not F.GetRarityColor or not isstring(rarity) or rarity == "" then return ui().TextPrimary end
    local ok, info = pcall(F.GetRarityInfo, rarity)
    if not ok or not info then return ui().TextPrimary end
    local ok2, col = pcall(F.GetRarityColor, info)
    if not ok2 or not IsColor(col) and not istable(col) then return ui().TextPrimary end
    return Color(math.Clamp(col.r or 255, 0, 255), math.Clamp(col.g or 255, 0, 255), math.Clamp(col.b or 255, 0, 255))
end

function CUI.RarityIndex(rarity)
    local F = BRICKS_SERVER and BRICKS_SERVER.Func
    if not F or not F.GetRarityInfo then return 0 end
    local ok, _, idx = pcall(F.GetRarityInfo, rarity or "")
    return ok and tonumber(idx) or 0
end

function CUI.CrystalInfo(key)
    local Cr = BRS_CRYSTALS
    if not Cr or not Cr.GetType or not isstring(key) or not Cr.GetType(key) then return nil end
    local name = Cr.GetName and Cr.GetName(key) or "Crystal"
    local col = Cr.GetColor and Cr.GetColor(key) or Color(178, 102, 255)
    return name, col
end

function CUI.QualityColor(q)
    local U = ui()
    if not q then return U.Muted end
    if q >= 90 then return U.Highlight end
    if q >= 70 then return COL_DONE end
    if q >= 40 then return U.TextPrimary end
    return U.Muted
end

local hoverColor, countActive, busyColor = Color(255, 255, 255, 0), Color(255, 255, 255, 170), Color(255, 255, 255, 160)
local caret = {{x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}}

function CUI.Pill(parent, label, isActive, onClick, opts)
    opts = opts or {}
    local btn = parent:Add("DButton")
    btn:SetText("")
    btn.Label = label
    btn.HoverAmt = 0
    btn.Count = opts.count
    btn.Paint = function(pnl, w, h)
        local U = ui()
        local active = isActive and isActive() or false
        local enabled = pnl:IsEnabled()
        local rate = FrameTime() * 10
        pnl.HoverAmt = (pnl:IsHovered() and enabled and not active) and math.min(1, pnl.HoverAmt + rate) or math.max(0, pnl.HoverAmt - rate)
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, active and (opts.accent or XeninUI.Theme.Accent) or (opts.idle or XeninUI.Theme.Navbar))
        if pnl.HoverAmt > 0 then
            hoverColor.a = 10 * pnl.HoverAmt
            XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, hoverColor)
        end
        local text = isfunction(pnl.Label) and pnl.Label() or pnl.Label
        local textCol = active and color_white or ((not enabled) and U.SubMuted) or (pnl.HoverAmt > 0.5 and U.TextPrimary or U.Muted)
        local count = pnl.Count and pnl.Count() or nil
        if count ~= pnl.LastCount then
            pnl.LastCount = count
            local parent = pnl:GetParent()
            if IsValid(parent) then parent:InvalidateLayout() end
        end
        if opts.caret then
            local tw = CUI.TextW(text, "UnifiedGambling.History.Tab")
            local x = math.floor(w / 2 - (tw + S(14)) / 2)
            draw.SimpleText(text, "UnifiedGambling.History.Tab", x, h / 2, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local cx, cy = x + tw + S(9), math.floor(h / 2)
            draw.NoTexture()
            surface.SetDrawColor(textCol.r, textCol.g, textCol.b, 255)
            local c4, c2 = S(4), S(2)
            caret[1].x, caret[1].y, caret[2].x, caret[2].y, caret[3].x, caret[3].y = cx - c4, cy - c2, cx + c4, cy - c2, cx, cy + S(3)
            surface.DrawPoly(caret)
        elseif count then
            if pnl.CountValue ~= count then pnl.CountValue, pnl.CountText = count, string.Comma(count) end
            local cs = pnl.CountText
            surface.SetFont("UnifiedGambling.History.Tab")
            local lw = surface.GetTextSize(text)
            surface.SetFont("UnifiedGambling.Credits.Count")
            local cw = surface.GetTextSize(cs)
            local gap = S(6)
            local x = math.floor(w / 2 - (lw + gap + cw) / 2)
            draw.SimpleText(text, "UnifiedGambling.History.Tab", x, h / 2, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(cs, "UnifiedGambling.Credits.Count", x + lw + gap, h / 2, active and countActive or U.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(text, "UnifiedGambling.History.Tab", w / 2, h / 2, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
    btn.DoClick = function(pnl)
        if onClick then onClick(pnl) end
    end
    btn.FitWidth = function(pnl, pad)
        local text = isfunction(pnl.Label) and pnl.Label() or pnl.Label
        local w = CUI.TextW(text, "UnifiedGambling.History.Tab") + (pad or S(28))
        local count = pnl.Count and pnl.Count() or nil
        if count then w = w + S(6) + CUI.TextW(string.Comma(count), "UnifiedGambling.Credits.Count") end
        return math.ceil(w)
    end
    return btn
end

function CUI.ActionButton(parent, getState, onClick)
    local btn = parent:Add("DButton")
    btn:SetText("")
    btn.HoverAmt = 0
    btn.Paint = function(s, w, h)
        local U = ui()
        local text, enabled, kind = getState()
        local rate = FrameTime() * 8
        s.HoverAmt = (enabled and s:IsHovered()) and math.min(1, s.HoverAmt + rate) or math.max(0, s.HoverAmt - rate)
        local bg = enabled and COL_DONE or COL_DISABLED
        XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, bg)
        if s.HoverAmt > 0 then
            hoverColor.a = 26 * s.HoverAmt
            XeninUI:DrawRoundedBox(S(6), 0, 0, w, h, hoverColor)
        end
        if kind == "busy" then
            XeninUI:DrawLoadingCircle(S(12) + h * 0.3, h / 2, h * 0.6, busyColor)
        end
        local label = CUI.Fit(text, "UnifiedGambling.Rakeback.Btn", w - S(16))
        if enabled then
            XeninUI:DrawShadowText(label, "UnifiedGambling.Rakeback.Btn", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 125)
        else
            draw.SimpleText(label, "UnifiedGambling.Rakeback.Btn", w / 2, h / 2, U.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
    btn.DoClick = function()
        local _, enabled = getState()
        if enabled and onClick then onClick() end
    end
    return btn
end

local function rootOf(pnl)
    local world = vgui.GetWorldPanel()
    local p = pnl
    while IsValid(p) do
        local parent = p:GetParent()
        if not IsValid(parent) or parent == world then return p end
        p = parent
    end
    return pnl
end

local function isInside(pnl, target)
    while IsValid(pnl) do
        if pnl == target then return true end
        pnl = pnl:GetParent()
    end
    return false
end

local POP = {}

function POP:Init()
    self:SetMouseInputEnabled(true)
    self:SetZPos(32000)
    self.Alpha = 0
    self.Lines = {}
    self.Title = ""
    hook.Add("VGUIMousePressed", self, function(pnl, clicked)
        if not IsValid(pnl) then return end
        if isInside(clicked, pnl) then return end
        if IsValid(pnl.Anchor) and isInside(clicked, pnl.Anchor) then return end
        pnl:Close()
    end)
end

function POP:Setup(anchor, title, body, width)
    self.Anchor = anchor
    self.Title = title or ""
    self.BodyText = body or ""
    self.MaxW = S(width or 300)
    self:Layout()
end

function POP:Layout()
    local pad = S(14)
    local inner = self.MaxW - pad * 2
    self.Lines = {}
    for _, para in ipairs(istable(self.BodyText) and self.BodyText or { self.BodyText }) do
        for _, l in ipairs(CUI.Wrap(para, "UnifiedGambling.Body", inner)) do self.Lines[#self.Lines + 1] = l end
        self.Lines[#self.Lines + 1] = false
    end
    if self.Lines[#self.Lines] == false then self.Lines[#self.Lines] = nil end
    local titleH = self.Title ~= "" and S(24) or 0
    local h = pad + titleH
    local line, gap = S(18), S(8)
    for _, l in ipairs(self.Lines) do h = h + (l and line or gap) end
    self:SetSize(self.MaxW, h + pad - S(2) + S(8))
    self:Reposition()
end

function POP:Reposition()
    local anchor = self.Anchor
    local parent = self:GetParent()
    if not IsValid(anchor) or not IsValid(parent) then return end
    local ax, ay = anchor:LocalToScreen(0, 0)
    ax, ay = parent:ScreenToLocal(ax, ay)
    local aw, ah = anchor:GetSize()
    local pw, ph = parent:GetSize()
    local w, h = self:GetSize()
    local edge, gap, inset = S(8), S(6), S(14)
    local x = math.Clamp(ax + aw / 2 - w / 2, edge, math.max(edge, pw - w - edge))
    local below = ay + ah + gap
    local y = below
    self.ArrowUp = true
    if below + h > ph - edge and ay - gap - h >= edge then
        y = ay - gap - h
        self.ArrowUp = false
    end
    self.ArrowX = math.Clamp(ax + aw / 2 - x, inset, w - inset)
    self:SetPos(math.floor(x), math.floor(y))
end

function POP:Close()
    if self.Closing then return end
    self.Closing = true
    if CUI.ActivePopover == self then CUI.ActivePopover = nil end
    self:Remove()
end

function POP:Think()
    self.Alpha = math.min(1, self.Alpha + FrameTime() * 10)
    local anchor = self.Anchor
    if not IsValid(anchor) or not anchor:IsVisible() then self:Close() return end
    local p = anchor:GetParent()
    while IsValid(p) and p ~= self:GetParent() do
        if not p:IsVisible() then self:Close() return end
        p = p:GetParent()
    end
    local esc = input.IsKeyDown(KEY_ESCAPE)
    if esc and not self.EscHeld then
        if gui.IsGameUIVisible and gui.IsGameUIVisible() then gui.HideGameUI() end
        self:Close()
        return
    end
    self.EscHeld = esc
    self:Reposition()
end

local popShadow, popFill, popTitle, popText = Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)
local arrow = {{x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}}

function POP:Paint(w, h)
    local U = ui()
    local a = self.Alpha
    local top = S(8)
    local boxH = h - top
    local by = self.ArrowUp and top or 0
    local r, b = S(8), S(1)
    popShadow.r, popShadow.g, popShadow.b, popShadow.a = COL_SHADOW.r, COL_SHADOW.g, COL_SHADOW.b, 120 * a
    popFill.r, popFill.g, popFill.b, popFill.a = COL_POPOVER.r, COL_POPOVER.g, COL_POPOVER.b, 255 * a
    XeninUI:DrawRoundedBox(r, 0, by, w, boxH, popShadow)
    XeninUI:DrawRoundedBox(r - b, b, by + b, w - b * 2, boxH - b * 2, popFill)
    draw.NoTexture()
    surface.SetDrawColor(COL_POPOVER.r, COL_POPOVER.g, COL_POPOVER.b, 255 * a)
    local ax = self.ArrowX or w / 2
    if self.ArrowUp then
        arrow[1].x, arrow[1].y, arrow[2].x, arrow[2].y, arrow[3].x, arrow[3].y = ax - top, top + b, ax, b, ax + top, top + b
        surface.DrawPoly(arrow)
    else
        arrow[1].x, arrow[1].y, arrow[2].x, arrow[2].y, arrow[3].x, arrow[3].y = ax - top, boxH - b, ax + top, boxH - b, ax, h - b
        surface.DrawPoly(arrow)
    end
    local pad = S(14)
    local y = by + pad
    if self.Title ~= "" then
        popTitle.r, popTitle.g, popTitle.b, popTitle.a = U.TextPrimary.r, U.TextPrimary.g, U.TextPrimary.b, 255 * a
        draw.SimpleText(self.Title, "UnifiedGambling.Rakeback.Label", pad, y, popTitle, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        y = y + S(24)
    end
    popText.r, popText.g, popText.b, popText.a = U.TextSecondary.r, U.TextSecondary.g, U.TextSecondary.b, 255 * a
    local line, gap = S(18), S(8)
    for _, l in ipairs(self.Lines) do
        if l then
            draw.SimpleText(l, "UnifiedGambling.Body", pad, y, popText, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            y = y + line
        else
            y = y + gap
        end
    end
end

function POP:OnRemove()
    hook.Remove("VGUIMousePressed", self)
    if CUI.ActivePopover == self then CUI.ActivePopover = nil end
end

vgui.Register("UnifiedGambling.Credits.Popover", POP, "DPanel")

function CUI.OpenPopover(anchor, title, body, width)
    if IsValid(CUI.ActivePopover) then
        local same = CUI.ActivePopover.Anchor == anchor
        CUI.ActivePopover:Close()
        if same then return end
    end
    if not IsValid(anchor) then return end
    local root = rootOf(anchor)
    local pop = vgui.Create("UnifiedGambling.Credits.Popover", root)
    pop:Setup(anchor, title, body, width)
    CUI.ActivePopover = pop
    return pop
end

local helpIdle = Color(70, 70, 70)

function CUI.HelpButton(parent, contentFn, size)
    size = size or S(18)
    local btn = parent:Add("DButton")
    btn:SetText("")
    btn:SetSize(size, size)
    btn.HoverAmt = 0
    btn.Paint = function(s, w, h)
        local U = ui()
        local open = IsValid(CUI.ActivePopover) and CUI.ActivePopover.Anchor == s
        local rate = FrameTime() * 10
        s.HoverAmt = (s:IsHovered() or open) and math.min(1, s.HoverAmt + rate) or math.max(0, s.HoverAmt - rate)
        local r = math.floor(math.min(w, h) / 2)
        local grey = 70 + 30 * s.HoverAmt
        helpIdle.r, helpIdle.g, helpIdle.b = grey, grey, grey
        draw.RoundedBox(r, 0, 0, w, h, open and U.TextPrimary or helpIdle)
        draw.SimpleText("?", "UnifiedGambling.Credits.Help", w / 2, h / 2, open and COL_DARK_TEXT or U.TextPrimary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    btn.DoClick = function(s)
        local title, body, width = contentFn()
        CUI.OpenPopover(s, title, body, width)
    end
    return btn
end

local CONFIRM = {}

function CONFIRM:Init()
    self:SetZPos(30000)
    self:SetMouseInputEnabled(true)
    self.Alpha = 0
    self.State = "ask"
    self.OpenedAt = RealTime()
    self.Card = self:Add("DPanel")
    self.Card:SetMouseInputEnabled(true)
    self.Card.Paint = function(pnl, w, h) self:PaintCard(pnl, w, h) end

    self.Cancel = CUI.Pill(self.Card, function()
        return (self.State == "ask" or self.State == "sending") and "Cancel" or "Close"
    end, nil, function()
        if self.State ~= "sending" and RealTime() >= self.OpenedAt + 0.35 then self:Close() end
    end, { idle = XeninUI.Theme.Navbar })

    self.Go = CUI.ActionButton(self.Card, function()
        if self.State == "sending" then return self.SendingText or "Working...", false, "busy" end
        return self.Data and self.Data.confirmText or "Confirm", self.State == "ask"
    end, function()
        if self.State ~= "ask" or not self.Data or not self.Data.onConfirm or RealTime() < self.OpenedAt + 0.35 then return end
        self.State = "sending"
        self.SendingSince = RealTime()
        self.Data.onConfirm()
    end)
end

function CONFIRM:Setup(data)
    self.Data = data
    self.State = "ask"
    self.Message = nil
    self.SendingText = data.sendingText
    self:InvalidateLayout(true)
end

function CONFIRM:SetDone(title, amountText, amountCol)
    self.State = "done"
    self.DoneTitle = title
    self.DoneAmount = amountText
    self.DoneCol = amountCol
    self.CloseAt = RealTime() + 3.5
    self:InvalidateLayout(true)
end

function CONFIRM:SetError(message)
    self.State = "error"
    self.Message = message ~= "" and message or "Something changed, try again"
    self:InvalidateLayout(true)
end

function CONFIRM:Close()
    if self.Closing then return end
    self.Closing = true
    if self.OnClosed then self:OnClosed(self.State) end
    self:Remove()
end

function CONFIRM:CardHeight()
    local d = self.Data or {}
    if self.State == "done" then return S(214) end
    if self.State == "error" then
        local lines = CUI.Wrap(self.Message or "", "UnifiedGambling.Body", S(380))
        return S(132) + #lines * S(18)
    end
    local rows = #(d.rows or {})
    local h = S(20) + S(32) + rows * S(26) + (d.more and d.more > 0 and S(22) or 0) + S(12) + S(54) + S(12)
    if d.note then h = h + S(24) end
    return h + S(44) + S(20)
end

function CONFIRM:PerformLayout(w, h)
    local cw = math.min(S(440), w - S(32))
    local ch = self:CardHeight()
    self.Card:SetSize(cw, ch)
    self.Card:SetPos(math.floor(w / 2 - cw / 2), math.floor(h / 2 - ch / 2))
    local pad, gap = S(20), S(10)
    local bw = math.floor((cw - pad * 2 - gap) / 2)
    if self.State == "ask" or self.State == "sending" then
        local bh = S(44)
        self.Cancel:SetVisible(true)
        self.Go:SetVisible(true)
        self.Cancel:SetSize(bw, bh)
        self.Cancel:SetPos(pad, ch - pad - bh)
        self.Go:SetSize(bw, bh)
        self.Go:SetPos(pad + bw + gap, ch - pad - bh)
    else
        local bh = S(40)
        self.Go:SetVisible(false)
        self.Cancel:SetVisible(true)
        self.Cancel:SetSize(cw - pad * 2, bh)
        self.Cancel:SetPos(pad, ch - pad - bh)
    end
end

function CONFIRM:Think()
    self.Alpha = math.min(1, self.Alpha + FrameTime() * 9)
    local parent = self:GetParent()
    if IsValid(parent) then
        local pw, ph = parent:GetSize()
        local w, h = self:GetSize()
        if pw ~= w or ph ~= h then self:SetSize(pw, ph) end
    end
    if self.State == "done" and self.CloseAt and RealTime() >= self.CloseAt then self:Close() return end
    local canCancel = self.State ~= "sending"
    if self.Cancel:IsEnabled() ~= canCancel then self.Cancel:SetEnabled(canCancel) end
    if self.State == "sending" and self.SendingSince and RealTime() > self.SendingSince + 12 then
        self:SetError("No reply from the server. Check Credits History before trying again.")
    end
    if self.State ~= "sending" then
        local esc = input.IsKeyDown(KEY_ESCAPE)
        if esc and not self.EscHeld then
            if gui.IsGameUIVisible and gui.IsGameUIVisible() then gui.HideGameUI() end
            self:Close()
            return
        end
        self.EscHeld = esc
    end
end

function CONFIRM:OnMousePressed()
    if RealTime() < self.OpenedAt + 0.35 then return end
    if self.State ~= "sending" and not self.Card:IsHovered() and not self.Card:IsChildHovered() then self:Close() end
end

function CONFIRM:Paint(w, h)
    surface.SetDrawColor(0, 0, 0, COL_DIM.a * self.Alpha)
    surface.DrawRect(0, 0, w, h)
end

function CONFIRM:PaintCard(pnl, w, h)
    local U = ui()
    local d = self.Data or {}
    XeninUI:DrawRoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Primary)
    if self.State == "done" then
        local cy = S(52)
        local s = S(40)
        draw.RoundedBox(s / 2, w / 2 - s / 2, cy - s / 2, s, s, ColorAlpha(COL_DONE, 40))
        if U.DrawGameIcon then U.DrawGameIcon(d.icon or "credits_coin", w / 2 - S(11), cy - S(11), S(22), nil, COL_DONE) end
        draw.SimpleText(self.DoneTitle or "Done", "UnifiedGambling.Credits.Empty", w / 2, S(96), U.TextPrimary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        if self.DoneAmount then
            CUI.DrawAmount(self.DoneAmount, "UnifiedGambling.Credits.Total", w / 2, S(126), self.DoneCol or COL_DONE, TEXT_ALIGN_CENTER)
        end
        return
    end
    local pad = S(20)
    if self.State == "error" then
        draw.SimpleText(d.errorTitle or "That did not go through", "UnifiedGambling.Credits.Empty", pad, S(24), U.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        local y, line = S(60), S(18)
        for _, l in ipairs(CUI.Wrap(self.Message or "", "UnifiedGambling.Body", w - pad * 2)) do
            draw.SimpleText(l, "UnifiedGambling.Body", pad, y, U.LossText, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            y = y + line
        end
        return
    end
    draw.SimpleText(d.title or "Confirm", "UnifiedGambling.Credits.Empty", pad, pad, U.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    local y = pad + S(32)
    local rowH, rowMid = S(26), S(13)
    for _, row in ipairs(d.rows or {}) do
        local cy = y + rowMid
        local vw = CUI.AmountW(row.value, "UnifiedGambling.Body")
        draw.SimpleText(CUI.Fit(row.name, "UnifiedGambling.Body", w - pad * 2 - vw - S(16)), "UnifiedGambling.Body", pad, cy, row.col or U.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        CUI.DrawAmount(row.value, "UnifiedGambling.Body", w - pad, cy, U.TextSecondary, TEXT_ALIGN_RIGHT)
        y = y + rowH
    end
    if d.more and d.more > 0 then
        draw.SimpleText("+" .. d.more .. (d.more == 1 and " more item" or " more items"), "UnifiedGambling.Meta", pad, y + S(9), U.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        y = y + S(22)
    end
    y = y + S(12)
    local boxH, inset = S(54), S(34)
    XeninUI:DrawRoundedBox(S(6), pad, y, w - pad * 2, boxH, XeninUI.Theme.Background)
    draw.SimpleText(d.totalLabel or "Total", "UnifiedGambling.Rakeback.Label", inset, y + S(27), U.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    CUI.DrawAmount(d.total or "", "UnifiedGambling.Credits.Total", w - inset, y + S(27), d.totalCol or U.Highlight, TEXT_ALIGN_RIGHT)
    y = y + boxH + S(12)
    if d.note then
        draw.SimpleText(d.note, "UnifiedGambling.Meta", pad, y + S(6), U.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

vgui.Register("UnifiedGambling.Credits.Confirm", CONFIRM, "DPanel")

function CUI.OpenConfirm(page, data)
    if IsValid(page.ConfirmPanel) then page.ConfirmPanel:Remove() end
    local c = vgui.Create("UnifiedGambling.Credits.Confirm", page)
    c:SetSize(page:GetSize())
    c:Setup(data)
    page.ConfirmPanel = c
    return c
end

function CUI.DrawState(cx, cy, title, sub, loading)
    local U = ui()
    if loading then
        XeninUI:DrawLoadingCircle(cx, cy - S(56), S(64))
    end
    draw.SimpleText(title, "UnifiedGambling.Credits.Empty", cx, cy, U.TextSecondary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    if sub and sub ~= "" then
        draw.SimpleText(sub, "UnifiedGambling.Body", cx, cy + S(26), U.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

