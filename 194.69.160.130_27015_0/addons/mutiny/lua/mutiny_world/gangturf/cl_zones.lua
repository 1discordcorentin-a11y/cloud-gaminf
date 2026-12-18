-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/gangturf/cl_zones.lua
GANGTURF.ZoneRender = GANGTURF.ZoneRender or {}

local matGlow = Material("sprites/glow04_noz")
local matBeam = Material("sprites/light_glow02_add")
local matFlat = CreateMaterial("GangTurfZoneWall", "UnlitGeneric", {
    ["$basetexture"] = "color/white",
    ["$vertexcolor"] = 1,
    ["$vertexalpha"] = 1,
    ["$translucent"] = 1,
    ["$nocull"] = 1
})

function GANGTURF:GetLeadingGang()
    local sorted = self:GetSortedScores()
    if #sorted == 0 then return nil, nil, false end

    local first = sorted[1]
    local second = sorted[2]

    if second and first.score == second.score then
        return nil, nil, true
    end

    local gangName = self:GetCachedGangName(first.gangID)
    return first.gangID, gangName, false
end

function GANGTURF:DrawZone3D(territory)
    if not territory then return end
    if not territory.points or #territory.points < 3 then return end

    local points = territory.points
    local minZ = territory.minZ

    local leadGangID, leadGangName, isTied = self:GetLeadingGang()

    local baseColor
    local pulse = math.sin(CurTime() * 2) * 0.15 + 0.85

    if isTied or not leadGangID then
        baseColor = self.Colors.warning
    else
        local myGangID = LocalPlayer():GetGangID()
        if leadGangID == myGangID then
            baseColor = self.Colors.ally
        else
            baseColor = self.Colors.enemy
        end
    end

    local groundZ = minZ + 5
    local wallHeight = 350
    local wallAlpha = 40 * pulse
    local edgeAlpha = 180 * pulse

    render.SetMaterial(matFlat)

    for i = 1, #points do
        local nextI = i % #points + 1
        local p1 = Vector(points[i].x, points[i].y, groundZ)
        local p2 = Vector(points[nextI].x, points[nextI].y, groundZ)
        local p1Top = Vector(points[i].x, points[i].y, groundZ + wallHeight)
        local p2Top = Vector(points[nextI].x, points[nextI].y, groundZ + wallHeight)

        local wallColor = Color(baseColor.r, baseColor.g, baseColor.b, wallAlpha)

        render.DrawQuad(p1, p2, p2Top, p1Top, wallColor)
    end

    local edgeColor = Color(baseColor.r, baseColor.g, baseColor.b, edgeAlpha)

    render.SetMaterial(matBeam)

    for i = 1, #points do
        local nextI = i % #points + 1
        local p1 = Vector(points[i].x, points[i].y, groundZ)
        local p2 = Vector(points[nextI].x, points[nextI].y, groundZ)
        local p1Top = Vector(points[i].x, points[i].y, groundZ + wallHeight)
        local p2Top = Vector(points[nextI].x, points[nextI].y, groundZ + wallHeight)

        render.DrawBeam(p1, p2, 8, 0, 1, edgeColor)
        render.DrawBeam(p1Top, p2Top, 8, 0, 1, edgeColor)
        render.DrawBeam(p1, p1Top, 6, 0, 1, edgeColor)
    end

    render.SetMaterial(matGlow)
    for i = 1, #points do
        local cornerPos = Vector(points[i].x, points[i].y, groundZ)
        render.DrawSprite(cornerPos, 32, 32, edgeColor)
        local topPos = Vector(points[i].x, points[i].y, groundZ + wallHeight)
        render.DrawSprite(topPos, 24, 24, edgeColor)
    end
end

