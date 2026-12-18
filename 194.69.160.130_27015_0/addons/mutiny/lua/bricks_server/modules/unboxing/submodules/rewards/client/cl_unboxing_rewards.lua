-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/rewards/client/cl_unboxing_rewards.lua

BRS_UNBOXING_REWARDSCLAIMED = BRS_UNBOXING_REWARDSCLAIMED or {}
net.Receive( "BRS.Net.SetUnboxingRewardsClaimed", function()
	local claimedTable = net.ReadTable()

	if BRICKS_SERVER and BRICKS_SERVER.Func and not BRICKS_SERVER.Func.IsSubModuleEnabled( "unboxing", "rewards" ) then return end

	BRS_UNBOXING_REWARDSCLAIMED = claimedTable or {}

	hook.Run( "BRS.Hooks.FillUnboxingRewardsClaimed" )
end )
