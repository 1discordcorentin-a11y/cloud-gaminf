-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/delivery/cl_delivery.lua
local D = MutinyDelivery

local net = net
local util = util
local SysTime = SysTime
local CompileString = CompileString
local xpcall = xpcall
local isfunction = isfunction
local istable = istable
local traceback = debug.traceback
local concat = table.concat

local REPORT_MAX = 16
local REPORT_LEN = 240
local PENDING_TIMEOUT = 30

local STAGE = {}
for i, name in ipairs(D.STAGES) do STAGE[name] = i end

local C = D.client or { mods = {}, wait = {}, rx = {}, stale = {}, pending = {}, failed = {}, retried = {}, reported = {}, backlog = {}, reports = 0, ready = false }
D.client = C

local function report(id, version, stage, message)
    message = tostring(message)
    ErrorNoHalt("[MUTINY Delivery] " .. id .. " v" .. version .. " " .. D.STAGES[stage] .. ": " .. message .. "\n")
    local key = id .. " " .. version .. " " .. stage
    if C.reported[key] or C.reports >= REPORT_MAX then return end
    C.reported[key] = true
    C.reports = C.reports + 1
    net.Start(D.NET_REPORT)
    net.WriteString(id)
    net.WriteUInt(version, 32)
    net.WriteUInt(stage, 3)
    net.WriteString(message:sub(1, REPORT_LEN))
    net.SendToServer()
end

local function send(id)
    net.Start(D.NET_REQUEST)
    net.WriteString(id)
    net.SendToServer()
end

local function request(id)
    local t = C.pending[id]
    if t and (not C.ready or C.rx[id] or SysTime() - t < PENDING_TIMEOUT) then return end
    C.pending[id] = SysTime()
    if C.ready then send(id) else C.backlog[#C.backlog + 1] = id end
end

local function call(id, version, fn, module)
    local ok, err = xpcall(fn, traceback, module)
    if not ok then report(id, version, STAGE.callback, err) end
end

local function fail(id, version, stage, message, retry)
    report(id, version, stage, message)
    C.pending[id] = nil
    local key = id .. " " .. version
    if retry and not C.retried[key] then
        C.retried[key] = true
        return request(id)
    end
    C.failed[id] = version
    C.wait[id] = nil
end

local function install(id, r)
    local version = r.version
    local src = util.Decompress(concat(r.parts), r.raw + 1)
    if not src or #src ~= r.raw then return fail(id, version, STAGE.decompress, "decompress", true) end
    if util.SHA256(src) ~= r.hash then return fail(id, version, STAGE.hash, "sha256", true) end
    local fn = CompileString(src, "mutiny/" .. id, false)
    if not isfunction(fn) then return fail(id, version, STAGE.compile, fn) end
    local old = C.mods[id]
    if old then
        C.mods[id] = nil
        local m = old.module
        if istable(m) and isfunction(m.Unload) then
            local ok, err = xpcall(m.Unload, traceback, m)
            if not ok then report(id, old.version, STAGE.unload, err) end
        end
    end
    local ok, module = xpcall(fn, traceback)
    if not ok then return fail(id, version, STAGE.run, module) end
    if module == nil then module = true end
    C.mods[id] = { module = module, version = version }
    C.pending[id] = nil
    C.failed[id] = nil
    if C.stale[id] and C.stale[id] <= version then C.stale[id] = nil end
    local wait = C.wait[id]
    C.wait[id] = nil
    if not wait then return end
    for i = 1, #wait do call(id, version, wait[i], module) end
end

net.Receive(D.NET_CHUNK, function()
    local seq = net.ReadUInt(32)
    local id = net.ReadString()
    local version = net.ReadUInt(32)
    local index = net.ReadUInt(16)
    local count = net.ReadUInt(16)
    local raw, hash
    if index == 1 then
        raw = net.ReadUInt(32)
        hash = net.ReadString()
    end
    local data = net.ReadData(net.ReadUInt(16))
    net.Start(D.NET_ACK)
    net.WriteUInt(seq, 32)
    net.SendToServer()
    local r = C.rx[id]
    if index == 1 then
        r = { version = version, count = count, raw = raw, hash = hash, parts = {}, n = 0 }
        C.rx[id] = r
        C.pending[id] = SysTime()
    elseif not r or r.version ~= version or index ~= r.n + 1 then
        return
    end
    r.n = index
    r.parts[index] = data
    if index < count then return end
    C.rx[id] = nil
    install(id, r)
end)

net.Receive(D.NET_NOTICE, function()
    local kind = net.ReadUInt(2)
    local id = net.ReadString()
    local version = net.ReadUInt(32)
    if kind == D.NOTICE_STALE then
        if version > (C.stale[id] or 0) then C.stale[id] = version end
        return
    end
    C.pending[id] = nil
    C.wait[id] = nil
end)

function D.Require(id, callback)
    if not D.ValidId(id) then error("MutinyDelivery.Require: invalid id " .. tostring(id), 2) end
    if callback ~= nil and not isfunction(callback) then error("MutinyDelivery.Require: callback must be a function", 2) end
    local m = C.mods[id]
    local latest = C.stale[id]
    local failed = C.failed[id]
    local settled = failed ~= nil and (latest == nil or latest <= failed)
    if m and (settled or latest == nil or latest <= m.version) then
        if callback then call(id, m.version, callback, m.module) end
        return
    end
    if settled then return end
    if callback then
        local wait = C.wait[id]
        if not wait then
            wait = {}
            C.wait[id] = wait
        end
        wait[#wait + 1] = callback
    end
    request(id)
end

function D.Get(id)
    local m = C.mods[id]
    return m and m.module or nil
end

local function hello()
    if C.ready then return end
    C.ready = true
    net.Start(D.NET_HELLO)
    net.SendToServer()
    local backlog = C.backlog
    C.backlog = {}
    for i = 1, #backlog do send(backlog[i]) end
end

if not C.ready then
    if IsValid(LocalPlayer()) then hello() else hook.Add("InitPostEntity", "MutinyDelivery", hello) end
end

