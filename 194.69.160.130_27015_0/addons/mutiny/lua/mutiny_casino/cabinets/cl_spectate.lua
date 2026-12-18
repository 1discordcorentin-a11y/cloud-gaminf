-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/cabinets/cl_spectate.lua
local C = MutinyCabinets.Config
local S = MutinyCabinets.Spectate or {}
if S.Detach then S.Detach() end
MutinyCabinets.Spectate = S
S.pool = S.pool or {}
S.cabs = S.cabs or setmetatable({}, { __mode = "k" })
S.slots = S.slots or {}
S.budget = S.budget or {}
local seedFps = S.budget.fps
S.renderStats = {frames = 0, textureUpdates = 0, textureTotalMs = 0, pressure = 0, deferred = 0}
S.MinFraction = 0.0125
local running = true
local previousFrameAt, previousRenderFrame, frameAverage, textureAverage, badSince, goodSince, nextAdapt = nil, nil, nil, 0, nil, nil, 0
if seedFps and seedFps > 0 then frameAverage = 1 / seedFps end

local function defaultTan()
    local convar = GetConVar and GetConVar("fov_desired")
    local fov = convar and convar:GetFloat() or 90
    if not (fov >= 1 and fov <= 179) then fov = 90 end
    return math.tan(math.rad(fov) / 2) * 0.75
end
S.view = S.view or {origin = Vector(), forward = Vector(1, 0, 0), tan = defaultTan(), frame = -10}

local resolution = C.SpectateRender or {960, 540}
local W, H = resolution[1], resolution[2]
local resized = S.resolution ~= W .. "x" .. H
if resized then
    S.slots = {}
    for _, row in pairs(S.cabs) do row.slot, row.hasFrame = nil, nil end
    S.resolution = W .. "x" .. H
end
local MAX_SLOTS = 12
local TIERS = {60, 30, 20, 15}
local TRICKLE = 5
local BANDS = {0.2, 0.1, 0.045}
local FOCUS_DOT = 0.94
local UPLOAD_BUDGET = 0.006
local REAL_UPLOAD = 0.00005
local HISTORY = 6
local SCREEN_H = C.Screen.h or 17.4375
local SCREEN_RISE = 50
local SYNC = "if(window.CabinetSync)CabinetSync();else if(window.SahurSpectateSync)SahurSpectateSync();else if(window.CabinetState&&CabinetState().ready&&window.MtySpectate)MtySpectate.ready();"
local WARP = [==[(function (g) {
    if (g.CabinetRate) return;
    var rate = 1, every = g.setInterval;
    function patch(w) {
        if (!w || w.CabinetWarp) return;
        var perf = w.performance, realPerf = perf.now.bind(perf), realDate = w.Date.now.bind(w.Date);
        var later = w.setTimeout, repeat = w.setInterval, frame = w.requestAnimationFrame;
        var local = 1, realBase = realPerf(), virtualBase = realBase;
        function now() { return virtualBase + (realPerf() - realBase) * local; }
        function scaled(args, floor) { args = Array.prototype.slice.call(args); args[1] = Math.max(floor, (Number(args[1]) || 0) / local); return args; }
        perf.now = now;
        w.Date.now = function () { return Math.floor(realDate() + now() - realPerf()); };
        w.setTimeout = function () { return later.apply(w, scaled(arguments, 0)); };
        w.setInterval = function () { return repeat.apply(w, scaled(arguments, 4)); };
        if (frame) w.requestAnimationFrame = function (fn) { return frame.call(w, function () { fn(now()); }); };
        w.CabinetWarp = function (value) {
            if (value !== local) { virtualBase = now(); realBase = realPerf(); local = value; }
            try { w.document.getAnimations().forEach(function (a) { if (a.playbackRate !== value) a.playbackRate = value; }); } catch (_) {}
            try { Array.prototype.forEach.call(w.document.querySelectorAll('video,audio'), function (m) { if (m.playbackRate !== value) m.playbackRate = value; }); } catch (_) {}
        };
    }
    function apply(value) {
        rate = value;
        patch(g); g.CabinetWarp(value);
        for (var i = 0; i < g.frames.length; i++) { try { patch(g.frames[i]); g.frames[i].CabinetWarp(value); } catch (_) {} }
    }
    g.CabinetRate = function () { return rate; };
    apply(1);
    every.call(g, function () {
        var s = g.CabinetState ? g.CabinetState() : g.SahurSpectateState ? g.SahurSpectateState() : null;
        var lag = s && s.active ? Number(g.CabinetLag) || 0 : 0;
        var want = s && s.active && (s.queued || lag > 0) ? 3 : 1;
        if (lag > 0 && !s.queued) g.CabinetLag = Math.max(0, lag - 0.2);
        if (want !== rate || want > 1) apply(want);
    }, 100);
}(window));]==]
local cvScreens = CreateClientConVar("mutiny_cabinet_screens", tostring(C.PoolSize), true, false, "Maximum live cabinet screens; 0 shows still cards only", 0, 4)
local cvVolume = CreateClientConVar("mutiny_cabinet_volume", "100", true, false, "Cabinet screen game volume; 0 silences every cabinet", 0, 100)
local visibleList, dueList, visibleCount, dueCount = {}, {}, 0, 0
local nextAudio = 0

local function validResolution(width, height)
    return isnumber(width) and isnumber(height) and width == math.floor(width) and height == math.floor(height)
        and width >= 640 and width <= 1920 and height >= 360 and height <= 1080 and width * 9 == height * 16
end

function S.SetEntryResolution(entry, width, height)
    if not running or not entry or not IsValid(entry.html) or not validResolution(width, height) then return false end
    if entry.width == width and entry.height == height then return true end
    entry.width, entry.height = width, height
    entry.html:SetSize(width, height)
    entry.material, entry.u, entry.v = nil, nil, nil
    entry.frame, entry.nextTexture = nil, nil
    return true
end

function S.SetResolution(width, height)
    if not running or not validResolution(width, height) then return false end
    if W == width and H == height then return true end
    W, H = width, height
    C.SpectateRender = {W, H}
    S.resolution, S.slots = W .. "x" .. H, {}
    for _, row in pairs(S.cabs) do row.slot, row.hasFrame = nil, nil end
    for _, entry in ipairs(S.pool) do
        if IsValid(entry.html) then
            S.SetEntryResolution(entry, W, H)
        end
    end
    return true
