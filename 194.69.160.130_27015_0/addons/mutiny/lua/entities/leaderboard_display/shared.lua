-- oink.industries
-- lua source: addons/mutiny/lua/entities/leaderboard_display/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Leaderboard Display"
ENT.Category = "Harry's Entities"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "CurrentBoard")
    self:NetworkVar("Float", 0, "NextRotation")
end

ENT.BoardConfig = {
    [1] = {
        title = "TOP GAMBLERS",
        accent = Color(46, 204, 113),
        suffix = "",
        useMoney = true
    },
    [2] = {
        title = "MOST CASES UNBOXED",
        accent = Color(251, 211, 50),
        suffix = " Cases",
        useMoney = false
    },
    [3] = {
        title = "CHALLENGE MASTERS",
        accent = Color(88, 209, 187),
        suffix = " Completed",
        useMoney = false
    }
}

