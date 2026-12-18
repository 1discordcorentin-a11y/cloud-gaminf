-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/challenges/client/cl_main.lua
Challenges.ChallengesData = Challenges.ChallengesData or {
    Metrics = {
        DailiesCompleted = 0,
        WeekliesCompleted = 0,
        MonthliesCompleted = 0
    },
    Challenges = {
        Daily = {},
        Weekly = {},
        Monthly = {}
    },
    RerollsAvailable = 0
}

Challenges.Challenges = Challenges.Challenges or { All = {} }
Challenges.EventSlotCounts = Challenges.EventSlotCounts or {}

local TYPE_ORDER = { "Daily", "Weekly", "Monthly" }

function Challenges:GetEventSlots(ctype)
    return self.EventSlotCounts[ctype] or 0
end

net.Receive("Challenges.Catalog", function()
    for _, ctype in ipairs(TYPE_ORDER) do Challenges.EventSlotCounts[ctype] = net.ReadUInt(4) end

    local all = Challenges.Challenges.All
    for _ = 1, net.ReadUInt(8) do
        local chall = { ID = net.ReadString(), Type = net.ReadString(), Name = net.ReadString(), Description = net.ReadString(), Goal = net.ReadDouble() }
        local icon, reward, event = net.ReadString(), net.ReadString(), net.ReadString()
        if icon ~= "" then chall.Icon = icon end
        if reward ~= "" then chall.RewardDisplay = reward end
        if event ~= "" then chall.Event = event end
        if net.ReadBool() then chall.EventColor = net.ReadColor(false) end
        all[chall.ID] = chall
    end
end)

local PROGRESS_NOTIF_INTERVAL = 5000

local ProgressNotifBatched = {
    ["daily_trash13000"] = true,
    ["daily_trash14000"] = true,
    ["daily_trash16000"] = true,
    ["weekly_trash_91000"] = true,
    ["weekly_trash_98000"] = true,
    ["weekly_trash_112000"] = true,
    ["monthly_collect_390000_kg_trash"] = true,
    ["monthly_collect_420000_kg_trash"] = true,
    ["monthly_collect_480000_kg_trash"] = true,
}

local ProgressNotifBucket = {}

local function SeedProgressNotifBuckets()
    for challID in pairs(ProgressNotifBatched) do
        local chall = Challenges:GetChallenge(challID)
        if not chall then
            ProgressNotifBucket[challID] = nil
            continue
        end

        local stored = Challenges.ChallengesData.Challenges[chall.Type]
        local progress = stored and stored[challID]

        if progress then
            ProgressNotifBucket[challID] = math.floor(progress / PROGRESS_NOTIF_INTERVAL)
        else
            ProgressNotifBucket[challID] = nil
        end
    end
end

local function ShouldBatchProgressNotif(challID, type)
    if not ProgressNotifBatched[challID] then return false end

    local stored = Challenges.ChallengesData.Challenges[type]
    local progress = (stored and stored[challID]) or 0
    local bucket = math.floor(progress / PROGRESS_NOTIF_INTERVAL)
    local last = ProgressNotifBucket[challID]

    ProgressNotifBucket[challID] = bucket

    if last == nil then return true end

    return bucket <= last
end

local function parseTimezoneOffset(str)
    local sign = (string.sub(str, 1, 1) == "-") and -1 or 1
    local hours = tonumber(string.sub(str, 2, 3)) or 0
    local minutes = tonumber(string.sub(str, 4, 5)) or 0
    return sign * (hours * 3600 + minutes * 60)
end

function formatDollarAmount(amount)

    if type(amount) ~= "number" then
        error("The amount must be a number.")
    end

    local integerPart = tostring(math.floor(amount))

    local reversed = string.reverse(integerPart)

    local withCommas = string.gsub(reversed, "(%d%d%d)", "%1,")

    withCommas = string.reverse(withCommas):gsub("^,", "")

    local formattedAmount = "$" .. withCommas

    return formattedAmount
end

function nFormatAmount(amount)

    if type(amount) ~= "number" then
        error("The amount must be a number.")
    end

    local integerPart = tostring(math.floor(amount))

    local reversed = string.reverse(integerPart)

    local withCommas = string.gsub(reversed, "(%d%d%d)", "%1,")

    withCommas = string.reverse(withCommas):gsub("^,", "")

    local formattedAmount = withCommas

    return formattedAmount
end