end

local function state(cab)
    local s = S.cabs[cab]
    if not s then
        s = {}
        S.cabs[cab] = s
    end
    return s
end
S.State = state

local function viewerPosition()
    local ply = LocalPlayer()
    return IsValid(ply) and ply:EyePos() or EyePos()
end
S.ViewerPosition = viewerPosition

function S.IsCabinet(cab)
    return IsValid(cab) and type(cab.GetOccupant) == "function" and type(cab.GetGameId) == "function"
        and type(cab.GetPos) == "function"
end

local function fitTier(fps, margin)
    local best = 0
    for index, tier in ipairs(C.ScreenBudget.tiers) do
        if fps >= tier.fps + margin then best = index end
    end
    return best
end

if seedFps and C.ScreenBudget and not S.budget.tier then S.budget.tier = fitTier(seedFps, 0) end

function S.UpdateBudget(clock)
    local B, b = C.ScreenBudget, S.budget
    if not B or not frameAverage then return end
    if not system.HasFocus() then b.upSince, b.downSince = nil, nil return end
    local fps = 1 / math.max(frameAverage, 0.001)
    b.fps = fps
    b.since = b.since or clock
    if not b.tier then
        if clock - b.since >= B.settle then b.tier, b.changedAt = fitTier(fps, B.up), clock end
        return
    end
    local live = 0
    for _, entry in ipairs(S.pool) do if entry.ready and not entry.parkedSince then live = live + 1 end end
    local tier = B.tiers[b.tier]
    if tier and fps < tier.fps - B.margin and clock - (b.createdAt or -100) >= B.grace then
        b.upSince = nil
        b.downSince = b.downSince or clock
        if clock - b.downSince >= B.downAfter then
            if b.raisedTo == b.tier and clock - (b.raisedAt or -math.huge) < B.blame then
                b.blocked = b.blocked or {}
                b.blocked[b.tier] = {fps = b.raisedFrom, live = b.raisedLive, untilAt = clock + B.block}
            end
            b.drops = b.lastDrop and clock - b.lastDrop < B.maxCooldown and (b.drops or 0) + 1 or 1
            b.lastDrop, b.downSince, b.changedAt = clock, nil, clock
            b.tier = math.max(0, math.min(b.tier - 1, fitTier(fps, -B.margin)))
            b.upAt = clock + math.min(B.cooldown * 2 ^ (b.drops - 1), B.maxCooldown)
        end
        return
    end
    b.downSince = nil
    local target = b.tier + 1
    local nextTier = B.tiers[target]
    local blocked = b.blocked and b.blocked[target]
    if blocked and (clock >= blocked.untilAt or live >= blocked.live and fps >= blocked.fps + B.retry) then
        b.blocked[target], blocked = nil, nil
    end
    if nextTier and not blocked and clock >= (b.upAt or 0) and fps >= nextTier.fps + B.up and (S.renderStats.pressure or 0) < 2 then
        b.upSince = b.upSince or clock
        if clock - b.upSince >= B.upAfter then
            b.raisedFrom, b.raisedLive, b.raisedTo, b.raisedAt = fps, live, target, clock
            b.tier, b.upSince, b.changedAt = target, nil, clock
            b.upAt = clock + B.upAfter
        end
    else
        b.upSince = nil
    end
end

function S.Budget()
    local B = C.ScreenBudget
    local wanted = math.max(0, cvScreens:GetInt())
    if not B then return wanted end
    local tier = S.budget.tier and B.tiers[S.budget.tier]
    return math.min(wanted, tier and tier.screens or 0)
end

local function canCreate()
    return S.Budget() > 0 and (not C.ScreenBudget or RealTime() >= (S.nextCreate or 0))
end

function S.ViewFraction(distance)
    return SCREEN_H / (2 * S.view.tan * math.max(distance or 0, 1))
end

local function js(entry, code)
    if IsValid(entry.html) then entry.html:Call(code) end
end

local function gameJS(entry, key)
    local game = C.Games[entry.gameId]
    return game and game.js and game.js[key] or ""
end

local function audioJS(entry, level, pan)
    local code = gameJS(entry, "audio")
    entry.audioLevel, entry.audioPan = level, pan
    return code ~= "" and code:format(level, pan) or ""
end

local function pause(entry)
    local code = gameJS(entry, "pause")
    if (entry.audioLevel or 0) > 0 then code = code .. audioJS(entry, 0, entry.audioPan or 0) end
    js(entry, code)
    entry.paused = true
end

local function resume(entry)
    if entry.parkedSince then return end
    entry.paused = nil
    entry.audioAt = math.max(entry.audioAt or 0, RealTime() + ((C.Audio or {}).settle or 0.75))
    js(entry, gameJS(entry, "resume"))
    if S.ApplyView then S.ApplyView(entry, true) end
end

local function slotFor(cab)
    local s = state(cab)
    if s.slot and S.slots[s.slot] and S.slots[s.slot].owner == cab then return S.slots[s.slot] end
    local index
    for i = 1, MAX_SLOTS do
        if not S.slots[i] or not IsValid(S.slots[i].owner) then index = i break end
    end
    if not index then
        local eye, far = viewerPosition(), -1
        for i = 1, MAX_SLOTS do
            local d = S.slots[i].owner:GetPos():DistToSqr(eye)
            if d > far then index, far = i, d end
        end
        local previous = S.cabs[S.slots[index].owner]
        if previous then previous.slot, previous.hasFrame = nil, nil end
    end
    local slot = S.slots[index]
    if not slot then
        local name = "mty_cabinet_rt_" .. W .. "x" .. H .. "_" .. index
        local rt = GetRenderTargetEx(name, W, H, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_NONE, bit.bor(4, 8, 256), 0, IMAGE_FORMAT_RGB888)
        slot = { rt = rt, mat = CreateMaterial(name .. "_m", "UnlitGeneric", { ["$basetexture"] = name, ["$vertexcolor"] = "1" }) }
        S.slots[index] = slot
    end
    slot.owner = cab
    s.slot = index
    return slot
