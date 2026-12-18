-- oink.industries
-- lua source: mutiny/casino.web.game
local UG = UnifiedGambling
local Web = UG.WebGames or {}
UG.WebGames = Web
Web.Sessions = Web.Sessions or setmetatable({}, {__mode = "k"})
Web.Errors = Web.Errors or {}

local IsValid, istable, isstring, isnumber, tonumber, tostring, pairs, ipairs = IsValid, istable, isstring, isnumber, tonumber, tostring, pairs, ipairs

local PANEL_CLASS = "UnifiedGambling.Game.Web"
local ORIGIN = "^https://planes%.mty%.gg/hub/originals/[0-9a-f]+/[%w_]+/index%.html$"
local NAME = "^%a[%w_]*$"
local BUDGET, PAYLOAD, QUEUE_MAX = 60, 8192, 256
local RESERVED = {ready = true, sound = true, boot = true, wallet = true, visible = true}
local FAILED = "This game failed to load."
local ADAPTER_WAIT = 8

local function encode(value)
    return UG.UI.Shared.Encode(value)
end

local function num(value)
    value = tonumber(value)
    if not value or value ~= value or value == math.huge or value == -math.huge then return 0 end
    return value
end

local function mode()
    local W = UG.Wallet
    return W and W.Mode and W.Mode() == "credits" and "credits" or "cash"
end

local function walletState(cash)
    local W, ply = UG.Wallet, LocalPlayer()
    return {
        mode = mode(),
        cash = cash or (IsValid(ply) and ply.getDarkRPVar and num(ply:getDarkRPVar("money")) or 0),
        credits = W and W.Balance and num(W.Balance()) or 0,
    }
end

local function viewOf(desc, currency)
    local views = istable(desc) and desc.currencies
    local view = istable(views) and views[currency or desc.currency]
    return istable(view) and view or nil
end

local function pageOf(view)
    local page = view and view.page
    local url = istable(page) and page.url
    return isstring(url) and url:match(ORIGIN) and url or nil
end

function Web.Offer(desc)
    return istable(desc) and isstring(desc.id) and pageOf(viewOf(desc)) ~= nil
end

function Web.Adapter(id)
    local adapter = MutinyDelivery.Get("casino.web." .. id)
    return istable(adapter) and adapter or nil
end

local function resolve(desc, done)
    if not Web.Offer(desc) or not vgui.GetControlTable(PANEL_CLASS) then return done(desc.panel) end
    if Web.Adapter(desc.id) then return done(PANEL_CLASS) end
    local settled = false
    local function finish(class)
        if settled then return end
        settled = true
        done(class)
    end
    MutinyDelivery.Require("casino.web." .. desc.id, function(adapter)
        finish(istable(adapter) and PANEL_CLASS or desc.panel)
    end)
    timer.Simple(ADAPTER_WAIT, function() finish(desc.panel) end)
end

function Web.Create(id, parent, callback)
    return UG.Games.Open(id, function(desc, reason, message)
        if not IsValid(parent) then return end
        if not desc then return callback(nil, nil, reason, message) end
        resolve(desc, function(class)
            if not IsValid(parent) then return end
            if not vgui.GetControlTable(class) then return callback(nil, nil, "load", FAILED) end
            local panel = vgui.Create(class, parent)
            panel.Game = desc
            if panel.SetGame then panel:SetGame(desc) end
            callback(panel, desc)
        end)
    end)
end

local Session = {}
Session.__index = Session
Web.SessionMeta = Session

function Web.Session(id, sink)
    local adapter = Web.Adapter(id)
    if not adapter then return nil end
    local s = setmetatable({id = id, adapter = adapter, sink = sink, queue = {}, gates = {}, state = {}, budget = 0, budgetAt = 0, booted = false, shown = true}, Session)
    Web.Sessions[s] = true
    s:Hook()
    return s
end

function Session:IsValid()
    return not self.closed
end

function Session:Hook()
    for name, fn in pairs(self.adapter.hooks or {}) do
        hook.Add(name, self, function(s, ...)
            if s.booted then fn(s, ...) end
        end)
    end
    hook.Add("UnifiedGambling.CreditsChanged", self, function(s) s:Wallet() end)
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(s) s:Wallet() end)
    hook.Add("DarkRPVarChanged", self, function(s, ply, var, _, new)
        if var == "money" and ply == LocalPlayer() then s:Wallet(isnumber(new) and num(new) or nil) end
    end)
end

function Session:Mode()
    return mode()
end

