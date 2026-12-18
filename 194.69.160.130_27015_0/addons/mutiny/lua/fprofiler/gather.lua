-- oink.industries
-- lua source: addons/mutiny/lua/fprofiler/gather.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local timeMeasurementFunc = SysTime

local NIL = {}
setmetatable(NIL, {__tostring = function() return "nil" end})

local callcounts = {}

FProfiler.Internal.getCallCounts = function() return callcounts end

function FProfiler.Internal.resetCallCounts()
    callcounts = {}
end

local inclusiveTimes = {}

FProfiler.Internal.getInclusiveTimes = function() return inclusiveTimes end

function FProfiler.Internal.resetInclusiveTimes()
    inclusiveTimes = {}
end

local mostExpensiveSingleCalls = {}

FProfiler.Internal.getMostExpensiveSingleCalls = function() return mostExpensiveSingleCalls end

local mostExpensiveSingleDict = {}

function FProfiler.Internal.resetMostExpensiveSingleCalls()
    for i = 1, 50 do mostExpensiveSingleCalls[i] = {runtime = 0} end
    mostExpensiveSingleDict = {}
end

FProfiler.Internal.resetMostExpensiveSingleCalls()

local functionNames = {}

FProfiler.Internal.getFunctionNames = function() return functionNames end

local recursiveCount = {}

local startTimes = {}

local focusDepth = 0

local function registerFunctionCall(funcInfo)
    local func = funcInfo.func

    callcounts[func] = (callcounts[func] or 0) + 1

    recursiveCount[func] = (recursiveCount[func] or 0) + 1

    local funcname = funcInfo.name or ""
    functionNames[func] = functionNames[func] or {}
    functionNames[func][funcname] = functionNames[func][funcname] or
        { namewhat = funcInfo.namewhat,
          nparams = funcInfo.nparams
        }

    local time = timeMeasurementFunc()

    if recursiveCount[func] == 1 then
        startTimes[func] = time
    end
end

local function registerReturn(funcInfo)
    local time = timeMeasurementFunc()
    local func = funcInfo.func
    local runtime = time - startTimes[func]

    if recursiveCount[func] == 1 then
        inclusiveTimes[func] = (inclusiveTimes[func] or 0) + runtime
    end

    recursiveCount[func] = recursiveCount[func] - 1

    if runtime <= mostExpensiveSingleCalls[50].runtime or recursiveCount[func] > 1 then return end

    if mostExpensiveSingleDict[func] then
        local i = mostExpensiveSingleDict[func]

        if runtime < mostExpensiveSingleCalls[i].runtime then return end

        mostExpensiveSingleCalls[i].runtime = runtime
        mostExpensiveSingleCalls[i].info = funcInfo
        mostExpensiveSingleCalls[i].func = func

        while i > 1 and runtime > mostExpensiveSingleCalls[i - 1].runtime do
            mostExpensiveSingleDict[mostExpensiveSingleCalls[i - 1].func] = i
            mostExpensiveSingleCalls[i - 1], mostExpensiveSingleCalls[i] = mostExpensiveSingleCalls[i], mostExpensiveSingleCalls[i - 1]
            i = i - 1
        end

        mostExpensiveSingleDict[func] = i

        return
    end

    local i = 50
    while i >= 1 and runtime > mostExpensiveSingleCalls[i].runtime do

        if not mostExpensiveSingleCalls[i].func then i = i - 1 continue end
        mostExpensiveSingleDict[mostExpensiveSingleCalls[i].func] = i + 1

        i = i - 1
    end

    mostExpensiveSingleDict[func] = i + 1
    table.insert(mostExpensiveSingleCalls, i + 1,
        {
            func = func,
            runtime = runtime,
            info = funcInfo,
        })

    if mostExpensiveSingleCalls[51].func then
        mostExpensiveSingleDict[mostExpensiveSingleCalls[51].func] = nil
    end
    mostExpensiveSingleCalls[51] = nil
end

local function onLuaEvent(event, focus)
    local info = debug.getinfo(3)
    local func = info.func

    if event == "call" or event == "tail call" then

        if focus == func then focusDepth = focusDepth + 1 end
        if focus and focusDepth == 0 then return end

        registerFunctionCall(info)
    else

        if not recursiveCount[func] or recursiveCount[func] == 0 then return end

        if focus == func then focusDepth = focusDepth - 1 end
        if focus and focusDepth == 0 then return end

        registerReturn(info)
    end
end

function FProfiler.Internal.start(focus)

    table.Empty(startTimes)
    table.Empty(recursiveCount)

    debug.sethook(function(event) onLuaEvent(event, focus) end, "cr")
end

function FProfiler.Internal.stop()
    debug.sethook()
end

function FProfiler.Internal.reset()
    FProfiler.Internal.resetCallCounts()
    FProfiler.Internal.resetInclusiveTimes()
    FProfiler.Internal.resetMostExpensiveSingleCalls()
end

