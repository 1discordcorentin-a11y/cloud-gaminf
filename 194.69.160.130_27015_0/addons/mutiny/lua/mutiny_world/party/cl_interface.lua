-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/cl_interface.lua
local IsValid = IsValid
local CurTime = CurTime

concommand.Add("party", function()
    PARTY.Interface:Open()
end, nil, "Opens the party menu")

PARTY.Interface = PARTY.Interface or {}

function PARTY.Interface:Open()
    if not IsValid(self.Frame) then
        self.Frame = vgui.Create("PARTY.Frame")
    else
        self.Frame:Remove()
        self.Frame = nil
        self:Open()
    end
end

function PARTY.Interface:Close()
    if IsValid(self.Frame) then
        self.Frame:Remove()
        self.Frame = nil
    end
end

function PARTY.Interface:QueueInvite(data)
    self.Invites = self.Invites or {}

    if not data or not PARTY.Funcs:GetByID(data.id) then
        ErrorNoHalt("party didn't exist or !data")
        return
    end

    if IsValid(self.ActiveInvite) then
        table.insert(self.Invites, data)
        return
    end

    self.ActiveInvite = vgui.Create("PARTY.InvitePopup")
    self.ActiveInvite:SetPartyID(data.id)
    self.ActiveInvite:SetTimeStarted(data.start or CurTime())
    self.ActiveInvite:PostInit()
end

function PARTY.Interface:CheckForNextInvitePanel()
    local inv = self.Invites and self.Invites[1] or false

    if inv then
        if IsValid(self.ActiveInvite) then
            ErrorNoHalt("shit was still active")
            return
        end

        self.ActiveInvite = vgui.Create("PARTY.InvitePopup")
        self.ActiveInvite:SetPartyID(inv.id)
        self.ActiveInvite:SetTimeStarted(inv.start or CurTime())
        self.ActiveInvite:PostInit()

        self.Invites[1] = nil
    end
end

local mat = Material("xenin/hitman/loading.png", "smooth")

function PARTY.Interface:DrawLoading(x, y, size, ct, clr)
    surface.SetMaterial(mat)
    surface.SetDrawColor(ColorAlpha(clr or XeninUI.Theme.Accent, 100))
    surface.DrawTexturedRectRotated(x, y, size, size, ((ct or CurTime()) % 360) * -100)
end

net.Receive("PARTY.JoinedorCreated", function()

end)

local haloDrawnAt = setmetatable({}, { __mode = "k" })
local haloMembers = {}
local haloConVar

hook.Add("PostPlayerDraw", "AddPropHalos.Seen", function(ply)
    haloDrawnAt[ply] = FrameNumber()
end)

hook.Add("PreDrawHalos", "AddPropHalos", function()
    local members = PARTYDrawmembers
    if not members or members[1] == nil then return end
    haloConVar = haloConVar or GetConVar("party_disable_halo")
    if haloConVar:GetBool() then return end

    local lp = LocalPlayer()
    local frame = FrameNumber()
    local count = 0
    for i = 1, #members do
        local ply = members[i]
        if ply == lp or haloDrawnAt[ply] == frame then
            count = count + 1
            haloMembers[count] = ply
        end
    end
    for i = count + 1, #haloMembers do
        haloMembers[i] = nil
    end
    if count > 0 then
        halo.Add(haloMembers, XeninUI.Theme.Green, 5, 5, 2)
    end
end)

local maxDistance = 250


