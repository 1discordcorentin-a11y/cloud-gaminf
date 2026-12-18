-- oink.industries
-- lua source: addons/mutiny/lua/titlestore_core/dermas/sh_core.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local tonumber = tonumber
local tostring = tostring

if CLIENT then

    net.Receive("ts_msg", function()
        MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", Color(255, 255, 255), net.ReadString())
    end)

    local blur = Material("pp/blurscreen")

    TitleStore.Core.BlurFunc = function(panel, amount)
        local x, y = panel:LocalToScreen(0, 0)
        local scrW, scrH = ScrW(), ScrH()
        surface.SetDrawColor(255, 255, 255)
        surface.SetMaterial(blur)

        for i = 1, 6 do
            blur:SetFloat("$blur", (i / 3) * (amount or 6))
            blur:Recompute()
            render.UpdateScreenEffectTexture()
            surface.DrawTexturedRect(x * -1, y * -1, scrW, scrH)
        end
    end

    function TitleStore.Core.drawCircle(x, y, r)
        local positions = {}

        for i = 1, 360 do
            table.insert(positions, {
                x = x + math.cos(math.rad(i)) * r,
                y = y + math.sin(math.rad(i)) * r
            })
        end

        surface.DrawPoly(positions)
    end

    function draw.AnimBar(nb, sp, y, w, hi, c)
        for i = -1, nb do
            draw.RoundedBox(0, (i * sp) + ((CurTime() * sp) % sp), y, w, hi, c)
        end
    end

    local PANEL = {}

    function PANEL:Init()
        self:SetText("")
        self.onoff = false
        self:SetSize(self:GetWide() + 6, 26)
        self.lerp = 0
        self.colorlerpred = 0
        self.colorlerpgre = 0
        self.whitecolor = Color(255, 255, 255)
        self.bgcolor = Color(20, 20, 20)
        self.buttonbgcolor = Color(24, 65, 100)
    end

    function PANEL:DoClick()
        self:Toggle()
    end

    function PANEL:Toggle()
        self:SetToggle(not self:GetToggle())
    end

    function PANEL:GetToggle()
        return self.onoff
    end

    function PANEL:SetToggle(tog)
        self.onoff = tog
    end

    function PANEL:Paint()
        draw.RoundedBox(6, 3, 5, self:GetWide() - 6, self:GetTall() - 10, self.bgcolor)

        if self.onoff then
            self.lerp = Lerp(0.1, self.lerp, self:GetWide() / 2 + 3)
            self.colorlerpred = Lerp(0.05, self.colorlerpred, 0)
            self.colorlerpgre = Lerp(0.05, self.colorlerpgre, 204)
        else
            self.lerp = Lerp(0.1, self.lerp, -5)
            self.colorlerpred = Lerp(0.05, self.colorlerpred, 204)
            self.colorlerpgre = Lerp(0.05, self.colorlerpgre, 0)
        end

        draw.NoTexture()
        surface.SetDrawColor(self.buttonbgcolor)
        TitleStore.Core.drawCircle(self.lerp + self:GetWide() / 4, self:GetTall() / 2, 13)

        if self:GetToggle() then
            draw.SimpleText("YES", "titlestore15", self.lerp + self:GetWide() / 4, self:GetTall() / 2, self.textcolor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("NO", "titlestore15", self.lerp + self:GetWide() / 4, self:GetTall() / 2, self.textcolor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    vgui.Register('olib_titlestore_button_toggle', PANEL, 'DButton')

    function TitleStore.Core.FormatMoney(str)
        if TitleStore.Config.Basewars then return BaseWars.NumberFormat(tonumber(str)) else
            if not str then return "" end
            if str >= 1e14 then return tostring(str) end
            str = tostring(str)
            local sep = sep or ","
            local dp = string.find(str, "%.") or #str+1
            for i=dp-4, 1, -3 do
                str = str:sub(1, i) .. sep .. str:sub(i+1)
            end
            return "$"..str
        end
    end

else
    TitleStore.Core.clientMessage = function(msg, ply)
        net.Start("ts_msg")
        net.WriteString(msg)
        net.Send(ply)
    end
end
