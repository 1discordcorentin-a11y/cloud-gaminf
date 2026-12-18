-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/ui/shared_games.lua
local UI = UnifiedGambling.UI
local Shared = {}
UI.Shared = Shared

local MAX_AMOUNT = 1000000000000000
local CLAIMS = { cash = 1, credits = 2 }
local UINT32_MOD = 4294967296

local function integer(n, minimum, maximum)
    return type(n) == "number" and n == n and n >= minimum and n <= maximum and n == math.floor(n)
end
local encode
encode = function(value)
    local kind = type(value)
    if kind == "number" then
        if value == math.floor(value) and math.abs(value) < 9007199254740992 then return string.format("%.0f", value) end
        return string.format("%.17g", value)
    elseif kind == "string" then
        return '"' .. value:gsub('[%c"\\]', function(c)
            if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" end
            return string.format("\\u%04x", c:byte())
        end) .. '"'
    elseif kind == "boolean" then
        return value and "true" or "false"
    elseif kind == "table" then
        if value[1] ~= nil or value.__array then
            local parts = {}
            for i = 1, #value do parts[i] = encode(value[i]) end
            return "[" .. table.concat(parts, ",") .. "]"
        end
        local keys, parts = {}, {}
        for key in pairs(value) do if key ~= "__array" then keys[#keys + 1] = tostring(key) end end
        table.sort(keys)
        for i, key in ipairs(keys) do parts[i] = encode(key) .. ":" .. encode(value[key]) end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return "null"
end
local function voucherBalance() local p = LocalPlayer() return IsValid(p) and (tonumber(p:GetNWString("MutinyBonusBalance", "0")) or 0) or 0 end
local function wallet() return UnifiedGambling and UnifiedGambling.Wallet end
local function currentCurrency()
    local W = wallet()
    return W and W.Mode and W.Mode() == "credits" and "credits" or "cash"
end
local function visible(panel)
    while IsValid(panel) do
        if not panel:IsVisible() then return false end
        panel = panel:GetParent()
    end
    return true
end
local function notify(message, kind)
    if UnifiedGambling and UnifiedGambling.Notify then UnifiedGambling.Notify(message, kind or "error", 4) end
end
local function money(n, currency)
    local W = wallet()
    if currency == "credits" and W and W.Format then return W.Format(n, "credits") end
    return DarkRP and DarkRP.formatMoney and DarkRP.formatMoney(n) or "$" .. string.Comma(n)
end
local function poly(points)
    local count, area = #points, 0
    for i = 1, count do
        local p, q = points[i], points[i % count + 1]
        area = area + p[1] * q[2] - q[1] * p[2]
    end
    local vertices = {}
    for i = 1, count do
        local p = area < 0 and points[count - i + 1] or points[i]
        vertices[i] = { x = p[1], y = p[2], u = 0, v = 0 }
    end
    draw.NoTexture()
    surface.DrawPoly(vertices)
end
local function finite(value, fallback)
    value = tonumber(value)
    if not value or value ~= value or value == math.huge or value == -math.huge then return fallback end
    return value
end
local function requestID(value)
    value = finite(value)
    if not value then return nil end
    value = math.floor(value) % UINT32_MOD
    if value <= 0 then return nil end
    return value
end
local loadingPanelVisible = visible
local function refreshHiddenGame(panel, game, url)
    if not IsValid(panel) or not IsValid(panel.dhtml) or loadingPanelVisible(panel) then return false end
    if panel.pendingId or panel.pendingRequestId then return false end
    if panel.loadedURL == url then return false end
    local bridge = MutinyDelivery.Get("casino.bridge")
    if not istable(bridge) then return false end
    local html = panel.dhtml
    local loadingState = html.MutinyLoadingHostV2
    if type(loadingState) ~= "table" or type(loadingState.generation) ~= "number"
        or loadingState.generation < 0 or loadingState.generation == math.huge
        or loadingState.generation ~= math.floor(loadingState.generation)
        or type(loadingState.token) ~= "string" or type(loadingState.url) ~= "string" then return false end
    local generation, documentToken, documentURL = loadingState.generation, loadingState.token, loadingState.url
    panel.loadingRefreshSerial = (panel.loadingRefreshSerial or 0) + 1
    local serial = panel.loadingRefreshSerial
    local token = tostring(serial) .. ":" .. tostring(SysTime())
    local firstIdle, firstURL
    local invalidated = false
    local function eligible()
        if invalidated then return false end
        if not IsValid(panel) or not IsValid(html) or panel.dhtml ~= html
            or panel.loadingRefreshSerial ~= serial or html.MutinyLoadingHostV2 ~= loadingState
            or loadingState.generation ~= generation or loadingState.token ~= documentToken
            or loadingState.url ~= documentURL then
            invalidated = true
            firstIdle, firstURL = nil, nil
            return false
        end
        if loadingPanelVisible(panel) or panel.pendingId or panel.pendingRequestId then
            firstIdle, firstURL = nil, nil
            return false
        end
        return true
    end
    html:AddFunction("MutinySafeLoadingGM", "idle", function(reply, currentURL, idle)
        if not eligible() then return end
        if reply ~= token or not isstring(currentURL) then return end
        if idle ~= true then firstIdle, firstURL = nil, nil return end
        if currentURL == url or currentURL:match("^([^?]+)") == url:match("^([^?]+)") then
            panel.loadedURL = url
            panel.loadingRefreshSerial = serial + 1
            return
        end
        if not firstIdle or firstURL ~= currentURL then firstIdle, firstURL = SysTime(), currentURL return end
        if SysTime() - firstIdle < 1.1 then return end
        panel.loadingRefreshSerial = serial + 1
        panel.loadedURL = url
        MutinyWebLoadingHost.Attach(panel, html)
        html:OpenURL(url)
    end)
    local script = bridge.Probe
    script = script:gsub("__GAME__", function() return game end):gsub("__TOKEN__", function() return token end)
    for attempt = 0, 8 do
        timer.Simple(attempt * .5, function()
            if eligible() then html:Call(script) end
        end)
    end
    return true
end

Shared.Integer, Shared.Encode, Shared.VoucherBalance, Shared.Wallet = integer, encode, voucherBalance, wallet
Shared.CurrentCurrency, Shared.Visible, Shared.Notify, Shared.Money = currentCurrency, visible, notify, money
Shared.Poly, Shared.Finite, Shared.RequestID, Shared.RefreshHiddenGame = poly, finite, requestID, refreshHiddenGame

local Methods = {}
Shared.Methods = Methods

function Shared.Mix(panel, ...)
    for _, name in ipairs({...}) do panel[name] = Methods[name] end
end

function Methods:Paint(w, h)
    XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Background)
