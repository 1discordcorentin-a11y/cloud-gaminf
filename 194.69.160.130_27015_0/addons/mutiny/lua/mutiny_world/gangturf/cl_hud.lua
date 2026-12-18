-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/gangturf/cl_hud.lua
GANGTURF.HUD = GANGTURF.HUD or {}
GANGTURF.HUD.GangIcons = GANGTURF.HUD.GangIcons or {}

hook.Remove("HUDPaint", "GANGTURF.DrawHUD")

if IsValid(GANGTURF.HUD.Banner) then
    MutinyHUD.BannerRelease(GANGTURF.HUD.Banner)
    GANGTURF.HUD.Banner:Remove()
    GANGTURF.HUD.Banner = nil
end

local PLATE_W = 560
local HEAD_H = 76
local ROW_H = 30
local PRIORITY = 30

local textCol = Color(255, 255, 255)
local mutedCol = Color(165, 165, 172)
local shadowCol = Color(0, 0, 0, 190)
local cellBg = Color(255, 255, 255, 8)
local rankColors = { Color(255, 215, 0), Color(192, 192, 192), Color(205, 127, 50) }

local function FormatTime(seconds)
    seconds = math.max(0, math.floor(seconds))
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function Label(str, font, x, y, col, ax, ay)
    draw.SimpleText(str, font, x + 1, y + 1, shadowCol, ax, ay)
    draw.SimpleText(str, font, x, y, col, ax, ay)
end

local function GetGangIcon(gangID)
    if GANGTURF.HUD.GangIcons[gangID] then
        return GANGTURF.HUD.GangIcons[gangID]
    end

    local iconUrl = GANGTURF:GetCachedGangIcon(gangID)
    if iconUrl and iconUrl ~= "" and BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.GetImage then
        BRICKS_SERVER.Func.GetImage(iconUrl, function(mat)
            if mat then
                GANGTURF.HUD.GangIcons[gangID] = mat
            end
        end)
    end

    return nil
end

local function BannerTall(count)
    local rows = count > 0 and math.ceil(math.min(count, 4) / 2) or 1
    return HEAD_H + rows * ROW_H + 10
end

