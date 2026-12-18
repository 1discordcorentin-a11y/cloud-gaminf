-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/games/sh_fishingtime.lua
UnifiedGambling = UnifiedGambling or {}
UnifiedGambling.FishingTime = UnifiedGambling.FishingTime or {}

local F = UnifiedGambling.FishingTime

F.ProtocolVersion = 4
F.MathVersion = 7
F.GameType = "fishingtime"
F.CASH = "cash"
F.CREDITS = "credits"
F.CurrencyById = {[0] = "cash", [1] = "credits"}
F.TypeNames = {"white", "grey", "blue", "yellow", "red"}

F.PHASE_BETTING = 0
F.PHASE_SPINNING = 1
F.PHASE_REGULAR_RESULT = 2
F.PHASE_BONUS = 3
F.PHASE_PAYOUT = 4

F.Config = F.Config or {}
F.Config.BetFrames = 540
F.Config.SpinFrames = 595
F.Config.RegularLoseFrames = 69
F.Config.RegularWinFrames = 177
F.Config.HistorySize = 64

function F.EmptyVector()
    return {white = 0, grey = 0, blue = 0, yellow = 0, red = 0}
end

function F.TierCap(typeName)
    if typeName == "blue" then return 150 end
    if typeName == "yellow" then return 300 end
    if typeName == "red" then return 1000 end
    return 12
end

function F.BonusRodLevel(typeName, finalMultiplier)
    finalMultiplier = math.max(0, tonumber(finalMultiplier) or 0)
    if finalMultiplier < 15 then return 1 end
    local cap = F.TierCap(typeName)
    local ratio = math.min(1, (finalMultiplier - 15) / math.max(1, cap - 15))
    return 2 + math.min(3, math.floor(4 * math.sqrt(ratio)))
end

function F.BonusWinAnimationFrames(typeName, finalMultiplier)
    local first = typeName == "blue" and 18 or typeName == "yellow" and 36 or 120
    local second = typeName == "blue" and 51 or typeName == "yellow" and 102 or 340
    if finalMultiplier <= first then return 101, 1 end
    if finalMultiplier <= second then return 101, 3 end
    return 90, 4
end

function F.BonusFrames(typeName, finalMultiplier, frozenMultiplier, hasWinner)
    finalMultiplier = math.max(0, math.floor(tonumber(finalMultiplier) or 0))
    local level = F.BonusRodLevel(typeName, finalMultiplier)
    local queueFrames = 300 + (level - 1) * 281
    local animationFrames = F.BonusWinAnimationFrames(typeName, finalMultiplier)
    local dwellFrames = hasWinner and 150 or 90
    return 416 + queueFrames + 41 + animationFrames + dwellFrames, level
end

function F.ResultFrames(typeName, finalMultiplier, frozenMultiplier, hasWinner)
    if typeName == "blue" or typeName == "yellow" or typeName == "red" then
        return F.BonusFrames(typeName, finalMultiplier, frozenMultiplier, hasWinner)
    end
    local frames = hasWinner and F.Config.RegularWinFrames or F.Config.RegularLoseFrames
    return frames
end

