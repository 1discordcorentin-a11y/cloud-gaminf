-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/functions/sh_functions.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

function JobCreator:FormatCurrency(int)
    return "₵"..string.Comma(int)
end

function JobCreator:CalculateWeaponPrice(tbl)
    local price = 0
    for k, v in pairs(tbl or JobCreator.CurrentJob.Weapons) do
        if not v then continue end
        local data = JobCreator:WepIDToData(k)
        if not data then continue end
        price = price + data.Price
    end
    return price
end

function JobCreator:CalculateModelPrice(mb)
    mb = tonumber(mb) or 0
    local price = mb * (JobCreator.PricePerMB or 0)
    local free = JobCreator.FreeModelMB or 25
    if mb > free then
        price = price + math.ceil(mb - free) * (JobCreator.PricePerExtraMB or 0)
    end
    return price
end

function JobCreator:CalculateExtrasPrice(tbl)
    local price = 0
    for k, v in pairs(tbl or JobCreator.CurrentJob.Extras) do
        if not v then continue end
        local data = JobCreator:ExtraIDToData(k)
        if not data then continue end
        price = price + data.Price
    end
    return price
end

local function safeTable(tbl)
    if istable(tbl) then return tbl end
    if isstring(tbl) and tbl ~= "" then return util.JSONToTable(tbl) or {} end
    return {}
end

