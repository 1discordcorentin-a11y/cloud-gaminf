-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/blackjack/cl_open.lua
MutinyLiveBJ = MutinyLiveBJ or {}

local Require = MutinyDelivery.Require

local function open()
    Require("livebj.rules", function()
        Require("livebj.scene", function()
            Require("livebj.ui", function()
                MutinyLiveBJ.Open()
            end)
        end)
    end)
end

net.Receive("MutinyLiveBJ.Open", open)
concommand.Add("mutiny_livebj", open)

