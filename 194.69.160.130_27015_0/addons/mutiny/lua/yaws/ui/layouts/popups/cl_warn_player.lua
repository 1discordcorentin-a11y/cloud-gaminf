-- oink.industries
-- lua source: addons/mutiny/lua/yaws/ui/layouts/popups/cl_warn_player.lua
local UNIT_MINUTES = {
    s  = 1 / 60,
    m  = 1,
    h  = 60,
    d  = 60 * 24,
    w  = 60 * 24 * 7,
    mo = 60 * 24 * 30,
    y  = 60 * 24 * 365,
}

local UNIT_ORDER = { "y", "mo", "w", "d", "h", "m", "s" }

local function parseDurationString(str)
    if not str then return nil end
    str = string.lower(string.gsub(str, "%s+", ""))
    if str == "" then return nil end

    if string.match(str, "^%d+$") then
        local n = tonumber(str)
        if not n or n <= 0 then return nil end
        return math.floor(n)
    end

    local total = 0
    local matched = false
    local consumed = 0
    for amount, unit in string.gmatch(str, "(%d+)(%a+)") do
        local mult = UNIT_MINUTES[unit]
        if not mult then return nil end
        total = total + tonumber(amount) * mult
        matched = true
        consumed = consumed + #amount + #unit
    end

    if not matched or consumed ~= #str then return nil end
    if total <= 0 then return nil end
    return math.floor(total + 0.5)
end

local UNIT_LABEL_SINGULAR = { y = "year", mo = "month", w = "week", d = "day", h = "hour", m = "minute" }
local UNIT_LABEL_PLURAL   = { y = "years", mo = "months", w = "weeks", d = "days", h = "hours", m = "minutes" }

local function humanizeMinutes(mins)
    if not mins or mins <= 0 then return "" end
    local parts = {}
    local remaining = mins
    for _, unit in ipairs(UNIT_ORDER) do
        if unit ~= "s" then
            local mult = UNIT_MINUTES[unit]
            local count = math.floor(remaining / mult)
            if count > 0 then
                local label = (count == 1) and UNIT_LABEL_SINGULAR[unit] or UNIT_LABEL_PLURAL[unit]
                table.insert(parts, count .. " " .. label)
                remaining = remaining - count * mult
            end
        end
        if #parts >= 2 then break end
    end
    return table.concat(parts, " ")
end

