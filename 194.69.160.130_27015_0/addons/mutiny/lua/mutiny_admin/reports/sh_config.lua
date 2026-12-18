-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_admin/reports/sh_config.lua
MutinyReports = MutinyReports or {}

local R = MutinyReports

R.Reasons = {
    "RDM",
    "RDA",
    "FailRP",
    "Minge",
    "ARDM",
    "NLR",
    "Prop Block",
    "Spawn Prop Block",
    "Prop Kill",
    "Prop Push",
    "Fail Base",
    "ARDA",
    "Exploiting, cheating or crashing",
    "Other",
}

R.AutoTarget = { [1] = "killer", [2] = "arrester" }

R.Outcomes = {
    "Resolved",
    "Warning given",
    "Punished",
    "No rule broken",
    "Duplicate report",
    "Reporter unreachable",
}

R.OTHER = "0"
R.CommentMax = 1000
R.NoteMax = 120
R.FeedbackMax = 200
R.MaxPerPlayer = 12
R.HistoryPage = 40

R.MODE_CLAIM, R.MODE_GOTO, R.MODE_BRING, R.MODE_SIT = 0, 1, 2, 3
R.NOTIFY_INFO, R.NOTIFY_GOOD, R.NOTIFY_BAD = 0, 1, 2

R.Net = {
    Ready = "MutinyReports.Ready",
    Submit = "MutinyReports.Submit",
    Claim = "MutinyReports.Claim",
    Unclaim = "MutinyReports.Unclaim",
    Close = "MutinyReports.Close",
    Rate = "MutinyReports.Rate",
    Subscribe = "MutinyReports.Subscribe",
    Stats = "MutinyReports.Stats",
    History = "MutinyReports.History",
    Role = "MutinyReports.Role",
    Mine = "MutinyReports.Mine",
    Notify = "MutinyReports.Notify",
    Form = "MutinyReports.Form",
    Open = "MutinyReports.Open",
    Prompt = "MutinyReports.Prompt",
    Count = "MutinyReports.Count",
    Alert = "MutinyReports.Alert",
    Reset = "MutinyReports.Reset",
    Upsert = "MutinyReports.Upsert",
    Remove = "MutinyReports.Remove",
    StatsData = "MutinyReports.StatsData",
    HistoryData = "MutinyReports.HistoryData",
}

function R.Duration(s)
    s = math.max(0, math.floor(s))
    if s < 60 then return s .. "s" end
    if s < 3600 then return math.floor(s / 60) .. "m " .. s % 60 .. "s" end
    if s < 86400 then return math.floor(s / 3600) .. "h " .. math.floor(s % 3600 / 60) .. "m" end
    return math.floor(s / 86400) .. "d " .. math.floor(s % 86400 / 3600) .. "h"
end

