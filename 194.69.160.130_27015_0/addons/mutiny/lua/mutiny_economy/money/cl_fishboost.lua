-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_economy/money/cl_fishboost.lua
timer.Create("MutinyFishBoost.Chip", 1, 0, function()
    if not (MutinyEvent and MutinyEvent.SetChip and MutinyEvent.CustomChips) then return end
    local on = GetGlobalBool("MutinyFishingBoost", false)
    local chip = MutinyEvent.CustomChips["fishing2x"]
    if not on then
        if chip ~= nil then MutinyEvent.RemoveChip("fishing2x") end
        return
    end
    local text = GetGlobalInt("MutinyFishingBoostMult", 2) .. "x Fishing Boost"
    if chip ~= nil and chip.text == text and chip.iconId == "mty_chip_fish2" then return end
    MutinyEvent.SetChip("fishing2x", {
        text = text,
        color = Color(45, 200, 210),
        pulse = true,
        pulseSpeed = 2.5,
        iconId = "mty_chip_fish2",
    })
end)

