-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/maker/cl_pagetwo.lua
local UI = JobCreator.UI

local function Picked()
    local n = 0

    for _, on in pairs(JobCreator.CurrentJob.Weapons or {}) do
        if on then n = n + 1 end
    end

    return n
end

local function Included(weapon)
    for _, class in ipairs(JobCreator.PoliceDefaultWeapons or {}) do
        if class == weapon.Class then return true end
    end

    return false
end

local function Mix(a, b, t)
    return Color(Lerp(t, a.r, b.r), Lerp(t, a.g, b.g), Lerp(t, a.b, b.b))
end

local function EaseOut(t)
    t = 1 - math.Clamp(t, 0, 1)

    return 1 - t * t * t
end

local function Settle(state, value)
    local now = RealTime()

    if state.Value ~= value then
        if state.Value ~= nil then state.At = now end
        state.Value = value
    end

    if not state.At then return 1 end

    return EaseOut((now - state.At) / 0.6)
end

local function Roll(state, target)
    local cur = state.Shown
    if cur == nil then cur = target end

    cur = Lerp(math.min(FrameTime() * 12, 1), cur, target)
    if math.abs(cur - target) < 0.5 then cur = target end
    state.Shown = cur

    return math.Round(cur)
end

local function PaintDeny(s, w, h)
    if not s.DenyAt then return end

    local d = 1 - (RealTime() - s.DenyAt) / 0.4
    if d <= 0 then
        s.DenyAt = nil
        return
    end

    draw.RoundedBox(UI.S(6), 0, 0, w, h, ColorAlpha(UI.C.Red, 46 * d))
end

local function FillView(scroll, pnl)
    local base = UI.S(140)

    pnl.Think = function(s)
        local want = math.max(base, scroll:GetTall() - s:GetY())
        if s:GetTall() ~= want then s:SetTall(want) end
    end
end

local function Paragraph(parent, text, size, col)
    local block = vgui.Create("Panel")

    if parent.AddItem and parent.GetCanvas then
        parent:AddItem(block)
    else
        block:SetParent(parent)
    end

    block:Dock(TOP)
    block:SetTall(UI.S(18))
    block:SetMouseInputEnabled(false)
    block.Lines = {}

    block.Think = function(s)
        local w = s:GetWide()
        if w <= 0 then return end

        local t = text
        if isfunction(t) then t = t() end
        t = tostring(t or "")

        if t == s.Text and w == s.WrapW then return end
        s.Text, s.WrapW = t, w

        s.Font = UI.Font(size)
        s.Lines = t ~= "" and UI.Wrap(t, s.Font, w - UI.S(4)) or {}

        local _, th = UI.TextW("Ag", s.Font)
        s.LineH = th

        local want = #s.Lines * th
        if s:GetTall() ~= want then s:SetTall(want) end
    end

    block.Paint = function(s, w, h)
        for i, line in ipairs(s.Lines) do
            draw.SimpleText(line, s.Font, UI.S(2), (i - 1) * s.LineH, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    return block
end

local PANEL = {}

PANEL.UIVersion = 2026101101

function PANEL:Init()
    local S, C = UI.S, UI.C
    local job = JobCreator.CurrentJob
    job.Weapons = job.Weapons or {}

    local isPolice = job.JobType == "police"
    local maxWeps = isPolice and JobCreator.MaxPoliceWeapons or JobCreator.MaxWeapons
    local weaponList = (isPolice and JobCreator.PoliceWeapons or JobCreator.Weapons) or {}
    local count, spend = {}, {}

    local card = UI.Card(self)
    card:Dock(FILL)

    local scroll = UI.Scroll(card)

    UI.Section(scroll, "Weapons", function()
        local n = Picked()
        local text = n .. " of " .. maxWeps .. " picked"
        local cost = Roll(spend, JobCreator:CalculateWeaponPrice())
        if cost > 0 then text = text .. ", " .. JobCreator:FormatCurrency(cost) end

        return text, Mix(C.Text, C.Muted, Settle(count, n))
    end, true)

    if isPolice then
        local note = Paragraph(scroll, "Included free: " .. table.concat(UI.IncludedPoliceItems(), ", "), 14, C.Second)
        note:DockMargin(0, S(2), 0, S(4))
    end

    local categories = {}
    for name in pairs(weaponList) do
        categories[#categories + 1] = name
    end
    table.sort(categories)

    if #categories == 0 then
        FillView(scroll, UI.Empty(scroll, "No weapons for this job type"))
        return
    end

    for _, category in ipairs(categories) do
        local list = weaponList[category] or {}

        UI.Section(scroll, category, #list == 1 and "1 item" or (#list .. " items"))

        local grid = UI.Grid(scroll, S(200), S(56))

        for _, weapon in ipairs(list) do
            self:AddWeapon(grid, weapon, isPolice and Included(weapon), maxWeps)
        end
    end
end

function PANEL:AddWeapon(grid, weapon, included, maxWeps)
    local C = UI.C
    local id = weapon.ID

    local function Selected()
        return JobCreator.CurrentJob.Weapons[id] and true or false
    end

    local tile = UI.Tile(grid, {
        name = weapon.Name,
        price = not included and (tonumber(weapon.Price) or 0) or nil,
        priceText = included and "Included" or nil,
        priceCol = included and C.Green or nil,
        model = weapon.Model,
        selected = included and function() return true end or Selected,
        disabled = function()
            if included or Selected() then return false end

            return Picked() >= maxWeps
        end,
        onClick = function(s)
            local weps = JobCreator.CurrentJob.Weapons

            if weps[id] then
                weps[id] = nil
                return
            end

            if included then
                JobCreator:LocalNotify("Every police job already gets the " .. tostring(weapon.Name) .. " for free.", "error", 3)
                return
            end

            if Picked() >= maxWeps then
                s.DenyAt = RealTime()
                JobCreator:LocalNotify("You can pick up to " .. maxWeps .. " weapons.", "error", 3)
                return
            end

            weps[id] = true
        end,
    })

    tile.PaintOver = PaintDeny
end

vgui.Register("JobCreator:PageTwo", PANEL, "EditablePanel")

