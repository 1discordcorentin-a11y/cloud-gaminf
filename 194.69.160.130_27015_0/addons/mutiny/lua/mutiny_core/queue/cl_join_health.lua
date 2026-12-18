-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/queue/cl_join_health.lua
local CHANNEL = "Mutiny.JoinHealth"
local DELAYS = {1, 10, 30, 120, 300}

MTYJoinHealthRun = (MTYJoinHealthRun or 0) + 1
local run, started = MTYJoinHealthRun, false
local function start()
    if started then return end
    started = true
    for stage, delay in ipairs(DELAYS) do
        timer.Simple(delay, function()
            if run ~= MTYJoinHealthRun or not IsValid(LocalPlayer()) then return end
            if util.NetworkStringToID(CHANNEL) == 0 then return end
            local S = MutinyCabinets and MutinyCabinets.Spectate
            net.Start(CHANNEL)
            net.WriteUInt(stage, 3)
            net.WriteUInt(math.Clamp(math.floor(1 / math.max(RealFrameTime(), .001)), 0, 1023), 10)
            net.WriteUInt(math.Clamp(math.floor(collectgarbage("count")), 0, 4294967295), 32)
            net.WriteBool(jit and jit.arch == "x64")
            net.WriteUInt(math.min(S and #S.pool or 0, 7), 3)
            net.WriteBool(S and S.safety and S.safety.blocked or false)
            net.WriteUInt(math.min(table.Count(MUTINY_WorkshopDL_Mounted or {}), 255), 8)
            net.WriteBool(file.Exists("models/mutiny/halloween_accessories/pumpkin_king_crown.mdl", "GAME"))
            local mc, mq = GetConVar("gmod_mcore_test"), GetConVar("mat_queue_mode")
            local policy = MutinyPerf and MutinyPerf.JoinRendererSafe and (MutinyPerf.RendererPresetSafe and "2" or "1") or "0"
            local rendering = "|r" .. policy
                .. ",m" .. (mc and mc:GetBool() and "1" or "0") .. ",q" .. tostring(mq and mq:GetInt() or 0)
            local t = MUTINY_WorkshopDL_Timing
            local timing = t and ("|t" .. t.scan_ms .. "," .. t.mount_ms .. "," .. t.restore_ms) or ""
            net.WriteString(("v" .. tostring(MUTINY_WorkshopDL_Version or 0) .. ":" .. tostring(MUTINY_WorkshopDL_State or "unavailable") .. timing .. rendering):sub(1, 64))
            net.SendToServer()
        end)
    end
end
hook.Add("InitPostEntity", CHANNEL, function()
    MTYJoinHealthWorldReady = true
    start()
end)
if MTYJoinHealthWorldReady and IsValid(LocalPlayer()) then start() end

