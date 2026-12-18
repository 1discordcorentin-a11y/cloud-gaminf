-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gangmenu_create_x.lua
local PANEL = {}

local ENDINGS = { ".png", ".jpg", ".jpeg" }
local presetMats = {}

local function GUI()
    return BRICKS_SERVER.GangUI
end

local function Fee()
    return BRICKS_SERVER.CONFIG.GANGS["Creation Fee"] or 1500
end

local function Presets()
    return BRICKS_SERVER.DEVCONFIG.PresetGangIcons or {}
end

local function IsPreset(icon)
    return icon ~= nil and icon ~= "" and table.HasValue(Presets(), icon)
end

local function NameLengthOK(name)
    local len = string.len(name or "")

    return len >= BRICKS_SERVER.DEVCONFIG.GangNameCharMin and len <= BRICKS_SERVER.DEVCONFIG.GangNameCharMax
end

local function NameCharsOK(name)
    return not string.match(string.Replace(name or "", " ", ""), "[%W]")
end

local function IconEndingOK(icon)
    if IsPreset(icon) then return true end

    for _, ending in ipairs(ENDINGS) do
        if string.EndsWith(icon or "", ending) then return true end
    end

    return false
end

local function IconSiteOK(icon)
    if IsPreset(icon) then return true end

    for _, prefix in ipairs(BRICKS_SERVER.DEVCONFIG.GangURLWhitelist or {}) do
        if string.StartWith(icon or "", prefix) then return true end
    end

    return false
end

local function IconLengthOK(icon)
    return IsPreset(icon) or string.len(icon or "") <= (BRICKS_SERVER.DEVCONFIG.GangIconCharLimit or 200)
end

local function NameIssue(name)
    if name == "" then return "Enter a name" end

    local len = string.len(name)
    if len < BRICKS_SERVER.DEVCONFIG.GangNameCharMin then return "Name too short" end
    if len > BRICKS_SERVER.DEVCONFIG.GangNameCharMax then return "Name too long" end
    if not NameCharsOK(name) then return "Letters and numbers only" end
end

local function IconIssue(icon)
    if icon == "" then return "Pick an icon" end
    if not IconEndingOK(icon) then return "Not an image link" end
    if not IconSiteOK(icon) then return "Site not allowed" end
    if not IconLengthOK(icon) then return "Link too long" end
end

local function CreateState(draft)
    local issue = NameIssue(draft.name) or IconIssue(draft.icon)
    if issue then return issue, "disabled" end

    local ply = LocalPlayer()
    local wallet = IsValid(ply) and (ply:getDarkRPVar("money") or 0) or 0
    local short = Fee() - wallet
    if short > 0 then return GUI().Money(short) .. " short", "disabled" end

    return "Create gang", "confirm"
end

