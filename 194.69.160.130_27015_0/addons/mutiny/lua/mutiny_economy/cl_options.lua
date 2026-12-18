-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_economy/cl_options.lua
playerHoptions = playerHoptions or {}

net.Receive("PlayerOptions_Update", function()
    local was = playerHoptions.radios
    playerHoptions = net.ReadTable()

    if playerHoptions.radios ~= was and LDT_Radio and LDT_Radio.SetDisabled then
        LDT_Radio.SetDisabled(playerHoptions.radios == false)
    end
end)

function UpdatePlayerOption(key, value)
    playerHoptions[key] = value

    net.Start("PlayerOptions_Update")
    net.WriteString(key)
    net.WriteType(value)
    net.SendToServer()
end

