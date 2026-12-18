-- oink.industries
-- lua source: mutiny/casino.bridge
local VOUCHER_TEMPLATE = [==[(function(){if(window.__mutinyVoucherV1)return;window.__mutinyVoucherV1=1;var info={available:false,value:'',play:''};var CSS='#__NS__VoucherOffer{width:800px;max-width:95%;margin:0 auto 14px;padding:12px 16px;border-radius:5px;background:rgba(255,255,255,.95);color:#2d2d2d;display:flex;align-items:center;justify-content:space-between;text-align:left;font-family:inherit;box-sizing:border-box}#__NS__VoucherOffer[hidden]{display:none}#__NS__VoucherOffer strong{display:block;font-size:19px;line-height:1.3}#__NS__VoucherOffer span{display:block;font-size:16px;line-height:1.5;color:#474747}#__NS__VoucherPlay{flex-shrink:0;margin-left:18px;padding:10px 14px;border-radius:4px;background:#2d2d2d;color:#fff;font-family:inherit;font-size:16px;font-weight:700;cursor:pointer;border:0}';function el(i){return document.getElementById(i);}function st(){try{return window.__NS__&&window.__NS__.state?window.__NS__.state():null;}catch(e){return null;}}function box(){var b=el('__NS__VoucherOffer'),body=el('FeatureBuyBody');if(b||!body)return b;if(!el('__NS__VoucherStyle')){var s=document.createElement('style');s.id='__NS__VoucherStyle';s.textContent=CSS;(document.head||document.documentElement).appendChild(s);}b=document.createElement('div');b.id='__NS__VoucherOffer';b.hidden=true;b.innerHTML='<div><strong>BONUS BUY VOUCHER</strong><span id="__NS__VoucherText"></span></div><button id="__NS__VoucherPlay" type="button"></button>';var f=el('__NS__FreeBonusOffer');body.insertBefore(b,f?f.nextSibling:(el('FeatureBuyAmountHolder')||body.firstChild));el('__NS__VoucherPlay').addEventListener('click',function(e){e.preventDefault();e.stopPropagation();var s=st();if(!info.available||!s||s.busy||s.free||!window.__NS__GM||typeof window.__NS__GM.voucherStart!=='function')return;info.available=false;b.hidden=true;try{window.__NS__GM.voucherStart();}catch(x){}});return b;}function render(){var b=box();if(!b)return;var s=st();el('__NS__VoucherText').textContent=info.value+' available';el('__NS__VoucherPlay').textContent='PLAY '+info.play+' BONUS';b.hidden=!(info.available&&s&&!s.busy&&!s.free&&s.currency!=='credits');}window.__NS__Voucher=function(v){try{v=typeof v==='string'?JSON.parse(v):v;if(!v||typeof v!=='object')return;info.available=v.available===true;if(typeof v.value==='string')info.value=v.value;if(typeof v.play==='string')info.play=v.play;render();}catch(e){}};})();]==]

local MAX_AMOUNT, MAX_ID = 1000000000000000, 4294967295

