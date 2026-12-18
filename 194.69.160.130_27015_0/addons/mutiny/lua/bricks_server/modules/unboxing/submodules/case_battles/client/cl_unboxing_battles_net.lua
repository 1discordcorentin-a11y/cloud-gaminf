-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/case_battles/client/cl_unboxing_battles_net.lua
BRICKS_SERVER.UNBOXING.CASE_BATTLES = BRICKS_SERVER.UNBOXING.CASE_BATTLES or {}
CaseBattles = BRICKS_SERVER.UNBOXING.CASE_BATTLES
local CaseBattles = CaseBattles

CaseBattles.REQ_CALLBACK = nil
net.Receive("CaseBattles:RequestBattles", function()
    local payload = CaseBattles.NetTableCompress() or {}
    CaseBattles.BattlesPlayed = payload.BattlesPlayed or 0
    CaseBattles.BattlesWon = payload.BattlesWon or 0
    payload.BattlesPlayed = nil
    payload.BattlesWon = nil

    CaseBattles.Battles = payload

    if CaseBattles.REQ_CALLBACK then
        CaseBattles.REQ_CALLBACK()
        CaseBattles.REQ_CALLBACK = nil
    end

    hook.Run("CaseBattles:RefreshBattles")
end)

net.Receive("CaseBattles:UnboxedCase", function()
    local payload = CaseBattles.NetTableCompress() or {}

    if not CaseBattles.CurrentBattle then return end

    local results = {}
    for _, r in ipairs(payload.Rolls or {}) do
        results[r.Sid] = { Winning = r.Winning, Reel = r.Reel, Crystal = r.Crystal }
    end

    hook.Run("CaseBattles:UnboxedCase", {
        CaseID = payload.CaseID,
        TargetSlot = payload.TargetSlot,
        Results = results,
    })
end)

net.Receive("CaseBattles:LeaveBattle", function()
    hook.Run("CaseBattles:LeftBattle")
    CaseBattles.CurrentBattle = nil
end)

net.Receive("CaseBattles:BattleUpdate", function()
    local update = net.ReadUInt(CaseBattles.UpdateBits)

    local data
    if update ~= CASE_BATTLES_UPDATE_CANCELED then
        data = net.ReadTable()
    end

    local fn = CaseBattles.Updates[update]
    if fn then fn(data) end
end)

