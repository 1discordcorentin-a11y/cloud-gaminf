-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/govwork/cl_minigame_records.lua
function GovWork.OpenRecordsMiniGame()
    local count = net.ReadUInt(4)
    local records = {}
    for i = 1, count do
        records[i] = {
            name = net.ReadString(),
            cat = net.ReadUInt(4),
            sorted = false,
        }
    end

    local accent = Color(33, 150, 243)
    local frame = GovWork.CreateMiniGameFrame("SORT POLICE RECORDS", accent, 520, 400)
    local content = frame.Content
    local selectedRecord = nil

    local catColors = {
        Color(244, 67, 54),
        Color(255, 152, 0),
        Color(33, 150, 243),
    }

    local body = content:Add("DPanel")
    body:Dock(FILL)
    body:DockPadding(0, 8, 0, 0)
    body.Paint = nil

    local leftPanel = body:Add("DPanel")
    leftPanel:Dock(LEFT)
    leftPanel:SetWide(240)
    leftPanel:DockPadding(0, 0, 8, 0)
    leftPanel.Paint = nil

    GovWork.SectionLabel(leftPanel, "Case Files", accent, {bottom = 4})

    local recordButtons = {}
    for i, rec in ipairs(records) do
        local caseNum = string.format("#%04d", math.random(1000, 9999))
        local row = leftPanel:Add("XeninUI.Button")
        row:Dock(TOP)
        row:SetTall(44)
        row:DockMargin(0, 0, 0, 4)
        row:SetText("")
        row._hoverLerp = 0
        row._flash = 0
        row._flashCol = color_white

        row.Paint = function(s, w, h)
            if rec.sorted then
                draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 30))
                draw.SimpleText("SORTED", "GovWork:13", w / 2, h / 2, Color(76, 175, 80, 120), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                return
            end

            s._hoverLerp = Lerp(FrameTime() * 8, s._hoverLerp, s:IsHovered() and 1 or 0)
            s._flash = Lerp(FrameTime() * 4, s._flash, 0)

            local selected = selectedRecord == i
            local bg = selected and Color(50, 50, 55) or Color(38, 38, 42)
            draw.RoundedBox(4, 0, 0, w, h, bg)

            local catCol = catColors[rec.cat] or accent
            draw.RoundedBoxEx(4, 0, 0, 4, h, catCol, true, false, true, false)

            if s._hoverLerp > 0 then
                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, s._hoverLerp * 20))
            end

            if s._flash > 0.01 then
                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(s._flashCol, s._flash * 80))
            end

            if selected then
                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(accent, 30))
            end

            draw.SimpleText("Case " .. caseNum, "GovWork:12", 12, h * 0.3, Color(150, 150, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(rec.name, "GovWork:14", 12, h * 0.68, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        row.DoClick = function()
            if rec.sorted then return end
            selectedRecord = i
            surface.PlaySound("ui/buttonclick.wav")
        end

        recordButtons[i] = row
    end

    local rightPanel = body:Add("DPanel")
    rightPanel:Dock(FILL)
    rightPanel:DockPadding(8, 0, 0, 0)
    rightPanel.Paint = nil

    GovWork.SectionLabel(rightPanel, "Categories", Color(76, 175, 80), {bottom = 4})

    for catIdx, catName in ipairs(GovWork.RecordCategories) do
        local bin = rightPanel:Add("XeninUI.Button")
        bin:Dock(TOP)
        bin:SetTall(56)
        bin:DockMargin(0, 0, 0, 6)
        bin:SetText("")
        bin._hoverLerp = 0
        bin._flash = 0
        bin._flashCol = color_white
        bin._count = 0

        bin.Paint = function(s, w, h)
            s._hoverLerp = Lerp(FrameTime() * 8, s._hoverLerp, s:IsHovered() and 1 or 0)
            s._flash = Lerp(FrameTime() * 4, s._flash, 0)

            draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 38))
            draw.RoundedBoxEx(4, 0, 0, 4, h, catColors[catIdx], true, false, true, false)

            surface.SetMaterial(GovWork.GradLeft)
            surface.SetDrawColor(ColorAlpha(catColors[catIdx], 15))
            surface.DrawTexturedRect(4, 0, w * 0.4, h)

            if s._hoverLerp > 0 and selectedRecord then
                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, s._hoverLerp * 20))
            end

            if s._flash > 0.01 then
                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(s._flashCol, s._flash * 60))
            end

            draw.SimpleText(catName, "GovWork:16", 14, h * 0.38, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(s._count .. " filed", "GovWork:12", 14, h * 0.68, Color(120, 120, 120), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        bin.DoClick = function()
            if not selectedRecord then return end
            local rec = records[selectedRecord]
            if not rec or rec.sorted then
                selectedRecord = nil
                return
            end

            if rec.cat == catIdx then
                rec.sorted = true
                rec.filed = catIdx
                bin._count = bin._count + 1
                bin._flash = 1
                bin._flashCol = Color(76, 175, 80)
                surface.PlaySound("buttons/lightswitch2.wav")
                selectedRecord = nil

                local allSorted = true
                for _, r in ipairs(records) do
                    if not r.sorted then allSorted = false break end
                end
                if allSorted then
                    timer.Simple(0.3, function()
                        GovWork.MiniGameComplete(true)
                        local filed = {}
                        for j, r in ipairs(records) do
                            filed[j] = r.filed
                        end
                        GovWork.SubmitMiniGame(1, filed)
                    end)
                end
            else
                bin._flash = 1
                bin._flashCol = Color(244, 67, 54)
                if recordButtons[selectedRecord] then
                    recordButtons[selectedRecord]._flash = 1
                    recordButtons[selectedRecord]._flashCol = Color(244, 67, 54)
                end
                surface.PlaySound("buttons/button10.wav")
                selectedRecord = nil
            end
        end
    end
end