net.Receive("Challenges.ClientInitialize", function()
    local serverOffsetStr = net.ReadString()
    local dailiesCompleted = net.ReadUInt(12)
    local weekliesCompleted = net.ReadUInt(10)
    local monthliesCompleted = net.ReadUInt(8)
    local rerollsAvailable = net.ReadUInt(16)

    local serverOffsetSeconds = parseTimezoneOffset(serverOffsetStr)

    local clientOffsetStr = os.date("%z")
    local clientOffsetSeconds = parseTimezoneOffset(clientOffsetStr)

    Challenges.ServerTimezoneOffset = serverOffsetSeconds
    Challenges.ClientTimezoneOffset = clientOffsetSeconds

    Challenges.ChallengesData.Metrics = {
        DailiesCompleted = dailiesCompleted,
        WeekliesCompleted = weekliesCompleted,
        MonthliesCompleted = monthliesCompleted
    }

    Challenges.ChallengesData.RerollsAvailable = rerollsAvailable
end)

local function QueueIconWarm()
    timer.Create("Challenges.IconWarm", 5, 1, function()
        if not XeninUI or not XeninUI.WarmIcons then return end

        local ids = {"0DZWUuH", "kgAS8FC", "rDzjHAH", "JbzUHgx", "ZYk8LYs"}

        for _, ctype in ipairs({"Daily", "Weekly", "Monthly"}) do
            for challID in pairs(Challenges.ChallengesData.Challenges[ctype] or {}) do
                if challID == "Expires" then continue end

                local chall = Challenges:GetChallenge(challID)
                local icon = chall and chall.Icon
                if isstring(icon) and not string.StartsWith(icon, "material") then
                    ids[#ids + 1] = icon
                end
            end
        end

        XeninUI:WarmIcons(ids)
    end)
end

net.Receive("Challenges.SendChallenges", function(len)
    local count = net.ReadUInt(32)
    local received = {}

    for i = 1, count do
        local val = net.ReadString()
        table.insert(received, tonumber(val) or val)
    end

    local curType = nil
    local isValue, key = false, nil
    for _, value in ipairs(received) do
        if value == "Daily" or value == "Weekly" or value == "Monthly" then
            curType = value
            Challenges.ChallengesData.Challenges[curType] = {}

            isValue, key = false, nil
            continue
        end

        if not isValue then
            key = value
            isValue = true
        else
            Challenges.ChallengesData.Challenges[curType][key] = value
            isValue, key = false, nil
        end
    end

    SeedProgressNotifBuckets()

    if IsValid(Challenges.Frame) then
        Challenges.Frame:RefreshPanels()
    end

    QueueIconWarm()
end)

net.Receive("Challenges.UpdateRerolls", function()
    Challenges.ChallengesData.RerollsAvailable = net.ReadUInt(16)

    if IsValid(Challenges.Frame) then
        Challenges.Frame:RefreshPanels()
    end
end)

net.Receive("Challenges.RerollComplete", function()
    local oldChallID = net.ReadString()
    local newChallID = net.ReadString()

    if IsValid(Challenges.Frame) then
        Challenges.Frame:RefreshPanels()
    end

    if Challenges.Settings.ChatNotifs.Value then
        local newChall = Challenges:GetChallenge(newChallID)
        if newChall then
            chat.AddText(
                Challenges.Config.ChatPrefixColor,
                string.Trim(Challenges.Config.ChatPrefix) .. " ",
                color_white,
                "Challenge rerolled! New challenge: ",
                Challenges.Config.TypeColors[newChall.Type],
                newChall.Name
            )
        end
    end
end)

net.Receive("Challenges.Progress", function()
    local challID = net.ReadString()
    local progress = net.ReadUInt(32)
    local chall = Challenges:GetChallenge(challID)
    if not chall then return end
    local type = chall.Type

    if not Challenges.ChallengesData.Challenges[type][challID] then return end

    Challenges.ChallengesData.Challenges[type][challID] = math.Clamp(progress, 0, chall.Goal)

    if Challenges.ChallengesData.Challenges[type][challID] == chall.Goal then
        hook.Run("Challenges.ChallengeCompleted", challID, type)
    else
        if string.find(challID, "play") or string.find(challID, "mayor") or string.find(challID, "cinema") or string.find(challID, "hotel") then

        else
            hook.Run("Challenges.ChallengeProgress", challID, type)
        end
    end

    if IsValid(Challenges.Frame) then
        Challenges.Frame:RefreshPanels()
    end
end)

function Challenges.OpenMenu()
    if IsValid(Challenges.Frame) and Challenges.Frame.Reopen then
        Challenges.Frame:Reopen()
        return
    end

    if IsValid(Challenges.Frame) then
        Challenges.Frame:Remove()
    end

    Challenges.Frame = vgui.Create("Challenges.Frame")
end

concommand.Add("challenges", function()
    Challenges.OpenMenu()
end)

net.Receive("OpenChallengeMenu", function()
    Challenges.OpenMenu()
end)

hook.Add("OnPlayerChat", "Challenges.ChatCommand", function(ply, text)
    if ply == LocalPlayer() and Challenges.Config.TextCommands[string.Trim(text:lower())] then
        Challenges.OpenMenu()
    end
end)

local NotifQueue = {}

local IDsQueued = {}
local NotifActive = false

function Challenges.AddNotif(challID)
    if IDsQueued[challID] then return end
    IDsQueued[challID] = true
    table.insert(NotifQueue, challID)
end

LastNotif = nil
local function Think()
    if NotifActive then return end
    if #NotifQueue == 0 then return end

    local challID = table.remove(NotifQueue, 1)

    local notif = vgui.Create("Challenges.Notification", nil)
    notif:SetChallenge(challID)
    LastNotif = notif
    NotifActive = true

    notif:SizeTo(ScrW() * 0.2, 60, 0.2, 0, 1, function()
        timer.Simple(3, function()
            IDsQueued[challID] = nil
            notif:SizeTo(1, 60, 0.2, 0, 1, function()
                notif:Remove()
                NotifActive = false
            end)
        end)
    end)
end

hook.Add("Think", "Challenges.NotifThink", Think)

local metricIndexes = {
    ["Daily"] = "DailiesCompleted",
    ["Weekly"] = "WeekliesCompleted",
    ["Monthly"] = "MonthliesCompleted"
}
hook.Add("Challenges.ChallengeCompleted", "Challenges.CompletionMainHook", function(challID, type)
    Challenges.ChallengesData.Metrics[metricIndexes[type]] = Challenges.ChallengesData.Metrics[metricIndexes[type]] + 1

    if (Challenges.Settings.ChatNotifs.Value) then
        local chall = Challenges:GetChallenge(challID)
        chat.AddText(
            Challenges.Config.ChatPrefixColor,
            string.Trim(Challenges.Config.ChatPrefix) .. " ",

            color_white,
            "Challenge completed: ",

            Challenges.Config.TypeColors[type],
            chall.Name
        )
    end

    if (Challenges.Settings.UINotifs.Value) then
        Challenges.AddNotif(challID)
    end
end)

hook.Add("Challenges.ChallengeProgress", "Challenges.ProgressMainHook", function(challID, type)
    if ShouldBatchProgressNotif(challID, type) then return end

    if (Challenges.Settings.ChatNotifs.Value) then
        local chall = Challenges:GetChallenge(challID)

        local progress = Challenges.ChallengesData.Challenges[type][challID]
        local goal = chall.Goal

        if string.find(challID, "printer") then
            progress = formatDollarAmount(progress)
            goal = formatDollarAmount(goal)
        else
            progress = nFormatAmount(progress)
            goal = nFormatAmount(goal)
        end

        chat.AddText(
            Challenges.Config.ChatPrefixColor,
            string.Trim(Challenges.Config.ChatPrefix) .. " ",

            Challenges.Config.TypeColors[type],
            chall.Name .. ": ",

            color_white,
            progress .. "/" .. goal
        )
    end

    if (Challenges.Settings.UINotifs.Value) then
        Challenges.AddNotif(challID)
    end
end)

Challenges.Settings = {
    ShortTime = {
        Name = "Shorten reset time",
        Description = "Shorten the remaining reset time display",
        Value = true,
    },
    UINotifs = {
        Name = "Enable UI notifications",
        Description = "Enable UI notifications for challenge progress and completions",
        Value = true,
    },
    ChatNotifs = {
        Name = "Enable chat notifications",
        Description = "Enable chat notifications for challenge progress and completions",
        Value = true,
    },
}

for k,v in pairs(Challenges.Settings) do
    CreateClientConVar("mutiny_challenges_" .. k, v.Value and "1" or "0", true, false, v.Description, 0, 1)

    v.Value = GetConVar("mutiny_challenges_" .. k):GetBool()

    cvars.AddChangeCallback("mutiny_challenges_" .. k, function(name, old, new)
        Challenges.Settings[k].Value = tobool(new)
    end)
end

