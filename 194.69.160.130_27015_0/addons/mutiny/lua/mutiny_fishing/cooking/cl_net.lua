-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/cooking/cl_net.lua
local UI_ID = "fishcooking.ui"

local function Open(isBuyer)
    local entity = net.ReadEntity()
    local snapshot = net.ReadTable()
    MutinyDelivery.Require(UI_ID, function(ui) ui.Open(entity, snapshot, isBuyer) end)
end

net.Receive("MFC.Open", function() Open(false) end)
net.Receive("MFC.OpenBuyer", function() Open(true) end)

net.Receive("MFC.Update", function()
    local ui = MutinyDelivery.Get(UI_ID)
    if not ui then return end
    ui.Update(net.ReadEntity(), net.ReadTable())
end)

net.Receive("MFC.Notify", function()
    local message = net.ReadString()
    local failed = net.ReadBool()
    local ui = MutinyDelivery.Get(UI_ID)
    if ui then ui.Notice(message, failed) end
    notification.AddLegacy(message, failed and NOTIFY_ERROR or NOTIFY_GENERIC, 5)
end)

