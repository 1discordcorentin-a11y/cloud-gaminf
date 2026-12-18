-- oink.industries
-- lua source: mutiny/casino.hub.web
local UG = UnifiedGambling
local previous = UG.WebHub
local Web = {}
UG.WebHub = Web
if previous and IsValid(previous.Host) then Web.Previous = previous.Host end

local IsValid, ipairs, pairs, istable, isstring, tonumber, tostring = IsValid, ipairs, pairs, istable, isstring, tonumber, tostring
local math, string, table, os, util = math, string, table, os, util
local floor, max, min = math.floor, math.max, math.min
local SysTime, RealTime = SysTime, RealTime

local ROOT = "hub"
local ORIGIN = "https://planes.mty.gg/" .. ROOT .. "/"
local TICKET = "UnifiedGambling.WebHub.Ticket"
local TICKET_TIMEOUT = 8
local GLOBAL = "MutinyCasino.WebHub"
local DEFAULT = "MutinyCasino.WebHubDefault"
local HOOK = "UnifiedGambling.WebHub"
local PRESENCE = "UnifiedGambling.WebHub.Presence"
local BOOT_TIMEOUT, START_TIMEOUT, RETRY_AFTER = 15, 25, 120
local PRESENCE_DELAY, KEEP_GAMES, NAME_WAIT, JOB_TIMEOUT = 0.2, 4, 1.5, 10
local PAGE, SESSION_PAGE, SESSION_GAP, SESSION_ROWS, WIN_RATE_MIN, DAY = 50, 20, 300, 500, 25, 86400
local MSG_BUDGET, PAYLOAD_MAX, SOUND_BUDGET = 120, 65536, 12
local ID = "^[%w_]+$"
local AVATARS = "UnifiedGambling.WebHub.Avatars"
local AVATAR_URL = "https://avatars.steamstatic.com/%s_full.jpg"
local AVATAR_BATCH, AVATAR_GAP, AVATAR_RETRY, AVATAR_MISS, AVATAR_KEEP, AVATAR_WAIT = 50, 0.5, 60, 600, 2048, 0.6
local SID = "^7656" .. string.rep("%d", 13) .. "$"
local BOOT_FADE, BOOT_SLOW, LEASE_IDLE = 0.3, 6, 150
local PREWARM, PREWARM_AFTER, PREWARM_SPREAD, PREWARM_EVERY = "UnifiedGambling.WebHub.Prewarm", 60, 240, 5
local SEEN_FILE, SEEN_FOR, SEEN_EVERY = "mutiny_casino_hub.txt", 14 * 86400, 3600
local BOOT_STEPS = {
    open = {0.08, 0.3, "Opening the hub"},
    connect = {0.3, 0.55, "Connecting"},
    load = {0.55, 0.88, "Loading"},
    boot = {0.9, 0.98, "Loading"},
    done = {1, 1, "Loading"},
}
local LOGO = Material("icons/mutiny.png", "smooth mips")
local GLASS, EDGE = Color(18, 18, 18, 240), Color(255, 255, 255, 17)
local INK, ASH = Color(245, 243, 239), Color(171, 168, 163)
local LENS, LENS2, LENS3 = Color(255, 255, 255, 13), Color(255, 255, 255, 23), Color(255, 255, 255, 38)
local ACCENT = Color(182, 85, 234)

local CREDITS_HELP = {
    "Deposit Legendary or better unbox items, crystals and charms to get credits to play the casino games with. The shop pays the most for items players want and does not take junk.",
    "Winnings are part of your credit balance, not a second balance. Only your winnings can be withdrawn as items.",
    "Losing bets come out of your winnings first, so they go down while you keep playing. While a round is still in play your winnings are locked until it finishes.",
    "Credits cannot be traded or turned into cash. Your cash balance is not touched while you play in Credits.",
}

local MONEY = {deposit = "UnifiedGambling.Credits.DepositPage", withdraw = "UnifiedGambling.Credits.WithdrawPage", credits_history = "UnifiedGambling.Credits.HistoryPage"}
local MONEY_MODULE = {deposit = "casino.hub.deposit", withdraw = "casino.hub.withdraw", credits_history = "casino.hub.credithistory"}
local LOCKS = {mvp = true, disabled = true, currency = true, unknown = true}
local SORTS = {wagered = "wagered", games = "games_played", winrate = "win_rate"}
local SORT_BACK = {wagered = "wagered", games_played = "games", win_rate = "winrate"}
local UNITS = {wagered = "Wagered", games = "Games", winrate = "Win rate"}
local PAGES = {lobby = true, favourites = true, recent = true, slots = true, originals = true, tables = true, pvp = true, all = true, leaderboard = true, history = true, rakeback = true, cabinet_rakeback = true, deposit = true, withdraw = true, credits_history = true}
local CREDIT_PAGES = {deposit = true, withdraw = true, credits_history = true}

local pref = CreateClientConVar("mutiny_casino_webhub", "0", true, false, "Use the new gambling hub", 0, 1)
local choice = CreateClientConVar("mutiny_casino_hub", "", true, false, "Gambling hub you picked: web or classic")

local function data()
    local hub = UG.Hub
    return hub and hub.Data
end

local function encode(value)
    return UG.UI.Shared.Encode(value)
end

local function num(value)
    value = tonumber(value)
    if not value or value ~= value or value == math.huge or value == -math.huge then return 0 end
    return value
end

local function list()
    return {__array = true}
end

local function validId(id)
    return isstring(id) and #id <= 32 and id:match(ID) ~= nil
end

local function catalog()
    return UG.Config and UG.Config.Games or {}
end

local function findGame(id)
    local find = UG.UI and UG.UI.FindGame
    return find and validId(id) and find(id) or nil
end

local function walletMode()
    local W = UG.Wallet
    return W and W.Mode and W.Mode() == "credits" and "credits" or "cash"
end

local function shown(game)
    local D = data()
    if D and D.Visible then return D.Visible(game) end
    return game ~= nil and game.enabled ~= false
end

local function hasMVP()
    local ply = LocalPlayer()
    return IsValid(ply) and MVPPlus ~= nil and MVPPlus.HasPermission ~= nil and MVPPlus:HasPermission(ply) == true
end

local function mySid()
    local ply = LocalPlayer()
    return IsValid(ply) and ply:SteamID64() or ""
end

local function myName()
    local ply = LocalPlayer()
    return IsValid(ply) and ply:Nick() or ""
end

function Web.Path()
    local path = GetGlobal2String(GLOBAL, "")
    if not isstring(path) or #path > 160 or not path:match("^[%w_%-][%w_%-%.]*/[%w_%-]+%.html$") then return nil end
    return path
end

function Web.URL()
    local path = Web.Path()
    return path and ORIGIN .. path or nil
end

function Web.Available()
    return Web.Path() ~= nil
end

function Web.Choice()
    local picked = choice:GetString()
    if picked == "web" or picked == "classic" then return picked end
    if pref:GetBool() then return "web" end
end

function Web.Choose(picked)
    choice:SetString(picked)
    pref:SetBool(picked == "web")
end

function Web.Default()
    return GetGlobal2Bool(DEFAULT, false)
end

function Web.Wanted()
    if not Web.Available() or SysTime() < (Web.RetryAt or 0) then return false end
    local picked = Web.Choice()
    if picked then return picked == "web" end
    return Web.Default()
end

function Web.Seen()
    local now = os.time()
    if now - (Web.SeenAt or 0) < SEEN_EVERY then return end
    Web.SeenAt = now
    file.Write(SEEN_FILE, tostring(now))
end

function Web.Regular()
    if Web.Choice() == "web" then return true end
    local at = tonumber(file.Read(SEEN_FILE, "DATA") or "")
    return at ~= nil and os.time() - at < SEEN_FOR
end

local Names = {cache = {}, size = 0, jobs = {}}
Web.Names = Names
Web.Errors = {}

local Avatars = {url = {}, at = {}, queue = {}, size = 0, sentAt = 0}
Web.Avatars = Avatars

local function steamId(sid)
    return isstring(sid) and sid:match(SID) ~= nil and sid > "76561197960265728" and sid <= "76561202255233023"
end

local function avatarOf(sid)
    return isstring(sid) and Avatars.url[sid] or nil
end

local function avatarPending(sid)
    local at = Avatars.at[sid]
    return at ~= nil and Avatars.url[sid] == nil and SysTime() - at < AVATAR_RETRY
end

