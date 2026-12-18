-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/goal/sh_goal.lua
MutinyGoal = MutinyGoal or {}

MutinyGoal.Config = {
    File = "mutiny_goal.txt",
    ResultHold = 21600,
    HudResultHold = 0,
    Milestones = { 0.25, 0.5, 0.75, 0.9 },
    TopRows = 15,
    ContribInterval = 5,
    SaveInterval = 30,
    RequestInterval = 3,
    MinHours = 1,
    MaxDays = 14,
    HideInBackrooms = true,
}

MutinyGoal.Presets = {
    fish = {
        Title = "Community Catch",
        Short = "Community Catch",
        Noun = "fish",
        Blurb = "Catch of the Day counts too. Reach the number by the deadline and the whole server gets 4x Fishing all weekend.",
        Hook = "MutinyFishCaught",
        RatePerDay = 13500,
        Stretch = 1.6,
        RoundTo = 500,
        DefaultDeadline = "friday",
        Accent = Color(45, 200, 210),
        Icon = "mty_evt_fish",
        Model = "models/tsbb/fishes/bass.mdl",
        Reward = {
            Kind = "fishboost",
            Mult = 4,
            Until = "sunday",
            Title = "4x Fishing Boost",
            Blurb = "Fish sales, Catch of the Day payouts and discovery bonuses pay 4x from the deadline until the end of Sunday.",
        },
    },
    fish_printers = {
        Title = "Community Catch",
        Short = "Community Catch",
        Noun = "fish",
        Blurb = "Catch fish together by Saturday's 06:00 restart to unlock 4x Fishing for the weekend. Catch of the Day counts too.",
        Hook = "MutinyFishCaught",
        RatePerDay = 19000,
        Stretch = 1.65,
        RoundTo = 5000,
        DefaultDeadline = "saturday-06:00",
        Accent = Color(45, 200, 210),
        Icon = "mty_evt_fish",
        Model = "models/tsbb/fishes/bass.mdl",
        Reward = {
            Kind = "fishboost",
            Mult = 4,
            Until = "sunday",
            Title = "4x Fishing Boost",
            Blurb = "Fish sales, Catch of the Day payouts and discovery bonuses pay 4x from Saturday's 06:00 restart until Sunday 23:59.",
        },
    },
}

MutinyGoal.STATE_NONE = 0
MutinyGoal.STATE_ACTIVE = 1
MutinyGoal.STATE_WON = 2
MutinyGoal.STATE_LOST = 3

function MutinyGoal.Preset(id)
    return MutinyGoal.Presets[id or MutinyGoal.PresetId()]
end

function MutinyGoal.PresetId()
    return GetGlobal2String("mutiny_goal_preset", "")
end

function MutinyGoal.State()
    return GetGlobal2Int("mutiny_goal_state", MutinyGoal.STATE_NONE)
end

function MutinyGoal.Target()
    return GetGlobal2Int("mutiny_goal_target", 0)
end

function MutinyGoal.Total()
    return GetGlobal2Int("mutiny_goal_total", 0)
end

function MutinyGoal.Started()
    return GetGlobal2Int("mutiny_goal_started", 0)
end

function MutinyGoal.Deadline()
    return GetGlobal2Int("mutiny_goal_deadline", 0)
end

function MutinyGoal.ResultUntil()
    return GetGlobal2Int("mutiny_goal_result", 0)
end

function MutinyGoal.RewardUntil()
    return GetGlobal2Int("mutiny_goal_reward", 0)
end

function MutinyGoal.IsActive()
    return MutinyGoal.State() == MutinyGoal.STATE_ACTIVE
end

function MutinyGoal.Showing()
    local state = MutinyGoal.State()
    if state == MutinyGoal.STATE_ACTIVE then return true end
    if state == MutinyGoal.STATE_NONE then return false end

    return os.time() < MutinyGoal.ResultUntil()
end

function MutinyGoal.Remaining()
    if not MutinyGoal.IsActive() then return 0 end

    return math.max(0, MutinyGoal.Deadline() - os.time())
end

function MutinyGoal.Reached()
    local target = MutinyGoal.Target()

    return target > 0 and MutinyGoal.Total() >= target