function GANGTURF:DrawZone2D(territory)
    if not territory then return end

    local pos = territory.pos
    local screenPos = pos:ToScreen()

    if not screenPos.visible then return end

    local dist = LocalPlayer():GetPos():Distance(pos)
    local alpha = math.Clamp(255 - (dist / 6000 * 100), 150, 255)

    local leadGangID, leadGangName, isTied = self:GetLeadingGang()

    local statusColor, statusText
    local pulse = math.sin(CurTime() * 4) * 0.3 + 0.7

    if isTied or not leadGangID then
        statusColor = ColorAlpha(self.Colors.warning, 255 * pulse)
        statusText = "CONTESTED"
    else
        local myGangID = LocalPlayer():GetGangID()
        if leadGangID == myGangID then
            statusColor = ColorAlpha(self.Colors.ally, 255)
            statusText = "YOUR GANG LEADS"
        else
            statusColor = ColorAlpha(self.Colors.enemy, 255 * pulse)
            statusText = leadGangName .. " LEADS"
        end
    end

    self.ShadowText(territory.name, "GangTurf.ZoneLabel", screenPos.x, screenPos.y - 28, ColorAlpha(self.Colors.text, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    self.ShadowText(statusText, "GangTurf.ZoneStatus", screenPos.x, screenPos.y + 2, ColorAlpha(statusColor, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local distText = string.format("%.0fm", dist * 0.01905)
    draw.SimpleText(distText, "GangTurf.Text", screenPos.x, screenPos.y + 28, ColorAlpha(self.Colors.textMuted, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function IsLocalPlayerInGang()
    local lp = LocalPlayer()
    return IsValid(lp) and lp:GetGangID() and lp:GetGangID() > 0
end

hook.Add("PostDrawTranslucentRenderables", "GANGTURF.DrawZones3D", function(depth, skybox)
    if skybox then return end
    if GANGTURF.State.status ~= GANGTURF_ACTIVE and GANGTURF.State.status ~= GANGTURF_JOINING then return end
    if not IsLocalPlayerInGang() then return end

    local territory = GANGTURF:GetTerritory(GANGTURF.State.targetTerritory)
    if not territory then return end

    local dist = LocalPlayer():GetPos():Distance(territory.pos)
    if dist < 5000 then
        GANGTURF:DrawZone3D(territory)
    end
end)

hook.Add("HUDPaint", "GANGTURF.DrawZones2D", function()
    if GANGTURF.State.status ~= GANGTURF_ACTIVE and GANGTURF.State.status ~= GANGTURF_JOINING then return end
    if not IsLocalPlayerInGang() then return end

    local territory = GANGTURF:GetTerritory(GANGTURF.State.targetTerritory)
    if not territory then return end

    local dist = LocalPlayer():GetPos():Distance(territory.pos)
    if dist < 10000 then
        GANGTURF:DrawZone2D(territory)
    end
end)

local zoneWash = Material("gui/gradient_up")
local zonePlate = Color(13, 13, 13, 220)

function GANGTURF:DrawZoneStatus()
    if self.State.status ~= GANGTURF_ACTIVE then return end
    if not IsLocalPlayerInGang() then return end

    local territory = self:GetTerritory(self.State.targetTerritory)
    if not territory then return end

    local playerPos = LocalPlayer():GetPos()
    local isInZone = self:IsInTerritory(playerPos, territory)

    local leadGangID, leadGangName, isTied = self:GetLeadingGang()
    local myGangID = LocalPlayer():GetGangID()

    local zoneText, zoneColor

    if not isInZone then
        zoneText = "Not in Zone"
        zoneColor = self.Colors.error
    elseif isTied or not leadGangID then
        zoneText = "Contested"
        zoneColor = self.Colors.warning
    elseif leadGangID == myGangID then
        zoneText = "Controlled"
        zoneColor = self.Colors.ally
    else
        zoneText = "Contested"
        zoneColor = self.Colors.warning
    end

    if not MutinyHUD.Begin("gangturf.zonestatus") then return end

    local ss = MutinyHUD.DesignScale()
    local scrW, scrH = ScrW(), ScrH()
    local centerX = scrW / 2

    local hasGracePeriod = self:IsInGracePeriod(LocalPlayer())
    if hasGracePeriod then
        zoneText = string.format("Vulnerable %.1fs", self:GetGracePeriodRemaining(LocalPlayer()))
        zoneColor = self.Colors.error
    end

    local panelW = math.Round(220 * ss)
    local panelH = math.Round(40 * ss)
    local panelX = math.Round(centerX - panelW / 2)
    local panelY = math.Round(scrH - panelH - 30 * ss)
    local bar = math.max(1, math.Round(2 * ss))
    local pulse = (hasGracePeriod or not isInZone or zoneText == "Contested") and (math.sin(CurTime() * 4) * 0.2 + 0.8) or 1

    MutinyHUD.Blur(panelX, panelY, panelW, panelH)
    surface.SetDrawColor(zoneColor.r, zoneColor.g, zoneColor.b, 76 * pulse)
    surface.SetMaterial(zoneWash)
    surface.DrawTexturedRectUV(panelX, panelY, panelW, panelH, 0, 0.004, 1, 0.996)
    draw.RoundedBoxEx(math.Round(8 * ss), panelX, panelY, panelW, panelH, zonePlate, true, true, false, false)
    surface.SetDrawColor(zoneColor.r, zoneColor.g, zoneColor.b, 255)
    surface.DrawRect(panelX, panelY + panelH - bar, panelW, bar)

    self.ShadowText(zoneText, MutinyHUD.Font(17, ss), centerX, panelY + (panelH - bar) / 2, ColorAlpha(zoneColor, 255 * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    MutinyHUD.End()
end

hook.Add("HUDPaint", "GANGTURF.DrawZoneStatus", function()
    GANGTURF:DrawZoneStatus()
end)

