-- oink.industries
-- lua source: addons/mutiny/lua/plinko/ui/menu.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

XeninUI:CreateFont("Plinko.Download.Text", 18)
XeninUI:CreateFont("Plinko.Download.Progress", 16)
XeninUI:CreateFont("Plinko.Download.Button", 14)

local PANEL = {}

function PANEL:Init()
    Plinko.Frame = self

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuOpened then
        UnifiedGambling.NotifyStandaloneMenuOpened("plinko")
    end

    self.DownloadFailed = false
    self.DownloadPanel = self:Add("Panel")
    self.DownloadPanel:Dock(FILL)
    self.DownloadPanel:SetVisible(false)
    self.DownloadPanel.Paint = function(pnl, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(20, 22, 28, 250))

        local cx, cy = w/2, h/2

        if self.DownloadFailed then
            draw.SimpleText("Download Failed", "Plinko.Download.Text",
                cx, cy - 60, Color(255, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Failed to download trajectory data.", "Plinko.Download.Progress",
                cx, cy - 30, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Please check your connection and try again.", "Plinko.Download.Progress",
                cx, cy - 10, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("Loading Plinko Resources", "Plinko.Download.Text",
                cx, cy - 40, Color(220, 220, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local barW, barH = 400, 30
            local barX, barY = cx - barW/2, cy - 10

            draw.RoundedBox(6, barX, barY, barW, barH, Color(35, 38, 46))

            local progress = PlinkoPhysics:GetDownloadProgress()
            if progress > 0 then
                draw.RoundedBox(6, barX + 2, barY + 2, (barW - 4) * (progress / 100), barH - 4, XeninUI.Theme.Accent)
            end

            draw.SimpleText(math.floor(progress) .. "%", "Plinko.Download.Progress",
                cx, cy + 5, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if PlinkoPhysics.IsDownloading then
                draw.SimpleText("Downloading trajectory data...", "Plinko.Download.Progress",
                    cx, cy + 35, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            elseif progress >= 100 then
                draw.SimpleText("Complete!", "Plinko.Download.Progress",
                    cx, cy + 35, Color(100, 255, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
    end

    self:StartDownload()
end

function PANEL:StartDownload()
    self.DownloadFailed = false
    if IsValid(self.RetryButton) then
        self.RetryButton:Remove()
    end

    if PlinkoPhysics.TrajectoriesLoaded then
        self:SetupSidebar()
        return
    end

    self.DownloadPanel:SetVisible(true)
    PlinkoPhysics:LoadTrajectories(function(success)
        if success then
            timer.Simple(0.5, function()
                if IsValid(self) then
                    self.DownloadPanel:SetVisible(false)
                    self:SetupSidebar()
                end
            end)
        elseif IsValid(self) then
            self.DownloadFailed = true
            self:CreateRetryButton()
        end
    end)
end

function PANEL:CreateRetryButton()
    if IsValid(self.RetryButton) then return end

    self.RetryButton = self.DownloadPanel:Add("DButton")
    self.RetryButton:SetSize(200, 40)
    self.RetryButton:SetText("")
    self.RetryButton.Paint = function(btn, w, h)
        draw.RoundedBox(6, 0, 0, w, h, XeninUI.Theme.Accent)
        if btn:IsHovered() then
            draw.RoundedBox(6, 0, 0, w, h, Color(255, 255, 255, 10))
        end
        draw.SimpleText("Retry Download", "Plinko.Download.Button", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    self.RetryButton.DoClick = function()
        if not cvCasinoMute:GetBool() then UnifiedGambling.Audio.PlaySound("garrysmod/ui_click.wav") end
        PlinkoPhysics.DownloadProgress = 0
        PlinkoPhysics.TrajectoriesLoaded = false
        self:StartDownload()
    end
    self.RetryButton:SetPos(self.DownloadPanel:GetWide()/2 - 100, self.DownloadPanel:GetTall()/2 + 30)
end

function PANEL:SetupSidebar()
    if self.sidebar then return end

    self.sidebar = self:Add("XeninUI.SidebarV2")
    self.sidebar:Dock(LEFT)
    self.sidebar:SetBody(self)
    self.sidebar:CreatePanel("Game", nil, "Plinko.Game", "9CeYPR4")

    if self.FromF4 then
        self.sidebar:CreateDivider()
        self.sidebar:CreatePanel("Back to F4", "Return to main menu", nil, "J7alB0X", {
            colors = {XeninUI.Theme.Primary, XeninUI.Theme.Primary},
            func = function()
                self:Remove()
                F4Menu:OpenMenu()
            end
        })
    end

    self.sidebar:SetActive(1)
end

function PANEL:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)
    if self.sidebar then
        self.sidebar:SetWide(200)
    end
end

function PANEL:OnRemove()
    Plinko.Frame = nil

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuClosed then
        UnifiedGambling.NotifyStandaloneMenuClosed("plinko")
    end
end

vgui.Register("Plinko.Frame", PANEL, "XeninUI.Frame")
