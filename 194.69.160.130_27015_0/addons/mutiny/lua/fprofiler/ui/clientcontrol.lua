-- oink.industries
-- lua source: addons/mutiny/lua/fprofiler/ui/clientcontrol.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local get, update, onUpdate = FProfiler.UI.getModelValue, FProfiler.UI.updateModel, FProfiler.UI.onModelUpdate

local function restartProfiling()
    if get({"client", "shouldReset"}) then
        FProfiler.Internal.reset()
        update({"client", "recordTime"}, 0)
    end

    local focus = get({"client", "focusObj"})

    update({"client", "sessionStart"}, CurTime())
    update({"client", "sessionStartSysTime"}, SysTime())
    FProfiler.Internal.start(focus)
end

local function stopProfiling()
    FProfiler.Internal.stop()

    local newTime = get({"client", "recordTime"}) + SysTime() - (get({"client", "sessionStartSysTime"}) or 0)

    local mostTime = FProfiler.Internal.getAggregatedResults(100)

    update({"client", "bottlenecks"}, mostTime)
    update({"client", "topLagSpikes"}, FProfiler.Internal.getMostExpensiveSingleCalls())

    update({"client", "recordTime"}, newTime)
    update({"client", "sessionStart"}, nil)
    update({"client", "sessionStartSysTime"}, nil)
end

onUpdate({"client", "status"}, function(new, old)
    if new == old then return end
    (new == "Started" and restartProfiling or stopProfiling)()
end)

onUpdate({"client", "focusStr"}, function(new)
    update({"client", "focusObj"}, FProfiler.funcNameToObj(new))
end)

onUpdate({"client", "currentSelected"}, function(new)
    if not new or not new.info or not new.info.linedefined or not new.info.lastlinedefined or not new.info.short_src then return end

    update({"client", "sourceText"}, FProfiler.readSource(new.info.short_src, new.info.linedefined, new.info.lastlinedefined))
end)

onUpdate({"client", "toConsole"}, function(data)
    if not data then return end

    update({"client", "toConsole"}, nil)
    show(data)

    file.CreateDir("fprofiler")
    file.Write("fprofiler/profiledata.txt", showStr(data))
    MsgC(Color(200, 200, 200), "-----", Color(120, 120, 255), "NOTE", Color(200, 200, 200), "---------------\n")
    MsgC(Color(200, 200, 200), "If the above function does not fit in console, you can find it in data/fprofiler/profiledata.txt\n\n")
end)

function FProfiler.start(focus)
    update({"client", "focusStr"}, tostring(focus))
    update({"client", "focusObj"}, focus)
    update({"client", "shouldReset"}, true)
    update({"client", "status"}, "Started")
end

function FProfiler.stop()
    update({"client", "status"}, "Stopped")
end

function FProfiler.continueProfiling()
    update({"client", "shouldReset"}, false)
    update({"client", "status"}, "Started")
end

