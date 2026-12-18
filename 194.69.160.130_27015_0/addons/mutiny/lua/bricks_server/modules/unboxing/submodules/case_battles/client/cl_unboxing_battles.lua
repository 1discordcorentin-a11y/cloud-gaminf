-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/case_battles/client/cl_unboxing_battles.lua
BRICKS_SERVER.UNBOXING.CASE_BATTLES = BRICKS_SERVER.UNBOXING.CASE_BATTLES or {}
CaseBattles = BRICKS_SERVER.UNBOXING.CASE_BATTLES
local CaseBattles = CaseBattles

CaseBattles.Battles = CaseBattles.Battles or {}
CaseBattles.CurrentBattle = nil
CaseBattles.EligibleCases = CaseBattles.EligibleCases or {}

function CaseBattles:RequestBattles(callback)
    if callback then CaseBattles.REQ_CALLBACK = callback end
    net.Start("CaseBattles:RequestBattles")
    net.SendToServer()
end

function CaseBattles.GetEligibleCases()
    return CaseBattles.EligibleCases or {}
end

function CaseBattles.IsCaseEligible(caseID)
    if type(caseID) == "string" then caseID = tonumber(string.sub(caseID, 6)) end
    if not caseID then return false end
    return CaseBattles.EligibleCases[caseID] ~= nil
end

function CaseBattles.GetCasePrice(caseID)
    if type(caseID) == "string" then caseID = tonumber(string.sub(caseID, 6)) end
    if not caseID then return 0 end
    local e = CaseBattles.EligibleCases[caseID]
    if not e then return 0 end
    return math.floor((e.Price or 0) * (CaseBattles.CONFIG.CasePriceMultiplier or 1))
end

net.Receive("CaseBattles:EligibleCases", function()
    local packed = CaseBattles.NetTableCompress()
    local out = {}
    if istable(packed) then
        for _, entry in ipairs(packed) do
            if entry.ID then out[entry.ID] = { Price = entry.Price or 0 } end
        end
    end
    CaseBattles.EligibleCases = out
    hook.Run("CaseBattles:EligibleCasesUpdated")
end)

hook.Add("InitPostEntity", "CaseBattles:RequestEligible", function()
    timer.Simple(2, function()
        net.Start("CaseBattles:EligibleCases")
        net.SendToServer()
    end)
end)

net.Receive("CaseBattles:Notification", function()
    local msg = net.ReadString()
    local isError = net.ReadBool()

    MutinyChat.AddText("Case Battles", CaseBattles.CONFIG.PrefixColor, CaseBattles.CONFIG.Prefix, color_white, msg)

    if isError and XeninUI and XeninUI.SimpleQuerySingle then
        XeninUI:SimpleQuerySingle("Case Battles", msg, "OK", function() end)
    end
end)

hook.Add("CaseBattles:JoinedBattle", "CaseBattles:OpenPanelOnJoin", function()
    if BRICKS_SERVER.UNBOXING.Func.OpenXeninMenu then BRICKS_SERVER.UNBOXING.Func.OpenXeninMenu() end
    if BRICKS_SERVER_UNBOXINGMENU and BRICKS_SERVER_UNBOXINGMENU.Sidebar then
        BRICKS_SERVER_UNBOXINGMENU.Sidebar:SetActiveByName("Battles")
    end
end)

hook.Add("CaseBattles:UpdatedBattle", "CaseBattles:OffPanelUpdates", function(updateType, data)
    if updateType == CASE_BATTLES_UPDATE_STATUS and data and data.Status == "in_progress" then
        if BRICKS_SERVER.UNBOXING.Func.OpenXeninMenu then BRICKS_SERVER.UNBOXING.Func.OpenXeninMenu() end
        if BRICKS_SERVER_UNBOXINGMENU and BRICKS_SERVER_UNBOXINGMENU.Sidebar then
            BRICKS_SERVER_UNBOXINGMENU.Sidebar:SetActiveByName("Battles")
        end
    end
end)

function CaseBattles:JoinedBattle()
    hook.Run("CaseBattles:JoinedBattle")
end

net.Receive("CaseBattles:CreateBattle", function()
    local battle = net.ReadTable()
    CaseBattles.CurrentBattle = battle
    CaseBattles:JoinedBattle()
end)

net.Receive("CaseBattles:JoinBattle", function()
    local battle = net.ReadTable()
    local hasReady = net.ReadBool()
    if hasReady then
        battle.ReadyToBeginTime = os.time() + net.ReadUInt(16)
    end
    CaseBattles.CurrentBattle = battle
    CaseBattles:JoinedBattle()
end)

