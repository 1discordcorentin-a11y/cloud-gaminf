-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/perf/cl_metrics.lua
local SAMPLES = 60
local INTERVAL = 720
local samples = 0
local total = 0

local function Sample()
    total = total + 1 / math.max(FrameTime(), 0.001)
    samples = samples + 1

    if samples < SAMPLES then return end

    hook.Remove("Think", "MutinyPerformance_FPSCollect")
    net.Start("MutinyPerformance_FPSReport")
    net.WriteFloat(total / samples)
    net.SendToServer()
end

timer.Create("MutinyPerformance_FPSReport", INTERVAL, 0, function()
    samples = 0
    total = 0
    hook.Add("Think", "MutinyPerformance_FPSCollect", Sample)
end)

