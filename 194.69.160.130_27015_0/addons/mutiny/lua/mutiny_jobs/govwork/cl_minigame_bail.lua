-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/govwork/cl_minigame_bail.lua
function GovWork.OpenBailMiniGame()
    local bailName = net.ReadString()
    local bailCharge = net.ReadString()
    local bailAmount = net.ReadString()
    local bailDate = net.ReadString()
    local bailOfficer = net.ReadString()

    local accent = Color(156, 39, 176)
    local frame = GovWork.CreateMiniGameFrame("FILL BAIL FORM", accent, 540, 440)
    local content = frame.Content
    local attempts = 0
    local maxAttempts = 2

    local body = content:Add("DPanel")
    body:Dock(FILL)
    body:DockPadding(0, 4, 0, 0)
    body.Paint = nil

    local leftPanel = body:Add("DPanel")
    leftPanel:Dock(LEFT)
    leftPanel:SetWide(220)
    leftPanel:DockPadding(0, 0, 8, 0)
    leftPanel.Paint = nil

    GovWork.SectionLabel(leftPanel, "Detainee Info", accent, {bottom = 4})

    local refPanel = leftPanel:Add("DPanel")
    refPanel:Dock(TOP)
    refPanel:SetTall(220)
    refPanel:DockPadding(10, 8, 10, 8)
    refPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 34))
        draw.RoundedBoxEx(4, 0, 0, 3, h, accent, true, false, true, false)
        surface.SetMaterial(GovWork.GradLeft)
        surface.SetDrawColor(ColorAlpha(accent, 15))
        surface.DrawTexturedRect(3, 0, w * 0.4, h)
    end

    local refFields = {
        {"Name:", bailName},
        {"Charge:", bailCharge},
        {"Bail Amount:", "$" .. string.Comma(tonumber(bailAmount) or 0)},
        {"Date:", bailDate},
        {"Officer:", bailOfficer},
    }

    for i, field in ipairs(refFields) do
        local row = refPanel:Add("DPanel")
        row:Dock(TOP)
        row:SetTall(38)
        row:DockMargin(0, 0, 0, 2)
        row.Paint = function(s, w, h)
            draw.SimpleText(field[1], "GovWork:12", 0, h * 0.3, Color(140, 140, 140), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(field[2], "GovWork:14", 0, h * 0.72, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local rightPanel = body:Add("DPanel")
    rightPanel:Dock(FILL)
    rightPanel:DockPadding(8, 0, 0, 0)
    rightPanel.Paint = nil

    GovWork.SectionLabel(rightPanel, "Bail Form", Color(76, 175, 80), {bottom = 4})

    local fieldLabels = {"Suspect Name", "Crime Charged", "Bail Amount ($)", "Date of Arrest", "Arresting Officer"}
    local entries = {}

    local feedbackLabel = rightPanel:Add("DPanel")
    feedbackLabel:Dock(TOP)
    feedbackLabel:SetTall(18)
    feedbackLabel._text = "Copy the detainee info into the form"
    feedbackLabel._col = Color(140, 140, 140)
    feedbackLabel.Paint = function(s, w, h)
        draw.SimpleText(s._text, "GovWork:12", 0, h / 2, s._col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    for i, label in ipairs(fieldLabels) do
        local lbl = rightPanel:Add("DLabel")
        lbl:Dock(TOP)
        lbl:SetTall(14)
        lbl:DockMargin(0, 2, 0, 0)
        lbl:SetText(label)
        lbl:SetFont("GovWork:12")
        lbl:SetTextColor(Color(160, 160, 160))

        local entry = rightPanel:Add("XeninUI.TextEntry")
        entry:Dock(TOP)
        entry:SetTall(32)
        entry:DockMargin(0, 1, 0, 0)
        entry:SetPlaceholder(label .. "...")
        entries[i] = entry
    end

    local submitBtn = GovWork.StyledButton(rightPanel, "FILE BAIL FORM", accent, 160)
    submitBtn:Dock(TOP)
    submitBtn:SetTall(34)
    submitBtn:DockMargin(0, 6, 0, 0)

    submitBtn.DoClick = function()
        local values = {}
        for i, entry in ipairs(entries) do
            values[i] = string.sub(GovWork.BailInput(i, entry:GetText() or entry:GetValue() or ""), 1, 255)
        end

        GovWork.SubmitMiniGame(4, nil, values, function(verdict)
            if verdict == 1 then
                GovWork.MiniGameComplete(true)
            else
                attempts = attempts + 1
                if verdict == 2 then
                    feedbackLabel._text = "Failed - too many wrong attempts"
                    feedbackLabel._col = Color(244, 67, 54)
                    surface.PlaySound("buttons/button10.wav")
                    timer.Simple(0.5, function()
                        GovWork.MiniGameComplete(false)
                    end)
                else
                    feedbackLabel._text = "Some fields are wrong! " .. (maxAttempts - attempts) .. " attempt left"
                    feedbackLabel._col = Color(244, 67, 54)
                    surface.PlaySound("buttons/button10.wav")
                end
            end
        end)
    end
end