function YAWS.UI.WarnPlayerPopup(data)
    local inPreset = false

    local quickCount = table.Count(YAWS.Core.QuickPunishments)
    local desiredHeight = 320 + (quickCount * 75)
    local maxHeight = math.floor(ScrH() * 0.85)

    local frame = vgui.Create("yaws.frame")
    frame:SetSize(ScrW() * 0.45, math.min(desiredHeight, maxHeight))
    frame:Center()
    frame:MakePopup()
    frame.bgColor = Color(0, 0, 0, 200)

    local bottomPanel = vgui.Create("DPanel", frame)
    bottomPanel.Paint = function() end

    local scroll = vgui.Create("yaws.scroll", frame)

    local playerPanel = vgui.Create("yaws.panel", scroll)
    local picture = vgui.Create("yaws.round_avatar", playerPanel)
    picture:SetSteamID(data.steamid, 256)
    playerPanel.PostPerformLayout = function(self, w, h)
        picture:Dock(LEFT)
        picture:DockMargin(10, 10, 10, 10)
        picture:SetWide(picture:GetTall())
    end
    playerPanel.Paint = function(self, w, h)
        local colors = YAWS.UI.ColorScheme()
        draw.RoundedBox(0, 0, 0, w, h, colors['panel_background'])

        draw.SimpleText(data.name, "yaws.10", h + 5, h * 0.375, colors['text_header'], 0, 1)
        draw.SimpleText(data.realSteamID, "yaws.7", h + 5, h * 0.625, colors['text_main'], 0, 1)
    end

    local presetSelection = vgui.Create("yaws.combo", scroll)
    presetSelection:SetText(YAWS.Language.GetTranslation("admin_tab_warning_presets_box"))
    for k, v in pairs(YAWS.UI.CurrentData.current_presets) do
        presetSelection:AddChoice(k)
    end
    if table.Count(YAWS.UI.CurrentData.current_presets) <= 0 then
        presetSelection:SetEnabled(false)
    end

    local reason = vgui.Create("yaws.text_entry", scroll)
    reason:SetPlaceholder(YAWS.Language.GetTranslation("admin_tab_warning_reason_placeholder"))
    reason:SetUpdateOnType(true)
    reason:SetMaximumCharCount(150)
    reason.OnValueChange = function(self, value)
        if not inPreset then return end
        inPreset = false
        presetSelection:SetText(YAWS.Language.GetTranslation("admin_tab_warning_presets_box"))
    end

    local points = vgui.Create("yaws.wang", scroll)
    points:SetUpdateOnType(true)
    points:SetMin(0)
    points:SetMin(YAWS.Config.GetValue("player_warn_maxpoints"))
    points:SetText("")
    points:SetPlaceholder(YAWS.Language.GetTranslation("generic_point_count"))
    points.OnValueChanged = function(self, value)
        if not inPreset then return end
        inPreset = false
        presetSelection:SetText(YAWS.Language.GetTranslation("admin_tab_warning_presets_box"))
    end

    local qPunishments = {}

    for k, v in pairs(YAWS.Core.QuickPunishments) do
        local switch = vgui.Create("yaws.settings_entry", scroll)

        qPunishments[k] = {
            switch = switch,
            active = false
        }

        switch:SetName(v.Label)
        switch:SetDesc(v.Description)
        switch:SetType("boolean")
        switch:Construct()
        switch.OnChange = function(checked)
            qPunishments[k].active = checked
        end
        switch:SetValue(false)
    end

    local maxDurationMinutes = YAWS.Core.QuickPunishmentMaxDuration

    local durationWrap = vgui.Create("DPanel", scroll)
    durationWrap.Paint = function() end

    local duration = vgui.Create("yaws.text_entry", durationWrap)
    duration:SetUpdateOnType(true)
    duration:SetText("")
    duration:SetPlaceholder("Quick Punishment Duration (e.g. 30m, 2h, 1d, 1w, 1mo)")

    local durationPreview = vgui.Create("DLabel", durationWrap)
    durationPreview:SetFont("yaws.6")
    durationPreview:SetText("")

    local function refreshDurationPreview()
        local colors = YAWS.UI.ColorScheme()
        local raw = duration:GetValue()
        if raw == nil or string.Trim(tostring(raw)) == "" then
            durationPreview:SetText("")
            return
        end

        local mins = parseDurationString(tostring(raw))
        if not mins then
            durationPreview:SetTextColor(colors['button_warn_base'] or Color(220, 80, 80))
            durationPreview:SetText("Invalid duration — try 30m, 2h, 1d, 1w, 1mo, 1y")
            return
        end

        if mins > maxDurationMinutes then
            durationPreview:SetTextColor(colors['button_warn_base'] or Color(220, 80, 80))
            durationPreview:SetText("Too long — max is " .. humanizeMinutes(maxDurationMinutes))
            return
        end

        durationPreview:SetTextColor(colors['text_main'] or Color(180, 180, 180))
        durationPreview:SetText("= " .. humanizeMinutes(mins))
    end

    duration.OnValueChange = function(self, value)
        refreshDurationPreview()
    end
    refreshDurationPreview()

    if not YAWS.UI.CurrentData['can_view']['custom_reasons'] then
        reason:SetEnabled(false)
        points:SetEnabled(false)
    end

    presetSelection.OnSelect = function(self, index, value, _data)
        local preset = YAWS.UI.CurrentData.current_presets[value]
        if not preset then return end

        inPreset = false
        reason:SetValue(preset.reason)
        points:SetValue(preset.points)
        inPreset = true
    end

    local submit = vgui.Create("yaws.button", bottomPanel)
    submit:SetLabel(YAWS.Language.GetTranslation("warn_player_submit"))
    submit.DoClick = function()
        if not YAWS.UI.CurrentData['can_view']['custom_reasons'] then
            if not presetSelection:GetSelected() then return end
        else
            if string.Trim(reason:GetValue()) == "" then return end
            if string.Trim(points:GetValue()) == "" then return end
        end

        if points:GetValue() < 0 then return end

        local hasActive = false
        for _, v in pairs(qPunishments) do
            if v.active then hasActive = true break end
        end
        local parsedMinutes
        if hasActive then
            parsedMinutes = parseDurationString(tostring(duration:GetValue() or ""))
            if not parsedMinutes then
                Derma_Message("Enter a valid duration (e.g. 30m, 2h, 1d, 1w, 1mo) before applying quick punishments.", "Invalid Duration", "OK")
                return
            end
            if parsedMinutes > maxDurationMinutes then
                Derma_Message("Duration exceeds the maximum of " .. humanizeMinutes(maxDurationMinutes) .. ".", "Invalid Duration", "OK")
                return
            end
        end

        net.Start("yaws.warns.warnplayer")
        net.WriteBool(false)
        net.WriteString(data.steamid)
        if not YAWS.UI.CurrentData['can_view']['custom_reasons'] then
            net.WriteString(presetSelection:GetSelected())
        else
            net.WriteString(reason:GetValue())
            net.WriteUInt(points:GetValue(), 12)
        end

        local qPunishmentsPresent = not table.IsEmpty(qPunishments)
        net.WriteBool(qPunishmentsPresent)

        if qPunishmentsPresent then
            local tbl = {}
            table.insert(tbl, parsedMinutes or 0)

            for k, v in pairs(qPunishments) do
                if v.active then
                    table.insert(tbl, k)
                end
            end

            net.WriteString(util.TableToJSON(tbl))
        end

        net.SendToServer()

        frame:Close()
        YAWS.UI.CurrentData.FrameCache:Close()
    end

    local close = vgui.Create("yaws.button", bottomPanel)
    close:SetLabel(YAWS.Language.GetTranslation("generic_cancel"))
    close:SetColors('button_warn_base', 'button_warn_hover')
    close.DoClick = function()
        frame:Close()
    end

    scroll.PerformLayout = function(self, w, h)
        playerPanel:Dock(TOP)
        playerPanel:SetTall(90)
        playerPanel:DockMargin(0, 0, 10, 10)

        presetSelection:Dock(TOP)
        presetSelection:DockMargin(0, 0, 10, 10)
        presetSelection:SetTall(40)

        reason:Dock(TOP)
        reason:DockMargin(0, 0, 10, 10)
        reason:SetTall(40)

        points:Dock(TOP)
        points:DockMargin(0, 0, 10, 10)
        points:SetTall(40)

        for k, v in pairs(qPunishments) do
            v.switch:Dock(TOP)
            v.switch:DockMargin(0, 0, 10, 5)
            v.switch:SetTall(v.switch:GetReccomendedHeight())
        end

        durationWrap:Dock(TOP)
        durationWrap:DockMargin(0, 5, 10, 0)
        durationWrap:SetTall(64)

        duration:Dock(TOP)
        duration:SetTall(40)

        durationPreview:Dock(TOP)
        durationPreview:DockMargin(2, 4, 0, 0)
        durationPreview:SetTall(18)
    end

    frame.PerformLayout = function(self, w, h)
        bottomPanel:Dock(BOTTOM)
        bottomPanel:SetTall(40)
        bottomPanel:DockMargin(10, 10, 10, 10)

        submit:Dock(LEFT)
        submit:SetWide(bottomPanel:GetWide() * 0.5 - 5)

        close:Dock(RIGHT)
        close:SetWide(bottomPanel:GetWide() * 0.5 - 5)

        scroll:Dock(FILL)
        scroll:DockMargin(20, 20, 10, 0)

        if not YAWS.UserSettings.GetValue("disable_fades") then
            frame:FadeIn()
        end
    end
end

