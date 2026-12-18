-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/challenges/vgui/ui_challenges_main.lua
local PANEL = {}

function PANEL:Init()
    self.Content = self:Add("XeninUI.ScrollPanel")

    self.Boost = self:Add("Panel")
    self.Boost:SetVisible(false)
    self.Boost._pulse = 0
    self.Boost.Paint = function(s, w, h)
        s._pulse = s._pulse + FrameTime()
        local mult = GetGlobalInt("MutinyChallengeBoostMult", 2)
        local glow = 0.55 + 0.45 * math.abs(math.sin(s._pulse * 2))
        local base = XeninUI.Theme.Green
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(base, 55))
        draw.RoundedBoxEx(4, 0, 0, 4, h, base, true, false, true, false)
        draw.SimpleText(mult .. "x Challenge Boost Active", "XeninUI.SidebarV2.Name", 16, h / 2 - 10, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("All challenge progress counts double", "XeninUI.SidebarV2.DescSmall", 16, h / 2 + 10, ColorAlpha(color_white, 210), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(mult .. "x", "XeninUI.Frame.Title", w - 18, h / 2, ColorAlpha(base, 170 + 85 * glow), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local offset_str = os.date("%z")
    offset_str = string.gsub(offset_str, ":", "")
    local sign = string.sub(offset_str, 1, 1)
    local num_part

    if sign == "+" or sign == "-" then
        num_part = string.sub(offset_str, 2)
    else
        num_part = offset_str
        sign = "+"
    end

    local offset_val = tonumber(num_part) / 100
    if sign == "-" then
        offset_val = -offset_val
    end

    local offset = offset_val >= 0 and "+" .. offset_val or tostring(offset_val)

    self.Information = self:Add("DLabel")
    self.Information:SetFont("XeninUI.SidebarV2.Name")
    self.Information:SetText("Reset times are in your local timezone (UTC" .. offset .. ").")
    self.Information:SetMouseInputEnabled(true)

    if (Challenges.TimezoneOffset) then
        local svOffset = Challenges.TimezoneOffset
        svOffset = svOffset / 60 / 60
        svOffset = svOffset > 0 and "+" .. svOffset or tostring(svOffset)
        self.Information:SetCooltip("Server timezone is UTC" .. svOffset .. ".", 0)
    end

    self:RefreshChallenges(true)
end

function PANEL:RefreshChallenges(force)
    if not IsValid(self.Content) then return end

    if not force and not self:IsVisible() then
        self.ChallengesDirty = true
        return
    end

    self.ChallengesDirty = nil

    self.Content:Clear()

    for _, ctype in ipairs{"Daily", "Weekly", "Monthly"} do
        local amount = Challenges.Config.Types[ctype]
        local count = Challenges.ChallengesData and Challenges.ChallengesData.Challenges and
                     Challenges.ChallengesData.Challenges[ctype] and
                     table.Count(Challenges.ChallengesData.Challenges[ctype]) or 0

        if amount <= 0 or count <= 0 then continue end
        self:CreateChallengeType(ctype)
    end
end

local onehour = 60 * 60
local oneday = onehour * 24
local oneweek = oneday * 7
local function numberSuffix(num)
    local suffix = {"st", "nd", "rd"}
    local lastDigit = num % 10
    return num .. (suffix[lastDigit] or "th")
end
local days = {"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"}
local resetHelp = {
    Daily = function()
        local resetHour = Challenges.Config.ResetTime
        return "Resets every day at " .. resetHour .. ":00"
    end,
    Weekly = function()
        local resetWeekday = Challenges.Config.WeeklyReset
        local resetHour = Challenges.Config.ResetTime
        return "Resets every " .. days[resetWeekday] .. " at " .. resetHour .. ":00"
    end,
    Monthly = function()
        local resetWeek = Challenges.Config.MonthlyReset
        local resetWeekday = Challenges.Config.WeeklyReset
        local resetHour = Challenges.Config.ResetTime
        return "Resets the " .. numberSuffix(resetWeek) .. " " .. days[resetWeekday] .. " of the month at " .. resetHour .. ":00"
    end
}

local function remainingTimeToString(time, short)
    local str = ""

    if time > oneweek then
        if short then
            str = str .. math.floor(time / oneweek) .. "w "
        else
            str = str .. math.floor(time / oneweek) .. " week" .. (math.floor(time / oneweek) > 1 and "s" or "")
        end
        time = time % oneweek
    end

    if time > oneday then
        if short then
            str = str .. math.floor(time / oneday) .. "d "
        else
            str = str .. (str == "" and "" or ", ") .. math.floor(time / oneday) .. " day" .. (math.floor(time / oneday) > 1 and "s" or "")
        end
        time = time % oneday
    end

    if time > onehour then
        if short then
            str = str .. math.floor(time / onehour) .. "h "
        else
            str = str .. (str == "" and "" or ", ") .. math.floor(time / onehour) .. " hour" .. (math.floor(time / onehour) > 1 and "s" or "")
        end
        time = time % onehour
    end

    if time > 60 then
        if short then
            str = str .. math.floor(time / 60) .. "m "
        else
            str = str .. (str == "" and "" or ", ") .. math.floor(time / 60) .. " minute" .. (math.floor(time / 60) > 1 and "s" or "")
        end
        time = time % 60
    end

    if time > 0 then
        if short then
            str = str .. time .. "s"
        else
            str = str .. (str == "" and "" or ", ") .. time .. " second" .. (time > 1 and "s" or "")
        end
    end

    return str
end

function PANEL:CreateChallengeType(ctype)
    local ctypeColor, ctypeCount = Challenges.Config.TypeColors[ctype], Challenges.Config.Types[ctype] + Challenges:GetEventSlots(ctype)
    local heightCount = math.min(ctypeCount, table.Count(Challenges.ChallengesData.Challenges[ctype]))

    local Panel = self.Content:Add("XeninUI.Panel")
    Panel.cType = ctype
    Panel:Dock(TOP)
    Panel:DockMargin(0, 0, 10, 10)
    Panel:SetTall(40 + (heightCount * 84))
    Panel.Paint = function(s,w,h)
        draw.RoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    local offset = Challenges.Config.Timezone
    offset = string.gsub(offset, ":", "")
    offset = tonumber(offset) * 36

    Panel.Header = Panel:Add("XeninUI.Panel")
    Panel.Header.Paint = function(s,w,h)
        local reset = Challenges:CalculateNextReset()[ctype]

        draw.RoundedBoxEx(4, 0, 0, w, h, ColorAlpha(ctypeColor, 100), true, true, false, false)

        draw.SimpleText(ctype .. " Challenges", "XeninUI.SidebarV2.Name", 10, h/2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local shortened = Challenges.Settings.ShortTime.Value
        local str = remainingTimeToString(reset - os.time(), shortened)
        draw.SimpleText(str, "XeninUI.SidebarV2.Name", w - 10, h/2, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    Panel.Header:SetCooltip(resetHelp[ctype](), 0)

    Panel.Content = Panel:Add("XeninUI.Panel")

    local ordered = {}
    for challID, _ in pairs(Challenges.ChallengesData.Challenges[ctype]) do
        if challID == "Expires" then continue end

        ordered[#ordered + 1] = challID
    end

    table.sort(ordered, function(a, b)
        local challA, challB = Challenges:GetChallenge(a), Challenges:GetChallenge(b)
        local eventA = challA ~= nil and challA.Event ~= nil
        local eventB = challB ~= nil and challB.Event ~= nil
        if eventA ~= eventB then return eventB end

        return a < b
    end)

    for _, challID in ipairs(ordered) do
        local Challenge = Panel.Content:Add("Challenges.Challenge")
        Challenge:Dock(TOP)
        Challenge:DockMargin(10, 10, 10, 0)
        Challenge:SetSize(Panel:GetWide(), 70)
        Challenge:SetChallenge(challID)
    end

    Panel.PerformLayout = function(s,w,h)
        s.Header:SetSize(w, 40)
        s.Header:SetPos(0, 0)

        s.Content:SetSize(w, h - 40)
        s.Content:SetPos(0, 40)
    end
end

function PANEL:Think()
    local active = GetGlobalBool("MutinyChallengeBoost", false)
    if active ~= self._boostActive then
        self._boostActive = active
        if IsValid(self.Boost) then self.Boost:SetVisible(active) end
        self:InvalidateLayout()
    end

    if self.ChallengesDirty then
        self:RefreshChallenges(true)
    end
end

function PANEL:PerformLayout(w,h)
    local top = 10
    if IsValid(self.Boost) and self.Boost:IsVisible() then
        self.Boost:SetPos(10, 10)
        self.Boost:SetSize(w - 20, 48)
        top = 10 + 48 + 8
    end

    self.Content:SetPos(10, top)
    self.Content:SetSize(w - 20, h - 40 - top)

    self.Information:SetPos(w/4, self:GetTall() - self.Information:GetTall() - 10)
    self.Information:SizeToContents()
    self.Information:SetContentAlignment(4)
end

vgui.Register("Challenges.Main", PANEL, "XeninUI.Panel")
