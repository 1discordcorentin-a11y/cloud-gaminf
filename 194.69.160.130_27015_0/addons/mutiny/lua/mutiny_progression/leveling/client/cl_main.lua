-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/client/cl_main.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

function Leveling.Open()
    if IsValid(Leveling.Frame) then
        Leveling.Frame:Remove()
    end
    Leveling.Frame = vgui.Create("Leveling.Frame")
end

concommand.Add("leveling", function()
    if IsValid(Leveling.Frame) and Leveling.Frame:IsVisible() then
        Leveling.Frame:Remove()
        return
    end
    Leveling.Open()
end)

net.Receive("OpenLevelingMenu", function()
    Leveling.Open()
end)

net.Receive("Leveling:Initialize", function(len)
    local totalXP = net.ReadUInt(32)

    local lply = LocalPlayer()
    lply.LevelingData = lply.LevelingData or {}
    lply.LevelingData["TotalXP"] = totalXP
    lply.LevelingData["Perks"] = {}
end)

Leveling.LastTopRequest = 0
net.Receive("Leveling:TopData", function(len)
    local data = net.ReadData(len / 8)
    local tbl = util.JSONToTable(util.Decompress(data))

    if (not tbl) then return end

    local cleaned = {}
    for _, row in ipairs(tbl) do
        if row.RequesterPosition then
            Leveling.MyPosition = row.RequesterPosition
        end
        if row.SteamID64 then
            cleaned[#cleaned + 1] = row
        end
    end
    table.sort(cleaned, function(a, b)
        return (a.TotalXP or 0) > (b.TotalXP or 0)
    end)

    Leveling.TopData = cleaned

    hook.Run("Leveling:TopData", Leveling.TopData, Leveling.MyPosition)
    Leveling.LastTopRequest = CurTime() + Leveling.Config.TopCooldown
end)

function Leveling:RequestTopData()
    if (Leveling.LastTopRequest and Leveling.LastTopRequest > CurTime()) then return end

    net.Start("Leveling:TopData")
    net.SendToServer()
end

local lastOpenTime = 0
local openCooldown = 0.5

hook.Add("PlayerButtonDown", "Leveling_F6_Open", function(ply, button)
    if button ~= KEY_F6 then return end
    if IsValid(Leveling.Frame) and Leveling.Frame:IsVisible() then return end

    local currentTime = CurTime()
    if currentTime - (Leveling.LastMenuClose or 0) < openCooldown then return end
    if currentTime - lastOpenTime < openCooldown then return end

    lastOpenTime = currentTime
    Leveling.Open()
end)

net.Receive("Leveling:ColoredMessage_LevelUp", function()
    local ply = net.ReadEntity()
    local newLevel = net.ReadUInt(8)
    local isSpecial = net.ReadBool()

    if not IsValid(ply) then return end

    local prefixColor = Color(52, 152, 219)
    local levelCap = Leveling.Config.LevelLimit

    if isSpecial and newLevel == levelCap then

        chat.AddText(
            prefixColor, "MUTINY Levels | ",
            Color(255, 255, 255), ":crown: ",
            ply,
            Color(255, 255, 255), " has reached MAX LEVEL " .. levelCap .. "! :crown:"
        )
    else

        local message = {
            prefixColor, "MUTINY Levels | ",
            Color(255, 255, 255), ":tada: ",
            ply,
            Color(255, 255, 255), " leveled up to level " .. newLevel .. "!"
        }

        if newLevel >= levelCap * 0.9 then
            table.insert(message, Color(255, 255, 255))
            table.insert(message, " :fire: :fire:")
        elseif newLevel >= levelCap * 0.7 then
            table.insert(message, Color(255, 255, 255))
            table.insert(message, " :fire:")
        elseif newLevel >= levelCap * 0.5 then
            table.insert(message, Color(255, 255, 255))
            table.insert(message, " :sparkles:")
        end

        chat.AddText(unpack(message))
    end

    if ply == LocalPlayer() then
        local unlocks = Leveling:UnlocksAt(newLevel)
        if #unlocks > 0 then
            chat.AddText(prefixColor, "MUTINY Levels | ", Color(255, 255, 255), "Unlocked: " .. table.concat(unlocks, ", "))
        end
    end
end)

net.Receive("Leveling:ColoredMessage_Prestige", function()
    local ply = net.ReadEntity()
    local newPrestige = net.ReadUInt(8)

    if not IsValid(ply) then return end

    chat.AddText(
        Color(52, 152, 219), "MUTINY Levels | ",
        Color(255, 255, 255), ":star2: ",
        ply,
        Color(255, 255, 255), " reached Prestige " .. Leveling:NumberToRoman(newPrestige) .. "! :star2:"
    )
end)

net.Receive("Leveling:ColoredMessage_SpecialPrestige", function()
    local ply = net.ReadEntity()

    if not IsValid(ply) then return end

    local colors = {
        Color(255, 0, 0),
        Color(255, 127, 0),
        Color(255, 255, 0),
        Color(0, 255, 0),
        Color(0, 0, 255),
        Color(139, 0, 255),
    }

    local message = {":rocket: "}

    local name = ply:Nick()
    local nameLen = #name
    local colorIndex = 1

    for i = 1, nameLen do
        table.insert(message, colors[colorIndex])
        table.insert(message, name:sub(i, i))
        colorIndex = colorIndex + 1
        if colorIndex > #colors then
            colorIndex = 1
        end
    end

    table.insert(message, Color(255, 255, 255))
    table.insert(message, " is a true legend! :rocket:")

    MutinyChat.AddText("Levels", unpack(message))
end)