end
function Methods:Call(name, value, prefix)
    if IsValid(self.dhtml) then self.dhtml:Call((prefix or "") .. "if(window." .. name .. ")window." .. name .. "(" .. (value or "") .. ");") end
end
function Methods:PageCurrency() return self.pageCurrency == "credits" and "credits" or "cash" end
function Methods:GetBalance()
    local ply = LocalPlayer()
    if not IsValid(ply) then return 0 end
    local value
    if self:PageCurrency() == "credits" then
        local W = wallet()
        value = W and W.Balance and W.Balance(ply)
    else
        value = ply:getDarkRPVar("money")
    end
    return integer(value, 0, MAX_AMOUNT) and value or 0
end
function Methods:BridgeOK()
    local s = self.server
    return s ~= nil and self.bridgeVersion == 1 and self.pageProtocol == s.protocol and self.pageDigest == s.digest and #s.digest == 64
end
function Methods:SendRequest()
    local request = self.pendingRequest
    if not request or not self.pendingId or util.NetworkStringToID(request.message) == 0 then return end
    net.Start(request.message)
    net.WriteUInt(request.index, 8)
    net.WriteDouble(request.bet)
    net.WriteUInt(self.pendingId, 32)
    net.WriteUInt(CLAIMS[request.currency], 2)
    net.WriteData(request.digest, 64)
    net.SendToServer()
end
function Methods:AfterRound()
    self:SyncCurrency()
    self:PushBalance(true)
    self:PushFree(true)
    self:PushVoucher(true)
end
function Methods:QueueCurrencySync()
    timer.Simple(0.5, function()
        if IsValid(self) then self:SyncCurrency() end
    end)
