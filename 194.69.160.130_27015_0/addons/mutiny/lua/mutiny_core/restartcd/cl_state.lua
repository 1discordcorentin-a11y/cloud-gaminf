-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/restartcd/cl_state.lua
local ID = "core.restartcd"

net.Receive("MtyRCD.State", function()
    local mode = net.ReadString()
    local remaining = net.ReadFloat()
    local length = net.ReadUInt(16)
    local preview = net.ReadUInt(16)

    if mode == "idle" and not MutinyDelivery.Get(ID) then return end

    MutinyDelivery.Require(ID, function(module)
        module.Apply(mode, remaining, length, preview)
    end)
end)

