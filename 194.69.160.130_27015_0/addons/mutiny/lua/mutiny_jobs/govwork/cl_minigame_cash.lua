-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/govwork/cl_minigame_cash.lua
function GovWork.OpenCashMiniGame()
    local stacks = {}
    for i = 1, 2 do
        stacks[i] = {
            count = net.ReadUInt(8),
            denom = net.ReadUInt(16),
        }
    end

    local total = 0
    for _, s in ipairs(stacks) do
        total = total + (s.count * s.denom)
    end

    local function GenerateWrongTotal(correct)
        local offset = math.random(1, 5) * math.max(math.floor(correct * 0.05), 100)
        if math.random(1, 2) == 1 then offset = -offset end
        local wrong = correct + offset
        if wrong <= 0 then wrong = correct + math.abs(offset) end
        return wrong
    end

    local options = {total}
    local used = {[total] = true}
    while #options < 4 do
        local wrong = GenerateWrongTotal(total)
        if not used[wrong] then
            table.insert(options, wrong)
            used[wrong] = true
        end
    end

    for i = #options, 2, -1 do
        local j = math.random(i)
        options[i], options[j] = options[j], options[i]
    end

    local accent = Color(255, 152, 0)
    local frame = GovWork.CreateMiniGameFrame("COUNT VAULT CASH", accent, 440, 310)
    local content = frame.Content

    GovWork.SectionLabel(content, "Cash Stacks", accent, {bottom = 6})

    local stackPanel = content:Add("DPanel")
    stackPanel:Dock(TOP)
    stackPanel:SetTall(84)
    stackPanel:DockPadding(8, 8, 8, 8)
    stackPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 34))
    end

    local denomColors = {
        [100] = Color(120, 180, 120),
        [200] = Color(80, 200, 170),
        [500] = Color(100, 160, 220),
        [1000] = Color(220, 180, 80),
        [2000] = Color(220, 130, 70),
        [5000] = Color(200, 100, 100),
    }

    for i, stack in ipairs(stacks) do
        local row = stackPanel:Add("DPanel")
        row:Dock(TOP)
        row:SetTall(32)
        row:DockMargin(0, 0, 0, 4)
        local col = denomColors[stack.denom] or accent
        row.Paint = function(s, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(38, 38, 42))
            draw.RoundedBoxEx(4, 0, 0, 4, h, col, true, false, true, false)

            surface.SetMaterial(GovWork.GradLeft)
            surface.SetDrawColor(ColorAlpha(col, 20))
            surface.DrawTexturedRect(4, 0, w * 0.3, h)

            draw.SimpleText("Stack " .. i, "GovWork:13", 14, h / 2, Color(160, 160, 160), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText("x" .. stack.count, "GovWork:16B", w * 0.45, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("$" .. string.Comma(stack.denom), "GovWork:14", w - 10, h / 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    GovWork.QuickLine(content, TOP, 8, {top = 6, bottom = 2})

    local feedbackLabel = content:Add("DPanel")
    feedbackLabel:Dock(TOP)
    feedbackLabel:SetTall(24)
    feedbackLabel._text = "Select the correct total"
    feedbackLabel._col = Color(160, 160, 160)
    feedbackLabel.Paint = function(s, w, h)
        draw.SimpleText(s._text, "GovWork:14", w / 2, h / 2, s._col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local btnGrid = content:Add("DPanel")
    btnGrid:Dock(TOP)
    btnGrid:SetTall(80)
    btnGrid:DockMargin(0, 4, 0, 0)
    btnGrid.Paint = nil

    local topRow = btnGrid:Add("DPanel")
    topRow:Dock(TOP)
    topRow:SetTall(36)
    topRow.Paint = nil

    local bottomRow = btnGrid:Add("DPanel")
    bottomRow:Dock(TOP)
    bottomRow:SetTall(36)
    bottomRow:DockMargin(0, 8, 0, 0)
    bottomRow.Paint = nil

    for idx, opt in ipairs(options) do
        local parent = idx <= 2 and topRow or bottomRow
        local btn = GovWork.StyledButton(parent, "$" .. string.Comma(opt), Color(50, 50, 55), 0)
        btn:Dock(LEFT)
        btn:SetWide(200)
        btn:SetTall(36)
        if idx == 2 or idx == 4 then
            btn:DockMargin(8, 0, 0, 0)
        end

        btn.DoClick = function()
            if opt == total then
                GovWork.MiniGameComplete(true)
                GovWork.SubmitMiniGame(2, {opt})
            else
                feedbackLabel._text = "INCORRECT — try again!"
                feedbackLabel._col = Color(244, 67, 54)
                surface.PlaySound("buttons/button10.wav")
                btn:SetMouseInputEnabled(false)
                btn.Paint = function(s, w, h)
                    draw.RoundedBox(4, 0, 0, w, h, Color(40, 30, 30))
                    draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(Color(244, 67, 54), 20))
                    XeninUI:DrawShadowText("$" .. string.Comma(opt), "GovWork:15", w / 2, h / 2, Color(100, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 100)
                end
            end
        end
    end
end

