-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/cabinets/cl_view_bridge.lua
MutinyCabinets.ViewBridge = [====[
(function (global) {
    'use strict';
    if (global.CabinetViewVersion === 2) return;
    global.CabinetViewVersion = 2;
    var textIds = ['BalanceValue', 'BetAmountValue', 'BetAmountStaticValue', 'WinAmountValue', 'FeatureCounterValue', 'FeatureTotalWinValue', 'AutoplayCounter', 'FreeRoundsWinValue', 'FreeRoundsCounterValue', 'balance', 'bet', 'win'];
    var panelIds = ['MainMenu', 'MainPanel', 'UiWrapper', 'hacksaw-casino', 'FeatureBuyWindow', 'FeatureBuyBody', 'FeatureBuyConfirmBody', 'GameInfoWindow', 'GameInfoBody', 'BetHistoryWindow', 'BetHistoryBody', 'BetHistoryTableBody', 'AutoplayNav', 'AdvancedAutoplaySections', 'DialogWindow', 'MainMenuToggle', 'FeatureBuyToggle', 'GameInfoBtn', 'AutoplayBtn', 'TurboToggle', 'SuperTurboToggle', 'paytable', 'buyconfirm', 'features', 'turbo', 'auto', 'FishingTable', 'FTTableHistory', 'FTTableList'];
    var toggleClasses = ['is-visible', 'is-open', 'is-selected', 'is-disabled', 'active', 'open', 'on', 'hidden', 'gone', 'main-menu-active', 'autoplay-menu-active', 'overlay-active'];
    var boolVars = ['FastPlay', 'AnteBetWindowIsOpen', 'FeaturePurchaseWindowIsOpen'];
    var displayVars = ['BalanceDisplayed', 'BetDisplayed', 'TotalBetDisplayed'];
    var cacheEngine = null, cacheSize = -1, cachePanels = [], cacheContinue = [], latestView = null;
    var continuePath = /FreeSpins\/.*\/(Start|Result)\/ButtonContinue$|\/FS_confirm(?:Start|End)$|FSResultWindow\/.*\/WinContinueButton$/i;
    function number(value) { return typeof value === 'number' && Number.isFinite(value); }
    function short(value, length) { return typeof value === 'string' ? value.slice(0, length) : ''; }
    function frame() {
        try { var element = document.querySelector('iframe'); return element && element.contentWindow && element.contentWindow.document ? element.contentWindow : null; }
        catch (_) { return null; }
    }
    function game() {
        if (global.OLY && OLY.uht) return 'olympus';
        if (global.SweetRushEngine && SweetRushEngine.uht) return 'sweetrush';
        if (global.BigBassEngine && BigBassEngine.uht) return 'bigbass';
        if (global.DuelGame) return 'duelatdawn';
        if (global.MiamiMayhem) return 'miamimayhem';
        if (global.__gameAPI) return 'ganjasnail';
        if (global.MutinyPlanes) return 'aviamasters';
        if (global.FishingTimeBridge) return 'fishingtime';
        if (global.PlinkoHalloweenBridge) return 'plinko_halloween';
        if (global.dragonTest) return 'dragonshoard';
        if (global.mummyTest) return 'moremummy';
        if (global.LePrechaun) return 'leprechaun';
        if (global.LeVampire) return 'levampire';
        if (global.LeFisherman) return 'lefisherman';
        if (global.SahurSetConfig) return 'lesahur';
        return '';
    }
    function engine() { return global.OLY && OLY.uht ? OLY : global.SweetRushEngine || global.BigBassEngine || null; }
    function objectPath(object) {
        var names = [], count = 0;
        while (object && count++ < 32) { names.unshift(short(object.name, 64)); object = object.parent; }
        return names.join('/').slice(0, 768);
    }
    function panels(value) {
        var comps = value && value.uht && value.uht.comps;
        if (!comps || typeof comps.values !== 'function') return [];
        if (value === cacheEngine && comps.size === cacheSize) return cachePanels;
        cacheEngine = value; cacheSize = comps.size; cachePanels = []; cacheContinue = [];
        comps.forEach(function (component) {
            var kind = component.__type, path = objectPath(component.gameObject), content;
            if (typeof component.OnClick === 'function' && continuePath.test(path)) cacheContinue.push(component);
            if (kind === 'MenuWindowControllerMobile' || kind === 'FeaturePurchaseWindow') content = component.content;
            else if (kind === 'BetGridManager') content = component.container;
            else if (kind === 'GameWindow' && /menu|settings|help|info|rules|paytable|history|autoplay|antebet/i.test(path)) content = component.gameObject;
            if (!content || cachePanels.length >= 24) return;
            cachePanels.push({kind: kind, path: path, component: component, content: content});
        });
        return cachePanels;
    }
    function domSnapshot(doc) {
        var rows = [];
        textIds.concat(panelIds).forEach(function (id) {
            var node = doc.getElementById(id);
            if (!node || rows.length >= 36) return;
            var row = {id: id};
            if (textIds.indexOf(id) !== -1) row.text = short(node.textContent, 160);
            else {
                row.classes = toggleClasses.filter(function (name) { return node.classList.contains(name); }).join(' ');
                row.hidden = node.hidden === true;
                if (node.scrollHeight > node.clientHeight + 1) row.scroll = Math.max(0, Math.round(node.scrollTop));
                if (node.style.display === 'none' || node.style.display === '') row.display = node.style.display;
                if (node.style.visibility === 'hidden' || node.style.visibility === 'visible' || node.style.visibility === '') row.visibility = node.style.visibility;
                var state = node.getAttribute('data-state');
                if (state !== null) row.state = short(state, 64);
            }
            rows.push(row);
        });
        return rows;
    }
    function historySnapshot(doc) {
        var holder = doc.getElementById('BetHistoryTableBody');
        if (!holder) return null;
        return Array.prototype.slice.call(holder.querySelectorAll('tr'), -20).map(function (row) {
            return Array.prototype.slice.call(row.querySelectorAll('td'), 0, 6).map(function (cell) { return short(cell.textContent, 96); });
        }).filter(function (row) { return row.length > 0; });
    }
    function nativeState(id) {
        if (id === 'duelatdawn') return {ui: DuelUI.getState(), bridge: DuelBridge.getState()};
        if (id === 'miamimayhem') return {bridge: MiamiBridge.getState()};
        if (id === 'ganjasnail') return {ui: __gameAPI.state};
        if (id === 'aviamasters') return {ui: MutinyPlanes.state()};
        if (id === 'fishingtime') return {ui: FishingTimeBridge.getState()};
        var names = {leprechaun: 'LePrechaun', levampire: 'LeVampire', lefisherman: 'LeFisherman'};
        var source = names[id] && global[names[id]];
        return source && typeof source.state === 'function' ? {ui: source.state()} : {};
    }
    function size(value) {
        var nodes = 0;
        function count(item) {
            nodes++;
            if (item && typeof item === 'object') Object.keys(item).forEach(function (key) { count(item[key]); });
        }
        count(value);
        var json = JSON.stringify(value), bytes = global.TextEncoder ? new TextEncoder().encode(json).length : unescape(encodeURIComponent(json)).length;
        return nodes <= 470 && bytes <= 14000;
    }
    global.CabinetViewSnapshot = function () {
        var id = game();
        if (!id) return null;
        var native;
        try { native = nativeState(id); } catch (_) { return null; }
        var ui = native.ui || {}, bridge = native.bridge || {}, identity = global.CabinetViewIdentity || {};
        var currentId = bridge.pending == null ? '' : String(bridge.pending);
        var roundId = short(identity.roundId == null ? currentId : String(identity.roundId), 128);
        var child = id === 'miamimayhem' && frame(), doc = child ? child.document : document;
        var state = {game: id, dom: domSnapshot(doc)};
        var history = historySnapshot(doc);
        if (history) state.history = history;
        ['bet', 'mode', 'modal', 'speed', 'autoplay', 'freeSpins', 'featureWin', 'win', 'balance', 'currency', 'uiState', 'buyOpen', 'infoOpen', 'autoplayLeft', 'spinsLeft', 'spinsPlayed'].forEach(function (key) {
            if (number(ui[key]) || typeof ui[key] === 'boolean') state[key] = ui[key];
            else if (typeof ui[key] === 'string') state[key] = short(ui[key], 64);
        });
        if (number(bridge.balance)) state.balance = bridge.balance;
        if (bridge.config && typeof bridge.config.currency === 'string') state.currency = short(bridge.config.currency, 16);
        if (typeof ui.continueArmed === 'boolean') state.waitingForContinue = ui.continueArmed;
        if (id === 'duelatdawn' && global.DuelDialogs) state.waitingForContinue = DuelDialogs.getState().waitingForContinue === true;
        if (id === 'miamimayhem' && child && child.MiamiRuntimeStatus) {
            state.presentation = short(child.MiamiRuntimeStatus(false).state, 64);
            state.waitingForContinue = /featureEnter|featureExit|awaitingContinue/i.test(state.presentation);
        }
        var value = engine(), U = value && value.uht;
        if (U && U.XT) {
            state.uht = {display: {}, flags: {}, panels: []};
            displayVars.forEach(function (key) { var v = U.XT.GetDouble(key); if (number(v)) state.uht.display[key] = v; });
            boolVars.forEach(function (key) { state.uht.flags[key] = U.XT.GetBool(key) === true; });
            var index = U.XT.GetInt('NextBetIndex'), speed = U.XT.GetInt('GameSpeed');
            if (number(index) && index >= 0 && index < 1024) state.uht.betIndex = index;
            if (number(speed) && speed >= 0 && speed <= 10) state.uht.gameSpeed = speed;
            panels(value).forEach(function (row) { state.uht.panels.push({kind: row.kind, path: row.path, open: row.content.activeInHierarchy === true}); });
            state.waitingForContinue = cacheContinue.some(function (component) { return component.gameObject && component.gameObject.activeInHierarchy === true; });
        }
        var snapshot = {roundId: roundId, phase: currentId && currentId === roundId ? short(bridge.phase || ui.presentationPhase, 32) : '',
            elapsed: number(identity.elapsed) ? Math.max(0, Math.min(3600, identity.elapsed)) : 0,
            paused: !!(bridge.lifecycle && bridge.lifecycle.paused), speed: number(ui.speed) ? Math.max(0.1, Math.min(10, ui.speed)) : 1, ui: state};
        while (!size(snapshot) && state.history && state.history.length) state.history.pop();
        while (!size(snapshot) && state.uht && state.uht.panels.length) state.uht.panels.pop();
        while (!size(snapshot) && state.dom.length) state.dom.pop();
        return size(snapshot) ? snapshot : null;
    };
    function applyDOM(doc, rows) {
        if (!Array.isArray(rows)) return;
        rows.slice(0, 36).forEach(function (row) {
            if (!row || typeof row.id !== 'string') return;
            var text = textIds.indexOf(row.id) !== -1;
            if (!text && panelIds.indexOf(row.id) === -1) return;
            var node = doc.getElementById(row.id);
            if (!node) return;
            if (text) { if (typeof row.text === 'string' && node.textContent !== row.text) node.textContent = row.text.slice(0, 160); return; }
            var classes = short(row.classes, 256).split(' ');
            toggleClasses.forEach(function (name) { node.classList.toggle(name, classes.indexOf(name) !== -1); });
            if (typeof row.hidden === 'boolean') node.hidden = row.hidden;
            if (row.display === 'none' || row.display === '') node.style.display = row.display;
            if (row.visibility === 'hidden' || row.visibility === 'visible' || row.visibility === '') node.style.visibility = row.visibility;
            if (number(row.scroll)) node.scrollTop = Math.max(0, Math.min(10000000, row.scroll));
            if (typeof row.state === 'string') node.setAttribute('data-state', row.state.slice(0, 64));
        });
    }
    function applyHistory(doc, rows) {
        var holder = doc.getElementById('BetHistoryTableBody');
        if (!holder || !Array.isArray(rows)) return;
        var copy = rows.slice(-20).filter(Array.isArray).map(function (row) { return row.slice(0, 6).map(function (value) { return short(value, 96); }); });
        var fingerprint = JSON.stringify(copy);
        if (holder.CabinetHistoryFingerprint === fingerprint) return;
        holder.CabinetHistoryFingerprint = fingerprint;
        while (holder.firstChild) holder.removeChild(holder.firstChild);
        copy.forEach(function (cells) {
            var row = doc.createElement('tr');
            cells.forEach(function (value) { var cell = doc.createElement('td'); cell.textContent = value; row.appendChild(cell); });
            holder.appendChild(row);
        });
    }
    global.CabinetApplyView = function (view) {
        if (!view || !view.ui || view.ui.game !== game()) return false;
        latestView = view;
        var state = view.ui, value = engine(), U = value && value.uht;
        var replay = typeof global.CabinetState === 'function' ? CabinetState() : null;
        if (U && U.XT && state.uht) {
            var source = state.uht;
            if ((!replay || !replay.active) && number(source.betIndex) && source.betIndex >= 0 && source.betIndex < 1024 && U.CoinManager) U.CoinManager.SetBetIndex(source.betIndex);
            if (source.flags && typeof source.flags.FastPlay === 'boolean') U.XT.SetBool('FastPlay', source.flags.FastPlay);
            if (number(source.gameSpeed) && source.gameSpeed >= 0 && source.gameSpeed <= 10) U.XT.SetInt('GameSpeed', source.gameSpeed);
            displayVars.forEach(function (key) { if (source.display && number(source.display[key])) U.XT.SetDouble(key, source.display[key]); });
            if (Array.isArray(source.panels)) source.panels.slice(0, 24).forEach(function (row) {
                if (!row || typeof row.open !== 'boolean') return;
                var target = panels(value).find(function (item) { return item.kind === row.kind && item.path === row.path; });
                if (!target || target.content.activeInHierarchy === row.open) return;
                var component = target.component;
                if (target.kind === 'MenuWindowControllerMobile') { if (row.open) component.ShowMenuWindow(true); else component.HideMenuWindow(); }
                else if (target.kind === 'FeaturePurchaseWindow') { if (row.open) component.Show(); else component.Hide(); }
                else if (target.kind === 'GameWindow') { if (row.open) component.OnShowWindow(); else component.OnHideWindow(); }
                else target.content.SetActive(row.open);
            });
        }
        if (state.game === 'duelatdawn' && global.DuelUI && number(state.bet) && (!replay || !replay.active)) DuelUI.setBet(state.bet);
        var child = state.game === 'miamimayhem' && frame(), doc = child ? child.document : document;
        applyDOM(doc, state.dom);
        applyHistory(doc, state.history);
        return true;
    };
    global.CabinetCanContinue = function () {
        if (!latestView || latestView.ui.waitingForContinue !== true) return true;
        var replay = typeof global.CabinetState === 'function' ? CabinetState() : typeof global.SahurSpectateState === 'function' ? SahurSpectateState() : null;
        return !!(replay && replay.roundId && String(replay.roundId) !== String(latestView.roundId));
    };
}(window));

]====]

