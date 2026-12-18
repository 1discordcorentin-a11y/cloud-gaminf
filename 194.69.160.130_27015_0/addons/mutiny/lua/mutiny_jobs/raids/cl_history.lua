-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/raids/cl_history.lua
net.Receive("BRS.Net.SendGangRaidHistory", function()
    hook.Run("BRS.Hooks.GangRaidHistoryReceived", net.ReadTable())
end)

