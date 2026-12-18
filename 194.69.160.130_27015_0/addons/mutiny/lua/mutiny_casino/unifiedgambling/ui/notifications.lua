-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/ui/notifications.lua
local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

function UnifiedGambling.Notify(message, kind, duration, color)
    if not message or message == "" then return end

    if kind == "error" or kind == NOTIFY_ERROR then
        if not cvCasinoMute:GetBool() then
            if UnifiedGambling.Audio then UnifiedGambling.Audio.PlaySound("buttons/button10.wav") else surface.PlaySound("buttons/button10.wav") end
        end
    end

    if XeninUI and XeninUI.PushNotify then
        XeninUI:PushNotify(tostring(message), kind, duration, color)
    elseif notification and notification.AddLegacy then
        local notifyType = NOTIFY_GENERIC
        if kind == "error" or kind == NOTIFY_ERROR then
            notifyType = NOTIFY_ERROR
        elseif kind == "warning" or kind == NOTIFY_HINT then
            notifyType = NOTIFY_HINT
        elseif kind == "cleanup" or kind == NOTIFY_CLEANUP then
            notifyType = NOTIFY_CLEANUP
        elseif kind == "undo" or kind == NOTIFY_UNDO then
            notifyType = NOTIFY_UNDO
        end
        notification.AddLegacy(tostring(message), notifyType, duration or 4)
    end
end

function UnifiedGambling.RegisterNotifHost(_) end