end

local function htmlMaterial(html, w, h)
    local mat = html:GetHTMLMaterial()
    if not mat then return end
    local tex = mat:GetTexture("$basetexture")
    if not tex or tex:Width() < w or tex:Height() < h then return end
    return mat, w / tex:Width(), h / tex:Height()
end
S.HTMLMaterial = htmlMaterial

local function upload(entry, now)
    local frame = FrameNumber()
    if entry.frame == frame then return 0 end
    entry.frame = frame
    local began = SysTime()
    entry.html:UpdateHTMLTexture()
    local seconds = SysTime() - began
    local elapsed = seconds * 1000
    local stats = S.renderStats
    entry.textureUpdates = (entry.textureUpdates or 0) + 1
    entry.textureTotalMs = (entry.textureTotalMs or 0) + elapsed
    entry.textureAverageMs = (entry.textureAverageMs or elapsed) * 0.8 + elapsed * 0.2
    entry.lastTextureMs, entry.lastTextureAt = elapsed, now
    stats.textureUpdates = stats.textureUpdates + 1
    stats.textureTotalMs = stats.textureTotalMs + elapsed
    if elapsed > (stats.maxTextureMs or 0) then stats.maxTextureMs = elapsed end
    if not entry.material then
        local mat, u, v = htmlMaterial(entry.html, entry.width or W, entry.height or H)
        if mat then
            entry.material, entry.u, entry.v = mat, u, v
            entry.materialPresentations = (entry.materialPresentations or 0) + 1
        end
    end
    return seconds
end

local function refreshTexture(entry, now)
    upload(entry, now)
    return entry.material, entry.u, entry.v
end

local function screenOffset(cab, eye, direction)
    local p = cab:GetPos()
    local dx, dy, dz = p.x - eye.x, p.y - eye.y, p.z + SCREEN_RISE - eye.z
    local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
    if not direction then return distance end
    return distance, distance > 0 and (direction.x * dx + direction.y * dy + direction.z * dz) / distance or 1
end

