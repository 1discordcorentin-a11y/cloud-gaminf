-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/govwork/cl_minigame_documents.lua
function GovWork.OpenDocumentsMiniGame()
    local fields = {}
    for i = 1, 8 do
        fields[i] = net.ReadString()
    end

    local accent = Color(76, 175, 80)
    local frame = GovWork.CreateMiniGameFrame("INSPECT DOCUMENTS", accent, 480, 480)
    local content = frame.Content
    local flagged = {}
    local attempts = 0
    local maxAttempts = 2

    local fieldNames = {"Name", "Date", "Badge #", "District", "Offense", "Fine", "Signature", "Stamp"}

    GovWork.SectionLabel(content, "Document Review", accent, {bottom = 4})

    local docPanel = content:Add("DPanel")
    docPanel:Dock(TOP)
    docPanel:SetTall(220)
    docPanel:DockPadding(12, 10, 12, 10)
    docPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(235, 232, 225))
        draw.RoundedBox(2, 3, 3, w - 6, h - 6, Color(245, 242, 235))
    end

    for i, fieldName in ipairs(fieldNames) do
        local row = docPanel:Add("DPanel")
        row:Dock(TOP)
        row:SetTall(24)
        row:DockMargin(0, 0, 0, 1)
        row.Paint = function(s, w, h)
            local isError = flagged[i]
            if isError then
                draw.RoundedBox(2, 0, 0, w, h, Color(255, 200, 200))
            end
            draw.SimpleText(fieldName .. ":", "GovWork:12B", 4, h / 2, Color(80, 80, 80), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(fields[i], "GovWork:13", 110, h / 2, Color(30, 30, 30), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    GovWork.QuickLine(content, TOP, 6, {top = 6, bottom = 2})

    local instrLabel = content:Add("DPanel")
    instrLabel:Dock(TOP)
    instrLabel:SetTall(20)
    instrLabel._text = "Click fields that contain errors (find 3)"
    instrLabel._col = Color(160, 160, 160)
    instrLabel.Paint = function(s, w, h)
        draw.SimpleText(s._text, "GovWork:13", w / 2, h / 2, s._col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local btnPanel = content:Add("DPanel")
    btnPanel:Dock(TOP)
    btnPanel:SetTall(76)
    btnPanel:DockMargin(0, 4, 0, 4)
    btnPanel.Paint = nil

    local function CenterChildren(s, w)
        local totalW = 0
        local children = s:GetChildren()
        for _, child in ipairs(children) do
            local ml = select(1, child:GetDockMargin())
            totalW = totalW + child:GetWide() + ml
        end
        s:DockPadding(math.max(0, (w - totalW) / 2), 0, 0, 0)
    end

    local topRow = btnPanel:Add("DPanel")
    topRow:Dock(TOP)
    topRow:SetTall(34)
    topRow.Paint = nil
    topRow.PerformLayout = CenterChildren

    local bottomRow = btnPanel:Add("DPanel")
    bottomRow:Dock(TOP)
    bottomRow:SetTall(34)
    bottomRow:DockMargin(0, 8, 0, 0)
    bottomRow.Paint = nil
    bottomRow.PerformLayout = CenterChildren

    for i, fieldName in ipairs(fieldNames) do
        local parent = i <= 4 and topRow or bottomRow
        local btn = parent:Add("XeninUI.Button")
        btn:Dock(LEFT)
        btn:SetWide(106)
        btn:DockMargin((i == 1 or i == 5) and 0 or 4, 0, 0, 0)
        btn:SetText("")
        btn._hoverLerp = 0

        btn.Paint = function(s, w, h)
            s._hoverLerp = Lerp(FrameTime() * 8, s._hoverLerp, s:IsHovered() and 1 or 0)
            local isFlagged = flagged[i]
            local bg = isFlagged and Color(180, 50, 50) or Color(38, 38, 42)
            draw.RoundedBox(4, 0, 0, w, h, bg)
            if s._hoverLerp > 0 then
                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, s._hoverLerp * 20))
            end

            draw.SimpleText(fieldName, "GovWork:12", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        btn.DoClick = function()
            flagged[i] = not flagged[i]
            surface.PlaySound("ui/buttonclick.wav")
        end
    end

    local submitBtn = GovWork.StyledButton(content, "SUBMIT INSPECTION", accent, 200)
    submitBtn:Dock(TOP)
    submitBtn:SetTall(34)
    submitBtn:DockMargin(0, 2, 0, 0)

    submitBtn.DoClick = function()
        local playerFlags = {}
        for i = 1, 8 do
            if flagged[i] then
                table.insert(playerFlags, i)
            end
        end

        if #playerFlags ~= 3 then
            instrLabel._text = "You must flag exactly 3 errors!"
            instrLabel._col = Color(244, 67, 54)
            surface.PlaySound("buttons/button10.wav")
            return
        end

        GovWork.SubmitMiniGame(3, playerFlags, nil, function(verdict)
            if verdict == 1 then
                GovWork.MiniGameComplete(true)
            else
                attempts = attempts + 1
                if verdict == 2 then
                    instrLabel._text = "Failed - too many wrong attempts"
                    instrLabel._col = Color(244, 67, 54)
                    surface.PlaySound("buttons/button10.wav")
                    timer.Simple(0.5, function()
                        GovWork.MiniGameComplete(false)
                    end)
                else
                    for i = 1, 8 do
                        flagged[i] = nil
                    end
                    instrLabel._text = "Wrong! " .. (maxAttempts - attempts) .. " attempt left - try again"
                    instrLabel._col = Color(244, 67, 54)
                    surface.PlaySound("buttons/button10.wav")
                end
            end
        end)
    end
end

