-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/admin_panel/cl_functions.lua
concommand.Add("job_creator_admin", function()
    local UI = JobCreator.UI

    if IsValid(JobCreator.AdminMenu) then JobCreator.AdminMenu:Remove() end

    local frame = vgui.Create("XeninUI.Frame")
    frame:SetSize(math.min(ScrW(), UI.S(1100)), math.min(ScrH(), UI.S(720)))
    frame:Center()
    frame:MakePopup()
    frame:SetTitle("Job Creator Admin Panel")
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.15, 0)
    JobCreator.AdminMenu = frame

    local panel = frame:Add("JobCreator:AdminPanel")
    panel:Dock(FILL)
end)

net.Receive("JobCreator:AdminSendJobs", function()
    local int = net.ReadUInt(32)
    local tbl = {}
    for i = 1, int do
        table.insert(tbl, {
            id = net.ReadString(),
            name = net.ReadString(),
            owner = net.ReadString(),
            disabled = net.ReadBool(),
        })
    end
    hook.Run("JobCreator:AdminReceived", tbl)
end)

net.Receive("JobCreator:AdminSendJobView", function()
    local len = net.ReadUInt(32)
    local data = net.ReadData(len)
    data = util.Decompress(data)
    data = util.JSONToTable(data)
    if not data then return end
    hook.Run("JobCreator:AdminJobView", data)
end)