local function Hacksaw(def)
    local ns, id = def.ns, def.id
    assert(isstring(ns) and ns:match("^%a+$") and isstring(id) and isstring(def.title), "Hacksaw needs ns, id and title")
    local Shared = UnifiedGambling.UI.Shared
    local integer, encode, voucherBalance = Shared.Integer, Shared.Encode, Shared.VoucherBalance
    local currentCurrency, visible, notify, money = Shared.CurrentCurrency, Shared.Visible, Shared.Notify, Shared.Money
    local NS = UnifiedGambling[ns] or {}
    UnifiedGambling[ns] = NS
    local MAX_WIN = def.maxWinX or 15000
    local VOUCHER_SCRIPT = VOUCHER_TEMPLATE:gsub("__NS__", ns)
    local GM = ns .. "GM"
    local muted = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)
    local PANEL = {}
    local JS, MSG = Shared.Host(PANEL, ns, def.title, def.voucherMode or "fs_2")
    local UNAVAILABLE = PANEL.Unavailable

    local function registered(name) return util.NetworkStringToID(name) ~= 0 end

    Shared.Mix(PANEL, "PageCurrency", "GetBalance", "BridgeOK", "SendRequest", "AfterRound", "QueueCurrencySync", "OnCurrencyChanged", "SyncCurrency", "SyncShrunk", "PerformLayout", "Think", "OnSwitchedFrom", unpack(Shared.SlotMethods))
    PANEL.CasinoVolumeVersion = 1

    function PANEL:PageURL()
        local game = self.Game
        local view = game and game.currencies and game.currencies[self.pageCurrency or currentCurrency()]
        return view and view.page and view.page.url or nil
    end

    function PANEL:GetLoadingRelease() return self:PageURL() end

    function PANEL:FreeAvailable()
        local free, s = NS.Free, self.server
        return free ~= nil and free.available == true and s ~= nil and s.freeCost ~= nil
    end

    function PANEL:RequestConfig()
        if not registered(MSG.ready) then return end
        net.Start(MSG.ready)
        net.SendToServer()
    end

    function PANEL:PushConfig()
        local s = self.server
        local cfg = {
            balance = self:GetBalance(), currency = self:PageCurrency(), settlementAck = self:BridgeOK(),
            enabled = s ~= nil and s.enabled == true and self:BridgeOK(),
            unavailable = s and s.reason ~= "" and s.reason or UNAVAILABLE,
            protocol = s and s.protocol or "", validationDigest = s and s.digest or "",
            minBet = 1000, betStep = 500, maxAmount = MAX_AMOUNT, maxWinX = MAX_WIN,
            maxBet = s and s.maxBet or 20000000, betLevels = s and s.levels or {__array = true}, modes = {},
        }
        local top = 1
        for i, mode in ipairs(s and s.modes or {}) do
            cfg.modes[i] = {id = mode.id, costMultiplier = mode.cost}
            if mode.cost > top then top = mode.cost end
        end
        if #cfg.modes == 0 then cfg.modes.__array = true end
        cfg.maxTotalCost = math.min(MAX_AMOUNT, cfg.maxBet * top)
        self:Call(JS.SetConfig, encode(cfg))
    end

    function PANEL:PushFree(force)
        if not IsValid(self.dhtml) or not self.pageReady then return end
        local s = self.server
        local available = self:FreeAvailable()
        if available and self.freeSeen == false then self.freeUsed = nil end
        self.freeSeen = available
        local show = available and not self.freeUsed and not self.freeBonus and not self.voucherBonus and not self.pendingId and s.enabled == true and self:BridgeOK()
            and self:PageCurrency() == "cash" and currentCurrency() == "cash" and visible(self) or false
        local now = RealTime()
        if not force and self.freeShown == show and now < (self.freeAt or 0) then return end
        self.freeShown, self.freeAt = show, now + (show and 1 or 5)
        self:Call(JS.Free, encode({available = show, value = money(s and s.freeCost or 0, "cash")}))
    end

    function PANEL:PushVoucher(force)
        if not IsValid(self.dhtml) or not self.pageReady then return end
        local s = self.server
        local bet, cost = self:VoucherBet()
        local show = bet ~= nil and not self.voucherBonus and not self.freeBonus and not self.pendingId and s.enabled == true and self:BridgeOK()
            and self:PageCurrency() == "cash" and currentCurrency() == "cash" and registered("MutinyBonusBuys.Use") and visible(self) or false
        local key = show and bet .. ":" .. voucherBalance() or ""
        local now = RealTime()
        if not force and self.voucherShown == key and now < (self.voucherAt or 0) then return end
        self.voucherShown, self.voucherAt = key, now + (show and 1 or 5)
        self:Call(JS.Voucher, encode({available = show, value = money(voucherBalance(), "cash"), play = show and money(bet * cost, "cash") or ""}), VOUCHER_SCRIPT)
    end

    function PANEL:Play(mode, bet, round, protocol, currency, digest)
        if not integer(round, 1, MAX_ID) then return end
        local s = self.server
        if self.pendingId then
            local r = self.pendingRequest
            if self.pendingId == round then
                if r and not self.pendingResult and r.mode == mode and r.bet == bet then self:SendRequest() end
                return
            end
            return self:Decline(round, "Finish the current round first.")
        end
        if not integer(bet, 1000, MAX_AMOUNT) then return self:Decline(round, "Choose a valid bet.") end
        if not s or s.enabled ~= true or not self:BridgeOK() or protocol ~= s.protocol or digest ~= s.digest or currency ~= self:PageCurrency() then
            return self:Decline(round, s and s.reason ~= "" and s.reason or UNAVAILABLE)
        end
        local index
        for i, entry in ipairs(s.modes) do
            if entry.id == mode then index = i - 1 break end
        end
        if not index then return self:Decline(round, "Choose a valid bet.") end
        local free, voucher = false, false
        if self.freeBonus then
            if self.freeBonus.id or mode ~= s.freeMode or bet ~= s.freeBet or currency ~= "cash" then return self:Decline(round, "Your free bonus is starting.") end
            self.freeBonus.id, free = round, true
        end
        if self.voucherBonus then
            if self.voucherBonus.id or mode ~= self.VoucherMode or bet ~= self.voucherBonus.bet or currency ~= "cash" then return self:Decline(round, "Your voucher bonus is starting.") end
            self.voucherBonus.id, voucher = round, true
        end
        local message = free and MSG.claimfree or voucher and MSG.playvoucher or MSG.play
        if not registered(message) then return self:Decline(round, UNAVAILABLE) end
        self.pendingId = round
        self.pendingRequest = {index = index, mode = mode, bet = bet, currency = currency, free = free, voucher = voucher, message = message, digest = digest}
        self.pendingStarted, self.pendingResult, self.pendingFinal = RealTime(), nil, nil
        self.roundCurrency = currency
        self:SendRequest()
    end

    function PANEL:BindBridge()
        if not IsValid(self.dhtml) then return end
        local html = self.dhtml
        html:AddFunction(GM, "ready", function(protocol, digest, version)
            if not IsValid(self) then return end
            self:FinishPending()
            self.pageReady = true
            self.pageProtocol, self.pageDigest, self.bridgeVersion = tostring(protocol or ""), tostring(digest or ""), tonumber(version)
            self.freeShown = nil
            self:RequestConfig()
            self:PushConfig()
            self:PushBalance(true)
            self:PushFree(true)
            self:PushVoucher(true)
            self.chainVisible, self.isShrunk = nil, nil
            self:Think()
        end)
        html:AddFunction(GM, "play", function(mode, bet, round, protocol, currency, digest)
            if IsValid(self) then self:Play(tostring(mode or ""), tonumber(bet), tonumber(round), tostring(protocol or ""), tostring(currency or ""), tostring(digest or "")) end
        end)
        html:AddFunction(GM, "finish", function(round)
            if not IsValid(self) then return end
            round = tonumber(round)
            if round == nil then return end
            if round == self.pendingId then
                self:FinishPending()
            elseif round == self.lastId and not self.settledIds[round] and RealTime() - (self.finishAt or 0) >= 3 then
                self.finishAt = RealTime()
                Shared.SendFinish(self, round)
            end
        end)
        html:AddFunction(GM, "keepalive", function(round)
            if not IsValid(self) or tonumber(round) ~= self.pendingId then return end
            local now = RealTime()
            if self.keepaliveAt and now - self.keepaliveAt < 5 then return end
            self.keepaliveAt = now
            if not registered(MSG.keepalive) then return end
            net.Start(MSG.keepalive)
            net.WriteUInt(self.pendingId, 32)
            net.SendToServer()
        end)
        html:AddFunction(GM, "freeStart", function()
            if IsValid(self) then self:StartFree() end
        end)
        html:AddFunction(GM, "voucherStart", function()
            if IsValid(self) then self:StartVoucher() end
        end)
        html:AddFunction(GM, "notify", function(message, kind)
            message = tostring(message or ""):sub(1, 240)
            if message ~= "" then notify(message, tostring(kind or "generic")) end
        end)
        html:AddFunction(GM, "notifyWin", function(value)
            value = tonumber(value)
            if IsValid(self) and integer(value, 1, MAX_AMOUNT) then notify("Won " .. money(value, self.roundCurrency or self:PageCurrency()) .. "!", "success") end
        end)
    end

    function PANEL:Navigate()
        if self.pendingId or not IsValid(self.dhtml) then return false end
        self.pageCurrency = currentCurrency()
        local url = self:PageURL()
        if not url then return false end
        self.loadedURL = url
        self.pageReady, self.pageProtocol, self.pageDigest, self.bridgeVersion, self.server = false, nil, nil, nil, nil
        self.dhtml:SetVisible(true)
        MutinyWebLoadingHost.Attach(self, self.dhtml)
        self.dhtml:OpenURL(url)
        return true
    end

    function PANEL:SetGame(desc)
        self.Game = desc
        if desc.free then NS.Free = desc.free end
        if self.layoutReady and self.loadedURL ~= self:PageURL() then self.pendingNavigation = not self:Navigate() end
    end

    function PANEL:RefreshGameBuild()
        if self.refreshing or self.pendingId or self.freeBonus or self.voucherBonus or not IsValid(self.dhtml) or visible(self) then return end
        local s = self.server
        if not s or not self.pageDigest or s.digest == self.pageDigest then return end
        self.refreshing = true
        UnifiedGambling.Games.Open(id, function(desc)
            if not IsValid(self) then return end
            self.refreshing = nil
            if desc then self:SetGame(desc) end
        end)
    end

    function PANEL:OnShrunk()
        self.isShrunk = true
        self:StopAudio()
        self:Call(JS.SetShrunk, "true")
        self:Call(JS.SetMascotCadence, "4")
        self:ResumeRendering()
    end
    function PANEL:OnRestored()
        self.isShrunk = false
        self:Call(JS.SetShrunk, "false")
        self:Call(JS.SetMascotCadence, "0")
        self:ResumeRendering()
        self:ResumeAudio()
    end

    function PANEL:Init()
        self:DockPadding(0, 0, 0, 0)
        self.audioActive = false
        self.settledIds = {}
        NS.ActivePanel = self
        self.dhtml = vgui.Create("DHTML", self)
        self.dhtml:Dock(FILL)
        self.dhtml:SetAllowLua(false)
        self.dhtml:SetVisible(false)
        self.dhtml.OnBeginLoadingDocument = function() if IsValid(self) then self:BindBridge() end end
        self:BindBridge()
        self.pendingNavigation = true
        self:RequestConfig()
        self.balanceTimer = ns .. ".Balance." .. tostring(self)
        timer.Create(self.balanceTimer, 1, 0, function()
            if IsValid(self) then self:Tick() end
        end)
        hook.Add("UnifiedGambling.CurrencyChanged", self, function(panel) panel:QueueCurrencySync() end)
        hook.Add("UnifiedGambling.CreditsChanged", self, function(panel) panel:PushBalance(true) end)
        timer.Simple(0, function()
            if not IsValid(self) then return end
            self.layoutReady = true
            self:InvalidateLayout(true)
        end)
    end

    function PANEL:Tick()
        if self.pendingNavigation and self.layoutReady then self.pendingNavigation = not self:Navigate() end
        if self.pageReady and self.server == nil and RealTime() >= (self.configAskAt or 0) then
            self.configAskAt = RealTime() + 2
            self:RequestConfig()
        end
        if self.pendingId and self.pendingStarted and RealTime() - self.pendingStarted > 3600 then self:FinishPending() end
        if self.freeBonus and not self.freeBonus.id and RealTime() - self.freeBonus.started > 20 then
            notify("Your free bonus is still waiting. Press the button to try again.", "generic")
            self:EndFree()
        end
        if self.voucherBonus and not self.voucherBonus.id and RealTime() - self.voucherBonus.started > 20 then
            notify("Your voucher bonus did not start. Press the button to try again.", "generic")
            self:EndVoucher(true)
        end
        self:Think()
        self:PushBalance()
        self:PushFree()
        self:PushVoucher()
        self:RefreshGameBuild()
    end

    function PANEL:OnSwitchedTo()
        NS.ActivePanel, self.audioActive = self, true
        self:SyncCurrency()
        self:ResumeRendering()
        self:ResumeAudio()
        self:RequestConfig()
        self:PushConfig()
    end

    function PANEL:OnRemove()
        self.audioActive = false
        self:StopAudio()
        self:PauseRendering()
        self:FinishPending()
        timer.Remove(self.balanceTimer)
        if NS.ActivePanel == self then NS.ActivePanel = nil end
    end

    function PANEL:Paint(w, h)
        surface.SetDrawColor(24, 24, 27, 255)
        surface.DrawRect(0, 0, w, h)
    end

    vgui.Register(def.panel or "UnifiedGambling.Game." .. ns, PANEL, "DPanel")

    net.Receive(ns .. ".config", function()
        local s = {enabled = net.ReadBool(), reason = net.ReadString(), protocol = net.ReadString(), digest = net.ReadString(), maxBet = net.ReadDouble(), betUnits = net.ReadUInt(16), modes = {}, levels = {}}
        for i = 1, net.ReadUInt(8) do s.modes[i] = {id = net.ReadString(), cost = net.ReadUInt(16)} end
        for i = 1, net.ReadUInt(8) do s.levels[i] = net.ReadDouble() end
        s.freeMode, s.freeBet = net.ReadString(), net.ReadDouble()
        for _, mode in ipairs(s.modes) do
            if mode.id == s.freeMode and integer(s.freeBet, 1, MAX_AMOUNT) then s.freeCost = s.freeBet * mode.cost end
        end
        local panel = NS.ActivePanel
        if not IsValid(panel) then return end
        panel.server = s
        panel:PushConfig()
        panel:PushFree(true)
        panel:PushVoucher(true)
    end)

    net.Receive(ns .. ".result", function()
        local ok, round = net.ReadBool(), net.ReadUInt(32)
        local panel = NS.ActivePanel
        if not IsValid(panel) or panel.pendingId ~= round or panel.pendingResult then return end
        local request = panel.pendingRequest
        if not ok then
            local message = net.ReadString()
            panel.pendingId, panel.pendingRequest, panel.pendingStarted = nil, nil, nil
            panel:Decline(round, message)
            if panel.freeBonus and panel.freeBonus.id == round then panel:EndFree() end
            if panel.voucherBonus and panel.voucherBonus.id == round then panel:EndVoucher(true) end
            panel:QueueCurrencySync()
            return
        end
        local index, currencyId, free = net.ReadUInt(8), net.ReadUInt(2), net.ReadBool()
        local bet, cost, charged, win, afterCost, final = net.ReadDouble(), net.ReadDouble(), net.ReadDouble(), net.ReadDouble(), net.ReadDouble(), net.ReadDouble()
        local size = net.ReadUInt(16)
        local packed = size > 0 and net.ReadData(size) or ""
        local currency = currencyId == 2 and "credits" or currencyId == 1 and "cash" or nil
        local json = packed ~= "" and util.Decompress(packed) or nil
        panel.pendingResult = true
        if not request or not currency or index ~= request.index or bet ~= request.bet or currency ~= request.currency or free ~= request.free or not json
            or not integer(win, 0, MAX_AMOUNT) or not integer(afterCost, 0, MAX_AMOUNT) or final ~= afterCost + win or charged ~= (free and 0 or cost) then
            panel:Call(JS.PresentationFailed, tostring(round))
            panel:FinishPending()
            return
        end
        if request.voucher then json = json:gsub('"free":false', '"free":true', 1) end
        panel.pendingFinal = final
        if free then panel.freeUsed = true end
        local encoded = util.Base64Encode(json, true)
        if encoded then panel:Call(JS.Recv, '"' .. encoded .. '"') end
    end)

    net.Receive(ns .. ".free", function()
        NS.Free = {available = net.ReadBool(), mode = net.ReadString(), bet = net.ReadDouble(), value = net.ReadDouble(), token = net.ReadString()}
    end)

    net.Receive(ns .. ".settled", function(bits)
        if bits ~= 98 then return end
        local round, currencyId, value = net.ReadUInt(32), net.ReadUInt(2), net.ReadDouble()
        local panel = NS.ActivePanel
        if IsValid(panel) then panel:Settled(round, currencyId, value) end
    end)

    cvars.AddChangeCallback("mutiny_casino_muted", function()
        local panel = NS.ActivePanel
        if IsValid(panel) then panel:ResumeAudio() end
    end, ns .. ".CasinoMute")

    return PANEL