end
function Methods:OnCurrencyChanged() self:QueueCurrencySync() end
function Methods:SyncCurrency()
    if self.pendingId or self.freeBonus or self.voucherBonus then return end
    local currency = currentCurrency()
    if currency == self:PageCurrency() then return end
    self.pageCurrency = currency
    self.server = nil
    self:RequestConfig()
    self:PushConfig()
    self:PushBalance(true)
    self:PushFree(true)
    self:PushVoucher(true)
end
function Methods:SyncShrunk()
    local frame = UnifiedGambling and UnifiedGambling.Frame
    local shrunk = IsValid(frame) and frame.MutinyShrunk == true
    if shrunk == (self.isShrunk == true) then return end
    if shrunk then self:OnShrunk() else self:OnRestored() end
end
function Methods:PerformLayout(w, h)
    if self.layoutReady and self.pendingNavigation and w > 1 and h > 1 then self.pendingNavigation = not self:Navigate() end
end
function Methods:Think()
    local shown = visible(self)
    if shown ~= self.chainVisible then
        self.chainVisible = shown
        if shown then
            self:ResumeRendering()
            self:ResumeAudio()
        else
            self:PauseRendering()
            self:StopAudio()
        end
    end
    self:SyncShrunk()
end
function Methods:OnSwitchedFrom()
    timer.Simple(0, function()
        if not IsValid(self) or visible(self) then return end
        self.audioActive = false
        self:StopAudio()
        self:PauseRendering()
        self:FinishPending()
    end)
end

local MAX_ID = 4294967295
local muted = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)
local PAGE_CALLS = {"SetConfig", "SetBalance", "Free", "Voucher", "Recv", "FreeBegin", "FreeEnd", "StopAudio", "ResumeAudio", "PauseRendering", "ResumeRendering", "SetShrunk", "SetMascotCadence", "PresentationFailed", "Settled"}
local NET_CALLS = {"ready", "play", "playvoucher", "claimfree", "finish", "keepalive"}

function Shared.PageCalls(panel, ns)
    local js = {}
    for _, name in ipairs(PAGE_CALLS) do js[name] = ns .. name end
    panel.JS = js
    return js
end

function Shared.Host(panel, ns, title, voucherMode)
    local messages = {}
    for _, name in ipairs(NET_CALLS) do messages[name] = ns .. "." .. name end
    panel.Net, panel.Unavailable, panel.VoucherMode = messages, title .. " is not available yet.", voucherMode
    return Shared.PageCalls(panel, ns), messages
end

local function sendFinish(name, id)
    if not name or not integer(id, 1, MAX_ID) or util.NetworkStringToID(name) == 0 then return end
    net.Start(name)
    net.WriteUInt(id, 32)
    net.SendToServer()
end

function Shared.SendFinish(panel, id)
    sendFinish(panel.Net and panel.Net.finish, id)
end

function Methods:PushBalance(force)
    if self.pendingId or not visible(self) then return end
    local value = self:GetBalance()
    local now = RealTime()
    if self.holdBalance and value ~= self.holdBalance and now < (self.holdUntil or 0) then return end
    self.holdBalance = nil
    if not force and value == self.lastBalance and now < (self.balanceAt or 0) then return end
    self.lastBalance, self.balanceAt = value, now + 5
    self:Call(self.JS.SetBalance, encode(value))
end

function Methods:VoucherBet()
    local s = self.server
    local cost
    for _, mode in ipairs(s and s.modes or {}) do
        if mode.id == self.VoucherMode then cost = mode.cost end
    end
    if not cost then return nil end
    local limit, best = voucherBalance()
    for _, level in ipairs(s.levels) do
        if level <= (s.maxBet or 20000000) and level * cost <= limit and (not best or level > best) then best = level end
    end
    return best, cost
end

function Methods:Decline(id, message)
    if not integer(id, 1, MAX_ID) then return end
    local text = message or self.Unavailable
    local payload = util.Base64Encode(encode({ok = false, id = id, error = text, message = self.DeclineMessage and text or nil}), true)
    if payload then self:Call(self.JS.Recv, '"' .. payload .. '"') end
end