function JobCreator:FindPrice(tbl, oldTbl)
    tbl.ExtraHealth = tbl.ExtraHealth and tonumber(tbl.ExtraHealth) or 0
    tbl.ExtraArmor = tbl.ExtraArmor and tonumber(tbl.ExtraArmor) or 0
    tbl.Salary = tbl.Salary and tonumber(tbl.Salary) or 0

    local price = 0

    if (not oldTbl) then
        price = price + (tbl.Salary*JobCreator.PricePerSalary)
        price = price + (tbl.ExtraHealth*JobCreator.PricePerHealth)
        price = price + (tbl.ExtraArmor*JobCreator.PricePerArmor)
        price = price + JobCreator.BaseJobCost
        price = price + JobCreator:CalculateModelPrice(tbl.ModelMB)
        price = price + JobCreator:CalculateWeaponPrice(tbl.Weapons or false)
        price = price + JobCreator:CalculateExtrasPrice(tbl.Extras or false)
        price = price + ((JobCreator.PeopleMultiplier*#tbl.People)*price)
    else
        local oldSalary = tonumber(oldTbl.salary) or 0
        if (oldSalary ~= tbl.Salary) then
            price = price + ((tbl.Salary-oldSalary)*JobCreator.PricePerSalary)
        end

        if (tonumber(oldTbl.health) ~= tbl.ExtraHealth) then
            if (tbl.ExtraHealth > tonumber(oldTbl.health)) then
                price = price + ((tbl.ExtraHealth-tonumber(oldTbl.health))*JobCreator.PricePerHealth)
            else
                price = price - ((tonumber(oldTbl.health)-tbl.ExtraHealth)*JobCreator.PricePerHealth)
            end
        end

        if (tonumber(oldTbl.armor) ~= tbl.ExtraArmor) then
            if (tbl.ExtraArmor > tonumber(oldTbl.armor)) then
                price = price + ((tbl.ExtraArmor-tonumber(oldTbl.armor))*JobCreator.PricePerArmor)
            else
                price = price - ((tonumber(oldTbl.armor)-tbl.ExtraArmor)*JobCreator.PricePerArmor)
            end
        end

        if (oldTbl.model ~= tbl.Model) then
            price = price + JobCreator:CalculateModelPrice(tbl.ModelMB)
        end

        local addedOwners = #(tbl.People or {}) - #safeTable(oldTbl.owners)
        if (addedOwners > 0) then
            price = price + ((JobCreator.PeopleMultiplier*addedOwners)*price)
        end

        local oldGuns = oldTbl.guns or {}
        local newGuns = tbl.Weapons or {}
        local oldExtras = oldTbl.extras or {}
        local newExtras = tbl.Extras or {}

        for k, v in pairs(newGuns) do
            if not v then continue end
            local data = JobCreator:WepIDToData(k)
            if not data then continue end
            if not table.HasValue(safeTable(oldGuns), k) then
                price = price + data.Price
            end
        end

        for k, v in pairs(safeTable(oldGuns)) do
            if not v then continue end
            local data = JobCreator:WepIDToData(v)
            if not data then continue end
            if not newGuns[v] then
                price = price - data.Price
            end
        end

        for k, v in pairs(newExtras) do
            if not v then continue end
            local data = JobCreator:ExtraIDToData(k)
            if not data then continue end
            if not table.HasValue(safeTable(oldExtras), k) then
                price = price + data.Price
            end
        end

        for k, v in pairs(safeTable(oldExtras)) do
            if not v then continue end
            local data = JobCreator:ExtraIDToData(v)
            if not data then continue end
            if not newExtras[v] then
                price = price - data.Price
            end
        end
    end

    if not oldTbl then
        return math.max(0, math.Round(price))
    end

    return math.Round(price)
end

JobCreator.JobCache = JobCreator.JobCache or {}
JobCreator.JobTeams = JobCreator.JobTeams or {}
JobCreator.RuntimeJobs = JobCreator.RuntimeJobs or {}

function JobCreator:GetRuntimeJob(id)
    local teamID = self.JobTeams[id]
    local job = teamID and RPExtraTeams[teamID]
    if job and job.JobCreatorID == id then return job, teamID end
end

function JobCreator:RetireJob(id)
    local job, teamID = self:GetRuntimeJob(id)
    local data = teamID and self.RuntimeJobs[teamID]
    if not job or not data then return end
    data.retired = true
    self:F4Job(data, false)
end

function JobCreator:UnregisterPoliceJob(teamID, name)
    local gm = GAMEMODE or GM
    if gm and gm.CivilProtection then gm.CivilProtection[teamID] = nil end
    local sharedName = false
    for id, other in pairs(RPExtraTeams) do
        if id ~= teamID and other.name == name and gm and gm.CivilProtection and gm.CivilProtection[id] then
            sharedName = true
            break
        end
    end
    if not sharedName and CH_Mayor and CH_Mayor.Config then
        if CH_Mayor.Config.GovernmentTeams then CH_Mayor.Config.GovernmentTeams[name] = nil end
        if CH_Mayor.Config.PoliceTeams then CH_Mayor.Config.PoliceTeams[name] = nil end
    end
    if SERVER and RPExtraTeamDoors then
        for _, group in ipairs({ "Government Property", "Cops and Mayor only", "Bank" }) do
            local teams = RPExtraTeamDoors[group] or {}
            for index = #teams, 1, -1 do
                if teams[index] == teamID then table.remove(teams, index) end
            end
        end
    end
    if RPExtraTeams[teamID] then
        RPExtraTeams[teamID].Agenda = nil
        RPExtraTeams[teamID].hasLicense = nil
    end
    local agendas = DarkRP.getAgendas and DarkRP.getAgendas()
    if agendas then agendas[teamID] = nil end
    if perfectVault and perfectVault.Config and perfectVault.Config.Government then
        perfectVault.Config.Government[teamID] = nil
    end
end

function JobCreator:BaseHealth(jobtype)
    if jobtype == "police" then return 100 end
    return tonumber(GAMEMODE and GAMEMODE.Config and GAMEMODE.Config.startinghealth) or 100
end

function JobCreator:F4Job(tbl, lastused)
    if not isstring(tbl.id) or tbl.id == "" then return end
    local color = Color(tbl.color.r, tbl.color.g, tbl.color.b, tbl.color.a or 255)
    local job, jobid = self:GetRuntimeJob(tbl.id)
    if CLIENT and tbl.team and tbl.team ~= (jobid or (#RPExtraTeams + 1)) then return end
    if lastused == true then
        local modelTable = string.Explode(" ", tbl.model)
        if CLIENT then
        for _, modelID in ipairs(modelTable) do
            if not modelID or modelID == "" or modelID == " " or modelID == "nil" then continue end
            if JobCreator.MountWorkshopModel then
                JobCreator.MountWorkshopModel(modelID)
            else
                steamworks.DownloadUGC( modelID, function( path )
                    if not path then return end
                    game.MountGMA( path )
                end)
            end
        end
    end
end

    local guns = {}
    for k, v in ipairs(tbl.guns) do
        local data = JobCreator:WepIDToData(v)
        if not data then continue end
        table.insert(guns, data.Class)
    end
    table.insert(guns, "weapon_ccslector")

    local isPolice = (tbl.jobtype == "police")

    if isPolice and JobCreator.PoliceDefaultWeapons then
        for _, wepClass in ipairs(JobCreator.PoliceDefaultWeapons) do
            if not table.HasValue(guns, wepClass) then
                table.insert(guns, wepClass)
            end
        end
    end

    local defaultModel = "models/player/Group02/male_08.mdl"
    local models = {}
    for k, v in ipairs(tbl.actualmodels) do
        if v == "models/cs_fix.mdl" then
            table.insert(models, defaultModel)
        else
            table.insert(models, v)
        end
    end
    if #models < 1 then
        models = defaultModel
    end

    local extras = {}
    if not isPolice then
        for k, v in ipairs(tbl.extras) do
            local data = JobCreator:ExtraIDToData(v)
            if not data then continue end
            table.Add(extras, {data})
        end
    end

    local jobCategory = isPolice and "Custom Police Jobs" or "Custom Jobs"

    if job and JobCreator.JobTypeCache and JobCreator.JobTypeCache[jobid] == "police" and (not isPolice or tbl.retired or job.name ~= tbl.name) then
        self:UnregisterPoliceJob(jobid, job.name)
    end

    if (not job) then
        local jobTable = {
            color = color,
            model = models,
            description = (tbl.description and tbl.description ~= "") and tbl.description or (isPolice and [[Player's Custom Police Job!]] or [[Player's Custom Job!]]),
            weapons = guns,
            admin = 0,
            vote = false,
            category = jobCategory,
            command = tbl.command or ("jc_" .. tbl.id),
            max = JobCreator.MaxPeople,
            canDemote = false,
            salary = tonumber(tbl.salary),
            PlayerSpawn = function(ply)
                ply:SetHealth(JobCreator:BaseHealth(tbl.jobtype) + tbl.health)
                ply:SetMaxHealth(100+tbl.health)
                ply:SetArmor(0+tbl.armor)
                ply:SetMaxArmor(0+tbl.armor)
            end,
            customCheck = function(ply)
                if tbl.retired then return false end
                if CLIENT then return true end
                return JobCreator:CanAccessJob(tbl.id, ply:SteamID64())
            end,
            CustomCheckFailMsg = "This is a Private Custom Job! - Get your own by using !donate",
        }

        if isPolice then
            jobTable.hasLicense = true
        end

        jobid = DarkRP.createJob(tbl.name or "JOB ERROR", jobTable)
        job = RPExtraTeams[jobid]
    else
        if job.category ~= jobCategory then
            DarkRP.removeFromCategory(job, "jobs")
            job.category = jobCategory
            DarkRP.addToCategory(job, "jobs", jobCategory)
        end
        job.name = tbl.name
        job.color = color
        job.model = models
        job.weapons = guns
        job.salary = tonumber(tbl.salary)
        job.description = tbl.description or ""
        job.hasLicense = isPolice and true or nil
        job.PlayerSpawn = function(ply)
            ply:SetHealth(JobCreator:BaseHealth(tbl.jobtype) + tbl.health)
            ply:SetMaxHealth(100+tbl.health)
            ply:SetArmor(0+tbl.armor)
            ply:SetMaxArmor(0+tbl.armor)
        end
    end

    if not job then return end
    job.JobCreatorID = tbl.id
    job.JobCreatorRetired = tbl.retired == true
    job.hasLicense = isPolice and not job.JobCreatorRetired or nil
    job.__isCustomXeninJob = job.JobCreatorRetired or nil
    job.disabled = job.JobCreatorRetired or nil
    job.customCheck = function(ply)
        if job.JobCreatorRetired then return false end
        if CLIENT then return true end
        return self:CanAccessJob(tbl.id, ply:SteamID64())
    end
    job.CustomCheckFailMsg = function(ply)
        return SERVER and self.AccessFailMessage and self:AccessFailMessage(tbl.id, ply) or "This is a Private Custom Job! - Get your own by using !donate"
    end
    team.SetUp(jobid, tbl.name, color)
    self.JobTeams[tbl.id] = jobid
    local registered = table.Copy(tbl)
    registered.team = jobid
    registered.command = job.command
    self.RuntimeJobs[jobid] = registered

    if isPolice and not job.JobCreatorRetired then
        JobCreator:RegisterPoliceJob(jobid)
    end

    if not job.JobCreatorRetired then
        for k, v in ipairs(extras) do
            v.OnCreated(tbl.id, jobid, tbl.name)
        end
    end
    JobCreator.JobCache[jobid] = not job.JobCreatorRetired and tbl.extras or nil
    JobCreator.JobTypeCache = JobCreator.JobTypeCache or {}
    JobCreator.JobTypeCache[jobid] = not job.JobCreatorRetired and (tbl.jobtype or "civilian") or nil
    JobCreator.JobStatCache = JobCreator.JobStatCache or {}
    JobCreator.JobStatCache[jobid] = not job.JobCreatorRetired and {
        health = tonumber(tbl.health) or 0,
        armor = tonumber(tbl.armor) or 0,
    } or nil
    return jobid
end

function JobCreator:ApplyRuntimeJobs(data)
    if not istable(data) or data.version ~= 2 or not istable(data.jobs) then return false end
    local nextTeam = #RPExtraTeams + 1
    local seenIDs, seenTeams = {}, {}
    for _, entry in ipairs(data.jobs) do
        if not istable(entry) or not isstring(entry.id) or not isnumber(entry.team) or not isstring(entry.command) then return false end
        if seenIDs[entry.id] or seenTeams[entry.team] then return false end
        seenIDs[entry.id], seenTeams[entry.team] = true, true
        local job, teamID = self:GetRuntimeJob(entry.id)
        if job then
            if teamID ~= entry.team or job.command ~= entry.command then return false end
        else
            if entry.team ~= nextTeam or DarkRP.getJobByCommand(entry.command) then return false end
            nextTeam = nextTeam + 1
        end
    end
    for _, entry in ipairs(data.jobs) do
        if self:F4Job(entry, false) ~= entry.team then return false end
    end
    return true
end

if SERVER then
    hook.Add("playerClassVarsApplied", "JobCreator_ReapplyStatCaps", function(ply)
        if not IsValid(ply) then return end
        local stats = JobCreator.JobStatCache and JobCreator.JobStatCache[ply:Team()]
        if not stats then return end
        ply:SetMaxHealth(100 + stats.health)
        ply:SetMaxArmor(stats.armor)
    end)
end

function JobCreator:RegisterPoliceJob(jobid)
    if not jobid then return end

    GAMEMODE = GAMEMODE or GM
    if GAMEMODE and GAMEMODE.CivilProtection then
        GAMEMODE.CivilProtection[jobid] = true
    end

    local jobName = RPExtraTeams and RPExtraTeams[jobid] and RPExtraTeams[jobid].name
    if jobName and CH_Mayor and CH_Mayor.Config then
        if CH_Mayor.Config.GovernmentTeams then
            CH_Mayor.Config.GovernmentTeams[jobName] = true
        end
        if CH_Mayor.Config.PoliceTeams then
            CH_Mayor.Config.PoliceTeams[jobName] = true
        end
    end

    if SERVER and RPExtraTeamDoors then
        if RPExtraTeamDoors["Government Property"] and not table.HasValue(RPExtraTeamDoors["Government Property"], jobid) then
            table.insert(RPExtraTeamDoors["Government Property"], jobid)
        end
        if RPExtraTeamDoors["Cops and Mayor only"] and not table.HasValue(RPExtraTeamDoors["Cops and Mayor only"], jobid) then
            table.insert(RPExtraTeamDoors["Cops and Mayor only"], jobid)
        end
        if RPExtraTeamDoors["Bank"] and not table.HasValue(RPExtraTeamDoors["Bank"], jobid) then
            table.insert(RPExtraTeamDoors["Bank"], jobid)
        end
    end

    if RPExtraTeams and RPExtraTeams[jobid] then
        local src = TEAM_OFFICER and RPExtraTeams[TEAM_OFFICER]
        if src and src.Agenda then
            RPExtraTeams[jobid].Agenda = src.Agenda
        end
    end

    if DarkRP.getAgendas then
        local allAgendas = DarkRP.getAgendas()
        if allAgendas and TEAM_OFFICER and allAgendas[TEAM_OFFICER] then
            allAgendas[jobid] = allAgendas[TEAM_OFFICER]
        end
    end

    if perfectVault and perfectVault.Config and perfectVault.Config.Government then
        perfectVault.Config.Government[jobid] = true
    end
end

hook.Add("loadCustomDarkRPItems", "JobCreator:EnsurePoliceAccess", function()
    timer.Simple(1, function()
        for jobid, jobtype in pairs(JobCreator.JobTypeCache or {}) do
            if jobtype == "police" then
                JobCreator:RegisterPoliceJob(jobid)
            end
        end
    end)
end)

function JobCreator:NormalizeWepID(id, isPolice)
    local data = JobCreator:WepIDToData(id)
    if not data then return id end

    local list = isPolice and JobCreator.PoliceWeapons or JobCreator.Weapons
    for _, cat in pairs(list) do
        for _, w in ipairs(cat) do
            if w.ID == id then return id end
        end
    end

    for _, cat in pairs(list) do
        for _, w in ipairs(cat) do
            if w.Class == data.Class and w.Name == data.Name then return w.ID end
        end
    end

    return id
end

function JobCreator:WepIDValidForType(id, jobtype)
    local list = (jobtype == "police") and JobCreator.PoliceWeapons or JobCreator.Weapons
    for _, cat in pairs(list) do
        for _, w in ipairs(cat) do
            if w.ID == id then return true end
        end
    end
    return false
end

function JobCreator:WepIDToData(id)
    for k, v in pairs(JobCreator.Weapons) do
        for k, v in ipairs(v) do
            if v.ID == id then
                return v
            end
        end
    end
    if JobCreator.PoliceWeapons then
        for k, v in pairs(JobCreator.PoliceWeapons) do
            for k, v in ipairs(v) do
                if v.ID == id then
                    return v
                end
            end
        end
    end
    return false
end

function JobCreator:ExtraIDToData(id)
    for k, v in ipairs(JobCreator.ExtraButtons) do
        if v.ID == id then
            return v
        end
    end
    return false
end

function JobCreator:GetModelData(mdlid)
    for k, v in ipairs(JobCreator.Models) do
        if v.ID == mdlid then
            return v
        end
    end
    return false
end

function JobCreator:FormatJob(tbl)
    local col = util.JSONToTable(tbl.color)
    local data = {
        ownersteamid = tbl.ownersteamid or "N/A",
        id = tbl.id,
        name = tbl.name or "N/A "..GenerateStr(3),
        model = tbl.model,
        actualmodels = util.JSONToTable(tbl.actualmodels),
        color = Color(col.r, col.g, col.b),
        health = tbl.health or 0,
        armor = tbl.armor or 0,
        salary = tbl.salary or 0,
        guns = util.JSONToTable(tbl.guns),
        extras = util.JSONToTable(tbl.extras),
        owners = util.JSONToTable(tbl.owners),
        jobtype = tbl.jobtype or "civilian",
        description = tbl.description or "",
    }
    return data
end

if SERVER then
    hook.Remove("PlayerInitialSpawn", "CCExSpawn")
    hook.Add("PlayerLoadout", "CCEx", function(ply)
        if ply.MutinyCompActive and (not MutinyComp or not MutinyComp.IsInTeam or MutinyComp.IsInTeam(ply)) then return end
        local cat = RPExtraTeams[ply:Team()] and RPExtraTeams[ply:Team()].category
        if(cat ~= "Custom Jobs" and cat ~= "Custom Police Jobs") then return end

        if(ply:getDarkRPVar("Kidnapper")) then
            ply:Give("weapon_cuff_elastic")
            ply:Give("weapon_kidnapper")
        end
        if(ply:getDarkRPVar("Freerunner")) then
            ply:Give("climb_swep2")
            GAMEMODE:SetPlayerSpeed(ply, GAMEMODE.Config.walkspeed * 1.333, GAMEMODE.Config.runspeed * 1.333)
        end
        if(ply:getDarkRPVar("WeedGrower")) then
            ply:Give("zgo2_multitool")
        end
        if(ply:getDarkRPVar("Criminal")) then
            ply:Give("pro_lockpick")
            ply:Give("bkeypads_cracker")
            ply:Give("swep_pickpocket")
            ply:Give("unarrest_stick")
        end
        if(ply:getDarkRPVar("Fisherman")) then
            ply:Give("weapon_fishing_rod")
        end
        if(ply:getDarkRPVar("Trashman")) then
            ply:Give("ztm_trashcollector")
        end
        if(ply:getDarkRPVar("CityWorker")) then
            ply:Give("cityworker_pliers")
            ply:Give("cityworker_shovel")
            ply:Give("cityworker_wrench")
        end
        if(ply:getDarkRPVar("MineWorker")) then
            ply:Give("mutiny_mining_pickaxe")
        end
    end)
end

