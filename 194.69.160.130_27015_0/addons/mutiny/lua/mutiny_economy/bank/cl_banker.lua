-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_economy/bank/cl_banker.lua
net.Receive("OpenBankerFeeUI", function()
    MutinyDelivery.Require("bank.banker", function(UI) UI.OpenFee() end)
end)

net.Receive("BankerInviteRecieved", function()
    MutinyDelivery.Require("bank.banker", function(UI) UI.OpenInvite() end)
end)