local function localTarget(entry, fraction, focus)
    if not entry.ready then return 2 end
    local tier = fraction >= BANDS[1] and 1 or fraction >= BANDS[2] and 2 or fraction >= BANDS[3] and 3 or 4
    if focus then tier = tier - 1 end
    if not entry.busy then tier = tier + 1 end
    local pressure = S.renderStats.pressure or 0
    tier = tier + (focus and math.max(0, pressure - 1) or pressure)
    local fps = TIERS[math.min(#TIERS, math.max(1, tier))]
    if frameAverage and frameAverage > 0 then
        local cap = 1.15 / frameAverage
        for i, value in ipairs(TIERS) do
            if value <= cap or i == #TIERS then
                if value < fps then fps = value end
                break
            end
        end
    end
    return fps
end

local function localRate(entry, cab, focus)
    return localTarget(entry, S.ViewFraction(screenOffset(cab, viewerPosition())), focus)
end

local function localVisible(entry, now)
    local cab = IsValid(entry.cab) and entry.cab or entry.reserved
    local row = IsValid(cab) and S.cabs[cab]
    return row and now - (row.seenAt or -10) < 0.75 and cab:GetPos():DistToSqr(viewerPosition()) <= C.DrawRange * C.DrawRange
end

local function setRate(entry, fps, now)
    if entry.targetFps == fps then entry.lowerSince = nil return end
    if entry.targetFps and fps < entry.targetFps then
        entry.lowerSince = entry.lowerSince or now
        if now - entry.lowerSince < 0.5 then return end
    end
    entry.lowerSince = nil
    entry.targetFps = fps
    local game = C.Games[entry.gameId]
    if not game then return end
    js(entry, (game.js and game.js.fps or "window.CabinetSetMaxRenderFps&&CabinetSetMaxRenderFps(%d);"):format(fps))
end

local function govern(clock, stats)
    if not frameAverage then return end
    local share = frameAverage > 0 and textureAverage / frameAverage or 0
    stats.uploadShare = share
    local live = visibleCount > 0
    local bad = share > 0.25 or frameAverage > 0.025 and (share > 0.08 or live)
    local good = share < 0.12 and (frameAverage < 0.020 or not live and share < 0.04)
    if bad then
        goodSince, badSince = nil, badSince or clock
        if clock >= nextAdapt and clock - badSince >= 1 and stats.pressure < 3 then stats.pressure, badSince, nextAdapt = stats.pressure + 1, nil, clock + 2 end
    elseif good then
        badSince, goodSince = nil, goodSince or clock
        if clock >= nextAdapt and clock - goodSince >= (stats.pressure >= 3 and 12 or 4) and stats.pressure > 0 then stats.pressure, goodSince, nextAdapt = stats.pressure - 1, nil, clock + 3 end
    else
        badSince = nil
    end
end

function S.AudioMaster()
    local lose = GetConVar("snd_mute_losefocus")
    if lose and lose:GetBool() and not system.HasFocus() then return 0 end
    local master = cvVolume:GetFloat() / 100
    local casino = UnifiedGambling and UnifiedGambling.Audio and UnifiedGambling.Audio.GetVolume
    if casino then master = master * (tonumber(casino()) or 1) end
    return master > 0 and math.min(1, master) or 0
end

function S.AudioLevel(entry, distance, now, master, duck)
    local A = C.Audio or {}
    if master <= 0 or duck <= 0 or not entry.ready or entry.paused or not IsValid(entry.cab) or now < (entry.audioAt or math.huge) then return 0 end
    local near, far = A.near or 80, A.far or 640
    local t = math.min(1, math.max(0, (distance - near) / (far - near)))
    local level = (A.max or 0.8) * (1 - t) * (1 - t) * master * duck
    local row = S.cabs[entry.cab]
    if row and now - (row.occludedAt or -10) < 0.25 then level = level * (A.occluded or 0.3) end
    return math.floor(level * 10000 + 0.5) / 10000
end

function S.AudioPan(cab, eye, direction)
    local p = cab:GetPos()
    local dx, dy, fx, fy = p.x - eye.x, p.y - eye.y, direction.x, direction.y
    local length = math.sqrt((dx * dx + dy * dy) * (fx * fx + fy * fy))
    if length < 0.001 then return 0 end
    local side = math.min(1, math.max(-1, (fy * dx - fx * dy) / length))
    return math.floor(side * ((C.Audio or {}).pan or 0.8) * 100 + 0.5) / 100
end

function S.AudioChanged(entry, level, pan)
    local last = entry.audioLevel or 0
    if level == 0 or last == 0 then return level ~= last end
    return math.abs(level - last) >= math.max(0.0002, last * 0.15) or math.abs(pan - (entry.audioPan or 0)) >= 0.05
end

function S.UpdateAudio(now, frame, eye, direction)
    if now < nextAudio or #S.pool == 0 then return end
    nextAudio = now + ((C.Audio or {}).interval or 0.1)
    local master = S.AudioMaster()
    local ui = MutinyCabinets.UI
    local seated = ui and IsValid(ui.Cabinet) and ui.Cabinet or nil
    local hub = UnifiedGambling and UnifiedGambling.Frame
    local duck = (seated or IsValid(hub) and hub:IsVisible()) and ((C.Audio or {}).duck or 0.25) or 1
    for _, entry in ipairs(S.pool) do
        local level, pan = 0, entry.audioPan or 0
        if entry.visibleFrame == frame and entry.cab ~= seated then
            level = S.AudioLevel(entry, entry.viewDistance or math.huge, now, master, duck)
            if level > 0 then pan = S.AudioPan(entry.cab, eye, direction) end
        end
        if S.AudioChanged(entry, level, pan) then
            local code = audioJS(entry, level, pan)
            if code ~= "" then js(entry, code) end
        end
    end
end

hook.Add("PreRender", "MutinyCabinets.LocalTextures", function()
    if previousRenderFrame == FrameNumber() then return end
    local frame = FrameNumber()
    previousRenderFrame = frame
    local clock, now = SysTime(), RealTime()
    if previousFrameAt then
        local elapsed = clock - previousFrameAt
        if elapsed > 0 and system.HasFocus() then
            elapsed = math.min(elapsed, 0.25)
            local weight = 1 - math.exp(-elapsed / 0.75)
            frameAverage = frameAverage and frameAverage * (1 - weight) + elapsed * weight or elapsed
        end
    end
    previousFrameAt = clock
    S.UpdateBudget(clock)
    local stats = S.renderStats
    stats.frames, stats.frameAverageMs = stats.frames + 1, (frameAverage or 0) * 1000
    govern(clock, stats)
    local view = S.view
    local fresh = view.frame >= frame - 3
    local eye = fresh and view.origin or EyePos()
    local direction = fresh and view.forward or EyeVector()
    local viewer = viewerPosition()
    local range = C.DrawRange * C.DrawRange
    local focused, focusScore
    local count = 0
    for _, entry in ipairs(S.pool) do
        local cab = IsValid(entry.cab) and entry.cab or entry.reserved
        local row = IsValid(cab) and S.cabs[cab]
        if row and not entry.parkedSince and IsValid(entry.html) and now - (row.seenAt or -10) < 0.75 and cab:GetPos():DistToSqr(viewer) <= range then
            local distance, score = screenOffset(cab, eye, direction)
            count = count + 1
            visibleList[count] = entry
            entry.viewDistance, entry.visibleFrame = distance, frame
            if score >= FOCUS_DOT and (not focusScore or score > focusScore) then focused, focusScore = entry, score end
        end
    end
    for i = count + 1, visibleCount do visibleList[i] = nil end
    visibleCount = count
    local ui = MutinyCabinets.UI
    local primary
    if (stats.pressure or 0) >= 3 and not (ui and IsValid(ui.Cabinet)) then
        primary = focused
        for i = 1, primary and 0 or count do
            local entry = visibleList[i]
            if entry.ready and (not primary or entry.viewDistance < primary.viewDistance) then primary = entry end
        end
    end
    local hold = (stats.pressure or 0) >= 3
    local due, rateSum = 0, 0
    for i = 1, count do
        local entry = visibleList[i]
        entry.held = hold and entry ~= primary and entry.ready or nil
        if entry.ready and entry.paused then resume(entry) end
        local fps = entry.held and (entry.gameId == "lesahur" and TIERS[#TIERS] or TRICKLE) or localTarget(entry, S.ViewFraction(entry.viewDistance), entry == focused)
        if entry.ready then
            setRate(entry, fps, now)
            fps = entry.targetFps or fps
        end
        rateSum = rateSum + fps
        entry.interval = 1 / fps
        if entry.ready and now + 0.000001 >= (entry.nextTexture or now) then
            due = due + 1
            local key = entry == focused and -math.huge or entry.nextTexture or now
            local slot = due
            while slot > 1 and (dueList[slot - 1] == focused and -math.huge or dueList[slot - 1].nextTexture or now) > key do
                dueList[slot] = dueList[slot - 1]
                slot = slot - 1
            end
            dueList[slot] = entry
        end
    end
    for i = due + 1, dueCount do dueList[i] = nil end
    dueCount = due
    local allowance = frameAverage and math.max(1, math.ceil(rateSum * frameAverage - 0.001)) or due
    local budget = math.min(UPLOAD_BUDGET, (frameAverage or 0.016) * 0.12)
    local began = SysTime()
    local real, spent = 0, 0
    for i = 1, due do
        local entry = dueList[i]
        if i > 1 and (real >= allowance or spent >= budget) then
            stats.deferred = stats.deferred + due - i + 1
            break
        end
        local deadline, interval = entry.nextTexture or now, entry.interval
        entry.nextTexture = deadline + (math.floor(math.max(0, now - deadline) / interval) + 1) * interval
        local seconds = upload(entry, now)
        if seconds > REAL_UPLOAD then real = real + 1 end
        spent = spent + seconds
    end
    local elapsed = SysTime() - began
    textureAverage = textureAverage * 0.9 + elapsed * 0.1
    stats.textureFrameAverageMs, stats.visible, stats.focusGame, stats.uploads = textureAverage * 1000, count, focused and focused.gameId or nil, real
    S.UpdateAudio(now, frame, eye, direction)
end)

local function snapshot(cab, entry)
    if not IsValid(cab) or not IsValid(entry.html) then return end
    local mat, u, v = refreshTexture(entry, RealTime())
    if not mat then return end
    local slot = slotFor(cab)
    render.PushRenderTarget(slot.rt, 0, 0, W, H)
    cam.Start2D()
    surface.SetDrawColor(255, 255, 255, 255)
    surface.SetMaterial(mat)
    surface.DrawTexturedRectUV(0, 0, W, H, 0, 0, u, v)
    cam.End2D()
    render.PopRenderTarget()
    state(cab).hasFrame = true
    state(cab).frameAt = RealTime()
    entry.snapshotAt = RealTime()
end

local function bindEntry(entry)
    local html = entry.html
    if not IsValid(html) then return end
    html:AddFunction("MtySpectate", "ready", function()
        if entry.ready then return end
        entry.ready = true
        entry.error = nil
        if entry.viewIdentity and S.StartView then S.StartView(entry) end
        if S.ApplyView then S.ApplyView(entry, true) end
        timer.Simple(0, S.Pump)
    end)
    html:AddFunction("MtySpectate", "busy", function() entry.busy = true end)
    html:AddFunction("MtySpectate", "idle", function()
        entry.busy = false
        entry.capture = true
    end)
    html:AddFunction("MtySpectate", "failed", function(message)
        entry.busy, entry.capture, entry.retire = false, true, true
        entry.error = tostring(message or "Replay failed"):sub(1, 160)
    end)
end

local function attach(entry)
    local html = entry.html
    html.OnBeginLoadingDocument = function()
        local s = IsValid(entry.cab) and S.cabs[entry.cab]
        if entry.round and s and s.latest == entry.round and not s.pending then s.pending = s.latest end
        entry.round, entry.busy = nil, false
        entry.ready = false
        entry.material, entry.u, entry.v, entry.targetFps = nil, nil, nil, nil
        entry.viewInjected, entry.viewSequence, entry.viewGeneration = nil, nil, nil
        entry.viewStarted, entry.audioLevel, entry.audioPan, entry.audioAt = nil, nil, nil, nil
        entry.warp = nil
        bindEntry(entry)
    end
    html.OnDocumentReady = function()
        bindEntry(entry)
        html:Call(SYNC)
    end
    bindEntry(entry)
end

local function removeEntry(entry)
    for i = #S.pool, 1, -1 do
        if S.pool[i] == entry then table.remove(S.pool, i) end
    end
    local function detach(cab)
        local s = IsValid(cab) and S.cabs[cab]
        if s and s.live == entry then
            s.live = nil
            if entry.error and s.latest and not s.pending and (s.retries or 0) < 3 then
                s.retries = (s.retries or 0) + 1
                s.retryAt = RealTime() + 2 ^ s.retries
                s.pending = s.latest
            end
        end
    end
    detach(entry.cab)
    if entry.reserved ~= entry.cab then detach(entry.reserved) end
    if IsValid(entry.html) then entry.html:Remove() end
end

local function release(entry)
    local cab = IsValid(entry.cab) and entry.cab or entry.reserved
    local row = IsValid(cab) and S.cabs[cab]
    if entry.ready and entry.material and IsValid(entry.cab) and not entry.error then snapshot(entry.cab, entry) end
    removeEntry(entry)
    if row and row.latest and not row.pending then row.pending = row.latest end
end

function S.Stop(cab)
    local state = S.cabs[cab]
    if not state then return end
    state.pending = nil
    if state.live and (state.live.cab == cab or state.live.reserved == cab) then removeEntry(state.live) end
end

local function newEntry(gameId)
    local game = C.Games[gameId]
    if not game or not game.spectate or not canCreate() then return end
    if C.ScreenBudget then
        S.nextCreate = RealTime() + C.ScreenBudget.create
        S.budget.createdAt = SysTime()
    end
    local html = vgui.Create("DHTML")
    html:SetSize(W, H)
    html:SetPos(0, 0)
    html:SetPaintedManually(true)
    html:SetMouseInputEnabled(false)
    html:SetKeyboardInputEnabled(false)
    html:SetAllowLua(false)
    html.ConsoleMessage = function() end
    local entry = { html = html, gameId = gameId, url = game.spectate, ready = false, busy = false, used = RealTime(), width = W, height = H }
    attach(entry)
    html:OpenURL(game.spectate)
    S.pool[#S.pool + 1] = entry
    return entry
end

local function free(entry)
    return not entry.busy and not entry.capture
end

local function reservedElsewhere(entry, cab)
    local other = entry.reserved
    if not IsValid(other) or other == cab then return false end
    local s = S.cabs[other]
    return s ~= nil and s.pending ~= nil
end

local function available(entry, cab)
    return free(entry) and not entry.parkedSince and not reservedElsewhere(entry, cab)
        and (entry.cab == cab or not localVisible(entry, RealTime()))
end

local function pickEntry(gameId, cab, limit)
    local s = state(cab)
    if s.live and (s.live.cab == cab or s.live.reserved == cab) and s.live.gameId == gameId and IsValid(s.live.html) then
        if s.live.parkedSince then return end
        if not s.live.busy or C.Games[gameId].continuous or s.live.round and s.live.ready then return s.live end
        return
    end
    local best
    for _, entry in ipairs(S.pool) do
        if entry.gameId == gameId and available(entry, cab) and (not best or entry.used < best.used) then best = entry end
    end
    if best then
        if IsValid(best.cab) and best.cab ~= cab then
            if not canCreate() then return end
            removeEntry(best)
            return newEntry(gameId)
        end
        return best
    end
    if #S.pool < limit then return newEntry(gameId) end
    if not canCreate() then return end
    for _, entry in ipairs(S.pool) do
        if entry.gameId ~= gameId and available(entry, cab) then
            removeEntry(entry)
            return newEntry(gameId)
        end
    end
end

function S.StartView(entry)
    if not running or not entry.ready or entry.viewStarted or entry.parkedSince or not IsValid(entry.cab) or not IsValid(entry.html) then return end
    entry.viewStarted, entry.paused = true, nil
    entry.audioAt = RealTime() + ((C.Audio or {}).settle or 0.75)
    setRate(entry, localRate(entry, entry.cab, false), RealTime())
    js(entry, gameJS(entry, "resume"))
end

function S.EnsureView(cab, identity)
    if not running or not S.IsCabinet(cab) or not identity or not IsValid(identity.owner)
        or cab:GetOccupant() ~= identity.owner or cab:GetGameId() ~= identity.game or not C.Games[identity.game]
        or cab:GetPos():DistToSqr(viewerPosition()) > C.SpectateRange * C.SpectateRange then return end
    local s = state(cab)
    local owner = identity.owner:SteamID64()
    local previousGeneration, previousOwner = s.viewGeneration or s.latest and s.latest.generation, s.viewOwner or s.latest and s.latest.owner
    if previousGeneration and (previousGeneration ~= identity.generation or previousOwner ~= owner) then
        S.Stop(cab)
        s.latest, s.pending, s.hasFrame, s.win, s.revision = nil, nil, nil, nil, nil
    end
    s.viewGeneration, s.viewOwner, s.gameId = identity.generation, owner, identity.game
    if RealTime() - (s.seenAt or -10) >= 1 then return end
    local limit = S.Budget()
    if limit == 0 then return end
    local entry = s.live
    if not entry or not IsValid(entry.html) or entry.gameId ~= identity.game then
        entry = pickEntry(identity.game, cab, limit)
        if not entry then return end
        if IsValid(entry.cab) and entry.cab ~= cab then
            local previous = S.cabs[entry.cab]
            if previous and previous.live == entry then previous.live = nil end
        end
        if IsValid(entry.reserved) and entry.reserved ~= cab then
            local previous = S.cabs[entry.reserved]
            if previous and previous.live == entry then previous.live = nil end
        end
        entry.cab, entry.reserved, entry.used, entry.drawnAt = cab, nil, RealTime(), RealTime()
        entry.round, entry.viewStarted = nil, nil
        s.live = entry
    end
    if entry.reserved == cab then entry.cab, entry.reserved = cab, nil end
    if not entry.round and not s.pending and s.latest and s.latest.generation == identity.generation and s.latest.owner == owner then s.pending = s.latest end
    entry.viewIdentity = {generation = identity.generation, owner = owner, revision = identity.revision, roundId = identity.value and identity.value.roundId or ""}
    if entry.ready then S.StartView(entry) end
    return entry
end

local function priority(cab, round, eye, dir)
    local p = cab:GetPos()
    local dx, dy, dz = p.x - eye.x, p.y - eye.y, p.z + 50 - eye.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    local score = -dist
    if dist > 1 and (dir.x * dx + dir.y * dy + dir.z * dz) / dist > 0.9 then score = score + 600 end
    if round.kind ~= "" then score = score + 400 end
    local s = S.cabs[cab]
    if s and s.seenAt and RealTime() - s.seenAt < 1 then score = score + 1000 end
    if s and not s.hasFrame then score = score + 800 end
    score = score + math.min(600, (RealTime() - round.at) * 30)
    return score
end

local function feed(entry, cab, round)
    local game = C.Games[entry.gameId]
    local s = state(cab)
    if entry.cab ~= cab and IsValid(entry.cab) then
        local previous = S.cabs[entry.cab]
        if previous and previous.live == entry then previous.live = nil end
    end
    if IsValid(entry.reserved) and entry.reserved ~= cab then
        local previous = S.cabs[entry.reserved]
        if previous and previous.live == entry then previous.live = nil end
    end
    if entry.cab ~= cab or not entry.audioAt then entry.audioAt = RealTime() + ((C.Audio or {}).settle or 0.75) end
    entry.cab = cab
    entry.reserved = nil
    entry.busy = true
    entry.capture = nil
    entry.paused = nil
    entry.used = RealTime()
    entry.drawnAt = RealTime()
    entry.round = round
    entry.nextTexture = 0
    s.live = entry
    s.showWin = round.win
    s.pending = nil
    s.delayed = (round.age or 0) > 10
    s.startedAt = RealTime()
    local occupant = cab:GetOccupant()
    local name = IsValid(occupant) and occupant:Nick() or (IsValid(LocalPlayer()) and LocalPlayer():Nick() or "")
    local quoted = util.TableToJSON({ name }):sub(2, -2)
    local fps = localRate(entry, cab, false)
    entry.targetFps, entry.lowerSince = fps, nil
    local warps = not game.continuous and entry.gameId ~= "lesahur"
    local warp = warps and not entry.warp and WARP or ""
    entry.warp = true
    local lag = math.Clamp((round.age or 0) + RealTime() - (round.at or RealTime()), 0, 30)
    if warps then warp = warp .. string.format("window.CabinetLag=%.2f;", lag >= 1 and lag or 0) end
    js(entry, warp .. gameJS(entry, "resume") ..(game.js.fps or "window.CabinetSetMaxRenderFps&&CabinetSetMaxRenderFps(%d);"):format(fps) .. "window." .. game.feed .. "&&window." .. game.feed .. "('" .. round.payload .. "','" .. round.kind .. "'," .. quoted .. ");")
    if S.ApplyView then S.ApplyView(entry, true) end
end

local function remember(cab, s, round)
    local occupant = cab:GetOccupant()
    local owner = round.owner or IsValid(occupant) and occupant.SteamID64 and occupant:SteamID64() or ""
    if s.historyOwner ~= owner or s.historyGame ~= round.gameId or not s.history then
        s.history, s.historyOwner, s.historyGame = {}, owner, round.gameId
    end
    table.insert(s.history, 1, {win = tonumber(round.win) or 0, kind = round.kind, at = RealTime()})
    for i = #s.history, HISTORY + 1, -1 do s.history[i] = nil end
end

function S.Accept(cab, round)
    if not S.IsCabinet(cab) then return end
    local selected = cab:GetGameId()
    if IsValid(cab:GetOccupant()) and selected ~= round.gameId then return end
    local s = state(cab)
    if s.revision and round.revision and s.revision == round.revision then return end
    if s.gameId ~= round.gameId then
        S.Stop(cab)
        s.hasFrame, s.win, s.slot = nil, nil, nil
    end
    s.revision = round.revision or s.revision
    s.latest, s.pending, s.gameId = round, round, round.gameId
    s.echo, s.lastRoundAt, s.retries, s.retryAt = not IsValid(cab:GetOccupant()), RealTime(), 0, nil
    remember(cab, s, round)
    S.Pump()
end

local pumpScores = {}
local function byPumpScore(a, b) return pumpScores[a] > pumpScores[b] end

function S.Pump()
    if not running then return end
    local limit = S.Budget()
    if limit == 0 then return end
    local waiting = {}
    local now, eye = RealTime(), viewerPosition()
    for cab, s in pairs(S.cabs) do
        if not S.IsCabinet(cab) then
            S.cabs[cab] = nil
        elseif s.pending and (not s.retryAt or now >= s.retryAt) and not (s.live and s.live.parkedSince) then
            if cab:GetPos():DistToSqr(eye) <= C.DrawRange * C.DrawRange and (s.seenAt and now - s.seenAt < 1 or s.echo) then waiting[#waiting + 1] = cab end
        end
    end
    if #waiting > 1 then
        local dir = EyeVector()
        for _, cab in ipairs(waiting) do pumpScores[cab] = priority(cab, S.cabs[cab].pending, eye, dir) end
        table.sort(waiting, byPumpScore)
        for cab in pairs(pumpScores) do pumpScores[cab] = nil end
    end
    for _, cab in ipairs(waiting) do
        local s = S.cabs[cab]
        local round = s.pending
        local entry = round and pickEntry(round.gameId, cab, limit)
        if entry then
            if entry.ready then feed(entry, cab, round)
            else entry.reserved, s.live = cab, entry end
        elseif not (s.live and IsValid(s.live.html) and s.live.gameId == round.gameId
            and (s.live.cab == cab or s.live.reserved == cab)) then
            for _, active in ipairs(S.pool) do
                local other = IsValid(active.cab) and S.cabs[active.cab]
                if active.cab ~= cab and active.busy and not active.retire and other and other.hasFrame
                    and not localVisible(active, now)
                    and (now - (active.drawnAt or 0) > 1 or not s.hasFrame and now - active.used > 8) then
                    active.capture, active.retire = true, true
                    break
                end
            end
        end
    end
end

hook.Add("PostRender", "MutinyCabinets.Capture", function()
    local pumped = false
    for index = #S.pool, 1, -1 do
        local entry = S.pool[index]
        if entry.capture then
            entry.capture = nil
            local cab = entry.cab
            if IsValid(cab) and not entry.error then
                snapshot(cab, entry)
                local s = S.cabs[cab]
                if s and not entry.busy then
                    s.win = s.showWin
                    s.showWin = nil
                end
            end
            if entry.retire or cvScreens:GetInt() == 0 then
                removeEntry(entry)
                pumped = true
            elseif not entry.busy then
                if not localVisible(entry, RealTime()) then pause(entry) end
                pumped = true
            end
        end
    end
    if pumped then timer.Simple(0, S.Pump) end
end)

local scores = {}
local function rank(eye, direction, now)
    for _, entry in ipairs(S.pool) do
        local cab = IsValid(entry.cab) and entry.cab or entry.reserved
        local score = -math.huge
        if S.IsCabinet(cab) then
            local s = S.cabs[cab]
            local distance, dot = screenOffset(cab, eye, direction)
            score = -distance
            if s and now - (s.seenAt or -10) < 1 then score = score + 2000 end
            if dot >= FOCUS_DOT then score = score + 1000 end
            if not entry.parkedSince then score = score + 300 end
        end
        scores[entry] = score
    end
    table.sort(S.pool, function(a, b) return scores[a] > scores[b] end)
    for entry in pairs(scores) do scores[entry] = nil end
end

function S.Maintain()
    if not running then return end
    local now, eye = RealTime(), viewerPosition()
    local limit = S.Budget()
    local syncCab, oldest
    for cab, s in pairs(S.cabs) do
        if not S.IsCabinet(cab) then S.cabs[cab] = nil
        else
            local changed = IsValid(cab:GetOccupant()) and cab:GetGameId() ~= s.gameId
            if changed and s.gameId then
                S.Stop(cab)
                s.hasFrame, s.latest, s.gameId, s.revision, s.slot = nil, nil, nil, nil, nil
            end
            if s.seenAt and now - s.seenAt < 1 and cab:GetPos():DistToSqr(eye) <= C.SpectateRange * C.SpectateRange then
                if IsValid(cab:GetOccupant()) and C.Games[cab:GetGameId()]
                    and now >= (s.nextSync or 0) and (not oldest or (s.nextSync or 0) < oldest) then syncCab, oldest = cab, s.nextSync or 0 end
            end
        end
    end
    if syncCab then
        local s = state(syncCab)
        s.nextSync = now + 5
        net.Start("MutinyCabinets.Sync")
        net.WriteEntity(syncCab)
        net.WriteUInt(tonumber(s.revision) or 0, 32)
        net.SendToServer()
    end
    if #S.pool > 1 then rank(eye, EyeVector(), now) end
    local keep = C.ScreenBudget and C.ScreenBudget.release or 0
    for i = #S.pool, 1, -1 do
        local entry = S.pool[i]
        local cab = IsValid(entry.cab) and entry.cab or entry.reserved
        local s = IsValid(cab) and S.cabs[cab]
        local valid = S.IsCabinet(cab)
        local far = not valid or cab:GetPos():DistToSqr(eye) > C.DrawRange * C.DrawRange
        local unseen = not s or now - (s.seenAt or 0) > 1
        local changed = valid and IsValid(cab:GetOccupant()) and cab:GetGameId() ~= entry.gameId
        local expired = not entry.ready and now - entry.used > 120 or entry.busy and now - entry.used > 900
        local held = valid and IsValid(cab:GetOccupant()) and cab:GetOccupant() ~= LocalPlayer()
            and cab:GetGameId() == entry.gameId and cab:GetPos():DistToSqr(eye) <= C.SpectateRange * C.SpectateRange
        local over = i > limit
        if over then entry.parkedSince = entry.parkedSince or now
        elseif entry.parkedSince then
            entry.parkedSince = nil
            if entry.ready and entry.paused and not unseen then resume(entry) end
            if s and s.latest and s.pending == nil and s.live == entry and not entry.round then s.pending = s.latest end
        end
        if not IsValid(entry.html) or changed or expired or far or unseen and not held and now - (s and s.seenAt or entry.used) > 15 then
            if expired then entry.error = "Spectator page timed out" end
            removeEntry(entry)
        elseif over and (not entry.ready or now - entry.parkedSince >= keep) then
            release(entry)
        elseif over then
            if not entry.paused then pause(entry) end
        elseif entry.ready then
            if unseen and not entry.paused then
                if IsValid(entry.cab) then entry.capture = true end
                pause(entry)
            end
        elseif now >= (entry.nextReadyProbe or 0) then
            entry.nextReadyProbe = now + 1
            bindEntry(entry)
            js(entry, SYNC)
        end
    end
    if #S.pool < limit and canCreate() and now >= (S.nextWarm or 0) and frameAverage and frameAverage < 0.025 then
        S.nextWarm = now + 2
        local best, bestDistance
        for _, cab in ipairs(ents.FindByClass("mutiny_cabinet")) do
            local s = S.cabs[cab]
            if s and now - (s.seenAt or -10) < 1 and S.IsCabinet(cab) then
                local owner, id = cab:GetOccupant(), cab:GetGameId()
                if IsValid(owner) and owner ~= LocalPlayer() and C.Games[id] and C.Games[id].spectate and not (s.live and IsValid(s.live.html)) then
                    local distance = cab:GetPos():DistToSqr(eye)
                    if distance <= C.SpectateRange * C.SpectateRange and (not bestDistance or distance < bestDistance) then best, bestDistance = cab, distance end
                end
            end
        end
        local entry = best and newEntry(best:GetGameId())
        if entry then
            entry.reserved = best
            state(best).live = entry
        end
    end
    S.Pump()
end

timer.Create("MutinyCabinets.Spectate", 0.25, 0, function()
    if S.Maintain then S.Maintain() end
end)

hook.Add("EntityRemoved", "MutinyCabinets.Spectate", function(ent, fullUpdate)
    if fullUpdate or ent:GetClass() ~= "mutiny_cabinet" then return end
    local s = S.cabs[ent]
    if s and s.live then s.live.cab = nil end
    S.cabs[ent] = nil
end)

cvars.AddChangeCallback("mutiny_cabinet_screens", function()
    timer.Simple(0, S.Maintain)
end, "MutinyCabinets.Spectate")

function S.ScreenMaterial(cab, hidden, occluded)
    if not S.IsCabinet(cab) then return end
    local s = state(cab)
    local now = RealTime()
    if occluded then s.occludedAt = now end
    if s.gameId and IsValid(cab:GetOccupant()) and s.gameId ~= cab:GetGameId() then
        S.Stop(cab)
        s.hasFrame, s.latest, s.gameId, s.revision, s.slot = nil, nil, nil, nil, nil
    end
    if not hidden then
        if now - (s.seenAt or 0) > 1 then s.nextSync = 0 end
        s.seenAt = now
    end
    local entry = s.live
    if entry and (entry.cab == cab or entry.reserved == cab) and IsValid(entry.html) then
        if not hidden then
            entry.drawnAt = now
            if entry.paused and not entry.parkedSince then resume(entry) end
        end
        if entry.material then return entry.material, entry.u, entry.v end
    end
    if s.hasFrame and s.slot and S.slots[s.slot] and S.slots[s.slot].owner == cab then
        local slot = S.slots[s.slot]
        return slot.mat, W / slot.rt:Width(), H / slot.rt:Height()
    end
end

function S.ScreenStatus(cab)
    if not S.IsCabinet(cab) then return end
    local occupant = cab:GetOccupant()
    if not IsValid(occupant) or occupant == LocalPlayer() then return end
    local s = S.cabs[cab]
    local framed = s and s.hasFrame and s.slot and S.slots[s.slot] and S.slots[s.slot].owner == cab
    local entry = s and s.live
    if entry and IsValid(entry.html) and (entry.cab == cab or entry.reserved == cab) then
        if not entry.ready or not entry.material then return framed and "paused" or "card", "Loading live view", true end
        if entry.parkedSince then return "paused", "Live view paused to keep your FPS smooth" end
        return
    end
    local wanted, budget = cvScreens:GetInt(), S.Budget()
    local note
    if wanted == 0 then note = "Live view off"
    elseif budget == 0 then note = "Live view off to keep your FPS smooth"
    elseif #S.pool >= budget then note = budget < wanted and "Live view paused to keep your FPS smooth" or "Live view paused" end
    if framed then return "paused", note or "Live view paused" end
    if C.ScreenBudget and not S.budget.tier and wanted > 0 then return "card", "Loading live view", true end
    if note then return "card", note end
    if s and s.latest then return "card", "Loading live view", true end
    return "card", "Waiting for the first spin"
end

local function unhook()
    hook.Remove("PreRender", "MutinyCabinets.LocalTextures")
    hook.Remove("PostRender", "MutinyCabinets.Capture")
    hook.Remove("EntityRemoved", "MutinyCabinets.Spectate")
    timer.Remove("MutinyCabinets.Spectate")
    if cvars.RemoveChangeCallback then cvars.RemoveChangeCallback("mutiny_cabinet_screens", "MutinyCabinets.Spectate") end
end

function S.Detach()
    if not running then return end
    running = false
    unhook()
end

for index = #S.pool, 1, -1 do
    local entry = S.pool[index]
    local game = C.Games[entry.gameId]
    if not IsValid(entry.html) or not game or entry.url ~= game.spectate then
        local cab = IsValid(entry.cab) and entry.cab or entry.reserved
        local row = IsValid(cab) and S.cabs[cab]
        removeEntry(entry)
        if row and row.latest and not row.pending then row.pending = row.latest end
    else
        entry.targetFps, entry.lowerSince, entry.frame = nil, nil, nil
        attach(entry)
        if resized then S.SetEntryResolution(entry, W, H) end
    end
end


