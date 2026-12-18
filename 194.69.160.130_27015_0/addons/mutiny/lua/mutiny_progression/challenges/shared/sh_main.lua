-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/challenges/shared/sh_main.lua
function Challenges:GetChallenge(id)
    return self.Challenges.All[id]
end

Challenges.NextResets = {}
function Challenges:CalculateNextReset()
    local nextDailyReset = Challenges.NextResets.Daily
    local nextWeeklyReset = Challenges.NextResets.Weekly
    local nextMonthlyReset = Challenges.NextResets.Monthly

    local nowUnix = os.time()

    if (nextDailyReset and nextDailyReset < nowUnix) then nextDailyReset = nil end
    if (nextWeeklyReset and nextWeeklyReset < nowUnix) then nextWeeklyReset = nil end
    if (nextMonthlyReset and nextMonthlyReset < nowUnix) then nextMonthlyReset = nil end

    if (nextDailyReset and nextWeeklyReset and nextMonthlyReset) then
        return Challenges.NextResets
    end

    local resetHour = self.Config.ResetTime
    local resetWeekday = self.Config.WeeklyReset
    local resetWeek = self.Config.MonthlyReset

    local function calculateReset(day, hour)
        return os.time({
            year = day.year,
            month = day.month,
            day = day.day,
            hour = hour,
            min = 0,
            sec = 0
        })
    end

    local today = os.date("*t", nowUnix)
    local currentYear = today.year

    if not nextDailyReset then
        local todayReset = calculateReset(today, resetHour)
        if nowUnix < todayReset then

            nextDailyReset = todayReset
        else

            local nextDay = os.date("*t", nowUnix + 86400)
            nextDailyReset = calculateReset(nextDay, resetHour)
        end
    end

    if not nextWeeklyReset then
        local daysToNextWeekday = (resetWeekday - today.wday + 7) % 7

        if daysToNextWeekday == 0 then
            local todayWeeklyReset = calculateReset(today, resetHour)
            if nowUnix < todayWeeklyReset then

                nextWeeklyReset = todayWeeklyReset
            else

                daysToNextWeekday = 7
            end
        end

        if daysToNextWeekday > 0 then
            local nextWeeklyDate = os.date("*t", nowUnix + daysToNextWeekday * 86400)
            nextWeeklyReset = calculateReset(nextWeeklyDate, resetHour)
        end
    end

    if not nextMonthlyReset then

        local currentMonth = today.month
        local firstDayOfMonth = os.time({
            year = currentYear,
            month = currentMonth,
            day = 1,
            hour = 0,
            min = 0,
            sec = 0
        })

        local firstDayOfMonthDate = os.date("*t", firstDayOfMonth)
        local daysToTargetWeekday = ((resetWeekday - firstDayOfMonthDate.wday + 7) % 7) + (resetWeek - 1) * 7
        local potentialReset = calculateReset(os.date("*t", firstDayOfMonth + daysToTargetWeekday * 86400), resetHour)

        if potentialReset > nowUnix then
            nextMonthlyReset = potentialReset
        else

            local nextMonth = (today.month % 12) + 1
            local yearForNextMonth = (today.month == 12) and (currentYear + 1) or currentYear
            local firstDayOfNextMonth = os.time({
                year = yearForNextMonth,
                month = nextMonth,
                day = 1,
                hour = 0,
                min = 0,
                sec = 0
            })

            local firstDayOfNextMonthDate = os.date("*t", firstDayOfNextMonth)
            local daysToTargetWeekday = ((resetWeekday - firstDayOfNextMonthDate.wday + 7) % 7) + (resetWeek - 1) * 7
            nextMonthlyReset = calculateReset(os.date("*t", firstDayOfNextMonth + daysToTargetWeekday * 86400), resetHour)
        end
    end

    local tzAdjust = 0
    if CLIENT then

        tzAdjust = Challenges.ClientTimezoneOffset - Challenges.ServerTimezoneOffset
    end

    Challenges.NextResets.Daily = nextDailyReset + tzAdjust
    Challenges.NextResets.Weekly = nextWeeklyReset + tzAdjust
    Challenges.NextResets.Monthly = nextMonthlyReset + tzAdjust

    return Challenges.NextResets
end

