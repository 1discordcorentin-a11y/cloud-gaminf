-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/govwork/cl_minigame_patrol.lua
GovWork.PatrolCheckpointFlash = GovWork.PatrolCheckpointFlash or 0

hook.Add("HUDPaint", "GovWork.PatrolHUD", function()
    if GovWork.ClientState ~= "patrol" and GovWork.ClientState ~= "walking" then return end
    if GovWork.ClientTask ~= 7 then return end

    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local sw, sh = ScrW(), ScrH()
    local progress = GovWork.PatrolProgress
    local total = GovWork.PatrolTotal

    if total <= 0 then return end

    local barW = math.Round(sh * 0.2)
    local barH = math.Round(sh * 0.022)
    local barX = sw / 2 - barW / 2
    local barY = math.Round(sh * 0.08)

    draw.RoundedBox(4, barX, barY, barW, barH, Color(30, 30, 34, 200))

    local fillFrac = math.Clamp(progress / total, 0, 1)
    if fillFrac > 0 then
        draw.RoundedBox(4, barX, barY, barW * fillFrac, barH, ColorAlpha(Color(33, 150, 243), 180))
    end

    XeninUI:DrawShadowText("PATROL: " .. progress .. "/" .. total, "GovWork:12", sw / 2, barY + barH / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 150)

    GovWork.PatrolCheckpointFlash = Lerp(FrameTime() * 4, GovWork.PatrolCheckpointFlash, 0)
    if GovWork.PatrolCheckpointFlash > 0.01 then
        local flashAlpha = GovWork.PatrolCheckpointFlash * 100
        draw.RoundedBox(0, 0, 0, sw, sh, ColorAlpha(Color(76, 175, 80), flashAlpha))
    end
end)

local oldPatrolProgress = 0
hook.Add("Think", "GovWork.PatrolFlashCheck", function()
    if GovWork.PatrolProgress > oldPatrolProgress and GovWork.ClientTask == 7 then
        GovWork.PatrolCheckpointFlash = 1
    end
    oldPatrolProgress = GovWork.PatrolProgress
end)

