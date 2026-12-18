-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/case_battles/shared/sh_unboxing_battles_updates.lua
BRICKS_SERVER.UNBOXING.CASE_BATTLES = BRICKS_SERVER.UNBOXING.CASE_BATTLES or {}
CaseBattles = BRICKS_SERVER.UNBOXING.CASE_BATTLES
local CaseBattles = CaseBattles

CASE_BATTLES_UPDATE_STATUS       = 2
CASE_BATTLES_UPDATE_PARTICIPANTS = 4
CASE_BATTLES_UPDATE_INVITATIONS  = 8
CASE_BATTLES_UPDATE_CANCELED     = 16
CASE_BATTLES_UPDATE_BEGIN_TIME   = 32

CaseBattles.UpdateBits = math.max(1, math.ceil(math.log(CASE_BATTLES_UPDATE_BEGIN_TIME * 2, 2)))

function CaseBattles:UpdateBattle(battle, updateBit, ...)
    if not battle then return end
    local fn = self.Updates[updateBit]
    if not fn then return end
    fn(battle, ...)
end

if CLIENT then
    CaseBattles.Updates = {
        [CASE_BATTLES_UPDATE_STATUS] = function(data)
            local b = CaseBattles.CurrentBattle
            if not b then return end
            b.Status = data.Status
            if data.Winner ~= nil then b.Winner = data.Winner end
            hook.Run("CaseBattles:UpdatedBattle", CASE_BATTLES_UPDATE_STATUS, data)
        end,

        [CASE_BATTLES_UPDATE_PARTICIPANTS] = function(data)
            local b = CaseBattles.CurrentBattle
            if not b then return end
            b.Participants = data.Participants
            hook.Run("CaseBattles:UpdatedBattle", CASE_BATTLES_UPDATE_PARTICIPANTS, data)
        end,

        [CASE_BATTLES_UPDATE_INVITATIONS] = function(data)
            local b = CaseBattles.CurrentBattle
            if not b then return end
            b.Invitations = data.Invitations
            hook.Run("CaseBattles:UpdatedBattle", CASE_BATTLES_UPDATE_INVITATIONS, data)
        end,

        [CASE_BATTLES_UPDATE_CANCELED] = function(data)
            if not CaseBattles.CurrentBattle then return end
            CaseBattles.CurrentBattle = nil
            hook.Run("CaseBattles:UpdatedBattle", CASE_BATTLES_UPDATE_CANCELED, data or {})
        end,

        [CASE_BATTLES_UPDATE_BEGIN_TIME] = function(data)
            local b = CaseBattles.CurrentBattle
            if not b then return end
            b.ReadyToBeginTime = data.ReadyToBeginTime and (os.time() + data.ReadyToBeginTime) or nil
            hook.Run("CaseBattles:UpdatedBattle", CASE_BATTLES_UPDATE_BEGIN_TIME, data)
        end
    }
end

