-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/cl_workshop.lua
local ADDON_IDS = {
    "119222908"
}

for _, id in ipairs(MUTINY_WORKSHOP_DEFERRED.Mount) do
    ADDON_IDS[#ADDON_IDS + 1] = id
end

local REFRESH_PLACEHOLDER = "models/props_junk/popcan01a.mdl"
local MAX_TRIES = 3
local RETRY_DELAY = 30
local MOUNT_GAP = 1

MUTINY_WorkshopDL_Version = 5
MUTINY_WorkshopDL_Mounted = MUTINY_WorkshopDL_Mounted or {}
MUTINY_WorkshopDL_Run = (MUTINY_WorkshopDL_Run or 0) + 1
MUTINY_WorkshopDL_State = "waiting_for_world"
MUTINY_WorkshopDL_Timing = {scan_ms = 0, mount_ms = 0, restore_ms = 0}

local run = MUTINY_WorkshopDL_Run
local queue, tries = {}, {}
local busy, started = false, false
local timing = MUTINY_WorkshopDL_Timing

local function recordTime(key, began)
    timing[key] = math.min(65535, timing[key] + math.max(0, math.floor((SysTime() - began) * 1000 + 0.5)))
end

local function collectBroken()
    local valid, broken = {}, {}
    for _, ent in ipairs(ents.GetAll()) do
        local mdl = not ent:IsPlayer() and not ent.m_sAccOwner and ent:GetModel()
        local key = mdl and string.lower(mdl)
        if key and string.sub(key, 1, 7) == "models/" then
            if valid[key] == nil then
                valid[key] = util.IsValidModel(mdl)
            end
            if not valid[key] then
                broken[ent] = mdl
            end
        end
    end
    return broken
end

local function reapplyModels(broken, files)
    local mdlSet = {}
    for _, f in ipairs(files) do
        if string.sub(f, -4) == ".mdl" then
            mdlSet[string.lower(f)] = true
        end
    end

    for ent, mdl in pairs(broken) do
        if IsValid(ent) and mdlSet[string.lower(mdl)] then
            ent:SetModel(REFRESH_PLACEHOLDER)

            timer.Simple(0.1, function()
                if not IsValid(ent) then return end
                local began = SysTime()
                ent:SetModel(mdl)
                ent:SetupBones()
                recordTime("restore_ms", began)
            end)
        end
    end
end

local function reapplyAccessories()
    for _, ply in ipairs(player.GetAll()) do
        local waiting = {}
        for id, cs in pairs(ply.SH_Accessories or {}) do
            if IsValid(cs) and cs.m_bAwaitingContent and util.IsValidModel(cs.m_sModel) then
                waiting[#waiting + 1] = id
            end
        end

        for _, id in ipairs(waiting) do
            ply:SH_RemoveAccessory(id)
            ply:SH_AddAccessory(id, true)
        end
    end
end

local runQueue

local function stepDone()
    busy = false
    timer.Simple(MOUNT_GAP, runQueue)
end

local function retry(id)
    tries[id] = (tries[id] or 0) + 1
    if tries[id] >= MAX_TRIES then
        MsgC(Color(255, 64, 64), "[WorkshopDL] Gave up on #" .. id .. "\n")
        return
    end

    timer.Simple(RETRY_DELAY, function()
        if run ~= MUTINY_WorkshopDL_Run then return end
        queue[#queue + 1] = id
        runQueue()
    end)
end

function runQueue()
    if busy or run ~= MUTINY_WorkshopDL_Run then return end

    local id = table.remove(queue, 1)
    if not id then MUTINY_WorkshopDL_State = "idle" return end
    if MUTINY_WorkshopDL_Mounted[id] then return runQueue() end

    busy = true
    MUTINY_WorkshopDL_State = "download:" .. id

    steamworks.DownloadUGC(id, function(path)
        if run ~= MUTINY_WorkshopDL_Run then return end

        if not path then
            MsgC(Color(255, 64, 64), "[WorkshopDL] Failed to download #" .. id .. "\n")
            retry(id)
            return stepDone()
        end

        local began = SysTime()
        local broken = collectBroken()
        recordTime("scan_ms", began)
        MUTINY_WorkshopDL_State = "mount:" .. id
        began = SysTime()
        local ok, files = game.MountGMA(path)
        recordTime("mount_ms", began)
        if not ok then
            MsgC(Color(255, 64, 64), "[WorkshopDL] Could not mount #" .. id .. "\n")
            retry(id)
            return stepDone()
        end

        MUTINY_WorkshopDL_Mounted[id] = true
        MUTINY_WorkshopDL_State = "mounted:" .. id
        MsgC(Color(64, 255, 64), "[WorkshopDL] Mounted #" .. id .. "\n")

        timer.Simple(0.5, function()
            if run ~= MUTINY_WorkshopDL_Run then return end
            local began = SysTime()
            reapplyModels(broken, files or {})
            reapplyAccessories()
            recordTime("restore_ms", began)
        end)

        stepDone()
    end)
end

local function mountAll()
    if started then return end
    started = true

    local requested = {}
    for _, id in ipairs(ADDON_IDS) do requested[id] = true end
    for _, addon in ipairs(engine.GetAddons()) do
        local id = tostring(addon.wsid)
        if addon.mounted and requested[id] then MUTINY_WorkshopDL_Mounted[id] = true end
    end

    for _, id in ipairs(ADDON_IDS) do
        queue[#queue + 1] = id
    end

    runQueue()
end

hook.Add("InitPostEntity", "WorkshopDL_Init", mountAll)

if run > 1 and IsValid(LocalPlayer()) then
    mountAll()
end

