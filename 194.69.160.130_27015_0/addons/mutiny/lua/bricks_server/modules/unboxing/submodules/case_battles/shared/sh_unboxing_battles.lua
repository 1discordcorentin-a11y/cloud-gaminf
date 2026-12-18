-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/case_battles/shared/sh_unboxing_battles.lua
BRICKS_SERVER.UNBOXING.CASE_BATTLES = BRICKS_SERVER.UNBOXING.CASE_BATTLES or {}
CaseBattles = BRICKS_SERVER.UNBOXING.CASE_BATTLES

local C = {}

C.MaxAllowedParticipants = 6
C.StartDelay = 3
C.RoundUnboxTime = 8
C.RoundPauseTime = 3
C.RoulettePayloadItems = 120
C.Prefix = "[MUTINY BATTLES] "
C.PrefixColor = Color(250, 50, 0)
C.CaseLimit = 100
C.WaitingTime = 360
C.AutoStart = true
C.CasePriceMultiplier = 1
C.BattleExpirationTime = 360

C.Modes = {
    { id = "normal", label = "Normal", desc = "Most points wins" },
    { id = "crazy",  label = "Crazy",  desc = "Fewest points wins" },
}
C.DefaultMode = "normal"

C.WincountColors = {
    { w = 0,    c = Color(125,125,125) },
    { w = 10,   c = Color(250,171,80) },
    { w = 50,   c = Color(176,88,0) },
    { w = 100,  c = Color(184,184,0) },
    { w = 150,  c = Color(0,173,162) },
    { w = 200,  c = Color(0,170,0) },
    { w = 250,  c = Color(0,149,255) },
    { w = 300,  c = Color(208,160,255) },
    { w = 350,  c = Color(195,0,255) },
    { w = 400,  c = Color(255,0,255) },
    { w = 450,  c = Color(255,0,100) },
    { w = 500,  c = Color(255,0,0) },
    { w = 1000, c = Color(31,14,14) },
}

BRICKS_SERVER.UNBOXING.CASE_BATTLES.CONFIG = C

local CaseBattles = BRICKS_SERVER.UNBOXING.CASE_BATTLES

function CaseBattles.NormaliseMode(mode)
    for _, m in ipairs(C.Modes) do
        if m.id == mode then return m.id end
    end
    return C.DefaultMode
end

function CaseBattles.GetModeInfo(mode)
    for _, m in ipairs(C.Modes) do
        if m.id == mode then return m end
    end
    return C.Modes[1]
end

CaseBattles.EligibleCases = CaseBattles.EligibleCases or {}

function CaseBattles.RebuildEligibleCases()
    local out = {}
    local store = BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.UNBOXING and BRICKS_SERVER.CONFIG.UNBOXING.Store
    if not (store and store.Items) then
        CaseBattles.EligibleCases = out
        return out
    end

    local defaultCurrency = (BRICKS_SERVER.UNBOXING.LUACFG and BRICKS_SERVER.UNBOXING.LUACFG.DefaultCurrency) or "darkrp_money"

    local hiddenCategories = {}
    if store.Categories then
        for catKey, cat in pairs(store.Categories) do
            if BRS_UNBOXING_HIDDEN_STORE_CATEGORIES[cat.Name] then hiddenCategories[catKey] = true end
        end
    end

    for _, entry in pairs(store.Items) do
        local gk = entry.GlobalKey
        if not gk then continue end
        if string.sub(gk, 1, 5) ~= "CASE_" then continue end

        local currency = entry.Currency or defaultCurrency
        if currency ~= "darkrp_money" then continue end

        if entry.Category and hiddenCategories[entry.Category] then continue end

        local caseID = tonumber(string.sub(gk, 6))
        if not caseID then continue end
        if out[caseID] then continue end
        if BRS_UNBOXING_HIDDEN_CASES[caseID] then continue end

        local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(gk)
        if not cfg then continue end
        if not (cfg.Items) then continue end
        if cfg.Visible == false then continue end

        if (entry.Price or 0) <= 0 then continue end

        out[caseID] = {
            GlobalKey = gk,
            Price = entry.Price or 0,
            Name = cfg.Name,
            Rarity = cfg.Rarity,
        }
    end

    CaseBattles.EligibleCases = out
    return out
end

function CaseBattles.GetEligibleCases()
    if table.IsEmpty(CaseBattles.EligibleCases) then
        CaseBattles.RebuildEligibleCases()
    end
    return CaseBattles.EligibleCases
end

function CaseBattles.GetCasePrice(caseID)
    if type(caseID) == "string" then caseID = tonumber(string.sub(caseID, 6)) end
    if not caseID then return 0 end
    local e = CaseBattles.GetEligibleCases()[caseID]
    if not e then return 0 end
    local price = e.Price
    if BRICKS_SERVER.UNBOXING.Func.GetSalePrice then
        price = BRICKS_SERVER.UNBOXING.Func.GetSalePrice(price, "CASE_" .. caseID)
    end
    return math.floor(price * C.CasePriceMultiplier)
end

function CaseBattles.IsCaseEligible(caseID)
    if type(caseID) == "string" then caseID = tonumber(string.sub(caseID, 6)) end
    if not caseID then return false end
    return CaseBattles.GetEligibleCases()[caseID] ~= nil
end

function CaseBattles.GetCase(globalKey)
    if type(globalKey) == "number" then globalKey = "CASE_" .. globalKey end
    return BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
end

function CaseBattles.CalculateCaseCost(caseID, amount, ply)
    if CLIENT then ply = LocalPlayer() end
    if not IsValid(ply) then return 0, 0, 0 end
    if (amount or 0) <= 0 then return 0, 0, 0 end

    if type(caseID) == "string" then caseID = tonumber(string.sub(caseID, 6)) end
    if not caseID then return 0, 0, 0 end

    local globalKey = "CASE_" .. caseID
    local owned = ply:GetUnboxingInventory()[globalKey] or 0

    if amount <= owned then
        return amount, 0, 0
    end

    local toPurchase = amount - owned
    local unit = CaseBattles.GetCasePrice(caseID)
    return owned, unit * toPurchase, toPurchase
end

function CaseBattles.SeqSid64TableToPlayerTable(tbl, exclude)
    local out = {}
    for i = 1, #tbl do
        local sid = tbl[i]
        if exclude and sid == exclude then continue end
        local p = player.GetBySteamID64(sid)
        if IsValid(p) then out[#out + 1] = p end
    end
    return out
end

function CaseBattles.NetTableCompress(tbl)
    if tbl then
        local compressed = util.Compress(util.TableToJSON(tbl))
        net.WriteUInt(#compressed, 32)
        net.WriteData(compressed, #compressed)
    else
        local len = net.ReadUInt(32)
        local data = net.ReadData(len)
        return util.JSONToTable(util.Decompress(data))
    end
end

hook.Add("Initialize", "CaseBattles:BuildEligible", function()
    timer.Simple(0, CaseBattles.RebuildEligibleCases)
end)
hook.Add("BRS.Hooks.ConfigUpdated", "CaseBattles:BuildEligible", function() CaseBattles.RebuildEligibleCases() end)
hook.Add("BRS.Hooks.ConfigReceived", "CaseBattles:BuildEligible", function() CaseBattles.RebuildEligibleCases() end)