end

function MutinyGoal.Fraction()
    local target = MutinyGoal.Target()
    if target <= 0 then return 0 end

    return math.Clamp(MutinyGoal.Total() / target, 0, 1)
end

function MutinyGoal.RewardStart()
    return MutinyGoal.Deadline()
end

function MutinyGoal.Span(seconds)
    seconds = math.max(math.floor(seconds), 0)

    local days = math.floor(seconds / 86400)
    local hours = math.floor(seconds / 3600) % 24
    local minutes = math.floor(seconds / 60) % 60

    if days > 0 then
        return string.format("%dd %02dh", days, hours)
    end

    if hours > 0 then
        return string.format("%dh %02dm", hours, minutes)
    end

    if minutes > 0 then
        return string.format("%dm %02ds", minutes, seconds % 60)
    end

    return seconds .. "s"
end

function MutinyGoal.SpanLong(seconds)
    seconds = math.max(math.floor(seconds), 0)

    local days = math.floor(seconds / 86400)
    local hours = math.floor(seconds / 3600) % 24
    local minutes = math.floor(seconds / 60) % 60

    if days > 0 then
        return days .. (days == 1 and " day " or " days ") .. hours .. (hours == 1 and " hour" or " hours")
    end

    if hours > 0 then
        return hours .. (hours == 1 and " hour " or " hours ") .. minutes .. (minutes == 1 and " minute" or " minutes")
    end

    if minutes > 0 then
        return minutes .. (minutes == 1 and " minute" or " minutes")
    end

    return seconds .. " seconds"
end

function MutinyGoal.Clock(epoch)
    return os.date("%A %H:%M", epoch)
end

function MutinyGoal.ShortClock(epoch)
    return os.date("%a %H:%M", epoch)
end

local WEEKDAYS = {
    sunday = 1, sun = 1,
    monday = 2, mon = 2,
    tuesday = 3, tue = 3, tues = 3,
    wednesday = 4, wed = 4,
    thursday = 5, thu = 5, thur = 5, thurs = 5,
    friday = 6, fri = 6,
    saturday = 7, sat = 7,
}

function MutinyGoal.ParseDeadline(text, now)
    now = now or os.time()
    text = string.lower(string.Trim(tostring(text or "")))
    text = string.gsub(text, "[-_@]", " ")
    if text == "" then return nil end

    local cfg = MutinyGoal.Config
    local minAhead = cfg.MinHours * 3600
    local maxAhead = cfg.MaxDays * 86400

    local amount, unit = string.match(text, "^(%d+%.?%d*)([hd])$")
    if amount then
        local seconds = tonumber(amount) * (unit == "d" and 86400 or 3600)
        seconds = math.Clamp(seconds, minAhead, maxAhead)

        return now + math.floor(seconds)
    end

    local epoch = tonumber(text)
    if epoch and epoch > now then
        return math.min(epoch, now + maxAhead)
    end

    local day, hour, minute = string.match(text, "^(%a+)%s+(%d+):(%d+)$")
    if not day then
        day = string.match(text, "^(%a+)$")
        hour, minute = 23, 59
    end

    local wday = day and WEEKDAYS[day]
    if not wday then return nil end

    hour = math.Clamp(tonumber(hour) or 23, 0, 23)
    minute = math.Clamp(tonumber(minute) or 59, 0, 59)

    local t = os.date("*t", now)
    local ahead = (wday - t.wday) % 7
    local candidate = os.time({ year = t.year, month = t.month, day = t.day + ahead, hour = hour, min = minute, sec = 59 })

    if candidate - now < minAhead then
        candidate = os.time({ year = t.year, month = t.month, day = t.day + ahead + 7, hour = hour, min = minute, sec = 59 })
    end

    return math.min(candidate, now + maxAhead)
end

function MutinyGoal.SuggestTarget(preset, seconds)
    local days = math.max(seconds, 3600) / 86400
    local raw = preset.RatePerDay * days * preset.Stretch
    local step = preset.RoundTo or 100

    return math.max(step, math.Round(raw / step) * step)
end