function Methods:FinishPending()
    local id = self.pendingId
    if not id then return end
    Shared.SendFinish(self, id)
    self.finishAt = RealTime()
    if self.pendingFinal then self.holdBalance, self.holdUntil = self.pendingFinal, RealTime() + 3 end
    self.lastId = id
    self.pendingId, self.pendingRequest, self.pendingResult, self.pendingFinal, self.pendingStarted = nil, nil, nil, nil, nil
    local settled, finish = self.settledIds, self.Net and self.Net.finish
    timer.Simple(0.5, function()
        if settled and settled[id] then return end
        if IsValid(self) and self.lastId ~= id then return end
        sendFinish(finish, id)
    end)
    timer.Simple(0, function()
        if IsValid(self) then self:AfterRound() end
    end)
end

function Methods:StartFree()
    if self.freeBonus or self.voucherBonus or self.pendingId or not self:FreeAvailable() then return end
    if self:PageCurrency() ~= "cash" or currentCurrency() ~= "cash" then
        notify("Switch the casino to cash to play your free bonus.", "generic")
        return
    end
    local s = self.server
    self.freeBonus = {started = RealTime()}
    self:Call(self.JS.FreeBegin, encode({bet = s.freeBet, mode = s.freeMode}))
end

function Methods:EndFree()
    if not self.freeBonus then return end
    self.freeBonus = nil
    self:Call(self.JS.FreeEnd)
    self:PushFree(true)
    self:PushVoucher(true)
end

function Methods:StartVoucher()
    if self.voucherBonus or self.freeBonus or self.pendingId then return end
    local bet = self:VoucherBet()
    if not bet or self:PageCurrency() ~= "cash" or currentCurrency() ~= "cash" or util.NetworkStringToID("MutinyBonusBuys.Use") == 0 or util.NetworkStringToID(self.Net.playvoucher) == 0 then return self:PushVoucher(true) end
    net.Start("MutinyBonusBuys.Use")
    net.WriteBool(true)
    net.SendToServer()
    self.voucherBonus = {started = RealTime(), bet = bet}
    self:Call(self.JS.FreeBegin, encode({bet = bet, mode = self.VoucherMode}))
    self:PushVoucher(true)
end

function Methods:EndVoucher(disarm)
    if not self.voucherBonus then return end
    self.voucherBonus = nil
    if disarm then
        timer.Simple(0.3, function()
            if not IsValid(self) or self.voucherBonus or util.NetworkStringToID("MutinyBonusBuys.Use") == 0 then return end
            net.Start("MutinyBonusBuys.Use")
            net.WriteBool(false)
            net.SendToServer()
        end)
    end
    self:Call(self.JS.FreeEnd)
    self:PushVoucher(true)
end

function Methods:StopAudio() self:Call(self.JS.StopAudio) end
function Methods:ResumeAudio()
    if muted:GetBool() or not self.audioActive or self.isShrunk or not visible(self) then return self:StopAudio() end
    self:Call(self.JS.ResumeAudio)
end
function Methods:PauseRendering() self:Call(self.JS.PauseRendering) end
function Methods:ResumeRendering()
    if self.PauseWhenShrunk and self.isShrunk then return end
    if visible(self) then self:Call(self.JS.ResumeRendering) end
end

function Methods:Settled(id, currencyId, value)
    if not integer(value, 0, MAX_AMOUNT) then return end
    local currency = currencyId == 2 and "credits" or "cash"
    self.settledIds[id] = true
    if self.freeBonus and self.freeBonus.id == id then self:EndFree() end
    if self.voucherBonus and self.voucherBonus.id == id then self:EndVoucher() end
    if currency ~= self:PageCurrency() then return end
    self.holdBalance = nil
    self:Call(self.JS.Settled, encode({id = id, currency = currency, balance = value}))
    if not self.pendingId then
        self.lastBalance, self.balanceAt = value, RealTime() + 5
        self:Call(self.JS.SetBalance, encode(value))
    end
    self:QueueCurrencySync()
end

Shared.AudioMethods = {"StopAudio", "ResumeAudio", "PauseRendering", "ResumeRendering"}
Shared.SlotMethods = {"Call", "PushBalance", "VoucherBet", "Decline", "FinishPending", "StartFree", "EndFree", "StartVoucher", "EndVoucher", "StopAudio", "ResumeAudio", "PauseRendering", "ResumeRendering", "Settled"}