local function PaintBanner(panel, w, h)
    local GT = GANGTURF
    local s = ScrH() / 1080
    local joining = GT.State.status == GANGTURF_JOINING

    local left, window
    if joining then
        left = math.max(0, (GT.State.joinEndTime or 0) - CurTime())
        window = GT.Config.JoinWindow or 30
    else
        left = GT:GetTimeRemaining()
        window = GT.Config.Duration or 300
    end

    local late = not joining and left < 10
    local accent = joining and GT.Colors.warning or (late and GT.Colors.error or GT.Colors.primary)
    MutinyHUD.EventPlate(panel, w, h, accent, { ss = s, frac = window > 0 and math.Clamp(left / window, 0, 1) or 0 })

    local pad = math.Round(20 * s)
    local clock = FormatTime(left)
    local clockFont = MutinyHUD.Font(34, s)
    surface.SetFont(clockFont)
    local clockW = surface.GetTextSize(clock)

    local territory = GT:GetTerritory(GT.State.targetTerritory)
    local titleFont = MutinyHUD.Font(24, s)
    local title = MutinyHUD.TrimTo(territory and territory.name or "Turf War", titleFont, w - pad * 3 - clockW)

    Label("Turf War", MutinyHUD.Font(13, s), pad, 12 * s, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    Label(title, titleFont, pad, 27 * s, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    Label(joining and "Joining" or "Live", MutinyHUD.Font(14, s), pad, 54 * s, mutedCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    Label(clock, clockFont, w - pad, 12 * s, late and GT.Colors.error or textCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

    local top = math.Round(HEAD_H * s)
    local cellH = math.Round((ROW_H - 6) * s)
    local scores = GT:GetSortedScores()

    if #scores == 0 then
        Label("Waiting for gangs", MutinyHUD.Font(14, s), w / 2, top + cellH / 2, mutedCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return
    end

    local lp = LocalPlayer()
    local myGang = IsValid(lp) and lp:GetGangID() or 0
    local gap = math.Round(8 * s)
    local cellW = math.floor((w - pad * 2 - gap) / 2)
    local rowStep = math.Round(ROW_H * s)
    local font = MutinyHUD.Font(15, s)
    local iconSize = math.Round(cellH - 8 * s)

    for i = 1, math.min(#scores, 4) do
        local data = scores[i]
        local cx = pad + ((i - 1) % 2) * (cellW + gap)
        local cy = top + math.floor((i - 1) / 2) * rowStep
        local mid = cy + cellH / 2

        draw.RoundedBox(math.Round(4 * s), cx, cy, cellW, cellH, cellBg)
        Label(tostring(i), font, cx + math.Round(12 * s), mid, rankColors[i] or mutedCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local ix = cx + math.Round(24 * s)
        local icon = GetGangIcon(data.gangID)
        if icon then
            surface.SetMaterial(icon)
            surface.SetDrawColor(255, 255, 255, 255)
            surface.DrawTexturedRect(ix, math.Round(cy + (cellH - iconSize) / 2), iconSize, iconSize)
        end

        local scoreText = string.Comma(data.score)
        surface.SetFont(font)
        local scoreW = surface.GetTextSize(scoreText)
        local nx = ix + iconSize + math.Round(8 * s)
        local name = MutinyHUD.TrimTo(GT:GetCachedGangName(data.gangID), font, cx + cellW - nx - scoreW - math.Round(18 * s))

        Label(name, font, nx, mid, data.gangID == myGang and GT.Colors.ally or textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        Label(scoreText, font, cx + cellW - math.Round(10 * s), mid, GT.Colors.success, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

local function DropBanner()
    local panel = GANGTURF.HUD.Banner
    if not IsValid(panel) then return end

    GANGTURF.HUD.Banner = nil
    panel:AlphaTo(0, 0.3, 0, function()
        if IsValid(panel) then
            MutinyHUD.BannerRelease(panel)
            panel:Remove()
        end
    end)
end

local function BannerWanted()
    local status = GANGTURF.State.status
    if status ~= GANGTURF_ACTIVE and status ~= GANGTURF_JOINING then return false end
    if MutinyHUD.Hidden("gangturf.hud") then return false end

    local lp = LocalPlayer()
    local gang = IsValid(lp) and lp:GetGangID()
    return gang ~= nil and gang > 0
end

hook.Add("Think", "GANGTURF.Banner", function()
    local H = GANGTURF.HUD

    if not BannerWanted() then
        if IsValid(H.Banner) then DropBanner() end
        return
    end

    local s = ScrH() / 1080
    local count = math.min(table.Count(GANGTURF.State.scores or {}), 4)
    local w, tall = math.Round(PLATE_W * s), math.Round(BannerTall(count) * s)

    if not IsValid(H.Banner) then
        local panel = vgui.Create("DPanel")
        panel:SetSize(w, tall)
        MutinyHUD.BannerSlot(panel, PRIORITY)
        panel:SetMouseInputEnabled(false)
        panel:SetAlpha(0)
        panel:AlphaTo(255, 0.3)
        panel.Paint = function(self, w, h)
            if not MutinyHUD.BeginOpacity("gangturf.hud") then return end
            PaintBanner(self, w, h)
            MutinyHUD.End()
        end
        H.Banner = panel
        return
    end

    if H.Banner:GetTall() ~= tall or H.Banner:GetWide() ~= w then
        H.Banner:SetSize(w, tall)
    end
end)

function GANGTURF:OnEventStart(territoryID, territoryName)
    local lp = LocalPlayer()
    if IsValid(lp) and lp:GetGangID() and lp:GetGangID() > 0 then
        surface.PlaySound("buttons/button17.wav")
    end
end

function GANGTURF:OnEventEnd(territoryID, territoryName, winnerGangID, winnerGangName, finalScores, wasInInstance)
    local lp = LocalPlayer()
    local myGangID = IsValid(lp) and lp:GetGangID()
    if not myGangID or myGangID <= 0 then return end

    if winnerGangID and winnerGangID > 0 then
        if myGangID == winnerGangID then
            lp:ChatPrint("{orange MUTINY Turf} | {green Your gang won} the turf battle for {yellow " .. territoryName .. "}!")
            surface.PlaySound("buttons/button3.wav")
        else
            lp:ChatPrint("{orange MUTINY Turf} | {red " .. winnerGangName .. "} won the turf battle for {yellow " .. territoryName .. "}")
            surface.PlaySound("buttons/button10.wav")
        end
    else
        lp:ChatPrint("{orange MUTINY Turf} | The turf battle for {yellow " .. territoryName .. "} ended in a {red draw}!")
    end
end

function GANGTURF:OnEventCancelled(reason)
    LocalPlayer():ChatPrint("{orange MUTINY Turf} | {red " .. reason .. "}")
end

function GANGTURF:OnScoresUpdated(scores)
end

function GANGTURF:OnStateSync()
end

function GANGTURF:OnTerritoryUpdated(territoryID, ownerGangID, ownerGangName)

end

function GANGTURF:OnPlayerJoined(ply, gangID, gangName)
    if not self:IsLocalPlayerInInstance() then return end
    if IsValid(ply) then
        LocalPlayer():ChatPrint("{orange MUTINY Turf} | {white " .. ply:Nick() .. "} joined for {yellow " .. gangName .. "}")
    end
end

