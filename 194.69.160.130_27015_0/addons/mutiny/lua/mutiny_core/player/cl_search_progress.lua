-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/player/cl_search_progress.lua
if not CLIENT then return end

MUTINY_SearchProgress = MUTINY_SearchProgress or {}
local state = MUTINY_SearchProgress
local noticeID = "SandboxSearchIndexing"
local timerID = "MUTINY.SearchProgress.Timeout"
local original = notification.AddProgress
if original == state.Wrapper then original = state.Original end

local function Clear()
    timer.Remove(timerID)
    notification.Kill(noticeID)
end

state.Original = original
state.Wrapper = function(id, ...)
    if id == noticeID then timer.Create(timerID, 5, 1, Clear) end
    return original(id, ...)
end
state.Version = "20261018.1"
notification.AddProgress = state.Wrapper

hook.Add("GameContentChanged", "MUTINY.SearchProgress.Cancel", Clear)
Clear()

