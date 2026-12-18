-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/cl_admin.lua
net.Receive("MutinyEventAdmin.OpenMenu", function()
    MutinyDelivery.Require("events.admin", function(admin) admin.Open() end)
end)

