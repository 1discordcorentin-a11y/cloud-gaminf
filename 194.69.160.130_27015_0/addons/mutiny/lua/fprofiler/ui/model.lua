-- oink.industries
-- lua source: addons/mutiny/lua/fprofiler/ui/model.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local model =
    {
        realm = "client",
        serverAccess = false,
        frameVisible = false,

        client = {
            status = "Stopped",
            shouldReset = true,
            recordTime = 0,
            sessionStart = nil,
            sessionStartSysTime = nil,
            bottlenecks = {},
            topLagSpikes = {},
            currentSelected = nil,

            focusObj = nil,
            focusStr = "",

            toConsole = nil,

            sourceText = "",
        },

        server = {
            status = "Stopped",
            shouldReset = true,
            bottlenecks = {},
            recordTime = 0,
            sessionStart = nil,
            topLagSpikes = {},
            currentSelected = nil,

            focusObj = nil,
            focusStr = "",

            toConsole = nil,

            sourceText = "",
            fromServer = false,
        },
    }

local updaters = {}

function FProfiler.UI.updateModel(path, value)
    path = istable(path) and path or {path}

    local updTbl = updaters
    local mdlTbl = model
    local key = path[#path]

    for i = 1, #path - 1 do
        mdlTbl = mdlTbl[path[i]]
        updTbl = updTbl and updTbl[path[i]]
    end

    local oldValue = mdlTbl[key]
    mdlTbl[key] = value

    for _, updFunc in ipairs(updTbl and updTbl[key] or {}) do
        updFunc(value, oldValue)
    end
end

function FProfiler.UI.updateCurrentRealm(path, value)
    path = istable(path) and path or {path}

    table.insert(path, 1, model.realm)

    FProfiler.UI.updateModel(path, value)
end

function FProfiler.UI.getModelValue(path)
    path = istable(path) and path or {path}

    local mdlTbl = model
    local key = path[#path]

    for i = 1, #path - 1 do
        mdlTbl = mdlTbl[path[i]]
    end

    return mdlTbl[key]
end

function FProfiler.UI.getCurrentRealmValue(path)
    path = istable(path) and path or {path}

    table.insert(path, 1, model.realm)

    return FProfiler.UI.getModelValue(path)
end

function FProfiler.UI.onModelUpdate(path, func)
    path = istable(path) and path or {path}

    local updTbl = updaters
    local mdlTbl = model
    local key = path[#path]

    for i = 1, #path - 1 do
        mdlTbl = mdlTbl[path[i]]
        updTbl[path[i]] = updTbl[path[i]] or {}
        updTbl = updTbl[path[i]]
    end

    updTbl[key] = updTbl[key] or {}

    table.insert(updTbl[key], func)

    if mdlTbl[key] ~= nil then
        func(mdlTbl[key], mdlTbl[key])
    end
end

function FProfiler.UI.onCurrentRealmUpdate(path, func)
    path = istable(path) and path or {path}

    table.insert(path, 1, "client")
    FProfiler.UI.onModelUpdate(path, function(...)
        if FProfiler.UI.getModelValue("realm") == "server" then return end

        func(...)
    end)

    path[1] = "server"
    FProfiler.UI.onModelUpdate(path, function(...)
        if FProfiler.UI.getModelValue("realm") == "client" then return end

        func(...)
    end)
end

FProfiler.UI.onModelUpdate("realm", function(new, old)
    if not updaters[new] then return end

    for k, funcTbl in pairs(updaters[new]) do
        for _, func in ipairs(funcTbl) do
            func(model[new][k], model[new][k])
        end
    end
end)