local function AllowedSites()
    local sites = {}

    for _, prefix in ipairs(BRICKS_SERVER.DEVCONFIG.GangURLWhitelist or {}) do
        local host = string.gsub(prefix, "^https?://", "")
        host = string.gsub(host, "/$", "")
        sites[#sites + 1] = host
    end

    return table.concat(sites, ", ")
end

local function IconMat(icon)
    if not icon or icon == "" then return nil end

    if IsPreset(icon) then
        presetMats[icon] = presetMats[icon] or Material(icon, "noclamp smooth")

        return presetMats[icon]
    end

    if not string.StartWith(icon, "http") then return nil end

    local mat = BRICKS_SERVER.CachedMaterials and BRICKS_SERVER.CachedMaterials[icon]
    if type(mat) == "IMaterial" and not mat:IsError() then return mat end
end

local function DrawMat(mat, w, h, frac)
    if not mat then return end

    local size = math.floor(math.min(w, h) * frac)
    surface.SetDrawColor(255, 255, 255, 255)
    surface.SetMaterial(mat)
    surface.DrawTexturedRect(math.floor((w - size) / 2), math.floor((h - size) / 2), size, size)
end

local function PaintDots(w, h)
    local G = GUI()
    local S, C = G.S, G.C

    local size, gap = S(6), S(5)
    local total = size * 3 + gap * 2
    local active = math.floor(CurTime() * 4) % 3
    local x = math.floor(w / 2 - total / 2)
    local y = math.floor(h / 2 - size / 2)

    for i = 0, 2 do
        draw.RoundedBox(math.floor(size / 2), x + i * (size + gap), y, size, size, i == active and C.Muted or C.Faint)
    end
end

local function PaintPreview(icon, loading, w, h)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    G.PaintWell(0, 0, w, h, S(6))

    local mat = IconMat(icon)
    if mat then
        if IsPreset(icon) then
            DrawMat(mat, w, h, 0.72)
        else
            G.PaintIcon(mat, 0, 0, w, h, S(6))
        end
        return
    end

    if loading then
        PaintDots(w, h)
        return
    end

    if w >= S(64) then
        draw.SimpleText(icon == "" and "None" or "No image", jf(13), w / 2, h / 2, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function FitCard(card)
    local _, top, _, bottom = card:GetDockPadding()
    local h = top + bottom

    for _, child in ipairs(card:GetChildren()) do
        local _, mt, _, mb = child:GetDockMargin()
        h = h + child:GetTall() + mt + mb
    end

    card:SetTall(h)
end

local function Requirements(card, items)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local row = vgui.Create("Panel", card)
    row:Dock(TOP)
    row:SetTall(S(20))
    row:DockMargin(0, S(10), 0, 0)
    row.Paint = function(s, w, h)
        local x = S(2)

        for _, item in ipairs(items) do
            local col = C.Muted
            if not item.idle() then
                col = item.pass() and C.Green or C.Red
            end

            draw.SimpleText(item.label, jf(14), x, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            x = x + G.TextW(item.label, jf(14)) + S(24)
        end
    end

    return row
end

local function NameCard(scroll, draft)
    local G = GUI()
    local S, jf = G.S, G.Font

    local card = G.Card()
    scroll:Add(card)
    card:Dock(TOP)
    card:DockMargin(0, 0, 0, S(10))

    G.Section(card, "Gang name", nil, true)

    local entry = G.Entry(card, "Type a name", jf(18), function(text)
        draft.name = string.Trim(text)
    end)
    entry:Dock(TOP)
    entry:SetTall(S(44))
    entry:SetText(draft.name)

    local function Idle()
        return draft.name == ""
    end

    Requirements(card, {
        {
            label = BRICKS_SERVER.DEVCONFIG.GangNameCharMin .. " to " .. BRICKS_SERVER.DEVCONFIG.GangNameCharMax .. " characters",
            pass = function() return NameLengthOK(draft.name) end,
            idle = Idle,
        },
        {
            label = "Letters and numbers only",
            pass = function() return NameCharsOK(draft.name) end,
            idle = Idle,
        },
    })

    card.SetDraftName = function(s, name)
        draft.name = name or ""
        entry:SetText(draft.name)
    end

    FitCard(card)

    return card
end

local function IconCard(scroll, draft)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local card = G.Card()
    scroll:Add(card)
    card:Dock(TOP)
    card:DockMargin(0, 0, 0, S(10))
    card.LoadIcon = nil
    card.LoadStart = 0

    card.Loading = function(s)
        return s.LoadIcon ~= nil and s.LoadIcon == draft.icon and CurTime() - s.LoadStart < 8
    end

    local function Request(icon)
        if icon == "" or IsPreset(icon) or IconIssue(icon) then return end

        card.LoadIcon = icon
        card.LoadStart = CurTime()
        BRICKS_SERVER.Func.GetImage(icon)
    end

    G.Section(card, "Gang icon", nil, true)

    local top = vgui.Create("Panel", card)
    top:Dock(TOP)
    top:SetTall(S(72))

    local preview = vgui.Create("Panel", top)
    preview:Dock(LEFT)
    preview:SetWide(S(72))
    preview.Paint = function(s, w, h)
        PaintPreview(draft.icon, card:Loading(), w, h)
    end

    for i, path in ipairs(Presets()) do
        local btn = vgui.Create("DButton", top)
        btn:Dock(LEFT)
        btn:SetWide(S(56))
        btn:DockMargin(i == 1 and S(16) or S(8), S(8), 0, S(8))
        btn:SetText("")
        btn.Paint = function(s, w, h)
            if draft.icon == path then
                draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Accent)
            else
                G.PaintWell(0, 0, w, h, S(6))
                G.HoverOverlay(s, w, h, S(6))
            end

            DrawMat(IconMat(path), w, h, 0.6)
        end
        btn.DoClick = function()
            surface.PlaySound("UI/buttonclick.wav")
            card:SetDraftIcon(draft.icon == path and "" or path)
        end
    end

    G.Section(card, "Custom link")

    local entry = G.Entry(card, "Paste an image link", jf(15), function(text)
        if card.Syncing then return end

        draft.icon = string.Trim(text)
        Request(draft.icon)
    end)
    entry:Dock(TOP)
    entry:SetTall(S(44))

    local function Idle()
        return draft.icon == "" or IsPreset(draft.icon)
    end

    Requirements(card, {
        {
            label = "Ends in .png, .jpg or .jpeg",
            pass = function() return IconEndingOK(draft.icon) end,
            idle = Idle,
        },
        {
            label = "Hosted on an allowed site",
            pass = function() return IconSiteOK(draft.icon) end,
            idle = Idle,
        },
    })

    local sitesText = "Allowed sites: " .. AllowedSites()

    local sites = vgui.Create("Panel", card)
    sites:Dock(TOP)
    sites:SetTall(S(18))
    sites:DockMargin(0, S(4), 0, 0)
    sites.Paint = function(s, w, h)
        draw.SimpleText(G.Fit(sitesText, jf(13), w - S(4)), jf(13), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    card.SetDraftIcon = function(s, icon)
        draft.icon = icon or ""

        s.Syncing = true
        entry:SetText((draft.icon == "" or IsPreset(draft.icon)) and "" or draft.icon)
        s.Syncing = false

        Request(draft.icon)
    end

    card:SetDraftIcon(draft.icon)
    FitCard(card)

    return card
end

function PANEL:Init()
end

function PANEL:CloseFrame()
    if IsValid(self.Frame) then
        self.Frame:Remove()
        return
    end

    local parent = self:GetParent()
    local frame = IsValid(parent) and parent:GetParent()
    if IsValid(frame) then frame:Remove() end
end

function PANEL:FillPanel()
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    G.Page(self)

    local draft = { name = "", icon = "" }
    self.Draft = draft

    local header = G.Header(self, "Create a gang", "Invite your friends and earn money together")
    header:AddStat("Creation fee", function()
        return DarkRP.formatMoney(Fee())
    end, C.Green)

    local iconCard

    local bar = vgui.Create("Panel", self)
    bar:Dock(BOTTOM)
    bar:SetTall(S(64))
    bar:DockMargin(0, S(10), 0, 0)
    bar:DockPadding(S(12), S(12), S(12), S(12))
    bar.Paint = function(s, w, h)
        G.PaintCard(w, h)
    end

    local create = G.Button(bar, "Enter a name", "disabled", function()
        local _, kind = CreateState(draft)
        if kind ~= "confirm" then return end

        net.Start("BRS.Net.CreateGang")
            net.WriteString(draft.icon)
            net.WriteString(draft.name)
        net.SendToServer()

        self:CloseFrame()
    end)
    create:Dock(RIGHT)
    create:SetWide(S(220))

    local icon = vgui.Create("Panel", bar)
    icon:Dock(LEFT)
    icon:SetWide(S(40))
    icon.Paint = function(s, w, h)
        PaintPreview(draft.icon, IsValid(iconCard) and iconCard:Loading(), w, h)
    end

    local name = vgui.Create("Panel", bar)
    name:Dock(FILL)
    name:DockMargin(S(12), 0, S(12), 0)
    name.Paint = function(s, w, h)
        if draft.name == "" then
            draw.SimpleText("Your gang name", jf(18), 0, h / 2, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return
        end

        draw.SimpleText(G.Fit(draft.name, jf(18), w), jf(18), 0, h / 2, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    bar.Think = function()
        local label, kind = CreateState(draft)
        if create.Label ~= label then create.Label = label end
        if create.Kind ~= kind then create:SetKind(kind) end
    end

    local scroll = G.Scroll(self)

    NameCard(scroll, draft)
    iconCard = IconCard(scroll, draft)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_create_x", PANEL, "DPanel")

local JOIN = {}

function JOIN:Init()
end

function JOIN:FillPanel()
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    G.Page(self)

    G.Header(self, "Join a gang", "Ask a member for their six character join code")

    local card = G.Card(self)
    card:Dock(TOP)

    G.Section(card, "Join code", nil, true)

    local row = vgui.Create("Panel", card)
    row:Dock(TOP)
    row:SetTall(S(52))

    local entry

    local function Code()
        return string.upper(string.Trim(IsValid(entry) and entry:GetText() or ""))
    end

    local function Submit()
        if (self.NextJoin or 0) > CurTime() then return end
        self.NextJoin = CurTime() + 1

        local code = Code()
        if code == "" then
            notification.AddLegacy("Enter a join code first", NOTIFY_ERROR, 3)
            return
        end

        net.Start("BRS.Net.GangJoinCode")
            net.WriteString(code)
        net.SendToServer()
    end

    entry = G.Entry(row, "Enter a join code", jf(22), nil, Submit)
    entry:Dock(LEFT)
    entry:SetWide(S(360))

    local join = G.Button(row, "Enter a code", "disabled", Submit)
    join:Dock(LEFT)
    join:SetWide(S(140))
    join:DockMargin(S(8), 0, 0, 0)

    row.PerformLayout = function(s, w, h)
        local want = math.Clamp(w - join:GetWide() - S(8), S(120), S(360))
        if entry:GetWide() ~= want then entry:SetWide(want) end
    end

    row.Think = function()
        local ready = Code() ~= ""

        local kind = ready and "confirm" or "disabled"
        if join.Kind ~= kind then join:SetKind(kind) end

        local label = ready and "Join" or "Enter a code"
        if join.Label ~= label then join.Label = label end
    end

    local note = vgui.Create("Panel", card)
    note:Dock(TOP)
    note:SetTall(S(20))
    note:DockMargin(0, S(10), 0, 0)
    note.Paint = function(s, w, h)
        draw.SimpleText("If the gang asks first, a leader has to accept you.", jf(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    FitCard(card)
end

function JOIN:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_joincode_x", JOIN, "DPanel")

