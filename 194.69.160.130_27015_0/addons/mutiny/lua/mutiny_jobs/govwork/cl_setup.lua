-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/govwork/cl_setup.lua
local IsValid = IsValid

GovWork.AdminPositions = GovWork.AdminPositions or {}

local taskTypeNames = {
    {id = "records", name = "Sort Records", color = Color(33, 150, 243)},
    {id = "vault", name = "Count Cash", color = Color(255, 152, 0)},
    {id = "documents", name = "Inspect Documents", color = Color(76, 175, 80)},
    {id = "bail", name = "Bail Forms", color = Color(156, 39, 176)},
    {id = "reports", name = "Crime Reports", color = Color(244, 67, 54)},
    {id = "delivery_pickup", name = "Delivery Pickup", color = Color(255, 200, 50)},
    {id = "delivery_drop", name = "Delivery Drop", color = Color(255, 120, 50)},
    {id = "patrol", name = "Patrol Checkpoint", color = Color(100, 180, 255)},
}

net.Receive("GovWork.AdminSendData", function()
    local len = net.ReadUInt(32)
    local data = net.ReadData(len)
    data = util.Decompress(data)
    GovWork.AdminPositions = util.JSONToTable(data) or {}

    if IsValid(GovWork.AdminFrame) then
        GovWork.RefreshAdminList()
    end
end)

function GovWork.OpenAdminPanel()
    if not LocalPlayer():IsSuperAdmin() then return end
    if IsValid(GovWork.AdminFrame) then GovWork.AdminFrame:Remove() end

    net.Start("GovWork.AdminRequest")
    net.SendToServer()

    local frame = vgui.Create("XeninUI.Frame")
    frame:SetSize(580, 480)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle("Government Work Setup")
    GovWork.AdminFrame = frame
    GovWork.SelectedType = taskTypeNames[1].id

    local main = frame:Add("DPanel")
    main:Dock(FILL)
    main:DockPadding(0, 0, 0, 0)
    main.Paint = nil

    local sidebar = main:Add("DPanel")
    sidebar:Dock(LEFT)
    sidebar:SetWide(170)
    sidebar:DockPadding(6, 6, 6, 6)
    sidebar.Paint = function(s, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(30, 30, 34))
    end

    GovWork.SectionLabel(sidebar, "Task Types", Color(33, 150, 243), {bottom = 4})

    for _, tt in ipairs(taskTypeNames) do
        local btn = sidebar:Add("XeninUI.Button")
        btn:Dock(TOP)
        btn:SetTall(32)
        btn:DockMargin(0, 0, 0, 2)
        btn:SetText("")
        btn._hoverLerp = 0
        btn.Paint = function(s, w, h)
            s._hoverLerp = Lerp(FrameTime() * 8, s._hoverLerp, s:IsHovered() and 1 or 0)
            local selected = GovWork.SelectedType == tt.id
            local bg = selected and Color(42, 42, 48) or Color(35, 35, 38)
            draw.RoundedBox(4, 0, 0, w, h, bg)
            if selected then
                draw.RoundedBoxEx(4, 0, 0, 3, h, tt.color, true, false, true, false)
            end
            if s._hoverLerp > 0 then
                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, s._hoverLerp * 15))
            end
            draw.SimpleText(tt.name, "GovWork:13", 12, h / 2, selected and color_white or Color(160, 160, 160), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        btn.DoClick = function()
            GovWork.SelectedType = tt.id
        end
    end

    local right = main:Add("DPanel")
    right:Dock(FILL)
    right:DockPadding(8, 8, 8, 8)
    right.Paint = nil

    local addBtn = GovWork.StyledButton(right, "ADD AT CROSSHAIR", Color(76, 175, 80), 180)
    addBtn:Dock(TOP)
    addBtn:SetTall(36)
    addBtn:DockMargin(0, 0, 0, 8)
    addBtn.DoClick = function()
        net.Start("GovWork.AdminAdd")
        net.WriteString(GovWork.SelectedType)
        net.SendToServer()
    end

    GovWork.SectionLabel(right, "Placed Positions", Color(255, 152, 0), {bottom = 4})

    local scroll = right:Add("XeninUI.ScrollPanel")
    scroll:Dock(FILL)
    GovWork.AdminScroll = scroll

    GovWork.RefreshAdminList()
end

function GovWork.RefreshAdminList()
    if not IsValid(GovWork.AdminScroll) then return end
    GovWork.AdminScroll:Clear()

    for idx, pos in ipairs(GovWork.AdminPositions) do
        local typeInfo = nil
        for _, tt in ipairs(taskTypeNames) do
            if tt.id == pos.type then
                typeInfo = tt
                break
            end
        end
        if not typeInfo then continue end

        local row = GovWork.ItemRow(GovWork.AdminScroll, typeInfo.color, 36)
        row:DockPadding(10, 0, 4, 0)

        local posStr = string.format("%.0f, %.0f, %.0f", pos.pos.x, pos.pos.y, pos.pos.z)

        local lbl = row:Add("DLabel")
        lbl:Dock(FILL)
        lbl:SetText("")
        lbl.Paint = function(s, w, h)
            draw.SimpleText(typeInfo.name, "GovWork:13", 0, h * 0.35, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(posStr, "GovWork:11", 0, h * 0.7, Color(120, 120, 120), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local del = GovWork.StyledButton(row, "X", Color(244, 67, 54), 30)
        del:Dock(RIGHT)
        del:SetTall(28)
        del:DockMargin(4, 4, 0, 4)
        del.DoClick = function()
            net.Start("GovWork.AdminRemove")
            net.WriteUInt(idx, 16)
            net.SendToServer()
        end
    end
end

concommand.Add("govwork_setup", function()
    GovWork.OpenAdminPanel()
end)