end

return {
    Hacksaw = Hacksaw,
    Probe = [====[(function (game, token) {
    'use strict';
    var spin = document.getElementById('spin'), auto = document.getElementById('auto');
    var boot = document.getElementById('boot');
    var ready = false;
    function inspect() {
    try {
        if (game === 'gates') {
            var uht = window.OLY && window.OLY.uht;
            var xt = uht && uht.XT, server = uht && uht.Server;
            if (!xt || !server || typeof xt.GetBool !== 'function' || typeof xt.GetInt !== 'function') return false;
            var autoplayLeft = xt.GetInt('AutoplaySpinsLeft');
            if (typeof autoplayLeft !== 'number' || !isFinite(autoplayLeft) || autoplayLeft >= 0) return false;
            if (!uht.VSGameStateManager || !uht.VSGameState || uht.VSGameStateManager.internalState !== uht.VSGameState.Result) return false;
            if (server.pending || server.presentationPending || !xt.GetBool('CanSpin')) return false;
            var blocked = ['Logic_IsFreeSpin', 'LastWinIsCounting', 'WaitInResultForBigWin', 'SpinBlockingFeatureIsRunning', 'MustOpenBonus', 'FromServer_MustOpenFSBG', 'ContinuousSpin', 'ForceContinuousSpin', 'AutoplayContinuousSpin'];
            for (var i = 0; i < blocked.length; i++) if (xt.GetBool(blocked[i])) return false;
            return true;
        }
        if (!spin || !auto || !boot || !document.body) return;
        if (!boot.classList.contains('gone') && window.getComputedStyle(boot).display !== 'none') return;
        if (auto.classList.contains('on') || document.body.classList.contains('feature')) return;
        if (game === 'dragon') {
            var dragon = window.dragonTest;
            if (!dragon || typeof dragon.f !== 'function' || typeof dragon.r !== 'function') return;
            var feature = dragon.f();
            ready = !!feature && !spin.classList.contains('busy') && !(feature.isWaiting && feature.isWaiting());
        } else if (game === 'mummy') {
            var mummy = window.mummyTest;
            if (!mummy || typeof mummy.busy !== 'function' || typeof mummy.collect !== 'function' || typeof mummy.bridge !== 'function') return;
            var collect = mummy.collect(), bridge = mummy.bridge();
            ready = !mummy.busy() && !!collect && !collect.active && !!bridge && !bridge._pendingRequest;
        }
        return ready;
    } catch (error) { }
    }
    if (window.MutinySafeLoadingGM && window.MutinySafeLoadingGM.idle) {
        window.MutinySafeLoadingGM.idle(token, String(location.href), inspect() === true);
    }
}('__GAME__', '__TOKEN__'));
]====],
}