local function sendAvatars()
    local queue = Avatars.queue
    if #queue == 0 or util.NetworkStringToID(AVATARS) == 0 then return end
    local n = min(#queue, AVATAR_BATCH)
    net.Start(AVATARS)
        net.WriteUInt(n, 6)
        for i = 1, n do net.WriteString(queue[i]) end
    net.SendToServer()
    local rest = {}
    for i = n + 1, #queue do rest[#rest + 1] = queue[i] end
    Avatars.queue, Avatars.sentAt = rest, SysTime()
    if #rest > 0 then timer.Create(AVATARS, AVATAR_GAP, 1, sendAvatars) end
end

local function wantAvatar(sid)
    if not steamId(sid) or util.NetworkStringToID(AVATARS) == 0 then return end
    local now = SysTime()
    local url, at = Avatars.url[sid], Avatars.at[sid]
    if url or at and now - at < (url == false and AVATAR_MISS or AVATAR_RETRY) then return end
    if not at then
        if Avatars.size >= AVATAR_KEEP then Avatars.url, Avatars.at, Avatars.size = {}, {}, 0 end
        Avatars.size = Avatars.size + 1
    end
    Avatars.url[sid], Avatars.at[sid] = nil, now
    Avatars.queue[#Avatars.queue + 1] = sid
    if not timer.Exists(AVATARS) then timer.Create(AVATARS, max(0.05, Avatars.sentAt + AVATAR_GAP - now), 1, sendAvatars) end
end

local function nameOf(sid)
    if not isstring(sid) or sid == "" then return nil end
    local ply = player.GetBySteamID64(sid)
    if IsValid(ply) then return ply:Nick() end
    local name = Names.cache[sid]
    if isstring(name) then return name end
end

local function nameOr(sid)
    return nameOf(sid) or "Player"
end

local function namePending(sid)
    return not nameOf(sid) and Names.cache[sid] == false
end

local function settleNames()
    local now = SysTime()
    for i = #Names.jobs, 1, -1 do
        local job = Names.jobs[i]
        local done = now >= job.deadline
        if not done then
            local faces = now < job.faces
            done = true
            for _, sid in ipairs(job.sids) do
                if namePending(sid) or faces and avatarPending(sid) then
                    done = false
                    break
                end
            end
        end
        if done then
            table.remove(Names.jobs, i)
            job.callback()
        end
    end
end

function Names.Need(sids, callback, wait)
    wait = wait or NAME_WAIT
    local missing = {}
    for _, sid in ipairs(sids) do
        if isstring(sid) and sid:match("^%d+$") then
            if not nameOf(sid) and Names.cache[sid] == nil then
                if Names.size >= 512 then Names.cache, Names.size = {}, 0 end
                Names.size = Names.size + 1
                Names.cache[sid] = false
                steamworks.RequestPlayerInfo(sid, function(name)
                    Names.cache[sid] = isstring(name) and name ~= "" and name or "Player"
                    settleNames()
                end)
            end
            wantAvatar(sid)
            if namePending(sid) or avatarPending(sid) then missing[#missing + 1] = sid end
        end
    end
    if #missing == 0 then return callback() end
    local faces = min(wait, AVATAR_WAIT)
    Names.jobs[#Names.jobs + 1] = {sids = missing, callback = callback, deadline = SysTime() + wait, faces = SysTime() + faces}
    timer.Simple(faces + 0.05, settleNames)
    timer.Simple(wait + 0.05, settleNames)
end

local function winKey(w)
    return tostring(w.sid64) .. ":" .. tostring(w.game) .. ":" .. tostring(w.time) .. ":" .. tostring(w.paid)
end

local function winRow(w)
    return {player = nameOr(w.sid64), avatar = avatarOf(w.sid64), game = w.game, x = num(w.mult), bet = num(w.bet), amount = max(0, num(w.paid) - num(w.bet)), ago = max(0, os.time() - num(w.time))}
end

local function facesOf(wins)
    local keys = {}
    for i, w in ipairs(wins) do keys[i] = avatarOf(w.sid64) or "" end
    return table.concat(keys, ",")
end

local function feedWins()
    local out = {}
    local D = data()
    for _, w in ipairs(D and D.Feed or {}) do
        if findGame(w.game) then out[#out + 1] = w end
    end
    return out
end

local function topWins()
    local all, today = {}, os.time() - DAY
    local D = data()
    for _, wins in pairs(D and D.Top or {}) do
        for _, w in ipairs(wins) do
            if findGame(w.game) and num(w.time) >= today then all[#all + 1] = w end
        end
    end
    table.sort(all, function(a, b) return num(a.paid) - num(a.bet) > num(b.paid) - num(b.bet) end)
    for i = #all, 9, -1 do all[i] = nil end
    return all
end

local function sidsOf(wins, into)
    into = into or {}
    for _, w in ipairs(wins) do into[#into + 1] = w.sid64 end
    return into
end

local function rows(wins)
    local out = list()
    for i, w in ipairs(wins) do out[i] = winRow(w) end
    return out
end

local function gameRows()
    local out = list()
    for _, g in ipairs(catalog()) do
        if validId(g.id) then
            local c = istable(g.color) and g.color or {}
            out[#out + 1] = {
                id = g.id, cat = g.cat or "slots", order = num(g.order ~= nil and g.order or 999), name = tostring(g.name or g.id), desc = tostring(g.desc or ""), short = tostring(g.short or ""),
                color = {floor(num(c.r)), floor(num(c.g)), floor(num(c.b))}, maxWinX = tonumber(g.maxWinX) and num(g.maxWinX) or nil, new = g.new == true, featured = g.featured == true,
                enabled = g.enabled ~= false, pvp = g.pvp == true, credits = g.credits ~= false, badge = g.badge and "MVP+" or nil, gate = g.badge and "mvp" or nil,
            }
        end
    end
    return out
end

local function countsMap()
    local counts, out = UG.PlayerCounts or {}, {}
    for _, g in ipairs(catalog()) do
        if validId(g.id) then out[g.id] = floor(num(counts[g.id])) end
    end
    return out
end

local function favouriteIds()
    local out, D = list(), data()
    if not D or not D.IsFavourite then return out end
    for _, g in ipairs(catalog()) do
        if validId(g.id) and D.IsFavourite(g.id) then out[#out + 1] = g.id end
    end
    return out
end

local function recentRows()
    local out, D = list(), data()
    local me = D and D.Me
    for _, r in ipairs(me and me.recent or {}) do
        if findGame(r.game) then out[#out + 1] = {id = r.game, ago = max(0, os.time() - num(r.time)), win = max(0, num(r.net))} end
    end
    return out
end

local function volumeState()
    local volume, muted = GetConVar("mutiny_casino_volume"), GetConVar("mutiny_casino_muted")
    return {v = math.Clamp(volume and volume:GetInt() or 100, 0, 100) / 100, muted = muted and muted:GetBool() or false}
end

local function walletState(cash)
    local W = UG.Wallet
    local ply = LocalPlayer()
    local state = W and W.State or {}
    return {
        mode = walletMode(),
        cash = cash or (IsValid(ply) and ply.getDarkRPVar and num(ply:getDarkRPVar("money")) or 0),
        credits = {balance = W and W.Balance and num(W.Balance()) or 0, winnings = W and W.Withdrawable and num(W.Withdrawable()) or 0, inPlay = W and W.InPlay and W.InPlay() == true or false},
        pvpOpen = state.pvpOpen == true,
        creditsEnabled = state.enabled == true,
    }
end

local function eligibleIds(bucket)
    local all = UG.RewardBalances
    local evidence = istable(all) and istable(all.eligible) and all.eligible or {}
    local cabinets = MutinyCabinets and MutinyCabinets.Config and MutinyCabinets.Config.Games
    local out = list()
    for _, g in ipairs(catalog()) do
        if validId(g.id) and g.enabled ~= false and evidence[g.id] and (bucket ~= "cabinet" or istable(cabinets) and cabinets[g.id]) then out[#out + 1] = g.id end
    end
    return out
end

local function rakebackOf(currency, bucket, eligible)
    local all = UG.RewardBalances
    local current = istable(all) and all[currency]
    local values = istable(current) and current[bucket] or {}
    return {claimable = max(0, floor(num(values.balance))), lifetimeEarned = max(0, num(values.earned)), lifetimeClaimed = max(0, num(values.claimed)), eligible = eligible}
end

local function rakebackState()
    local hubIds, cabinetIds = eligibleIds("hub"), eligibleIds("cabinet")
    return {
        hub = rakebackOf("cash", "hub", hubIds), cabinet = rakebackOf("cash", "cabinet", cabinetIds),
        credits = {hub = rakebackOf("credits", "hub", hubIds), cabinet = rakebackOf("credits", "cabinet", cabinetIds)},
    }
end

local function rakebackStatic()
    local all = UG.RewardBalances
    local rates = istable(all) and istable(all.rates) and all.rates or {}
    local out = {rates = {mvp = tonumber(rates.mvp), cabinetPlayer = tonumber(rates.cabinetPlayer)}, locked = {title = "MVP+ house-edge share", button = "Get MVP+"}}
    if tonumber(rates.mvp) then out.locked.share = tostring(math.Round(rates.mvp * 1000) / 10) .. "%" end
    return out
end

local function meState(wallet)
    local D = data()
    local me = D and D.Me or {}
    return {name = myName(), avatar = avatarOf(mySid()), wagered = max(0, num(me.wagered)), mvp = hasMVP(), cash = wallet.cash, credits = wallet.credits, rakeback = rakebackState()}
end

local function rectOf(r, scale, w, h)
    if not istable(r) then return 0, 0, 0, 0 end
    local x, y = math.Round(num(r.x) * scale), math.Round(num(r.y) * scale)
    local rw, rh = math.Round(num(r.w) * scale), math.Round(num(r.h) * scale)
    x, y = math.Clamp(x, 0, w), math.Clamp(y, 0, h)
    return x, y, math.Clamp(rw, 0, w - x), math.Clamp(rh, 0, h - y)
end

local function classicTarget(frame)
    if not IsValid(frame) then return "" end
    if frame.CurrentGameId then return frame.CurrentGameId end
    local sidebar = frame.Sidebar
    local btn = IsValid(sidebar) and sidebar.Active and sidebar.Sidebar and sidebar.Sidebar[sidebar.Active]
    local nav = IsValid(btn) and btn.Nav
    return nav and nav.id or ""
end

local function targetOf(id)
    if not isstring(id) or id == "" then return nil end
    if id == "cabinetrakeback" then id = "cabinet_rakeback" end
    if PAGES[id] then
        if CREDIT_PAGES[id] and walletMode() ~= "credits" then return {page = "lobby"} end
        return {page = id}
    end
    if findGame(id) then return {game = id} end
end

local SHIM = [[(function(){if(window.__mtyHost||!window.Hub||!window.mtyLua||!Hub.on)return;window.__mtyHost=1;var s=function(n,d){try{mtyLua.send(n,JSON.stringify(d))}catch(e){}};var vp=function(){s("viewport",{w:innerWidth,h:innerHeight})};addEventListener("resize",vp);vp();addEventListener("keydown",function(e){if(e.key==="Escape"&&e.isTrusted)window.__mtyEsc=performance.now()},true);Hub.on("page",function(p,a){s("nav",{page:p,arg:a&&typeof a==="object"?a.id||null:a||null})});var st=function(){s("started",{page:Hub.current?Hub.current():null})};if(Hub.S&&Hub.S.started)st();else Hub.on("started",st)})();]]
local ESCAPE = [[setTimeout(function(){if(performance.now()-(window.__mtyEsc||-1e9)>250)document.dispatchEvent(new KeyboardEvent("keydown",{key:"Escape",bubbles:true,cancelable:true}))},120);]]
local REVEAL_JS = [[requestAnimationFrame(function(){requestAnimationFrame(function(){try{mtyLua.send("painted","")}catch(e){}})})]]
local REVEAL_CAP = 1
local BOOTCSS = [[(function(){if(document.getElementById("mty-lua-boot"))return;var s=document.createElement("style");s.id="mty-lua-boot";s.textContent=".hboot{visibility:hidden}";(document.head||document.documentElement).appendChild(s)})();]]

local function fontPx(size)
    local UI = MutinyUI
    return UI.MenuFont(size / UI.MenuScale(), 200, 8)
end

local function box(x, y, w, h)
    return {x = math.Round(x), y = math.Round(y), w = math.Round(w), h = math.Round(h)}
end

local function inside(r, x, y)
    return r ~= nil and x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h
end

local function glass(r, radius)
    draw.RoundedBox(radius, r.x, r.y, r.w, r.h, EDGE)
    draw.RoundedBox(math.max(0, radius - 1), r.x + 1, r.y + 1, r.w - 2, r.h - 2, GLASS)
end

local function frameRect(w, h)
    local R = math.max(10.1365, 0.95 * h / 67.5)
    local fw = math.min(math.max(97 * R, math.min(150 * R, 0.95 * w - 23 * R)), 0.95 * w - 1.5 * R)
    local fh = math.min(54 * R, 0.95 * h - 1.5 * R)
    return (w - fw) / 2, (h - fh) / 2, fw, fh, R
end

local function windows()
    local W = MutinyWindows
    return W and W.EnterPiP and W.ExitPiP and W or nil
end

local KEYS
local function keyCodes()
    if KEYS then return KEYS end
    KEYS = {}
    local function put(name, code, key)
        local value = _G["KEY_" .. name]
        if isnumber(value) then KEYS[value] = {code = code, key = key} end
    end
    for i = 0, 9 do
        put(tostring(i), "Digit" .. i, tostring(i))
        put("PAD_" .. i, "Numpad" .. i)
    end
    for c = string.byte("A"), string.byte("Z") do
        local ch = string.char(c)
        put(ch, "Key" .. ch, ch:lower())
    end
    for i = 1, 12 do put("F" .. i, "F" .. i, "F" .. i) end
    for name, code in pairs({INSERT = "Insert", DELETE = "Delete", HOME = "Home", END = "End", PAGEUP = "PageUp", PAGEDOWN = "PageDown", PAD_DIVIDE = "NumpadDivide", PAD_MULTIPLY = "NumpadMultiply", PAD_MINUS = "NumpadSubtract", PAD_PLUS = "NumpadAdd", PAD_DECIMAL = "NumpadDecimal", LBRACKET = "BracketLeft", RBRACKET = "BracketRight", SEMICOLON = "Semicolon", APOSTROPHE = "Quote", COMMA = "Comma", PERIOD = "Period", BACKSLASH = "Backslash", MINUS = "Minus", EQUAL = "Equal"}) do
        put(name, code)
    end
    return KEYS
end

local function pipKey()
    for _, bind in ipairs({"+mutiny_pip", "mutiny_pip"}) do
        local name = input.LookupBinding(bind, true)
        local code = isstring(name) and input.GetKeyCode(name)
        if isnumber(code) and code > 0 then return code end
    end
end

local function pipKeyState()
    local code = pipKey()
    local dom = code and keyCodes()[code]
    return dom and {code = dom.code, key = dom.key} or false
end

local BOOT = {}

function BOOT:Init()
    self:Dock(FILL)
    self:SetMouseInputEnabled(true)
    self:SetKeyboardInputEnabled(false)
    self.Opened, self.Progress, self.Creep, self.HoverClose, self.HoverClassic = SysTime(), 0, 0, 0, 0
end

function BOOT:PerformLayout(w, h)
    local fx, fy, fw, fh, R = frameRect(w, h)
    local topH, gap, railW = 3.75 * R, 0.75 * R, 16.25 * R
    local L = {R = R, radius = math.Round(R), small = math.Round(0.75 * R)}
    L.top = box(fx, fy, fw, topH)
    L.rail = box(fx, fy + topH + gap, railW, fh - topH - gap)
    L.main = box(fx + railW + gap, fy + topH + gap, fw - railW - gap, fh - topH - gap)
    L.brandFont, L.statusFont, L.buttonFont = fontPx(1.25 * R), fontPx(1.25 * R), fontPx(0.875 * R)
    local logo = 1.875 * R
    local lw = LOGO:Width() > 0 and LOGO:Height() > 0 and logo * LOGO:Width() / LOGO:Height() or logo
    L.logo = box(fx + R, fy + (topH - logo) / 2, lw, logo)
    surface.SetFont(L.brandFont)
    local nameW = surface.GetTextSize("MUTINY")
    L.nameX = L.logo.x + L.logo.w + math.Round(0.625 * R)
    L.menuX = L.nameX + nameW + math.Round(0.5 * R)
    L.textY = math.Round(fy + topH / 2)
    local tb = 2.5 * R
    L.close = box(fx + fw - 0.625 * R - tb, fy + (topH - tb) / 2, tb, tb)
    local icon = 0.875 * R
    L.icon = box(L.close.x + (L.close.w - icon) / 2, L.close.y + (L.close.h - icon) / 2, icon, icon)
    L.crumb = box(fx + 17.875 * R, fy + topH / 2 - 0.4375 * R, 6.5 * R, 0.875 * R)
    L.pill = box(L.close.x - 0.5 * R - 13 * R, L.close.y, 13 * R, tb)
    L.card = box(L.rail.x + 0.625 * R, L.rail.y + 0.625 * R, railW - 1.25 * R, 3.75 * R)
    L.cardAvatar = box(L.card.x + 0.625 * R, L.card.y + 0.625 * R, 2.5 * R, 2.5 * R)
    L.cardLine1 = box(L.cardAvatar.x + 3.25 * R, L.card.y + 1.125 * R, 7 * R, 0.625 * R)
    L.cardLine2 = box(L.cardAvatar.x + 3.25 * R, L.card.y + 2.125 * R, 4.75 * R, 0.5 * R)
    L.nav = {}
    local rowH, ny = 3.375 * R, L.card.y + L.card.h + 0.625 * R
    local widths = {6.5, 7.5, 5.5, 6, 8, 5, 7, 6.25, 5.75}
    for i, tw in ipairs(widths) do
        local y = ny + (i - 1) * rowH
        if y + rowH > L.rail.y + L.rail.h - 0.625 * R then break end
        L.nav[i] = {icon = box(L.rail.x + 0.625 * R + 0.91 * R, y + (rowH - 1.5 * R) / 2, 1.5 * R, 1.5 * R), text = box(L.rail.x + 0.625 * R + 3.22 * R, y + rowH / 2 - 0.3125 * R, tw * R, 0.625 * R)}
    end
    local cx, cy = L.main.x + L.main.w / 2, L.main.y + L.main.h / 2
    L.statusX, L.statusY = math.Round(cx), math.Round(cy - 1.25 * R)
    local barH = math.max(2, math.Round(0.1875 * R))
    L.bar = box(cx - 6 * R, cy + 0.375 * R, 12 * R, barH)
    surface.SetFont(L.buttonFont)
    local bw = surface.GetTextSize("Classic hub") + 2 * R
    L.classic = box(cx - bw / 2, L.bar.y + L.bar.h + 1.5 * R, bw, 2.5 * R)
    self.L = L
end

function BOOT:Slow()
    return SysTime() - self.Opened >= BOOT_SLOW
end

function BOOT:Think()
    local host = self:GetParent()
    if not IsValid(host) then return end
    local dt = math.min(FrameTime(), 0.1)
    local step = BOOT_STEPS[host.Phase or "open"] or BOOT_STEPS.open
    self.Creep = math.max(self.Creep, step[1])
    self.Creep = self.Creep + (step[2] - self.Creep) * math.min(1, dt * 0.35)
    self.Progress = math.max(self.Progress, self.Progress + (math.max(step[1], self.Creep) - self.Progress) * math.min(1, dt * 5))
    if host.Phase == "done" and not self.FadeAt then
        self.FadeAt = SysTime()
        self:SetMouseInputEnabled(false)
        self:SetCursor("arrow")
    end
    if self.FadeAt then
        local t = math.min(1, (SysTime() - self.FadeAt) / BOOT_FADE)
        self:SetAlpha(255 * (1 - t * t * (3 - 2 * t)))
        if t >= 1 then
            if host.Boot == self then host.Boot = nil end
            self:Remove()
        end
        return
    end
    local L = self.L
    local mx, my = self:CursorPos()
    local overClose = L and inside(L.close, mx, my) or false
    local overClassic = L and self:Slow() and inside(L.classic, mx, my) or false
    local speed = math.min(1, dt * 14)
    self.HoverClose = Lerp(speed, self.HoverClose, overClose and 1 or 0)
    self.HoverClassic = Lerp(speed, self.HoverClassic, overClassic and 1 or 0)
    local cursor = (overClose or overClassic) and "hand" or "arrow"
    if self.Cursor ~= cursor then
        self.Cursor = cursor
        self:SetCursor(cursor)
    end
end

function BOOT:OnMousePressed(code)
    local L = self.L
    if code ~= MOUSE_LEFT or not L or self.FadeAt then return end
    local mx, my = self:CursorPos()
    local host = self:GetParent()
    if inside(L.close, mx, my) then
        UG.Audio.PlaySound("garrysmod/ui_click.wav")
        Web.Close()
    elseif self:Slow() and inside(L.classic, mx, my) and IsValid(host) then
        UG.Audio.PlaySound("garrysmod/ui_click.wav")
        host:Classic()
    end
end

function BOOT:Paint(w, h)
    local L = self.L
    if not L then return end
    local host = self:GetParent()
    local R = L.R
    glass(L.top, L.radius)
    glass(L.rail, L.radius)
    glass(L.main, L.radius)
    surface.SetMaterial(LOGO)
    surface.SetDrawColor(255, 255, 255, 255)
    surface.DrawTexturedRect(L.logo.x, L.logo.y, L.logo.w, L.logo.h)
    draw.NoTexture()
    draw.SimpleText("MUTINY", L.brandFont, L.nameX, L.textY, INK, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("Gambling", L.brandFont, L.menuX, L.textY, ASH, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.RoundedBox(math.floor(L.crumb.h / 2), L.crumb.x, L.crumb.y, L.crumb.w, L.crumb.h, LENS)
    draw.RoundedBox(L.small, L.pill.x, L.pill.y, L.pill.w, L.pill.h, LENS)
    local hc = self.HoverClose
    if hc > 0.01 then
        LENS2.a = math.Round(23 * hc)
        draw.RoundedBox(L.small, L.close.x, L.close.y, L.close.w, L.close.h, LENS2)
        LENS2.a = 23
    end
    local close = XeninUI and XeninUI.Materials and XeninUI.Materials.CloseButton
    if close then
        surface.SetMaterial(close)
        surface.SetDrawColor(Lerp(hc, ASH.r, INK.r), Lerp(hc, ASH.g, INK.g), Lerp(hc, ASH.b, INK.b), 255)
        surface.DrawTexturedRect(L.icon.x, L.icon.y, L.icon.w, L.icon.h)
        draw.NoTexture()
    end
    draw.RoundedBox(L.small, L.card.x, L.card.y, L.card.w, L.card.h, LENS)
    draw.RoundedBox(math.floor(L.cardAvatar.w / 2), L.cardAvatar.x, L.cardAvatar.y, L.cardAvatar.w, L.cardAvatar.h, LENS2)
    draw.RoundedBox(math.floor(L.cardLine1.h / 2), L.cardLine1.x, L.cardLine1.y, L.cardLine1.w, L.cardLine1.h, LENS2)
    draw.RoundedBox(math.floor(L.cardLine2.h / 2), L.cardLine2.x, L.cardLine2.y, L.cardLine2.w, L.cardLine2.h, LENS)
    local iconR = math.Round(0.375 * R)
    for _, row in ipairs(L.nav) do
        draw.RoundedBox(iconR, row.icon.x, row.icon.y, row.icon.w, row.icon.h, LENS)
        draw.RoundedBox(math.floor(row.text.h / 2), row.text.x, row.text.y, row.text.w, row.text.h, LENS)
    end
    local step = BOOT_STEPS[IsValid(host) and host.Phase or "open"] or BOOT_STEPS.open
    draw.SimpleText(step[3], L.statusFont, L.statusX, L.statusY, INK, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    local bar, radius = L.bar, math.floor(L.bar.h / 2)
    draw.RoundedBox(radius, bar.x, bar.y, bar.w, bar.h, LENS2)
    local fill = math.Round(bar.w * math.Clamp(self.Progress, 0, 1))
    if fill >= bar.h then draw.RoundedBox(radius, bar.x, bar.y, fill, bar.h, ACCENT) end
    if self:Slow() then
        local b, hv = L.classic, self.HoverClassic
        draw.RoundedBox(L.small, b.x, b.y, b.w, b.h, LENS2)
        if hv > 0.01 then
            LENS3.a = math.Round(15 * hv)
            draw.RoundedBox(L.small, b.x, b.y, b.w, b.h, LENS3)
            LENS3.a = 38
        end
        draw.SimpleText("Classic hub", L.buttonFont, b.x + b.w / 2, b.y + b.h / 2, INK, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

vgui.Register("UnifiedGambling.WebHub.Boot", BOOT, "Panel")

local HOST = {}

function HOST:Init()
    self:SetPos(0, 0)
    self:SetSize(ScrW(), ScrH())
    self:SetVisible(false)
    self.Out, self.Seen, self.Games, self.Order, self.Money = {}, {}, {}, {}, {}
    self.Jobs = {board = {}, history = {}}
    self.Scale, self.Budget, self.BudgetAt, self.Sounds = 1, 0, 0, 0
    self.Phase = "open"
    self.MutinyChrome, self.MutinyNoZoom, self.MutinyNoPiP, self.MutinyPiPTitle = true, true, true, "Gambling"
    self.Gen = 0
    self:NewStage()
    self.MoneyBox = self:Add("Panel")
    self.MoneyBox:SetVisible(false)
    self.MoneyBox:SetMouseInputEnabled(true)
    self.Boot = self:Add("UnifiedGambling.WebHub.Boot")
    self:Hooks()
end

function HOST:NewStage()
    local stage = self:Add("Panel")
    stage:SetVisible(false)
    stage:SetMouseInputEnabled(true)
    local shield = stage:Add("Panel")
    shield:SetMouseInputEnabled(true)
    shield:SetZPos(32767)
    shield:SetVisible(false)
    self.Stage, self.Shield = stage, shield
    if IsValid(self.html) then self.html:MoveToBack() end
    if IsValid(self.Boot) then self.Boot:MoveToFront() end
    self:Place()
end

function HOST:Build()
    if IsValid(self.html) then return end
    local html = self:Add("DHTML")
    self.html = html
    self.HtmlSeen, self.RevealBy = false, nil
    html:SetAlpha(0)
    html:SetAllowLua(false)
    html:SetMouseInputEnabled(true)
    html:SetKeyboardInputEnabled(true)
    html:MoveToBack()
    html.OnBeginLoadingDocument = function()
        if not IsValid(self) then return end
        self.Booted, self.Started = false, false
        self:Bind()
    end
    html.OnDocumentReady = function(_, url)
        if not IsValid(self) or not isstring(url) then return end
        if url:find("^chrome") then return self:Fail("blocked") end
        if url:sub(1, #ORIGIN) ~= ORIGIN then return end
        if IsValid(self.Boot) then html:RunJavascript(BOOTCSS) end
        html:RunJavascript(SHIM)
    end
    self:Bind()
    self:Place()
    if self.Shown then html:RequestFocus() end
end

function HOST:Bind()
    self.html:AddFunction("mtyLua", "send", function(name, payload)
        if IsValid(self) then self:Receive(name, payload) end
    end)
end

function HOST:Load(url, target, now)
    self.URL, self.Target = url, targetOf(target)
    self.Phase = "open"
    if now then return self:Begin() end
    self.Pending = true
end

function HOST:Begin()
    self.Pending = nil
    self:Build()
    self.LoadedAt = SysTime()
    Names.Need(sidsOf(topWins(), sidsOf(feedWins(), {mySid()})), function() end, 0)
    self:RequestTicket()
end

function HOST:RequestTicket()
    local gate = UG.Gate
    if util.NetworkStringToID(TICKET) == 0 or not gate or not gate.Prime then return self:Fail("gate") end
    Web.Sequence = (Web.Sequence or 0) % 4294967295 + 1
    self.TicketId, self.TicketAt = Web.Sequence, SysTime()
    self.Phase = "connect"
    net.Start(TICKET)
        net.WriteUInt(self.TicketId, 32)
    net.SendToServer()
end

function HOST:Ticket(ticket)
    self.TicketAt = nil
    local gate = UG.Gate
    if not isstring(ticket) or ticket == "" or not gate or not gate.Prime then return self:Fail("gate") end
    gate.Prime(ROOT, ticket)
    self.Phase = "load"
    self.html:OpenURL(self.URL)
end

function HOST:Classic()
    local target = self.FallbackTarget or ""
    self:Hide(true)
    local hub = UG.Hub
    if hub and hub.OpenClassic then hub.OpenClassic(target) end
end

function HOST:Hooks()
    hook.Add("OnScreenSizeChanged", self, function(pnl)
        local W = windows()
        if pnl.MutinyPiP and W then W.ExitPiP(pnl) end
        pnl:SetSize(ScrW(), ScrH())
        pnl:Place()
    end)
    hook.Add("MutinyWindows.PiPEntered", self, function(pnl, frame) if frame == pnl then pnl:PiP(true) end end)
    hook.Add("MutinyWindows.PiPExited", self, function(pnl, frame) if frame == pnl then pnl:PiP(false) end end)
    hook.Add("RussianRoulette.ShowGame", self, function(pnl)
        local W = windows()
        if pnl.MutinyPiP and W then W.ExitPiP(pnl) end
    end)
    hook.Add("UnifiedGambling.PlayerCountsUpdated", self, function(pnl) pnl:Live("counts", countsMap) end)
    hook.Add("UnifiedGambling.CatalogUpdated", self, function(pnl) pnl:Live("state", function() return {games = gameRows(), counts = countsMap()} end) end)
    hook.Add("UnifiedGambling.CreditsChanged", self, function(pnl) pnl:Live("wallet", walletState) end)
    hook.Add("UnifiedGambling.CurrencyChanged", self, function(pnl, mode, old) pnl:CurrencyChanged(mode, old) end)
    hook.Add("UnifiedGambling.Hub.MeChanged", self, function(pnl) pnl:MeChanged() end)
    hook.Add("UnifiedGambling.Hub.FeedChanged", self, function(pnl) pnl:FeedChanged() end)
    hook.Add("UnifiedGambling.Hub.BoardChanged", self, function(pnl, board) pnl:JobEvent("board", board) end)
    hook.Add("UnifiedGambling.Hub.HistoryChanged", self, function(pnl, page) pnl:JobEvent("history", page) end)
    hook.Add("UnifiedGambling.RakebackSynced", self, function(pnl) pnl:RakebackSynced() end)
    hook.Add("DarkRPVarChanged", self, function(pnl, ply, var, _, new)
        if var == "money" and ply == LocalPlayer() then
            pnl:Live("wallet", function() return walletState(isnumber(new) and num(new) or nil) end)
        end
    end)
end

function HOST:Live(name, build)
    if not self.Booted or not self.Shown then
        self.Stale = true
        return
    end
    self:Push(name, build())
end

local CATCH = "catch(e){try{mtyLua.send(\"jserror\",JSON.stringify(String(e&&e.message||e).slice(0,200)))}catch(x){}}"

function HOST:Push(name, value)
    self.Out[#self.Out + 1] = "try{ui.recv(" .. encode(name) .. "," .. encode(value) .. ")}" .. CATCH
end

function HOST:Flush()
    if not self.StateSent or #self.Out == 0 or not IsValid(self.html) then return end
    local js = "if(window.ui&&ui.recv){" .. table.concat(self.Out, ";") .. "}"
    self.Out = {}
    self.html:RunJavascript(js)
end

function HOST:State()
    local wallet = walletState()
    local feed = feedWins()
    for _, w in ipairs(feed) do self.Seen[winKey(w)] = true end
    local state = {
        games = gameRows(), counts = countsMap(), me = meState(wallet), players = list(), favourites = favouriteIds(), recent = recentRows(),
        biggestWins = rows(topWins()), feed = rows(feed), creditsHelp = CREDITS_HELP, volume = volumeState(), mode = wallet.mode, pvpOpen = wallet.pvpOpen,
        wallet = wallet, data = {rakeback = rakebackStatic()}, pipKey = pipKeyState(),
    }
    self.PipKeySent = encode(state.pipKey)
    if self.Target and not self.Started then state.open = self.Target end
    local keys, top = {}, topWins()
    for i, w in ipairs(top) do keys[i] = winKey(w) end
    self.WinsKey = table.concat(keys, ",")
    self.WinsFaces, self.MeAvatar = facesOf(top), state.me.avatar
    return state
end

function HOST:SendState()
    local sids = sidsOf(topWins(), sidsOf(feedWins(), {mySid()}))
    Names.Need(sids, function()
        if not IsValid(self) or not self.Booted then return end
        table.insert(self.Out, 1, "try{ui.recv(\"state\"," .. encode(self:State()) .. ")}" .. CATCH)
        self.Stale, self.StateSent = nil, true
        if self.Shown then
            self:Push("visible", true)
            self:Flush()
        end
    end)
end

function HOST:Receive(name, payload)
    if not isstring(name) or #name > 32 then return end
    local now = RealTime()
    if now - self.BudgetAt >= 1 then self.Budget, self.BudgetAt = 0, now end
    self.Budget = self.Budget + 1
    if self.Budget > MSG_BUDGET then return end
    local value
    if isstring(payload) and payload ~= "" then
        if #payload > PAYLOAD_MAX then return end
        local parsed = util.JSONToTable("[" .. payload .. "]")
        value = istable(parsed) and parsed[1] or nil
    end
    local fn = self["On_" .. name]
    if fn then fn(self, value) end
end

function HOST:On_ready()
    self.Booted = true
    if self.Phase ~= "done" then self.Phase = "boot" end
    self.html:RunJavascript(SHIM)
    self:SendState()
    if self.Shown then self:AwaitPaint() end
end

function HOST:AwaitPaint()
    if self.HtmlSeen or not IsValid(self.html) then return end
    self.RevealBy = SysTime() + REVEAL_CAP
    self.html:RunJavascript(REVEAL_JS)
end

function HOST:Reveal()
    self.RevealBy = nil
    self.HtmlSeen = true
    if IsValid(self.html) then self.html:SetAlpha(255) end
end

function HOST:On_painted()
    if self.Shown and not self.HtmlSeen then self:Reveal() end
end

function HOST:On_jserror(value)
    local errors = Web.Errors
    errors[#errors + 1] = os.date("%H:%M:%S") .. " " .. tostring(value):sub(1, 200)
    if #errors > 20 then table.remove(errors, 1) end
end

function HOST:On_started(value)
    self.Started = true
    self.Phase = "done"
    self.Target = nil
    if istable(value) and isstring(value.page) then self.Nav = {page = value.page} end
end

function HOST:On_nav(value)
    if not istable(value) or not isstring(value.page) then return end
    self.Nav = {page = value.page, arg = isstring(value.arg) and value.arg or nil}
end

function HOST:On_viewport(value)
    if not istable(value) then return end
    local w = num(value.w)
    if w >= 1 and IsValid(self.html) then self.Scale = math.Clamp(self.html:GetWide() / w, 0.25, 4) end
end

function HOST:On_close()
    Web.Close()
end

function HOST:On_classic(value)
    local target = ""
    if istable(value) and validId(value.game) then
        target = value.game
    elseif istable(value) and isstring(value.page) and PAGES[value.page] then
        target = value.page
    else
        local nav = self.Nav
        if nav and nav.page == "game" and validId(nav.arg) then
            target = nav.arg
        elseif nav and nav.page == "browse" and isstring(nav.arg) and PAGES[nav.arg] then
            target = nav.arg
        elseif nav and PAGES[nav.page] then
            target = nav.page
        end
    end
    Web.ToClassic(target)
end

function HOST:On_f4()
    Web.Close()
    if not F4Menu then return end
    if IsValid(F4Menu.Frame) then
        F4Menu.Frame:Show()
    elseif F4Menu.OpenMenu then
        F4Menu:OpenMenu()
    end
end

function HOST:On_chat(value)
    self:MoveToBack()
    chat.Open(istable(value) and value.team == true and 2 or 1)
    hook.Add("FinishChat", self, function(pnl)
        hook.Remove("FinishChat", pnl)
        if not pnl.Shown then return end
        pnl:MoveToFront()
        pnl:MakePopup()
        pnl.html:RequestFocus()
    end)
end

function HOST:On_store()
    local ply = LocalPlayer()
    if IsValid(ply) then ply:ConCommand("say !store") end
end

function HOST:On_pip()
    local W = windows()
    if not W then return end
    if self.MutinyPiP then return W.ExitPiP(self) end
    if self.Shown and self.Started and not self.Failed then W.EnterPiP(self) end
end

function HOST:OnKeyCodePressed(key)
    if key == pipKey() then
        self:On_pip()
        return true
    end
end

function HOST:PiPRect()
    local hole = self.Hole
    if self.HoleOn and hole and hole.w > 1 and hole.h > 1 then return hole.x, hole.y, hole.w, hole.h end
    local fx, fy, fw, fh = frameRect(ScrW(), ScrH())
    return math.Round(fx), math.Round(fy), math.Round(fw), math.Round(fh)
end

function HOST:Place()
    local at = self.MutinyPiP and self.PiPAt
    local ox, oy = at and at.x or 0, at and at.y or 0
    if IsValid(self.html) then
        self.html:SetPos(-ox, -oy)
        self.html:SetSize(ScrW(), ScrH())
    end
    local hole = self.Hole
    if hole then
        self.Stage:SetPos(hole.x - ox, hole.y - oy)
        self.Stage:SetSize(hole.w, hole.h)
        if self.Shield:IsVisible() then self.Shield:SetSize(hole.w, hole.h) end
    end
    local money = self.MoneyRect
    if money then
        self.MoneyBox:SetPos(money.x - ox, money.y - oy)
        self.MoneyBox:SetSize(money.w, money.h)
    end
end

function HOST:Shrink(on)
    if self.PiPShrunk == on then return end
    self.PiPShrunk, self.MutinyShrunk = on, on
    local entry = self.GameId and self.Games[self.GameId]
    local panel = entry and entry.panel
    if not IsValid(panel) or not panel:IsVisible() then return end
    if on then
        if panel.OnShrunk then panel:OnShrunk() end
    elseif panel.OnRestored then
        panel:OnRestored()
    end
end

function HOST:PiP(on)
    if on then
        local x, y, w, h = self:PiPRect()
        local game = self.HoleOn and self.GameId and findGame(self.GameId)
        self.MutinyPiPTitle = game and game.name or "Gambling"
        self.PiPAt = {x = x, y = y}
        self:SetPos(x, y)
        self:SetSize(w, h)
    else
        self.PiPAt = nil
        self:SetPos(0, 0)
        self:SetSize(ScrW(), ScrH())
        if IsValid(self.html) then self.html:RequestFocus() end
    end
    self:Place()
    self:Shrink(on)
end

function HOST:On_sound(value)
    if not self.Shown then return end
    local path, vol = value, 1
    if istable(value) then path, vol = value.path, tonumber(value.vol) or 1 end
    if not isstring(path) or #path > 96 or path:find("..", 1, true) or not path:match("^[%w_%-/%.]+$") then return end
    local ext = path:sub(-4)
    if ext ~= ".wav" and ext ~= ".mp3" and ext ~= ".ogg" then return end
    self.Sounds = self.Sounds + 1
    if self.Sounds > SOUND_BUDGET then return end
    local gain = UG.Audio.GetVolume() * math.Clamp(vol, 0, 1)
    if gain > 0 then EmitSound(path, vector_origin, -2, CHAN_AUTO, gain, 0, 0, 100) end
end

function HOST:On_mode(value)
    local W = UG.Wallet
    local mode = istable(value) and value.mode
    if W and W.SetMode and (mode == "cash" or mode == "credits") then W.SetMode(mode) end
    if not (W and W.Pending and W.Pending()) then self:Push("wallet", walletState()) end
end

function HOST:On_volume(value)
    if not istable(value) then return end
    local volume, muted = GetConVar("mutiny_casino_volume"), GetConVar("mutiny_casino_muted")
    if not volume or not muted then return end
    local pct = math.Round(math.Clamp(num(value.v), 0, 1) * 100)
    self.VolumeEcho = RealTime() + 0.4
    if pct > 0 and volume:GetInt() ~= pct then volume:SetInt(pct) end
    local mute = value.muted == true or pct == 0
    if muted:GetBool() ~= mute then muted:SetBool(mute) end
    UG.Audio.Flush()
end

function HOST:VolumeChanged()
    if RealTime() < (self.VolumeEcho or 0) then return end
    self:Live("state", function() return {volume = volumeState()} end)
end

function HOST:On_favourite(value)
    local D = data()
    if not D or not istable(value) or not findGame(value.id) then return end
    D.SetFavourite(value.id, value.on == true)
end

function HOST:Presence()
    local id = self.Shown and self.Playing or ""
    if self.Notified == id then return end
    timer.Create(PRESENCE, PRESENCE_DELAY, 1, function()
        if not IsValid(self) or not self.Shown then return end
        local current = self.Playing or ""
        if self.Notified == current then return end
        self.Notified = current
        UG.NotifyGameChange(current)
    end)
end

function HOST:Touch(id)
    for i = #self.Order, 1, -1 do
        if self.Order[i] == id then table.remove(self.Order, i) end
    end
    table.insert(self.Order, 1, id)
    for i = #self.Order, 1, -1 do
        if i > KEEP_GAMES then
            local old = self.Order[i]
            if old ~= self.GameId then
                self:DropGame(old)
                table.remove(self.Order, i)
            end
        end
    end
end

local function launcher()
    return UG.UI and UG.UI.Launch
end

function HOST:Guard(on)
    local shield = self.Shield
    if not IsValid(shield) then return end
    if on then
        shield:SetPos(0, 0)
        shield:SetSize(self.Stage:GetSize())
        shield:MoveToFront()
    end
    if shield:IsVisible() ~= on then shield:SetVisible(on) end
end

function HOST:HideGames(except)
    for id, entry in pairs(self.Games) do
        local panel = entry.panel
        if id ~= except and IsValid(panel) and panel:IsVisible() then
            if panel.OnSwitchedFrom then panel:OnSwitchedFrom() end
            panel:SetVisible(false)
        end
    end
    if not except then
        self.Stage:SetVisible(false)
        self:Guard(false)
    end
end

function HOST:ShowGame()
    local entry = self.GameId and self.Games[self.GameId]
    local panel = entry and entry.panel
    if not IsValid(panel) or entry.failed or not self.HoleOn or not self.Shown then return end
    self:HideGames(self.GameId)
    self.Stage:SetVisible(true)
    if not panel:IsVisible() then
        entry.rampAt, entry.ramped, entry.readySent = nil, false, nil
        panel:SetAlpha(0)
        panel:SetVisible(true)
        panel:MoveToFront()
        if panel.OnSwitchedTo then panel:OnSwitchedTo(panel.Data) end
        if self.PiPShrunk and panel.OnShrunk then panel:OnShrunk() end
    end
    self:Guard(not entry.ramped)
end

function HOST:SendReady(id, entry)
    entry.readySent = RealTime()
    self:Push("ready", {id = id})
end

function HOST:LaunchEvent(id, entry, kind, a, b)
    if self.Games[id] ~= entry then return end
    if kind == "stage" then
        entry.stage, entry.p = a, b
        if self.GameId == id then self:Push("stage", {id = id, stage = a, p = b}) end
    elseif kind == "ready" then
        entry.ready = true
        if self.GameId == id then self:SendReady(id, entry) end
    elseif kind == "fail" then
        entry.failed = true
        local panel = entry.panel
        if IsValid(panel) and panel:IsVisible() then
            if panel.OnSwitchedFrom then panel:OnSwitchedFrom() end
            panel:SetVisible(false)
        end
        if self.GameId == id then
            self:HideGames(nil)
            self:Push("failed", {id = id, reason = a})
        end
    end
end

function HOST:DropGame(id)
    local entry = self.Games[id]
    if not entry then return end
    local L = launcher()
    if L and entry.session then L.End(entry.session) end
    if IsValid(entry.panel) then entry.panel:Remove() end
    self.Games[id] = nil
end

function HOST:Shutdown()
    self.Gen = self.Gen + 1
    for id in pairs(self.Games) do self:DropGame(id) end
    self.Order, self.GameId, self.Playing, self.HoleOn = {}, nil, nil, false
    local old = self.Stage
    self:NewStage()
    if IsValid(old) then old:Remove() end
    for _, page in pairs(self.Money) do
        if IsValid(page) then page:Remove() end
    end
    self.Money, self.MoneyId, self.MoneyRect = {}, nil, nil
    self.MoneyBox:SetVisible(false)
    self.Target, self.FallbackTarget, self.Nav = nil, "", {page = "lobby"}
    if self.Started then
        self:Push("reset", {})
        self:Flush()
    end
    if IsValid(self.html) then
        self.HtmlSeen, self.RevealBy = false, nil
        self.html:SetAlpha(0)
    end
end

function HOST:Launch(id)
    if not validId(id) then return end
    if self.GameId ~= id then self:HideGames(nil) end
    self.GameId, self.Playing = id, id
    self:Presence()
    local game = findGame(id)
    local reason, message
    if not game then
        reason, message = "unknown", "This game is not available."
    elseif game.enabled == false then
        reason, message = "disabled", "This game is closed right now."
    elseif not shown(game) then
        reason, message = "currency", "Switch to Cash for this game."
    end
    if reason then
        self:HideGames(nil)
        return self:Push("locked", {id = id, reason = reason, message = message})
    end
    local entry = self.Games[id]
    if entry and entry.failed then
        self:DropGame(id)
        entry = nil
    end
    if entry and IsValid(entry.panel) and entry.ready then
        self:Touch(id)
        self:ShowGame()
        return self:SendReady(id, entry)
    end
    if entry then
        self:ShowGame()
        return self:Push("stage", {id = id, stage = entry.stage or "connect", p = entry.p or -1})
    end
    entry = {loading = true}
    self.Games[id] = entry
    local L = launcher()
    entry.session = L and L.Begin(id, {remote = function(kind, a, b)
        if IsValid(self) then self:LaunchEvent(id, entry, kind, a, b) end
    end})
    self:Push("stage", {id = id, stage = "connect", p = -1})
    local W = UG.WebGames
    local create = W and W.Create or UG.Games.Create
    create(id, self.Stage, function(panel, desc, reason, message)
        if not IsValid(self) or self.Games[id] ~= entry then
            if IsValid(panel) then panel:Remove() end
            return
        end
        entry.loading = false
        if not IsValid(panel) then
            self:DropGame(id)
            if self.GameId ~= id then return end
            if LOCKS[reason] then return self:Push("locked", {id = id, reason = reason, message = message}) end
            return self:Push("failed", {id = id, reason = reason == "busy" and message or nil})
        end
        panel:Dock(FILL)
        panel.Data = {gameId = id}
        panel:SetAlpha(0)
        panel:SetVisible(false)
        entry.panel = panel
        self:Touch(id)
        if L and entry.session then
            L.Bind(entry.session, panel)
        else
            entry.ready = true
        end
        if self.GameId ~= id then return end
        self:ShowGame()
        if entry.ready then self:SendReady(id, entry) end
    end)
end

function HOST:On_handoff(value)
    local id = istable(value) and value.id
    if not validId(id) or id ~= self.GameId then return end
    local entry = self.Games[id]
    if entry and entry.ready and not entry.rampAt then entry.rampAt = RealTime() end
end

function HOST:Ramp(now)
    local entry = self.GameId and self.Games[self.GameId]
    if not entry then return end
    local L = launcher()
    if L and entry.session and not entry.ready and not entry.failed then L.Tick(entry.session) end
    local panel = entry.panel
    if entry.ramped or not IsValid(panel) or not panel:IsVisible() then return end
    if entry.ready and not entry.readySent then self:SendReady(self.GameId, entry) end
    if not entry.rampAt and entry.readySent and now - entry.readySent > 2 then entry.rampAt = now end
    if not entry.rampAt then return end
    local k = math.Clamp((now - entry.rampAt - 0.12) / 0.42, 0, 1)
    if L then k = L.SOFT(k) end
    panel:SetAlpha(math.Round(255 * k))
    if k >= 1 then
        entry.ramped = true
        self:Guard(false)
    end
end

function HOST:LeaveGame()
    self:HideGames(nil)
    self.GameId, self.Playing = nil, nil
    self:Presence()
end

function HOST:On_select(value)
    if istable(value) then self:Launch(value.id) end
end

function HOST:On_back()
    self:LeaveGame()
end

function HOST:On_host(value)
    local x, y, w, h = rectOf(value, self.Scale, ScrW(), ScrH())
    local on = w > 1 and h > 1
    if on then
        self.Hole = {x = x, y = y, w = w, h = h}
        self:Place()
    end
    if on == (self.HoleOn == true) then return end
    self.HoleOn = on
    if on then
        self.Stage:MoveToFront()
        self:ShowGame()
    else
        self:LeaveGame()
    end
end

function HOST:MoneyPage(id, callback)
    local page = self.Money[id]
    if IsValid(page) then return callback(page) end
    local gen = self.Gen
    local function make()
        if not IsValid(self) or self.Gen ~= gen or not vgui.GetControlTable(MONEY[id]) then return end
        page = self.Money[id]
        if not IsValid(page) then
            page = vgui.Create(MONEY[id], self.MoneyBox)
            page:Dock(FILL)
            page.Data = {navId = id}
            if page.SetData then page:SetData(page.Data) end
            page:SetVisible(false)
            self.Money[id] = page
        end
        callback(page)
    end
    if vgui.GetControlTable(MONEY[id]) then return make() end
    MutinyDelivery.Require(MONEY_MODULE[id], make)
end

function HOST:HideMoney(except)
    for id, page in pairs(self.Money) do
        if id ~= except and IsValid(page) and page:IsVisible() then
            if page.OnSwitchedFrom then page:OnSwitchedFrom() end
            page:SetVisible(false)
        end
    end
end

function HOST:On_panel(value)
    local id = istable(value) and value.id
    if not MONEY[id] then
        self.MoneyId = nil
        self:HideMoney(nil)
        self.MoneyBox:SetVisible(false)
        return
    end
    local x, y, w, h = rectOf(value, self.Scale, ScrW(), ScrH())
    if w <= 1 or h <= 1 then return end
    self.MoneyRect = {x = x, y = y, w = w, h = h}
    self:Place()
    self.MoneyBox:SetVisible(value.cover ~= true)
    self.MoneyBox:MoveToFront()
    self.MoneyId = id
    self:MoneyPage(id, function(page)
        if self.MoneyId ~= id then return end
        self:HideMoney(id)
        if page:IsVisible() then return end
        page:SetVisible(true)
        if page.OnSwitchedTo then page:OnSwitchedTo(page.Data) end
    end)
end

function HOST:CurrencyChanged(mode, old)
    if old ~= nil and old ~= mode then
        for _, entry in pairs(self.Games) do
            if IsValid(entry.panel) and entry.panel.OnCurrencyChanged then entry.panel:OnCurrencyChanged(mode) end
        end
        for _, page in pairs(self.Money) do
            if IsValid(page) and page.OnCurrencyChanged then page:OnCurrencyChanged(mode) end
        end
    end
    local game = self.GameId and findGame(self.GameId)
    if game and not shown(game) then
        self:HideGames(nil)
        self:Push("locked", {id = game.id, reason = "currency", message = "Switch to Cash for this game."})
    end
    self:Live("wallet", walletState)
    if self.Booted and self.Shown then self:Push("rakeback", rakebackState()) end
end

function HOST:MeChanged()
    if not self.Booted or not self.Shown then
        self.Stale = true
        return
    end
    local D = data()
    self:Push("me", {wagered = max(0, num(D and D.Me and D.Me.wagered)), mvp = hasMVP()})
    self:Push("recent", recentRows())
end

function HOST:FeedChanged()
    if not self.Booted or not self.Shown then
        self.Stale = true
        return
    end
    local fresh = {}
    local feed = feedWins()
    for i = #feed, 1, -1 do
        local w = feed[i]
        local key = winKey(w)
        if not self.Seen[key] then
            self.Seen[key] = true
            fresh[#fresh + 1] = w
        end
    end
    local top = topWins()
    local keys = {}
    for i, w in ipairs(top) do keys[i] = winKey(w) end
    local topKey = table.concat(keys, ",")
    local topChanged = topKey ~= self.WinsKey
    self.WinsKey = topKey
    if #fresh == 0 and not topChanged then return end
    Names.Need(sidsOf(top, sidsOf(fresh)), function()
        if not IsValid(self) or not self.Booted then return end
        for _, w in ipairs(fresh) do self:Push("win", winRow(w)) end
        if topChanged then
            self.WinsFaces = facesOf(top)
            self:Push("wins", rows(top))
        end
    end, 2)
end

function HOST:AvatarsArrived()
    if not self.Booted or not self.StateSent then return end
    if not self.Shown then
        self.Stale = true
        return
    end
    local mine = avatarOf(mySid())
    if mine and mine ~= self.MeAvatar then
        self.MeAvatar = mine
        self:Push("me", {avatar = mine})
    end
    local top = topWins()
    local faces = facesOf(top)
    if faces == self.WinsFaces then return end
    for _, w in ipairs(top) do
        if not nameOf(w.sid64) then return end
    end
    self.WinsFaces = faces
    self:Push("wins", rows(top))
end

function HOST:RakebackSynced()
    if not self.Booted then return end
    self:Push("rakeback", rakebackState())
    local claim = self.Claim
    if not claim then return end
    local all = UG.RewardBalances
    local current = istable(all) and all[claim.currency]
    local values = istable(current) and current[claim.bucket] or {}
    local delta = num(values.claimed) - claim.before
    if delta >= 1 then
        self.Claim = nil
        self:Push("claimed", {bucket = claim.bucket, amount = floor(delta), mode = claim.currency})
    elseif RealTime() - claim.at > 12 then
        self.Claim = nil
    end
end

function HOST:On_rakeback_sync()
    if istable(UG.RewardBalances) then self:Push("rakeback", rakebackState()) end
    local now = RealTime()
    if now < (self.SyncAt or 0) then return end
    self.SyncAt = now + 2
    local D = data()
    if D and D.RequestRakeback then D.RequestRakeback() end
end

function HOST:On_claim(value)
    if not istable(value) or (value.bucket ~= "hub" and value.bucket ~= "cabinet") then return end
    local currency = value.mode == "credits" and "credits" or "cash"
    local all = UG.RewardBalances
    local current = istable(all) and all[currency]
    local values = istable(current) and current[value.bucket] or {}
    self.Claim = {bucket = value.bucket, currency = currency, before = num(values.claimed), at = RealTime()}
    net.Start("UnifiedGambling.Rakeback.Claim")
        net.WriteString(value.bucket)
        net.WriteBool(currency == "credits")
    net.SendToServer()
end

function HOST:Job(kind, job)
    local queue = self.Jobs[kind]
    queue.next = job
    self:Pump(kind)
end

function HOST:Pump(kind)
    local queue = self.Jobs[kind]
    if queue.active or not queue.next then return end
    local job = queue.next
    queue.next, queue.active = nil, job
    job.at = SysTime()
    job.step(self, job)
end

function HOST:JobDone(kind, job)
    local queue = self.Jobs[kind]
    if queue.active ~= job then return end
    queue.active = nil
    self:Pump(kind)
end

function HOST:JobEvent(kind, value)
    local job = self.Jobs[kind].active
    if job and job.match(value) then
        job.at = SysTime()
        job.step(self, job, value)
    end
end

function HOST:JobTimeouts()
    local now = SysTime()
    for kind, queue in pairs(self.Jobs) do
        local job = queue.active
        if job and now - job.at > JOB_TIMEOUT then
            queue.active = nil
            if job.fail then job.fail(self, job) end
            self:Pump(kind)
        end
    end
end

local function boardReply(board, want)
    local sort = SORT_BACK[board.sort] or "wagered"
    local me, gameId = mySid(), board.game
    local out, rank, you = list(), 0, nil
    for i, r in ipairs(board.rows) do
        local games, won = floor(num(r.games)), floor(num(r.won))
        if sort ~= "winrate" or games >= WIN_RATE_MIN then
            rank = rank + 1
            local row = {
                rank = rank, player = nameOr(r.sid64), avatar = avatarOf(r.sid64), online = IsValid(player.GetBySteamID64(r.sid64)), self = r.sid64 == me,
                value = num(r.value), games = games, won = won, winrate = games > 0 and won / games or 0,
                wagered = sort == "wagered" and num(r.value) or nil, topGame = findGame(r.plays) and r.plays or nil,
            }
            out[rank] = row
            if row.self then you = {rank = rank, value = row.value, games = row.games, winrate = row.winrate, wagered = row.wagered} end
        elseif r.sid64 == me then
            you = false
        end
    end
    if you == nil and num(board.rank) > 0 then
        you = {rank = floor(num(board.rank)), value = num(board.mine)}
        you[sort == "games" and "games" or sort == "winrate" and "winrate" or "wagered"] = you.value
        local D = data()
        local stats = D and D.Me
        if gameId == "all" and not board.credits and stats and stats.ready then
            you.games = you.games or floor(num(stats.games))
            you.winrate = you.winrate or (num(stats.games) > 0 and num(stats.won) / num(stats.games) or 0)
            you.wagered = you.wagered or num(stats.wagered)
        end
    end
    local game = gameId ~= "all" and findGame(gameId)
    local name = game and game.name or gameId
    return {
        req = want.req, mode = board.credits and "credits" or "cash", game = gameId, sort = sort, rows = out, you = you or nil, unit = UNITS[sort],
        hint = sort == "winrate" and "Min " .. WIN_RATE_MIN .. " games to qualify" or (gameId == "all" and "Top players across every game" or "Top players in " .. name),
        outside = rank > 0 and "Not in the top " .. rank or "Not on the board",
        empty = rank == 0 and {title = "No players ranked yet", sub = gameId == "all" and "Play a game to get on the board" or "Nobody has played " .. name .. " yet"} or nil,
    }
end

function HOST:On_board(value)
    if not istable(value) then return end
    local sort = SORTS[value.sort] or "wagered"
    local game = findGame(value.game) and value.game or "all"
    local credits = value.mode == "credits"
    local want = {req = value.req, sort = sort, game = game, credits = credits}
    self:Job("board", {
        match = function(board) return istable(board) and board.sort == sort and board.game == game and board.credits == credits end,
        step = function(host, job, board)
            local D = data()
            if not board then
                local cached = D and D.Board(sort, game, credits)
                if cached and RealTime() - cached.at < 25 then
                    board = cached
                else
                    D.RequestBoard(sort, game, credits)
                    return
                end
            end
            local sids = {}
            for i, r in ipairs(board.rows) do sids[i] = r.sid64 end
            Names.Need(sids, function()
                if IsValid(host) then host:Push("board", boardReply(board, want)) end
            end)
            host:JobDone("board", job)
        end,
        fail = function(host)
            local mode = credits and "credits" or "cash"
            host:Push("board", {req = want.req, mode = mode, game = game, sort = SORT_BACK[sort], rows = list(), unit = UNITS[SORT_BACK[sort]], outside = "Not on the board", empty = {title = "Leaderboards are busy", sub = "Try again in a moment"}})
        end,
    })
end

local function roundRow(r, global, credits)
    return {
        id = floor(num(r.id)), game = r.game, at = floor(num(r.time)), bet = num(r.bet), paid = num(r.paid), x = num(r.mult), won = r.won == true,
        player = global and nameOr(r.sid64) or myName(), avatar = avatarOf(global and r.sid64 or mySid()), wallet = credits and "credits" or "cash", source = floor(num(r.source)),
    }
end

local function moreAllowed(page)
    return page and page.more and not page.loading and #page.rows % PAGE == 0 and #page.rows < SESSION_ROWS
end

function HOST:On_history(value)
    if not istable(value) then return end
    local global = value.scope == "global"
    local game = findGame(value.game) and value.game or "all"
    local credits = value.mode == "credits"
    local cursor = max(0, floor(num(value.cursor)))
    local req = value.req
    local function reply(host, page)
        local out, sids = list(), {}
        local all = page and page.rows or {}
        for i = cursor + 1, min(#all, cursor + PAGE) do
            out[#out + 1] = all[i]
            sids[#sids + 1] = all[i].sid64
        end
        local more = #all > cursor + #out or (page and page.more == true)
        Names.Need(global and sids or {}, function()
            if not IsValid(host) then return end
            local converted = list()
            for i, r in ipairs(out) do converted[i] = roundRow(r, global, credits) end
            host:Push("history", {
                req = req, scope = global and "global" or "mine", game = game, rows = converted, total = #all, next = more and #converted > 0 and cursor + #converted or nil,
                empty = cursor == 0 and #converted == 0 and {title = global and "No rounds yet" or "No history yet", sub = "Rounds you play show up here", action = "Browse games"} or nil,
            })
        end)
    end
    self:Job("history", {
        match = function(page) return istable(page) and page.global == global and page.game == game and page.credits == credits end,
        step = function(host, job, page)
            local D = data()
            if not page then
                local cached = D.Page(global, game, credits)
                if cursor == 0 then
                    D.RequestHistory(global, game, credits)
                    return
                end
                if cached and #cached.rows > cursor then
                    reply(host, cached)
                    return host:JobDone("history", job)
                end
                if moreAllowed(cached) and #cached.rows == cursor then
                    D.RequestHistory(global, game, credits, true)
                    return
                end
                reply(host, cached)
                return host:JobDone("history", job)
            end
            if page.loading then return end
            reply(host, page)
            host:JobDone("history", job)
        end,
        fail = function(host) reply(host, nil) end,
    })
end

local function sessions(rowsList)
    local out, cur = {}, nil
    for _, r in ipairs(rowsList) do
        local t = num(r.time)
        if cur and cur.sid64 == r.sid64 and cur.start - t <= SESSION_GAP then
            cur.rounds[#cur.rounds + 1] = r
            cur.start = t
            cur.bet = cur.bet + num(r.bet)
            cur.won = cur.won + num(r.paid)
            if r.won then cur.wins = cur.wins + 1 end
        else
            cur = {sid64 = r.sid64, rounds = {r}, start = t, finish = t, bet = num(r.bet), won = num(r.paid), wins = r.won and 1 or 0, id = r.id}
            out[#out + 1] = cur
        end
    end
    return out
end

function HOST:On_sessions(value)
    if not istable(value) then return end
    local global = value.scope == "global"
    local credits = value.mode == "credits"
    local cursor = max(0, floor(num(value.cursor)))
    local req = value.req
    local fresh = cursor == 0
    local function reply(host, page)
        local all = sessions(page and page.rows or {})
        local more = page and page.more == true
        local complete = more and #all > 1 and #all - 1 or #all
        local picked, sids = {}, {}
        for i = cursor + 1, min(complete, cursor + SESSION_PAGE) do
            picked[#picked + 1] = all[i]
            sids[#sids + 1] = all[i].sid64
        end
        Names.Need(global and sids or {}, function()
            if not IsValid(host) then return end
            local out = list()
            for i, s in ipairs(picked) do
                local roundsOut = list()
                for k, r in ipairs(s.rounds) do roundsOut[k] = roundRow(r, global, credits) end
                out[i] = {id = floor(num(s.id)), player = global and nameOr(s.sid64) or myName(), avatar = avatarOf(global and s.sid64 or mySid()), wallet = credits and "credits" or "cash", rounds = roundsOut, start = s.start, ["end"] = s.finish, bet = s.bet, won = s.won, wins = s.wins}
            end
            local hasNext = complete > cursor + #picked or (more and #picked > 0)
            host:Push("sessions", {req = req, scope = global and "global" or "mine", game = "plinko", rows = out, total = complete, next = hasNext and cursor + #picked or nil})
        end)
    end
    self:Job("history", {
        match = function(page) return istable(page) and page.global == global and page.game == "plinko" and page.credits == credits end,
        step = function(host, job, page)
            local D = data()
            if fresh then
                fresh = false
                D.RequestHistory(global, "plinko", credits)
                return
            end
            page = page or D.Page(global, "plinko", credits)
            if page and page.loading then return end
            local all = sessions(page and page.rows or {})
            local complete = page and page.more and #all > 1 and #all - 1 or #all
            if complete < cursor + SESSION_PAGE and moreAllowed(page) then
                D.RequestHistory(global, "plinko", credits, true)
                return
            end
            reply(host, page)
            host:JobDone("history", job)
        end,
        fail = function(host) reply(host, data().Page(global, "plinko", credits)) end,
    })
end

function HOST:Fail(reason)
    if self.Failed then return end
    self.Failed = true
    Web.RetryAt = SysTime() + RETRY_AFTER
    local wasShown, target = self.Shown, self.FallbackTarget or ""
    self:Destroy(true)
    if not wasShown then return end
    if UG.Notify then UG.Notify("The hub did not load. Opening the classic hub.", "warning", 5) end
    local hub = UG.Hub
    if hub and hub.OpenClassic then hub.OpenClassic(target) end
end

function HOST:Think()
    if self.Failed then return end
    local noPiP = not (self.Shown and self.Started)
    if self.MutinyNoPiP ~= noPiP then self.MutinyNoPiP = noPiP end
    if self.Pending then
        if self.Painted then self:Begin() end
        return
    end
    local now = SysTime()
    if self.RevealBy and self.Shown and now >= self.RevealBy then self:Reveal() end
    if self.TicketAt and now - self.TicketAt > TICKET_TIMEOUT then return self:Fail("gate") end
    if self.LoadedAt and not self.Booted and now - self.LoadedAt > BOOT_TIMEOUT then return self:Fail("timeout") end
    if self.LoadedAt and not self.Started and now - self.LoadedAt > START_TIMEOUT then return self:Fail("start") end
    if self.Sounds > 0 and now - (self.SoundAt or 0) >= 1 then self.Sounds, self.SoundAt = 0, now end
    self:Ramp(RealTime())
    self:JobTimeouts()
    self:Flush()
end

function HOST:Paint()
    self.Painted = true
end

function HOST:Show()
    local W = windows()
    if W then W.LastFrame = self end
    if self.Shown then
        self:MakePopup()
        return
    end
    local now = SysTime()
    self.Shown, self.OpenedAt = true, now
    self:SetSize(ScrW(), ScrH())
    self:Place()
    self:SetVisible(true)
    self:MakePopup()
    if IsValid(self.html) then
        self.html:SetVisible(true)
        self.html:RequestFocus()
    end
    if IsValid(self.Boot) then self.Boot.Opened = now end
    if self.HiddenAt and now - self.HiddenAt > LEASE_IDLE and UG.Gate and UG.Gate.Refresh then UG.Gate.Refresh() end
    self.HiddenAt = nil
    if not self.Started and not self.Pending then
        if self.TicketAt and now - self.TicketAt > TICKET_TIMEOUT then self:RequestTicket() end
        if self.LoadedAt then self.LoadedAt = now end
        if self.Booted then
            self.Out, self.StateSent, self.Stale = {}, nil, nil
            self:SendState()
        end
    end
    UG.Frame = self
    local W = UG.Wallet
    if W and W.OnHubOpened then W.OnHubOpened() end
    local D = data()
    if D and D.RequestRakeback then D.RequestRakeback() end
    if UG.Games and UG.Games.RequestCatalog then UG.Games.RequestCatalog() end
    self:Presence()
    if self.Booted and self.Started then
        if self.Stale then
            self:SendState()
        else
            local key = pipKeyState()
            if encode(key) ~= self.PipKeySent then
                self.PipKeySent = encode(key)
                self:Push("state", {pipKey = key})
            end
            self:Push("visible", true)
        end
    end
    self:ShowGame()
    local page = self.MoneyId and self.Money[self.MoneyId]
    if IsValid(page) and page:IsVisible() and page.OnSwitchedTo then page:OnSwitchedTo(page.Data) end
    self:Flush()
    if self.Booted then self:AwaitPaint() end
end

function HOST:Hide(handoff)
    if not self.Shown then return end
    local W = windows()
    if self.MutinyPiP and W then W.ExitPiP(self) end
    self.Shown, self.MutinyNoPiP = false, true
    Web.ClosedAt = RealTime()
    self:Push("visible", false)
    self:Flush()
    for _, entry in pairs(self.Games) do
        local panel = entry.panel
        if IsValid(panel) and panel:IsVisible() and panel.OnSwitchedFrom then panel:OnSwitchedFrom() end
    end
    local page = self.MoneyId and self.Money[self.MoneyId]
    if IsValid(page) and page:IsVisible() and page.OnSwitchedFrom then page:OnSwitchedFrom() end
    self:SetVisible(false)
    if IsValid(self.html) then self.html:SetVisible(false) end
    self:Shutdown()
    self.HiddenAt = SysTime()
    hook.Remove("FinishChat", self)
    timer.Remove(PRESENCE)
    self.Notified = nil
    if UG.Frame == self then UG.Frame = nil end
    if not handoff then
        UG.NotifyMenuClosed()
        local W = UG.Wallet
        if W and W.OnHubClosed then W.OnHubClosed() end
    end
end

function HOST:Escape()
    if not self.Started then return Web.Close() end
    self.html:RunJavascript(ESCAPE)
end

function HOST:Navigate(target)
    local t = targetOf(target)
    self.FallbackTarget = target or ""
    if not t then return end
    if not self.Started then
        self.Target = t
        if self.Booted then self:SendState() end
        return
    end
    self:Push("go", t)
end

function HOST:Teardown()
    if self.TornDown then return end
    self.TornDown = true
    local W = windows()
    if self.MutinyPiP and W and W.Drop then W.Drop(self) end
    local L = launcher()
    for _, entry in pairs(self.Games) do
        if L and entry.session then L.End(entry.session) end
    end
    if self.Shown then
        self.Shown = false
        timer.Remove(PRESENCE)
        for _, entry in pairs(self.Games) do
            if IsValid(entry.panel) and entry.panel:IsVisible() and entry.panel.OnSwitchedFrom then entry.panel:OnSwitchedFrom() end
        end
        if not self.Handoff then
            UG.NotifyMenuClosed()
            local W = UG.Wallet
            if W and W.OnHubClosed then W.OnHubClosed() end
        end
    end
    if UG.Frame == self then UG.Frame = nil end
    if Web.Host == self then Web.Host = nil end
end

function HOST:Destroy(handoff)
    if handoff then self.Handoff = true end
    self:Teardown()
    self:SetVisible(false)
    self:Remove()
end

function HOST:OnRemove()
    self:Teardown()
end

vgui.Register("UnifiedGambling.WebHub.Host", HOST, "EditablePanel")

local function removeClassic()
    local frame = UG.Frame
    if IsValid(frame) and frame ~= Web.Host and frame.Sidebar then
        frame.Handoff = true
        frame:Remove()
    end
end

local function retire()
    local old = Web.Previous
    Web.Previous = nil
    if IsValid(old) and old ~= Web.Host then old:Destroy(true) end
end

function Web.Open(target, force)
    Web.Seen()
    local old = Web.Previous
    if IsValid(old) and old.Shown and (not isstring(target) or target == "") then
        retire()
        return true
    end
    retire()
    if not force and not Web.Wanted() then
        Web.Release()
        return false
    end
    local url = Web.URL()
    if not url then return false end
    target = isstring(target) and target or ""
    local host = Web.Host
    if IsValid(host) and (host.URL ~= url or host.Failed) then
        host:Destroy(true)
        host = nil
    end
    if IsValid(host) and host.Shown then
        local W = windows()
        if host.MutinyPiP and W then
            W.ExitPiP(host)
            if target ~= "" then host:Navigate(target) end
            return true
        end
        if target == "" then
            Web.Close()
            return true
        end
        host:Navigate(target)
        host:MakePopup()
        return true
    end
    removeClassic()
    if IsValid(host) then
        host.FallbackTarget = target
        if target ~= "" then host:Navigate(target) end
        host:Show()
        return true
    end
    host = vgui.Create("UnifiedGambling.WebHub.Host")
    Web.Host = host
    host.FallbackTarget = target
    host:Show()
    host:Load(url, target)
    return true
end

net.Receive(TICKET, function()
    local id, ticket = net.ReadUInt(32), net.ReadString()
    local host = Web.Host
    if IsValid(host) and host.TicketId == id and host.TicketAt then host:Ticket(ticket) end
end)

net.Receive(AVATARS, function()
    local got, now = false, SysTime()
    for _ = 1, net.ReadUInt(7) do
        local sid, hash = net.ReadString(), net.ReadString()
        if Avatars.at[sid] and steamId(sid) then
            Avatars.url[sid] = #hash == 40 and hash:match("^%x+$") and string.format(AVATAR_URL, hash:lower()) or false
            Avatars.at[sid] = now
            got = true
        end
    end
    if not got then return end
    settleNames()
    local host = Web.Host
    if IsValid(host) then host:AvatarsArrived() end
end)

function Web.Close()
    local host = Web.Host
    if IsValid(host) then host:Hide(false) end
end

function Web.Release()
    local host = Web.Host
    Web.Host = nil
    if IsValid(host) then host:Destroy(true) end
end

function Web.ToClassic(target)
    Web.Choose("classic")
    Web.Release()
    local hub = UG.Hub
    if hub and hub.OpenClassic then hub.OpenClassic(target or "") end
end

function Web.FromClassic(frame)
    if not Web.Available() then return end
    Web.RetryAt = nil
    Web.Choose("web")
    local target = classicTarget(frame)
    if IsValid(frame) then
        frame.Handoff = true
        frame:Remove()
    end
    Web.Open(target, true)
end

local function quiet()
    local ply = LocalPlayer()
    return IsValid(ply) and ply:Alive() and not ply:InVehicle() and not ply:IsTyping() and not gui.IsGameUIVisible() and not vgui.CursorVisible() and not IsValid(UG.Frame)
end

function Web.Prewarm()
    if IsValid(Web.Previous) and not Web.Previous.Shown then retire() end
    if IsValid(Web.Host) or IsValid(Web.Previous) or not Web.Wanted() or not Web.Regular() or not quiet() then return false end
    local url = Web.URL()
    if not url then return false end
    local host = vgui.Create("UnifiedGambling.WebHub.Host")
    Web.Host = host
    host.Prewarmed, host.HiddenAt, host.FallbackTarget = true, SysTime(), ""
    host:Load(url, "", true)
    return IsValid(host)
end

function Web.Unload()
    timer.Remove(PREWARM)
    timer.Remove(AVATARS)
    Web.Release()
end

Web.PrewarmAt = SysTime() + PREWARM_AFTER + math.Rand(0, PREWARM_SPREAD)
timer.Create(PREWARM, PREWARM_EVERY, 0, function()
    if SysTime() >= Web.PrewarmAt then Web.Prewarm() end
end)

hook.Add("OnPauseMenuShow", HOOK, function()
    local host = Web.Host
    if IsValid(host) and host.Shown and host:IsVisible() and not host.MutinyPiP then
        host:Escape()
        return false
    end
    if RealTime() - (Web.ClosedAt or -1) < 0.3 then return false end
end)

cvars.AddChangeCallback("mutiny_casino_volume", function()
    local host = Web.Host
    if IsValid(host) then host:VolumeChanged() end
end, HOOK)
cvars.AddChangeCallback("mutiny_casino_muted", function()
    local host = Web.Host
    if IsValid(host) then host:VolumeChanged() end
end, HOOK)

local TOGGLE = {}
local trackOff = Color(62, 62, 62)
local knobColor = Color(150, 150, 150)
local labelColor = Color(225, 225, 225)
local washColor = Color(255, 255, 255, 0)

local function toggleScale()
    return math.Clamp(MutinyUI.MenuScale(), 0.85, 2)
end

function TOGGLE:Init()
    self.Hover, self.Knob, self.Pressed, self.On = 0, 0, false, false
    self:SetCursor("hand")
    self:SetMouseInputEnabled(false)
    self:SetSize(0, 0)
end

function TOGGLE:SetFrame(frame)
    self.Frame = frame
end

function TOGGLE:Measure(k)
    surface.SetFont(MutinyUI.MenuFont(15))
    local lw = surface.GetTextSize("New hub")
    local padL, gap, padR = math.Round(10 * k), math.Round(10 * k), math.Round(10 * k)
    local swW = math.Round(30 * k)
    return padL + lw + gap + swW + padR, lw, swW, padL, gap
end

function TOGGLE:Think()
    local frame = self.Frame
    local volume = IsValid(frame) and frame.MutinyVolumeControl
    local show = IsValid(volume) and volume:IsVisible() and volume.WellH ~= nil and not frame.MutinyPiP and Web.Available()
    local k = toggleScale()
    local w = show and self:Measure(k) or 0
    local x = show and volume:GetPos() - w or 0
    if show then
        local edge = frame.CurrencyToggle
        if not IsValid(edge) or not edge:IsVisible() or edge:GetParent() ~= self:GetParent() then edge = frame.title end
        if IsValid(edge) and edge:GetParent() == self:GetParent() then
            local ex = edge:GetPos()
            local ew = edge == frame.title and select(1, edge:GetContentSize()) or edge:GetWide()
            if x < ex + ew + math.Round(12 * k) then show = false end
        end
    end
    if self.On ~= show then
        self.On = show
        self:SetMouseInputEnabled(show)
        if not show then self:SetSize(0, 0) end
    end
    if not show then return end
    local h = volume:GetTall()
    if self:GetWide() ~= w or self:GetTall() ~= h then self:SetSize(w, h) end
    local px, py = self:GetPos()
    local _, vy = volume:GetPos()
    if px ~= x or py ~= vy then self:SetPos(x, vy) end
    self.WellH = volume.WellH
    local speed = math.min(1, FrameTime() * 14)
    self.Hover = Lerp(speed, self.Hover, self:IsHovered() and 1 or 0)
    self.Knob = Lerp(speed, self.Knob, self.Pressed and 1 or 0)
end

function TOGGLE:Paint(w, h)
    local theme = XeninUI and XeninUI.Theme
    if not self.On or not theme or not self.WellH then return end
    local k = toggleScale()
    local _, lw, swW, padL, gap = self:Measure(k)
    local wellH = self.WellH
    local y = math.floor((h - wellH) / 2)
    local radius = math.Round(6 * k)
    draw.RoundedBox(radius, 0, y, w, wellH, theme.Background)
    if self.Hover > 0.01 then
        washColor.a = 7 * self.Hover
        draw.RoundedBox(radius, 0, y, w, wellH, washColor)
    end
    local cy = math.floor(h / 2)
    local x = padL
    draw.SimpleText("New hub", MutinyUI.MenuFont(15), x, cy, labelColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    x = x + lw + gap
    local trackH = math.Round(16 * k / 2) * 2
    local half = trackH / 2
    local knob = self.Knob
    draw.RoundedBox(half, x, cy - half, swW, trackH, knob > 0.5 and theme.Accent or trackOff)
    local r = half - math.max(1, math.Round(2 * k))
    local kx = math.Round(x + half + (swW - trackH) * knob)
    local shade = knob > 0.5 and 255 or math.Round(Lerp(self.Hover, 150, 205))
    knobColor.r, knobColor.g, knobColor.b = shade, shade, shade
    draw.RoundedBox(r, kx - r, cy - r, r * 2, r * 2, knobColor)
end

function TOGGLE:OnMousePressed(code)
    if code ~= MOUSE_LEFT or self.Pressed or not self.On then return end
    self.Pressed = true
    UG.Audio.PlaySound("garrysmod/ui_click.wav")
    local frame = self.Frame
    timer.Simple(0.16, function()
        if IsValid(frame) then Web.FromClassic(frame) end
    end)
end

vgui.Register("UnifiedGambling.Hub.WebToggle", TOGGLE, "DPanel")

return Web

