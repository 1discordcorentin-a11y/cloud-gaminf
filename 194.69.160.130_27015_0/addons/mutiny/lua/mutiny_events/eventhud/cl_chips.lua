-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/eventhud/cl_chips.lua
local chipOn = false
hook.Add("HUDPaint", "MutinyDrugBoost.Chip", function()
    local on = GetGlobalBool("MutinyDrugBoost", false)
    if on == chipOn then return end
    if not (MutinyEvent and MutinyEvent.SetChip) then return end
    chipOn = on
    if on then
        MutinyEvent.SetChip("drugboost", {
            text = "2x Drug Boost",
            color = Color(190, 100, 235),
            pulse = true,
            pulseSpeed = 2.5,
            icon = (MutinyEvent.HQPath and MutinyEvent.HQPath("icon16/pill.png")) or "icon16/pill.png",
        })
    elseif MutinyEvent.RemoveChip then
        MutinyEvent.RemoveChip("drugboost")
    end
end)

