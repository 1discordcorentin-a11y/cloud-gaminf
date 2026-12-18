-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/submodules/associations/vgui/bricks_server_gangmenu_associations_x.lua
local PANEL = {}

local ACTIONS = {
    Allies = { request = "Ally", title = "Request alliance", finish = "End alliance", status = "Allied" },
    War = { request = "Declare war", title = "Declare war", finish = "End war", status = "At war" },
}

local uid = 0

local function GUI()
    return BRICKS_SERVER.GangUI
end

local function Action(key)
    return ACTIONS[key] or { request = tostring(key), title = tostring(key), finish = "End " .. string.lower(tostring(key)), status = tostring(key) }
end

local function Types()
    local keys = {}
    for key in pairs(BRICKS_SERVER.DEVCONFIG.GangAssociationTypes or {}) do
        keys[#keys + 1] = key
    end
    table.sort(keys)

    return keys
end

local function ButtonWidth(G)
    local jf = G.Font
    local widest = 0

    for _, key in ipairs(Types()) do
        local act = Action(key)
        widest = math.max(widest, G.TextW(act.request, jf(14)), G.TextW(act.finish, jf(14)))
    end

    return widest + G.S(32)
end

local function Plural(n)
    return n == 1 and "1 gang" or (n .. " gangs")
end

function PANEL:Init()
    uid = uid + 1
    self.WaitTimer = "BRS_ASSOCIATION_WAIT_" .. uid
end

function PANEL:SearchText()
    if not IsValid(self.Search) then return "" end

    return self.Search:GetText() or ""
end

function PANEL:FillPanel()
    local G = GUI()
    local S, jf = G.S, G.Font

    G.Page(self)

    local header = G.Header(self, "Associations", "Allies and rivals")

    header:AddButton("Refresh", "secondary", function()
        self:PerformSearch()
    end)

    self.Search = G.Entry(header, "Search gangs...", jf(15), function()
        self:PerformSearch()
    end)
    self.Search:Dock(RIGHT)
    self.Search:SetWide(S(240))
    self.Search:DockMargin(S(8), 0, 0, 0)

    local card = G.Card(self)
    card:Dock(FILL)
    card:DockPadding(S(12), S(12), S(6), S(12))

    self.List = G.Scroll(card)

    if self.LastTables then
        self:RefreshPanel(self.LastTables)
    else
        G.Empty(self.List, "Loading...")
    end

    self:PerformSearch()

    hook.Add("BRS.Hooks.RefreshGangAssociations", self, function(s, gangTables)
        if not IsValid(s) then
            hook.Remove("BRS.Hooks.RefreshGangAssociations", s)
            return
        end

        if gangTables then
            s:RefreshPanel(gangTables)
            return
        end

        if s.LastTables then
            s:RefreshPanel(s.LastTables)
        end

        BRICKS_SERVER.Func.RequestAssociationGangs(s:SearchText())
    end)
end

function PANEL:PerformSearch()
    local canRequest, _, waitTime = BRICKS_SERVER.Func.RequestAssociationGangs(self:SearchText())

    if not canRequest then
        timer.Create(self.WaitTimer, (waitTime or 3), 1, function()
            if IsValid(self) then
                BRICKS_SERVER.Func.RequestAssociationGangs(self:SearchText())
            end
        end)
    end
end

function PANEL:RefreshPanel(gangTables)
    if not IsValid(self.List) then return end

    local G = GUI()
    local S = G.S

    self.LastTables = gangTables
    self.List:Clear()

    local myGangID = LocalPlayer():GetGangID()
    local searchText = self:SearchText()
    local isSearching = searchText ~= ""

    local onlineGangIDs = {}
    for _, ply in ipairs(player.GetAll()) do
        local gangID = ply:GetGangID()
        if gangID and gangID > 0 and gangID ~= myGangID then
            onlineGangIDs[gangID] = true
        end
    end

    local allies, wars, online, results = {}, {}, {}, {}

    for gangID, gangData in pairs(gangTables or {}) do
        if gangID == myGangID then continue end

        local assocType = BRICKS_SERVER.Func.GangsGetAssociation(myGangID, gangID)
        local entry = {
            gangID = gangID,
            data = gangData or {},
            association = assocType,
            isOnline = onlineGangIDs[gangID] or false,
        }

        if assocType == "Allies" then
            allies[#allies + 1] = entry
        elseif assocType == "War" then
            wars[#wars + 1] = entry
        elseif entry.isOnline then
            online[#online + 1] = entry
        elseif isSearching then
            results[#results + 1] = entry
        end
    end

    local btnW = ButtonWidth(G)
    local first = true

    local function Section(title, items)
        if #items == 0 then return end

        table.sort(items, function(a, b)
            return string.lower(tostring(a.data.Name or "")) < string.lower(tostring(b.data.Name or ""))
        end)

        local section = G.Section(self.List, title, Plural(#items), first)
        section:DockMargin(0, first and 0 or S(10), S(6), S(4))
        first = false

        for _, entry in ipairs(items) do
            self:CreateGangRow(entry, btnW)
        end
    end

    Section("Allies", allies)
    Section("At war", wars)
    Section("Online gangs", online)

    if isSearching then
        Section("Search results", results)
    end

    if #allies + #wars + #online + #results == 0 then
        if isSearching then
            G.Empty(self.List, "No gangs match \"" .. G.Fit(searchText, G.Font(16), S(320)) .. "\"")
        else
            G.Empty(self.List, "No allied, warring or online gangs")
        end
    end
end

function PANEL:CreateGangRow(entry, btnW)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local gangID = entry.gangID
    local gangData = entry.data
    local assocType = entry.association
    local types = BRICKS_SERVER.DEVCONFIG.GangAssociationTypes or {}

    local status, statusCol
    if assocType then
        local cfg = types[assocType]
        status = Action(assocType).status .. (entry.isOnline and ", online" or "")
        statusCol = cfg and cfg.Color or C.Muted
    elseif entry.isOnline then
        status, statusCol = "Online", C.Blue
    else
        status, statusCol = "Neutral", C.Muted
    end

    local row = vgui.Create("Panel")
    self.List:Add(row)
    row:Dock(TOP)
    row:SetTall(S(60))
    row:DockMargin(0, 0, S(6), S(6))
    row:DockPadding(0, S(14), S(12), S(14))

    local icon = G.GangIcon(row, gangData.Icon, S(42))
    icon:SetPos(S(9), S(9))

    local buttons = {}

    if G.Can("RequestAssociations") then
        local keys = Types()

        for i = #keys, 1, -1 do
            local key = keys[i]
            local val = types[key] or {}
            local act = Action(key)
            local current = assocType == key

            local btn = G.Button(row, current and act.finish or act.request, current and "danger" or "raised", function()
                if current then
                    G.Confirm(act.finish, BRICKS_SERVER.Func.L("gangDissolveAssociation"), act.finish, "danger", function()
                        net.Start("BRS.Net.DissolveGangAssociation")
                            net.WriteUInt(gangID, 16)
                        net.SendToServer()
                    end)
                    return
                end

                G.Confirm(act.title, val.Query, "Send request", "confirm", function()
                    net.Start("BRS.Net.RequestGangAssociation")
                        net.WriteString(key)
                        net.WriteUInt(gangID, 16)
                    net.SendToServer()
                end)
            end)
            btn:Dock(RIGHT)
            btn:SetWide(btnW)
            btn:DockMargin(S(8), 0, 0, 0)

            buttons[#buttons + 1] = btn
        end
    end

    row.Paint = function(s, w, h)
        G.PaintRow(s, w, h, false, false)

        local right = w - S(12)
        for _, btn in ipairs(buttons) do
            if IsValid(btn) then
                right = math.min(right, btn:GetX() - S(12))
            end
        end

        local x = S(63)
        local maxW = math.max(S(40), right - x)

        draw.SimpleText(G.Fit(gangData.Name or "Unknown gang", jf(16), maxW), jf(16), x, h / 2 + S(1), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(G.Fit(status, jf(13), maxW), jf(13), x, h / 2 + S(2), statusCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    return row
end

function PANEL:OnRemove()
    hook.Remove("BRS.Hooks.RefreshGangAssociations", self)
    timer.Remove(self.WaitTimer)
end

function PANEL:Paint(w, h)
end

function LerpColor(t, col1, col2)
    return Color(
        Lerp(t, col1.r, col2.r),
        Lerp(t, col1.g, col2.g),
        Lerp(t, col1.b, col2.b),
        Lerp(t, col1.a or 255, col2.a or 255)
    )
end

vgui.Register("bricks_server_gangmenu_associations_x", PANEL, "DPanel")