function Session:Push(name, data)
    if #self.queue >= QUEUE_MAX then table.remove(self.queue, 1) end
    self.queue[#self.queue + 1] = {name, data == nil and {} or data}
end

function Session:Flush()
    if not self.booted or #self.queue == 0 or not self.sink then return end
    local parts = {}
    for i, m in ipairs(self.queue) do parts[i] = "[" .. encode(m[1]) .. "," .. encode(m[2]) .. "]" end
    self.queue = {}
    self.sink("[" .. table.concat(parts, ",") .. "]")
end

function Session:Receive(name, payload)
    if self.closed or not isstring(name) or #name > 32 or not name:match(NAME) then return end
    local now = RealTime()
    if now - self.budgetAt >= 1 then self.budget, self.budgetAt = 0, now end
    self.budget = self.budget + 1
    if self.budget > BUDGET then return end
    local value = {}
    if isstring(payload) and payload ~= "" then
        if #payload > PAYLOAD then return end
        local parsed = util.JSONToTable("[" .. payload .. "]")
        value = istable(parsed) and istable(parsed[1]) and parsed[1] or {}
    end
    if name == "ready" then return self:Ready() end
    if not self.booted then return end
    if name == "log" then return self:Log(value) end
    if RESERVED[name] then return end
    local intent = self.adapter.intents and self.adapter.intents[name]
    if intent then intent(self, value) end
end

function Session:Ready()
    self.booted, self.queue, self.gates, self.state = true, {}, {}, {}
    local adapter = self.adapter
    self:Push("boot", {v = 1, game = self.id, shown = self.shown, wallet = walletState(), config = adapter.config and adapter.config(self) or {}})
    if adapter.open then adapter.open(self) end
end

function Session:Reset()
    self.booted, self.queue = false, {}
end

function Session:Log(value)
    local errors = Web.Errors
    errors[#errors + 1] = os.date("%H:%M:%S") .. " " .. self.id .. " " .. tostring(value.m or ""):sub(1, 200)
    if #errors > 20 then table.remove(errors, 1) end
end

function Session:Gate(key, seconds)
    local now = RealTime()
    if now < (self.gates[key] or 0) then return false end
    self.gates[key] = now + seconds
    return true
end

function Session:Release(key)
    self.gates[key] = nil
end

function Session:Visible(on)
    on = on == true
    if self.shown == on then return end
    self.shown = on
    if not self.booted then return end
    self:Push("visible", {on = on})
    if on and self.adapter.open then self.adapter.open(self) end
end

function Session:Wallet(cash)
    if self.booted then self:Push("wallet", walletState(cash)) end
end

function Session:Shrink(on)
    on = on == true
    if self.shrunk == on then return end
    self.shrunk = on
    if self.adapter.shrink then self.adapter.shrink(self, on) end
end

function Session:Notify(text, kind)
    if UG.Notify then UG.Notify(text, kind or "generic", 4) end
end

function Session:Close()
    if self.closed then return end
    self.closed = true
    for name in pairs(self.adapter.hooks or {}) do hook.Remove(name, self) end
    hook.Remove("UnifiedGambling.CreditsChanged", self)
    hook.Remove("UnifiedGambling.CurrencyChanged", self)
    hook.Remove("DarkRPVarChanged", self)
    if self.adapter.close then self.adapter.close(self) end
    Web.Sessions[self] = nil
end

local PANEL = {}

function PANEL:Init()
    self:DockPadding(0, 0, 0, 0)
    self.dhtml = vgui.Create("DHTML", self)
    self.dhtml:Dock(FILL)
    self.dhtml:SetAllowLua(false)
    self.dhtml:SetVisible(false)
    self.dhtml.OnBeginLoadingDocument = function()
        if IsValid(self) then self:Bind() end
    end
    self:Bind()
end

function PANEL:Bind()
    if not IsValid(self.dhtml) then return end
    self.dhtml:AddFunction("mtyGame", "send", function(name, payload)
        if IsValid(self) and self.Session then self.Session:Receive(name, payload) end
    end)
end

function PANEL:SetGame(desc)
    self.Game = desc
    self.MutinyLoadingGameId = desc.id
    if not self.Session then
        local html = self.dhtml
        self.Session = Web.Session(desc.id, function(batch)
            if IsValid(html) then html:RunJavascript("if(window.mtyg)mtyg.batch(" .. batch .. ")") end
        end)
    end
    self:Navigate()
end

function PANEL:PageURL()
    return pageOf(viewOf(self.Game, mode())) or pageOf(viewOf(self.Game))
end

function PANEL:Navigate()
    local url = self:PageURL()
    if not url or not self.Session or url == self.LoadedURL then return end
    self.LoadedURL = url
    self.Session:Reset()
    self.dhtml:SetVisible(true)
    local host = MutinyWebLoadingHost
    if host and host.Attach then
        host.Attach(self, self.dhtml)
    elseif UG.Audio and UG.Audio.Attach then
        UG.Audio.Attach(self, self.dhtml)
    end
    self.dhtml:OpenURL(url)
end

function PANEL:Think()
    local s = self.Session
    if not s then return end
    s:Visible(UG.UI.Shared.Visible(self))
    s:Flush()
end

function PANEL:OnSwitchedTo()
    if self.Session then self.Session:Visible(true) end
end

function PANEL:OnSwitchedFrom()
    timer.Simple(0, function()
        if not IsValid(self) or not self.Session or UG.UI.Shared.Visible(self) then return end
        self.Session:Visible(false)
        self.Session:Flush()
    end)
end

function PANEL:OnCurrencyChanged()
    if self.Session then self.Session:Wallet() end
end

function PANEL:OnShrunk()
    if self.Session then self.Session:Shrink(true) end
end

function PANEL:OnRestored()
    if self.Session then self.Session:Shrink(false) end
end

function PANEL:OnRemove()
    if self.Session then self.Session:Close() end
end

function PANEL:Paint()
end

vgui.Register(PANEL_CLASS, PANEL, "DPanel")

return Web

