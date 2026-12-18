-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/nukedefusal/cl_init.lua

function NUKEDEFUSAL:InitializeClient()
    self.Active = false
    self.EndTime = 0
    self.DefusalLocation = nil
    self.DefusalProgress = 0
    self.DefusingPlayer = nil
end

hook.Add("InitPostEntity", "NUKEDEFUSAL.InitClient", function()
    NUKEDEFUSAL:InitializeClient()
end)
