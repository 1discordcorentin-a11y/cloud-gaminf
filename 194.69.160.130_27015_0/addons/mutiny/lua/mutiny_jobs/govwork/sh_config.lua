-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/govwork/sh_config.lua
GovWork = GovWork or {}

GovWork.TaskCooldown = 10
GovWork.AssignDelay = 10
GovWork.ActivateRadius = 150
GovWork.PatrolRadius = 100
GovWork.DeliverySpeedMult = 0.85

GovWork.TaskTypes = {
    RECORDS = 1,
    VAULT = 2,
    DOCUMENTS = 3,
    BAIL = 4,
    REPORTS = 5,
    DELIVERY = 6,
    PATROL = 7,
}

GovWork.TaskInfo = {
    [1] = {
        name = "Sort Police Records",
        short = "RECORDS",
        desc = "Sort case files into the correct categories",
        pay = 23200,
        color = Color(33, 150, 243),
        posType = "records",
    },
    [2] = {
        name = "Count Vault Cash",
        short = "VAULT",
        desc = "Calculate the total cash in the vault",
        pay = 24000,
        color = Color(255, 152, 0),
        posType = "vault",
    },
    [3] = {
        name = "Inspect Documents",
        short = "DOCUMENTS",
        desc = "Find errors in the submitted documents",
        pay = 22400,
        color = Color(76, 175, 80),
        posType = "documents",
    },
    [4] = {
        name = "Fill Bail Form",
        short = "BAIL",
        desc = "Complete the bail paperwork for a detainee",
        pay = 22400,
        color = Color(156, 39, 176),
        posType = "bail",
    },
    [5] = {
        name = "Fill Crime Report",
        short = "REPORTS",
        desc = "Complete a crime report from the incident details",
        pay = 23200,
        color = Color(244, 67, 54),
        posType = "reports",
    },
    [6] = {
        name = "Deliver Food to Jail",
        short = "DELIVERY",
        desc = "Pick up food and deliver it to the jail",
        pay = 21000,
        color = Color(255, 152, 0),
        posType = "delivery_pickup",
    },
    [7] = {
        name = "Patrol Area",
        short = "PATROL",
        desc = "Walk a patrol route through the city",
        pay = 26200,
        color = Color(33, 150, 243),
        posType = "patrol",
    },
}

GovWork.XPMin = 1
GovWork.XPMax = 6

GovWork.RecordCategories = {"Violent Crime", "Property Crime", "Traffic Violation"}

function GovWork.BailInput(i, s)
    s = string.Trim(s)
    if i == 3 then
        s = string.gsub(s, "[%$,% ]", "")
    end
    return s
end

function GovWork.IsGovernment(ply)
    if not IsValid(ply) or not ply:Alive() then return false end
    local team = ply:Team()
    if GAMEMODE and GAMEMODE.CivilProtection and GAMEMODE.CivilProtection[team] then
        return true
    end
    if JobCreator and JobCreator.JobTypeCache and JobCreator.JobTypeCache[team] == "police" then
        return true
    end
    return false
end

