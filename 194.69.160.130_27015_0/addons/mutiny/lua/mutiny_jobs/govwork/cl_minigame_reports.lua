-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/govwork/cl_minigame_reports.lua
function GovWork.OpenReportsMiniGame()
    local reportText = net.ReadString()
    local numQuestions = net.ReadUInt(4)
    local questions = {}
    for i = 1, numQuestions do
        local q = net.ReadString()
        local numAnswers = net.ReadUInt(4)
        local answers = {}
        for j = 1, numAnswers do
            answers[j] = net.ReadString()
        end
        questions[i] = {q = q, answers = answers}
    end

    local accent = Color(244, 67, 54)
    local frame = GovWork.CreateMiniGameFrame("FILL CRIME REPORT", accent, 500, 560)

    local content = frame.Content
    local selectedAnswers = {}

    GovWork.SectionLabel(content, "Incident Report", accent, {bottom = 4})

    local textPanel = content:Add("DPanel")
    textPanel:Dock(TOP)
    textPanel:SetTall(140)
    textPanel:DockPadding(12, 8, 12, 8)
    textPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 34))
        draw.RoundedBoxEx(4, 0, 0, 3, h, accent, true, false, true, false)
        surface.SetMaterial(GovWork.GradLeft)
        surface.SetDrawColor(ColorAlpha(accent, 10))
        surface.DrawTexturedRect(3, 0, w * 0.5, h)
    end

    local textLabel = textPanel:Add("DLabel")
    textLabel:Dock(FILL)
    textLabel:SetWrap(true)
    textLabel:SetAutoStretchVertical(false)
    textLabel:SetText(reportText)
    textLabel:SetFont("GovWork:13")
    textLabel:SetTextColor(Color(210, 210, 210))

    GovWork.QuickLine(content, TOP, 6, {top = 4, bottom = 2})

    local feedbackLabel = content:Add("DPanel")
    feedbackLabel:Dock(TOP)
    feedbackLabel:SetTall(18)
    feedbackLabel._text = "Answer each question based on the report above"
    feedbackLabel._col = Color(140, 140, 140)
    feedbackLabel.Paint = function(s, w, h)
        draw.SimpleText(s._text, "GovWork:12", 0, h / 2, s._col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local scroll = content:Add("XeninUI.ScrollPanel")
    scroll:Dock(FILL)
    scroll:DockMargin(0, 4, 0, 4)

    for qIdx, question in ipairs(questions) do
        local qPanel = scroll:Add("DPanel")
        qPanel:Dock(TOP)
        qPanel:SetTall(24)
        qPanel:DockMargin(0, 4, 0, 0)
        qPanel.Paint = function(s, w, h)
            draw.SimpleText("Q" .. qIdx .. ": " .. question.q, "GovWork:13", 4, h / 2, Color(200, 200, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        for aIdx, answer in ipairs(question.answers) do
            local ansBtn = scroll:Add("XeninUI.Button")
            ansBtn:Dock(TOP)
            ansBtn:SetTall(28)
            ansBtn:DockMargin(12, 1, 0, 0)
            ansBtn:SetText("")
            ansBtn._hoverLerp = 0

            ansBtn.Paint = function(s, w, h)
                s._hoverLerp = Lerp(FrameTime() * 8, s._hoverLerp, s:IsHovered() and 1 or 0)
                local selected = selectedAnswers[qIdx] == aIdx
                local bg = selected and Color(50, 50, 60) or Color(35, 35, 38)
                draw.RoundedBox(4, 0, 0, w, h, bg)

                if selected then
                    draw.RoundedBoxEx(4, 0, 0, 3, h, accent, true, false, true, false)
                    draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(accent, 15))
                end

                if s._hoverLerp > 0 then
                    draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, s._hoverLerp * 15))
                end

                local indicator = selected and "[X]" or "[ ]"
                draw.SimpleText(indicator, "GovWork:12", 8, h / 2, selected and accent or Color(100, 100, 100), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(answer, "GovWork:13", 32, h / 2, selected and color_white or Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            ansBtn.DoClick = function()
                selectedAnswers[qIdx] = aIdx
                surface.PlaySound("ui/buttonclick.wav")
            end
        end
    end

    local submitBtn = GovWork.StyledButton(content, "SUBMIT REPORT", accent, 160)
    submitBtn:Dock(BOTTOM)
    submitBtn:SetTall(32)
    submitBtn:DockMargin(0, 4, 0, 0)

    submitBtn.DoClick = function()
        for i = 1, #questions do
            if not selectedAnswers[i] then
                feedbackLabel._text = "Answer all questions before submitting!"
                feedbackLabel._col = Color(244, 67, 54)
                surface.PlaySound("buttons/button10.wav")
                return
            end
        end

        GovWork.SubmitMiniGame(5, selectedAnswers, nil, function(verdict)
            if verdict == 1 then
                GovWork.MiniGameComplete(true)
            else
                feedbackLabel._text = "Incorrect answers - report rejected"
                feedbackLabel._col = Color(244, 67, 54)
                surface.PlaySound("buttons/button10.wav")
                timer.Simple(0.5, function()
                    GovWork.MiniGameComplete(false)
                end)
            end
        end)
    end
end

