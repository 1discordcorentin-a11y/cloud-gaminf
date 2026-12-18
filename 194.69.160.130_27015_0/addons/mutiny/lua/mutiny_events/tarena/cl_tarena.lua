-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/tarena/cl_tarena.lua
tarena.ui = tarena.ui or {}
tarena.activearenas = tarena.activearenas or {}
tarena.clientDynamicArenas = tarena.clientDynamicArenas or {}
tarena.previewProps = tarena.previewProps or {}
tarena.previewActive = false
tarena.previewRotation = 0

local PlyMeta = FindMetaTable("Player")
local PlyNick = PlyMeta.Nick

tarena.ui.icons = {
	skull = Material("tarena/skull.png", "noclamp smooth"),
	idcard = Material("tarena/idcard.png", "noclamp smooth"),
	trophy = Material("tarena/trophy.png", "noclamp smooth"),
	leaderboard = Material("tarena/leaderboard.png", "noclamp smooth"),
	settings = Material("tarena/setting.png", "noclamp smooth"),
	lock = Material("tarena/lock.png", "noclamp smooth"),
}

local mapAuthors = {
	["mirage"] = { map = "Mirage A", author = "Splashen" },
	["aimredline"] = { map = "Aim Redline", author = "Splashen" },
	["highway"] = { map = "Highway", author = "Pot" },
	["mars"] = { map = "Mars", author = "Mert" },
	["firstryan"] = { map = "Levels", author = "Ryan321" },
	["secondryan"] = { map = "Spire", author = "Ryan321" },
	["mirageb"] = { map = "Mirage B", author = "Splashen" },
	["gulag"] = { map = "Gulag", author = "Illegal Bug Trader" },
	["dust2a"] = { map = "Dust 2 A", author = "Splashen" },
	["dust2b"] = { map = "Dust 2 B", author = "Splashen" },
	["mutant"] = { map = "Underpass", author = "Eligitine" },
	["mutant2"] = { map = "Shapes", author = "Eligitine" },
	["mutant4"] = { map = "DEV", author = "Eligitine" },
	["thirdryan"] = { map = "Towers", author = "Ryan321" },
	["shipment"] = { map = "Shipment", author = "Splashen" },
	["sanctum"] = { map = "Sanctum", author = "Illegal Bug Trader" },
    ["poolparty"] = { map = "Pool Party", author = "Real Billy Blue" },

}

local function CreateQuickIcon(x, y, w, h, icon, col)
	surface.SetDrawColor(col or Color(255, 255, 255, 255))
	surface.SetMaterial(icon)
	surface.DrawTexturedRect(x, y, w or tarena.ui.Scale(24), h or tarena.ui.Scale(24))
end

net.Receive("tarena_loadarenas", function()
    tarena.clientDynamicArenas = net.ReadTable()
    print("[tArena] Received " .. table.Count(tarena.clientDynamicArenas) .. " dynamic arenas")
end)

function tarena:RequestArenaPreview(arenaName)
    if not self.clientDynamicArenas[arenaName] then return end

    net.Start("tarena_previewarena")
    net.WriteString(arenaName)
    net.SendToServer()
end

function tarena:SelectDynamicArena(arenaName)
    if not self.clientDynamicArenas[arenaName] then return end

    net.Start("tarena_selectdynamicarena")
    net.WriteString(arenaName)
    net.SendToServer()

    self:ClosePreview()
end

net.Receive("tarena_spawnpreview", function()
    local arenaName = net.ReadString()
    local arenaData = net.ReadTable()

    tarena:CreateArenaPreview(arenaName, arenaData)
end)

function tarena:CreateArenaPreview(arenaName, arenaData)

    self:ClosePreview()

    local design = tarena.config.design

    local previewFrame = vgui.Create("DFrame")
    previewFrame:SetSize(600, 600)
    previewFrame:SetTitle("Arena Preview: " .. arenaName)
    previewFrame:Center()
    previewFrame:MakePopup()

    previewFrame.Paint = function(s, w, h)
        if design.bgblur then
            surface.BlurPanel(s, 5)
        end
        draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.bgcolor)
    end

    self.previewFrame = previewFrame

    local modelPanel = vgui.Create("DModelPanel", previewFrame)
    modelPanel:Dock(FILL)
    modelPanel:SetModel("models/props_borealis/bluebarrel001.mdl")
    modelPanel:SetLookAt(Vector(0, 0, 0))
    modelPanel:SetCamPos(Vector(500, 500, 500))
    modelPanel.Entity:SetNoDraw(true)

    modelPanel.LayoutEntity = function(ent)

    end

    local originalPaint = modelPanel.Paint
    modelPanel.Paint = function(self, w, h)
        originalPaint(self, w, h)

        tarena.previewRotation = tarena.previewRotation + 0.2
        if tarena.previewRotation >= 360 then
            tarena.previewRotation = 0
        end

        if #tarena.previewProps > 0 then
            for _, propData in ipairs(tarena.previewProps) do
                local model = propData.model
                local pos = propData.pos
                local ang = propData.ang

                local rad = math.rad(tarena.previewRotation)
                local rotatedPos = Vector(
                    pos.x * math.cos(rad) - pos.y * math.sin(rad),
                    pos.x * math.sin(rad) + pos.y * math.cos(rad),
                    pos.z
                )

                local viewPos = modelPanel:GetLookAt() + rotatedPos * 0.2

                local matrix = Matrix()
                matrix:Translate(viewPos)
                matrix:Rotate(ang)
                matrix:Scale(Vector(0.2, 0.2, 0.2))

                render.SetColorModulation(1, 1, 1)
                render.SetBlend(1)
                cam.PushModelMatrix(matrix)
                    if propData.color then
                        render.SetColorModulation(propData.color.r/255, propData.color.g/255, propData.color.b/255)
                    end

                    util.DrawModel(model, Vector(0, 0, 0), Angle(0, 0, 0))
                cam.PopModelMatrix()
            end
        end
    end

    local selectButton = vgui.Create("DButton", previewFrame)
    selectButton:SetText("Select This Arena")
    selectButton:SetSize(150, 30)
    selectButton:SetPos(225, 550)
    selectButton.DoClick = function()
        tarena:SelectDynamicArena(arenaName)
        previewFrame:Close()
    end

    self.previewProps = {}

    if arenaData.entTable then
        local centerPos = Vector(0, 0, 0)
        local entCount = 0

        for _, entData in pairs(arenaData.entTable) do
            if entData.Class == "prop_physics" then
                centerPos = centerPos + entData.Pos
                entCount = entCount + 1
            end
        end

        if entCount > 0 then
            centerPos = centerPos / entCount
        end

        for _, entData in pairs(arenaData.entTable) do
            if entData.Class == "prop_physics" then
                local relativePos = entData.Pos - centerPos

                table.insert(self.previewProps, {
                    model = entData.Model,
                    pos = relativePos,
                    ang = entData.Angle,
                    color = entData.Color and Color(entData.Color.r, entData.Color.g, entData.Color.b, entData.Color.a or 255) or Color(255, 255, 255)
                })
            end
        end
    end

    self.previewActive = true

    previewFrame.OnClose = function()
        tarena:ClosePreview()
    end
end

function tarena:ClosePreview()
    if IsValid(self.previewFrame) then
        self.previewFrame:Remove()
    end

    self.previewProps = {}
    self.previewActive = false
end

function tarena.ui.OpenInviteMenu()
    local design = tarena.config.design

    local frame, header = tarena.ui.CreateMenu(500, 500, tarena.GetLanguage("invite_header"))
    local margin = tarena.ui.Scale(10)
    local margin2 = tarena.ui.Scale(5)

    timer.Create("tarena_waittime", tarena.config.waittime, 0, function()
        if frame:IsValid() then frame:Close() end
        timer.Remove("tarena_waittime")
    end)

    local oldclose = frame.Close
    frame.Close = function(s)
        oldclose(s)
        if timer.Exists("tarena_waittime") then timer.Remove("tarena_waittime") end
    end

    local replaceclose = tarena.ui.CreateHolder(header)
    replaceclose:Dock(RIGHT)
    replaceclose:SetWide(header:GetTall())
    replaceclose.Paint = function(s, w, h)
        draw.SimpleText(timer.Exists("tarena_waittime") and math.Round(timer.TimeLeft("tarena_waittime")) or "0", "tarena30b", w / 2, h / 2, Color(255, 255, 255), 1, 1)
    end

    local inviteAllButton = tarena.ui.CreateButton("Invite All", "tarena20b", Color(255, 255, 255), header)
    inviteAllButton:Dock(LEFT)
    inviteAllButton:SetWide(tarena.ui.Scale(100))
    inviteAllButton.DoClick = function()
        for k, v in pairs(player.GetAll()) do
            if IsValid(v) then
                net.Start("tarena_sendinvite")
                net.WriteEntity(v)
                net.SendToServer()
            end
        end
        inviteAllButton:SetText("Invited All!")
        inviteAllButton:SetEnabled(false)
    end

    local sp = tarena.ui.ScrollPanel(frame)
    sp:Dock(TOP)
    sp:SetTall(frame:GetTall() - tarena.ui.Scale(42))
    sp.Paint = function(s, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0, 150))
    end

    for k, v in pairs(player.GetAll()) do
        local plh = tarena.ui.CreateHolder(sp)
        plh:Dock(TOP)
        plh:SetTall(tarena.ui.Scale(40))
        plh:DockMargin(margin, margin, margin, 0)
        plh.Paint = function(s, w, h)
            draw.RoundedBox(0, 0, 0, w, h, design.buttoncolor)

            if s:IsHovered() then
                draw.RoundedBox(0, 0, 0, w, h, design.buttonhover)
            end

            draw.SimpleText(IsValid(v) and v:Nick() or tarena.GetLanguage("disconnected"), "tarena20b", margin, h / 2, Color(255, 255, 255), 0, 1)
        end

        local btn = tarena.ui.CreateButton(tarena.GetLanguage("invite_button"), "tarena20b", Color(255, 255, 255), plh)
        btn:Dock(RIGHT)
        btn.invited = false
        btn:SetWide(tarena.ui.Scale(100))
        local p = btn.Paint
        local a = design.headercolor
        btn.DoClick = function()
            net.Start("tarena_sendinvite")
            net.WriteEntity(v)
            net.SendToServer()

            btn:SetText(tarena.GetLanguage("invite_button_success"))
            btn:SetEnabled(false)
            btn.invited = true
        end
        btn.Paint = function(s, w, h)
            p(s, w, h)
            if s.invited then
                draw.RoundedBox(tarena.config.design.roundcorners, 0, 0, w, h, Color(a.r, a.g, a.b, 30))
            end
        end
    end
end

function tarena.MainMenu(initialPage)
	local design = tarena.config.design

	local frame = tarena.ui.CreateMenu(800, 830, tarena.GetLanguage("menu_header"))
	local margin = tarena.ui.Scale(10)
	local margin2 = tarena.ui.Scale(5)

	local holder = tarena.ui.CreateHolder(frame)
	holder:Dock(TOP)
	holder:SetTall(tarena.ui.Scale(110))
	holder:DockMargin(margin, margin, margin, 0)
	holder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
	end

	local avatarholder = tarena.ui.CreateHolder(holder)
	avatarholder:Dock(LEFT)
	avatarholder:DockMargin(margin2, margin2, margin2, margin2)
	avatarholder:SetWide(holder:GetTall() - margin)
	avatarholder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	local avatar = vgui.Create("AvatarImage", avatarholder)
	avatar:Dock(FILL)
	avatar:SetPlayer(LocalPlayer(), 64)
	avatar:DockMargin(margin2, margin2, margin2, margin2)

	local infoholder = tarena.ui.CreateHolder(holder)
	infoholder:Dock(FILL)
	infoholder:DockMargin(0, margin2, 0, margin2)
	infoholder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
		local size = tarena.ui.Scale(24)

		surface.SetFont("tarena20b")

		local txt = tarena.GetLanguage("menu_playerinfo_name")..": "
		local txtx, txty = surface.GetTextSize(txt)

		CreateQuickIcon(margin, margin, size, size, tarena.ui.icons.idcard)
		draw.SimpleText(txt, "tarena20b", size + 2*margin, margin, Color(255, 255, 255))
		draw.SimpleText(PlyNick(LocalPlayer()), "tarena20", size + 2*margin + txtx, margin, Color(230, 230, 230))

		local gap = tarena.ui.Scale(30)
		local txt = tarena.GetLanguage("menu_playerinfo_wins")..": "
		local txtx, txty = surface.GetTextSize(txt)

		CreateQuickIcon(margin, margin + gap, size, size, tarena.ui.icons.trophy)
		draw.SimpleText(txt, "tarena20b", size + 2*margin, margin + gap, Color(255, 255, 255))
		draw.SimpleText(tarena.playerdata and tarena.playerdata.wins or 0, "tarena20", size + 2*margin + txtx + 2, margin + gap, Color(230, 230, 230))

		local gap = tarena.ui.Scale(60)
		local txt = tarena.GetLanguage("menu_playerinfo_kills")..": "
		local txtx, txty = surface.GetTextSize(txt)

		CreateQuickIcon(margin, margin + gap, size, size, tarena.ui.icons.skull)
		draw.SimpleText(txt, "tarena20b", size + 2*margin, margin + gap, Color(255, 255, 255))
		draw.SimpleText(tarena.playerdata and tarena.playerdata.kills or 0, "tarena20", size + 2*margin + txtx + 2, margin + gap, Color(230, 230, 230))
	end

	local settingsholder = tarena.ui.CreateHolder(holder)
	settingsholder:Dock(RIGHT)
	settingsholder:DockMargin(margin2, margin2, margin2, margin2)
	settingsholder:SetWide(holder:GetTall() - margin)
	settingsholder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	local settingsBtn = tarena.ui.CreateButton("", "tarena16", Color(220, 220, 220), settingsholder)
	settingsBtn:Dock(FILL)
	settingsBtn:DockMargin(margin2, margin2, margin2, margin2)
	settingsBtn.oldpaint = settingsBtn.Paint
	settingsBtn.Paint = function(s, w, h)
		settingsBtn.oldpaint(s, w, h)
		local size = tarena.ui.Scale(s:GetTall() - margin*2)

		if frame.activepage and frame.activepage == "settings" then
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 30))
		end

		if s:IsHovered() then
			CreateQuickIcon(margin, margin, size, size, tarena.ui.icons.settings, Color(240, 240, 240))
		else
			CreateQuickIcon(margin, margin, size, size, tarena.ui.icons.settings, Color(220, 220, 220))
		end
	end

	local leaderboardholder = tarena.ui.CreateHolder(holder)
	leaderboardholder:Dock(RIGHT)
	leaderboardholder:DockMargin(margin2, margin2, 0, margin2)
	leaderboardholder:SetWide(holder:GetTall() - margin)
	leaderboardholder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	local leaderboardBtn = tarena.ui.CreateButton("", "tarena16", Color(220, 220, 220), leaderboardholder)
	leaderboardBtn:Dock(FILL)
	leaderboardBtn:DockMargin(margin2, margin2, margin2, margin2)
	leaderboardBtn.oldpaint = leaderboardBtn.Paint
	leaderboardBtn.Paint = function(s, w, h)
		leaderboardBtn.oldpaint(s, w, h)
		local size = tarena.ui.Scale(s:GetTall() - margin*2)

		if frame.activepage and frame.activepage == "leaderboard" then
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 30))
		end

		if s:IsHovered() then
			CreateQuickIcon(margin, margin, size, size, tarena.ui.icons.leaderboard, Color(240, 240, 240))
		else
			CreateQuickIcon(margin, margin, size, size, tarena.ui.icons.leaderboard, Color(220, 220, 220))
		end
	end

	local homeHolderNEW = tarena.ui.CreateHolder(holder)
	homeHolderNEW:Dock(RIGHT)
	homeHolderNEW:DockMargin(margin2, margin2, 0, margin2)
	homeHolderNEW:SetWide(holder:GetTall() - margin)
	homeHolderNEW.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	local homeBtn = tarena.ui.CreateButton("", "tarena16", Color(220, 220, 220), homeHolderNEW)
	homeBtn:Dock(FILL)
	homeBtn:DockMargin(margin2, margin2, margin2, margin2)
	homeBtn.oldpaint = homeBtn.Paint
	homeBtn.Paint = function(s, w, h)
		homeBtn.oldpaint(s, w, h)
		local size = tarena.ui.Scale(s:GetTall() - margin*2)

		if s:IsHovered() then
			draw.SimpleText("Home", "tarena16", w/2, h/2, Color(240, 240, 240), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		else
			draw.SimpleText("Home", "tarena16", w/2, h/2, Color(220, 220, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
	homeBtn.DoClick = function()
		frame:Close()
		tarena.ArenaListMenu()
	end

	settingsBtn.DoClick = function()
		if frame.activepage ~= "settings" then
			frame.page:Hide()
			frame.leaderboard:Hide()
			frame.settings:Show()
			frame.activepage = "settings"
		else
			frame.page:Show()
			frame.settings:Hide()
			frame.activepage = "create"
		end
	end

	leaderboardBtn.DoClick = function()
		if frame.activepage ~= "leaderboard" then
			frame.page:Hide()
			frame.settings:Hide()
			frame.leaderboard:Show()
			frame.activepage = "leaderboard"
		else
			frame.page:Show()
			frame.leaderboard:Hide()
			frame.activepage = "create"
		end
	end

	frame.page = tarena.ui.CreateHolder(frame)
	frame.page:Dock(FILL)
	frame.activepage = initialPage or "create"

	local headerPanel = tarena.ui.CreateHolder(frame.page)
	headerPanel:Dock(TOP)
	headerPanel:SetTall(tarena.ui.Scale(35))
	headerPanel:DockMargin(margin, margin, margin, 0)
	headerPanel.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
		draw.SimpleText(tarena.GetLanguage("menu_create_header"), "tarena22b", margin, h / 2, Color(230, 230, 230), 0, 1)
	end

	local gamemodeHeader = tarena.ui.CreateHolder(frame.page)
	gamemodeHeader:Dock(TOP)
	gamemodeHeader:SetTall(tarena.ui.Scale(38))
	gamemodeHeader:DockMargin(margin, margin, margin, 0)
	gamemodeHeader.Paint = function(s, w, h)
		draw.SimpleText(tarena.GetLanguage("menu_create_gamemode"), "tarena22", 0, h / 2, Color(230, 230, 230), 0, 1)
		draw.RoundedBox(0, 0, h - 2, w, 2, design.secondarycolor)
	end

	local selectedgamemode = 1
	local gamemodechangedstate = false

	local gamemodeContainer = tarena.ui.CreateHolder(frame.page)
	gamemodeContainer:Dock(TOP)
	gamemodeContainer:SetTall(tarena.ui.Scale(60))
	gamemodeContainer:DockMargin(margin, margin, margin, 0)

	local casualHolder = tarena.ui.CreateHolder(gamemodeContainer)
	casualHolder:Dock(LEFT)
	casualHolder:SetWide(frame:GetWide() / 2 - margin*1.5)

	local casualBtn = tarena.ui.CreateButton(tarena.GetLanguage("menu_create_gamemode_casual"), "tarena22", Color(220, 220, 220), casualHolder)
	casualBtn:Dock(TOP)
	casualBtn:SetTall(tarena.ui.Scale(40))
	casualBtn.Paint = function(s, w, h)
		draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.buttoncolor, true, true, false, false)
		if selectedgamemode == 1 then
			draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 30), true, true, false, false)
		else
			if s:IsHovered() then
				draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.buttonhover, true, true, false, false)
			end
		end
	end
	casualBtn.DoClick = function()
		selectedgamemode = 1
		gamemodechangedstate = true
	end

	local casualDesc = tarena.ui.CreateHolder(casualHolder)
	casualDesc:Dock(TOP)
	casualDesc:SetTall(tarena.ui.Scale(20))
	casualDesc.Paint = function(s, w, h)
		draw.RoundedBoxEx(design.roundcorners and 3 or 0, 0, 0, w, h, design.secondarycolor, false, false, true, true)
		draw.SimpleText(tarena.GetLanguage("menu_create_gamemode_casual_desc"), "tarena16", w / 2, h / 2, Color(220, 220, 220), 1, 1)
	end

	local compHolder = tarena.ui.CreateHolder(gamemodeContainer)
	compHolder:Dock(LEFT)
	compHolder:SetWide(frame:GetWide() / 2 - margin*1.5)
	compHolder:DockMargin(margin, 0, 0, 0)

	local compBtn = tarena.ui.CreateButton(tarena.GetLanguage("menu_create_gamemode_competitive"), "tarena22", Color(220, 220, 220), compHolder)
	compBtn:Dock(TOP)
	compBtn:SetTall(tarena.ui.Scale(40))
	compBtn.Paint = function(s, w, h)
		draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.buttoncolor, true, true)
		if selectedgamemode == 2 then
			draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 30), true, true, false, false)
		else
			if s:IsHovered() then
				draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.buttonhover, true, true, false, false)
			end
		end
	end
	compBtn.DoClick = function()
		selectedgamemode = 2
		gamemodechangedstate = true
	end

	local compDesc = tarena.ui.CreateHolder(compHolder)
	compDesc:Dock(TOP)
	compDesc:SetTall(tarena.ui.Scale(20))
	compDesc.Paint = function(s, w, h)
		draw.RoundedBoxEx(design.roundcorners and 3 or 0, 0, 0, w, h, design.secondarycolor, false, false, true, true)
		draw.SimpleText(tarena.GetLanguage("menu_create_gamemode_competitive_desc"), "tarena16", w / 2, h / 2, Color(220, 220, 220), 1, 1)
	end

	local contentHolder = tarena.ui.CreateHolder(frame.page)
	contentHolder:Dock(TOP)
	contentHolder:SetTall(tarena.ui.Scale(320))
	contentHolder:DockMargin(margin, margin, margin, 0)

	local arenaHolder = tarena.ui.CreateHolder(contentHolder)
	arenaHolder:Dock(LEFT)
	arenaHolder:SetWide(frame:GetWide() / 2 - margin*1.5)

	local arenaTitle = tarena.ui.CreateHolder(arenaHolder)
	arenaTitle:Dock(TOP)
	arenaTitle:SetTall(tarena.ui.Scale(40))
	arenaTitle:DockMargin(0, 0, 0, margin)
	arenaTitle.Paint = function(s, w, h)
		draw.SimpleText(tarena.GetLanguage("menu_create_arena"), "tarena22", 0, h / 2, Color(230, 230, 230), 0, 1)
		draw.RoundedBox(0, 0, h - 2, w, 2, design.secondarycolor)
	end

	local arenaSearchHolder, arenaSearchBar = tarena.ui.TextEntry("", "tarena18", Color(220,220,220), arenaHolder)
	arenaSearchHolder:Dock(TOP)
	arenaSearchHolder:SetTall(tarena.ui.Scale(30))
	arenaSearchHolder:DockMargin(0, 0, 0, margin)
	arenaSearchHolder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)
	end

	arenaSearchBar:Dock(FILL)
	arenaSearchBar:SetPaintBackgroundEnabled(false)
	arenaSearchBar:SetTextColor(Color(255,255,255))
	arenaSearchBar:SetTextInset(margin, 4)
	arenaSearchBar:SetPlaceholderText("Search Arenas...")

	local arenaScroll = tarena.ui.ScrollPanel(arenaHolder)
	arenaScroll:Dock(FILL)
	arenaScroll.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	local selectedarena = false
	local arenaButtons = {}
	local arenaPanels = {}

	for k, v in pairs(tarena.config.arenas) do
		local arenaPanel = tarena.ui.CreateHolder(arenaScroll)
		arenaPanel:Dock(TOP)
		arenaPanel:DockMargin(margin, margin, 0, 0)
		arenaPanel:SetTall(tarena.ui.Scale(40))
		arenaPanels[k] = arenaPanel

		local btn = tarena.ui.CreateButton("  "..k, "tarena22", Color(220, 220, 220), arenaPanel)
		btn:Dock(LEFT)
		btn:SetWide((arenaHolder:GetWide() - margin * 2) * 0.7)
		btn:SetContentAlignment(4)
		btn.Paint = function(s, w, h)
			draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.buttoncolor, true, false, true, false)
			if selectedarena == k then
				draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 30), true, false, true, false)
			else
				if s:IsHovered() then
					draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.buttonhover, true, false, true, false)
				end
			end
		end
		btn.DoClick = function()
			selectedarena = k
		end

		arenaButtons[k] = btn

		local activity = tarena.ui.CreateHolder(arenaPanel)
		activity:Dock(LEFT)
		activity:SetWide((arenaHolder:GetWide() - margin * 2) * 0.3)
		activity.Paint = function(s, w, h)
			draw.SimpleText(tarena.activearenas[k] and tarena.GetLanguage("active") or tarena.GetLanguage("available"), "tarena18", w / 2, h / 2, Color(230, 230, 230), 1, 1)
			draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, tarena.activearenas[k] and Color(255, 50, 50, 30) or Color(0, 255, 180, 30), false, true, false, true)
		end
	end

	for arenaName, arenaData in pairs(tarena.clientDynamicArenas) do
		local arenaPanel = tarena.ui.CreateHolder(arenaScroll)
		arenaPanel:Dock(TOP)
		arenaPanel:DockMargin(margin, margin, 0, 0)
		arenaPanel:SetTall(tarena.ui.Scale(40))
		arenaPanels[arenaName] = arenaPanel
		local formName = arenaName
if mapAuthors[arenaName] then
    formName = mapAuthors[arenaName].map
end

		local btn = tarena.ui.CreateButton("  "..formName, "tarena22", Color(220, 220, 220), arenaPanel)
		btn:Dock(LEFT)
		btn:SetWide((arenaHolder:GetWide() - margin * 2) * 0.7)
		btn:SetContentAlignment(4)
		btn.Paint = function(s, w, h)
			draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.buttoncolor, true, false, true, false)
			if selectedarena == arenaName then
				draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 30), true, false, true, false)
			else
				if s:IsHovered() then
					draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.buttonhover, true, false, true, false)
				end
			end
		end
		btn.DoClick = function()
			selectedarena = arenaName
		end

		arenaButtons[arenaName] = btn

		local activity = tarena.ui.CreateHolder(arenaPanel)
		activity:Dock(LEFT)
		activity:SetWide((arenaHolder:GetWide() - margin * 2) * 0.3)
		activity.Paint = function(s, w, h)
			draw.SimpleText(tarena.activearenas[arenaName] and tarena.GetLanguage("active") or tarena.GetLanguage("available"), "tarena18", w / 2, h / 2, Color(230, 230, 230), 1, 1)
			draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, tarena.activearenas[arenaName] and Color(255, 50, 50, 30) or Color(0, 255, 180, 30), false, true, false, true)
		end
	end

	arenaSearchBar.OnValueChange = function(self)
		local search = string.lower(self:GetValue())
		local visibleCount = 0

		for name, panel in pairs(arenaPanels) do
			local shouldBeVisible = string.find(string.lower(name), search, 1, true)
			panel.shouldBeVisible = shouldBeVisible
			if shouldBeVisible then visibleCount = visibleCount + 1 end
		end

		if visibleCount > 0 then
			for name, panel in pairs(arenaPanels) do
				panel:SetVisible(panel.shouldBeVisible)
				if panel.shouldBeVisible then
					panel:InvalidateLayout(true)
					panel:InvalidateParent(true)
				end
			end
			arenaScroll:InvalidateLayout(true)
		end
	end

	local classHolder = tarena.ui.CreateHolder(contentHolder)
	classHolder:Dock(LEFT)
	classHolder:SetWide(frame:GetWide() / 2 - margin*1.5)
	classHolder:DockMargin(margin, 0, 0, 0)

	local classTitle = tarena.ui.CreateHolder(classHolder)
	classTitle:Dock(TOP)
	classTitle:SetTall(tarena.ui.Scale(40))
	classTitle:DockMargin(0, 0, 0, margin)
	classTitle.Paint = function(s, w, h)
		draw.SimpleText(tarena.GetLanguage("menu_create_class"), "tarena22", 0, h / 2, Color(230, 230, 230), 0, 1)
		draw.RoundedBox(0, 0, h - 2, w, 2, design.secondarycolor)
	end

	local classTabPanel = vgui.Create("DPanel", classHolder)
	classTabPanel:Dock(TOP)
	classTabPanel:SetTall(tarena.ui.Scale(35))
	classTabPanel:DockMargin(0, 0, 0, margin)
	classTabPanel.Paint = function(s, w, h) end

	local groupedTab = tarena.ui.CreateButton("Weapon Groups", "tarena18", Color(220, 220, 220), classTabPanel)
	groupedTab:Dock(LEFT)
	groupedTab:SetWide(classHolder:GetWide() / 2)

	local individualTab = tarena.ui.CreateButton("Individual Weapons", "tarena18", Color(220, 220, 220), classTabPanel)
	individualTab:Dock(FILL)

	local classSearchHolder, classSearchBar = tarena.ui.TextEntry("", "tarena18", Color(220,220,220), classHolder)
	classSearchHolder:Dock(TOP)
	classSearchHolder:SetTall(tarena.ui.Scale(30))
	classSearchHolder:DockMargin(0, 0, 0, margin)
	classSearchHolder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)
	end

	classSearchBar:Dock(FILL)
	classSearchBar:SetPaintBackgroundEnabled(false)
	classSearchBar:SetTextColor(Color(255,255,255))
	classSearchBar:SetTextInset(margin, 4)
	classSearchBar:SetPlaceholderText("Search Weapons...")

	local groupedContainer = tarena.ui.CreateHolder(classHolder)
	groupedContainer:Dock(FILL)

	local individualContainer = tarena.ui.CreateHolder(classHolder)
	individualContainer:Dock(FILL)
	individualContainer:SetVisible(false)

	local groupedScroll = tarena.ui.ScrollPanel(groupedContainer)
	groupedScroll:Dock(FILL)
	groupedScroll.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	local individualScroll = tarena.ui.ScrollPanel(individualContainer)
	individualScroll:Dock(FILL)
	individualScroll.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	groupedTab.DoClick = function()
		groupedContainer:SetVisible(true)
		individualContainer:SetVisible(false)
		groupedTab.Paint = function(s, w, h)
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
			if s:IsHovered() then
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttonhover)
			end
			draw.RoundedBox(0, 0, h-2, w, 2, design.headercolor)
		end
		individualTab.Paint = function(s, w, h)
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)
			if s:IsHovered() then
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttonhover)
			end
		end
	end

	individualTab.DoClick = function()
		groupedContainer:SetVisible(false)
		individualContainer:SetVisible(true)
		individualTab.Paint = function(s, w, h)
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
			if s:IsHovered() then
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttonhover)
			end
			draw.RoundedBox(0, 0, h-2, w, 2, design.headercolor)
		end
		groupedTab.Paint = function(s, w, h)
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)
			if s:IsHovered() then
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttonhover)
			end
		end
	end

	groupedTab.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
		if s:IsHovered() then
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttonhover)
		end
		draw.RoundedBox(0, 0, h-2, w, 2, design.headercolor)
	end

	individualTab.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)
		if s:IsHovered() then
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttonhover)
		end
	end

	local selectedclass = false
	local groupedPanels = {}
	local individualPanels = {}

	local groupTypes = {
		"Pistols",
		"SMGs",
		"Assault Rifles",
		"Shotguns",
		"Snipers",
		"Heavy Weapons"
	}

	for _, groupName in ipairs(groupTypes) do
		if tarena.config.classes[groupName] then
			local panel = tarena.ui.CreateHolder(groupedScroll)
			panel:Dock(TOP)
			panel:DockMargin(margin, margin, margin, 0)
			panel:SetTall(tarena.ui.Scale(40))
			groupedPanels[groupName] = panel

			local btn = tarena.ui.CreateButton("", "tarena22", Color(220, 220, 220), panel)
			btn:Dock(FILL)
			btn.Paint = function(s, w, h)
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)

				if selectedclass == groupName then
					draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 30))
				else
					if s:IsHovered() then
						draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttonhover)
					end
				end

				draw.SimpleText(groupName, "tarena22", margin, h / 2, Color(220, 220, 220), 0, 1)
			end
			btn.DoClick = function()
				selectedclass = groupName
			end

			local classData = tarena.config.classes[groupName]
			if classData.ranks and istable(classData.ranks) and classData.ranks[1] != "" and
			   not table.HasValue(classData.ranks, tarena.GetUserGroup(LocalPlayer())) and
			   not table.HasValue(classData.ranks, tarena.GetSecondaryUserGroup(LocalPlayer())) then
				btn:SetEnabled(false)
				local cover = tarena.ui.CreateHolder(btn)
				cover:Dock(FILL)
				cover.Paint = function(s, w, h)
					draw.RoundedBox(0, 0, 0, w, h, Color(255, 0, 0, 5))
					surface.SetDrawColor(Color(255, 255, 255, 50))
					surface.SetMaterial(tarena.ui.icons.lock)
					surface.DrawTexturedRect(w / 2, margin, h - margin*2, h - margin*2)
				end
			end
		end
	end

	for k, v in pairs(tarena.config.classes) do

		if table.HasValue(groupTypes, k) then continue end

		local panel = tarena.ui.CreateHolder(individualScroll)
		panel:Dock(TOP)
		panel:DockMargin(margin, margin, margin, 0)
		panel:SetTall(tarena.ui.Scale(40))
		individualPanels[k] = panel

		local btn = tarena.ui.CreateButton("", "tarena22", Color(220, 220, 220), panel)
		btn:Dock(FILL)
		btn.Paint = function(s, w, h)
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)

			if selectedclass == k then
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 30))
			else
				if s:IsHovered() then
					draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttonhover)
				end
			end

			draw.SimpleText(k, "tarena22", margin, h / 2, Color(220, 220, 220), 0, 1)
		end
		btn.DoClick = function()
			selectedclass = k
		end

		if v.ranks and istable(v.ranks) and v.ranks[1] != "" and
		   not table.HasValue(v.ranks, tarena.GetUserGroup(LocalPlayer())) and
		   not table.HasValue(v.ranks, tarena.GetSecondaryUserGroup(LocalPlayer())) then
			btn:SetEnabled(false)
			local cover = tarena.ui.CreateHolder(btn)
			cover:Dock(FILL)
			cover.Paint = function(s, w, h)
				draw.RoundedBox(0, 0, 0, w, h, Color(255, 0, 0, 5))
				surface.SetDrawColor(Color(255, 255, 255, 50))
				surface.SetMaterial(tarena.ui.icons.lock)
				surface.DrawTexturedRect(w / 2, margin, h - margin*2, h - margin*2)
			end
		end
	end

	classSearchBar.OnValueChange = function(self)
		local search = string.lower(self:GetValue())

		if search == "" then
			for _, panel in pairs(groupedPanels) do
				panel:SetVisible(true)
			end
			for _, panel in pairs(individualPanels) do
				panel:SetVisible(true)
			end

			groupedScroll:InvalidateLayout(true)
			individualScroll:InvalidateLayout(true)
			return
		end

		if groupedContainer:IsVisible() then
			local visibleCount = 0

			for name, panel in pairs(groupedPanels) do
				local shouldBeVisible = string.find(string.lower(name), search, 1, true)
				panel.shouldBeVisible = shouldBeVisible
				if shouldBeVisible then visibleCount = visibleCount + 1 end
			end

			if visibleCount > 0 then
				for name, panel in pairs(groupedPanels) do
					panel:SetVisible(panel.shouldBeVisible)
					if panel.shouldBeVisible then
						panel:InvalidateLayout(true)
						panel:InvalidateParent(true)
					end
				end
				groupedScroll:InvalidateLayout(true)
			end
		else
			local visibleCount = 0

			for name, panel in pairs(individualPanels) do
				local shouldBeVisible = string.find(string.lower(name), search, 1, true)
				panel.shouldBeVisible = shouldBeVisible
				if shouldBeVisible then visibleCount = visibleCount + 1 end
			end

			if visibleCount > 0 then
				for name, panel in pairs(individualPanels) do
					panel:SetVisible(panel.shouldBeVisible)
					if panel.shouldBeVisible then
						panel:InvalidateLayout(true)
						panel:InvalidateParent(true)
					end
				end
				individualScroll:InvalidateLayout(true)
			end
		end
	end

	local optionsHolder = tarena.ui.CreateHolder(frame.page)
	optionsHolder:Dock(TOP)
	optionsHolder:SetTall(tarena.ui.Scale(90))
	optionsHolder:DockMargin(margin, margin, margin, 0)

	local durationHolder = tarena.ui.CreateHolder(optionsHolder)
	durationHolder:Dock(LEFT)
	durationHolder:SetWide(frame:GetWide() / 2 - margin*1.5)

	local durationTitle = tarena.ui.CreateHolder(durationHolder)
	durationTitle:Dock(TOP)
	durationTitle:SetTall(tarena.ui.Scale(40))
	durationTitle:DockMargin(0, 0, 0, margin)
	durationTitle.Paint = function(s, w, h)
		draw.SimpleText(string.format(tarena.GetLanguage("menu_create_duration"), tarena.config.durationmin, tarena.config.durationmax), "tarena22", 0, h / 2, Color(230, 230, 230), 0, 1)
		draw.RoundedBox(0, 0, h - 2, w, 2, design.secondarycolor)
	end

	local duration, durationvalue = tarena.ui.TextEntry(tarena.config.durationmin, "tarena22", Color(220, 220, 220), durationHolder)
	duration:Dock(TOP)
	durationvalue:SetNumeric(true)
	duration.Think = function()
		if gamemodechangedstate then
			if selectedgamemode == 2 then
				duration:SetEnabled(false)
			else
				duration:SetEnabled(true)
			end
			durationvalue:SetValue(tarena.config.compduration)
			gamemodechangedstate = false
		end
	end

	local bidHolder = tarena.ui.CreateHolder(optionsHolder)
	bidHolder:Dock(LEFT)
	bidHolder:SetWide(frame:GetWide() / 2 - margin*1.5)
	bidHolder:DockMargin(margin, 0, 0, 0)

	local bidTitle = tarena.ui.CreateHolder(bidHolder)
	bidTitle:Dock(TOP)
	bidTitle:SetTall(tarena.ui.Scale(40))
	bidTitle:DockMargin(0, 0, 0, margin)
	bidTitle.Paint = function(s, w, h)
		if tarena.CheckGamemode() then
			draw.SimpleText(string.format(tarena.GetLanguage("menu_create_bid"), tarena.FormatCurrency(tarena.config.bidmin), tarena.FormatCurrency(tarena.config.bidmax)), "tarena22", 0, h / 2, Color(230, 230, 230), 0, 1)
		else
			draw.SimpleText(tarena.GetLanguage("menu_create_bid_inactive"), "tarena22", 0, h / 2, Color(230, 230, 230), 0, 1)
		end

		draw.RoundedBox(0, 0, h - 2, w, 2, design.secondarycolor)
	end

	local bid, bidvalue = 0, 0

	if tarena.CheckGamemode() and tarena.config.bidding then
		bid, bidvalue = tarena.ui.TextEntry(tarena.config.bidmin, "tarena22", Color(220, 220, 220), bidHolder)
		bid:Dock(TOP)
		bidvalue:SetNumeric(true)
	else
		local bidInactive = tarena.ui.CreateHolder(bidHolder)
		bidInactive:Dock(TOP)
		bidInactive:SetTall(tarena.ui.Scale(45))
		bidInactive.Paint = function(s, w, h)
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(255, 50, 50, 5))
			draw.SimpleText(tarena.GetLanguage("menu_create_bid_inactive"), "tarena22", margin, h / 2, Color(200, 50, 50), 0, 1)
		end
	end

	local createBtn = tarena.ui.CreateButton(tarena.GetLanguage("menu_create_bid_button"), "tarena24b", Color(230, 230, 230), frame.page)
	createBtn:Dock(FILL)
	createBtn:DockMargin(margin, margin, margin, margin)
	createBtn.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 30))
		if s:IsHovered() then
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 50))
		end
	end
	createBtn.DoClick = function()
		local ply = LocalPlayer()

		if not selectedarena then tarena.Notify(tarena.GetLanguage("error_select_arena")) return end
		if not selectedclass then tarena.Notify(tarena.GetLanguage("error_select_class")) return end
		if not ply:Alive() then tarena.Notify(tarena.GetLanguage("error_alive")) return end

		net.Start("tarena_createarena")
			net.WriteString(selectedarena)
			net.WriteString(selectedclass)
			net.WriteInt(durationvalue:GetValue(), 16)
			net.WriteInt(tarena.CheckGamemode() and tarena.config.bidding and bidvalue:GetValue() or 0, 32)
			net.WriteInt(selectedgamemode, 3)
		net.SendToServer()
	end

	frame.leaderboard = tarena.ui.CreateHolder(frame)
	frame.leaderboard:Dock(FILL)
	frame.leaderboard:Hide()

	local leaderboardHeader = tarena.ui.CreateHolder(frame.leaderboard)
	leaderboardHeader:Dock(TOP)
	leaderboardHeader:SetTall(tarena.ui.Scale(35))
	leaderboardHeader:DockMargin(margin, margin, margin, 0)
	leaderboardHeader.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
		draw.SimpleText(tarena.GetLanguage("menu_leaderboard"), "tarena22b", margin, h / 2, Color(230, 230, 230), 0, 1)
	end

	local winsTitle = tarena.ui.CreateHolder(frame.leaderboard)
	winsTitle:Dock(TOP)
	winsTitle:SetTall(tarena.ui.Scale(38))
	winsTitle:DockMargin(margin, margin, margin, 0)
	winsTitle.Paint = function(s, w, h)
		draw.SimpleText(tarena.GetLanguage("menu_leaderboard_wins_title"), "tarena22", 0, h / 2, Color(230, 230, 230), 0, 1)
		draw.RoundedBox(0, 0, h - 2, w, 2, design.secondarycolor)
	end

	local topwins = vgui.Create("DPanel", frame.leaderboard)
	topwins:Dock(TOP)
	topwins:DockMargin(0, margin, 0, 0)
	topwins:SetTall((tarena.ui.Scale(42) * 5) - tarena.ui.Scale(5))
	topwins.Paint = function() end

	local amt = #tarena.topstats.wins
	local add = 5 - amt
	for i=1,amt+add do
		local info = vgui.Create("DPanel", topwins)
		info:Dock(TOP)
		info:DockMargin(margin, 0, margin, tarena.ui.Scale(7))
		info:SetTall(tarena.ui.Scale(35))
		info.Paint = function(s, w, h)
			draw.RoundedBox(0, 0, 0, w, h, design.buttoncolor)
			draw.RoundedBox(0, 0, 0, w, 1, design.buttonhover)
			draw.RoundedBox(0, 0, h - 1, w, 1, design.buttonhover)
		end

		local num = vgui.Create("DPanel", info)
		num:Dock(LEFT)
		num:SetWide(tarena.ui.Scale(30))
		num.Paint = function(s, w, h)
			draw.RoundedBox(0, 0, 0, w, h, Color(100, 100, 100, 35))
			draw.SimpleText(i, "tarena20", w / 2, h / 2, i ~= 1 and Color(255, 255, 255) or Color(255, 255, 0), 1, 1)
		end

		if tarena.topstats.wins[i] then
			local name = vgui.Create("DPanel", info)
			name:Dock(LEFT)
			name:SetWide(tarena.ui.Scale(200))
			name.Paint = function(s, w, h)
				draw.SimpleText(tarena.topstats.wins[i].name, "tarena20", tarena.ui.Scale(10), h / 2, Color(255, 255, 255), 0, 1)
			end

			local wins = vgui.Create("DPanel", info)
			wins:Dock(RIGHT)
			wins:SetWide(tarena.ui.Scale(120))
			wins.Paint = function(s, w, h)
				draw.RoundedBox(0, 0, 0, w, h, Color(100, 100, 100, 10))
				draw.SimpleText(string.format(tarena.GetLanguage("menu_leaderboard_wins"), tarena.topstats.wins[i].wins), "tarena20", w / 2, h / 2, Color(255, 255, 255), 1, 1)
			end
		else
			local name = vgui.Create("DPanel", info)
			name:Dock(LEFT)
			name:SetWide(tarena.ui.Scale(200))
			name.Paint = function(s, w, h)
				draw.SimpleText(tarena.GetLanguage("menu_leaderboard_nodata"), "tarena20", tarena.ui.Scale(10), h / 2, Color(255, 255, 255), 0, 1)
			end
		end
	end

	local killsTitle = tarena.ui.CreateHolder(frame.leaderboard)
	killsTitle:Dock(TOP)
	killsTitle:SetTall(tarena.ui.Scale(38))
	killsTitle:DockMargin(margin, margin, margin, 0)
	killsTitle.Paint = function(s, w, h)
		draw.SimpleText(tarena.GetLanguage("menu_leaderboard_kills_title"), "tarena22", 0, h / 2, Color(230, 230, 230), 0, 1)
		draw.RoundedBox(0, 0, h - 2, w, 2, design.secondarycolor)
	end

	local topkills = vgui.Create("DPanel", frame.leaderboard)
	topkills:Dock(TOP)
	topkills:DockMargin(0, margin, 0, 0)
	topkills:SetTall((tarena.ui.Scale(42) * 5) - tarena.ui.Scale(5))
	topkills.Paint = function() end

	local amt = #tarena.topstats.kills
	local add = 5 - amt
	for i=1,amt+add do
		local info = vgui.Create("DPanel", topkills)
		info:Dock(TOP)
		info:DockMargin(margin, 0, margin, tarena.ui.Scale(7))
		info:SetTall(tarena.ui.Scale(35))
		info.Paint = function(s, w, h)
			draw.RoundedBox(0, 0, 0, w, h, design.buttoncolor)
			draw.RoundedBox(0, 0, 0, w, 1, design.buttonhover)
			draw.RoundedBox(0, 0, h - 1, w, 1, design.buttonhover)
		end

		local num = vgui.Create("DPanel", info)
		num:Dock(LEFT)
		num:SetWide(tarena.ui.Scale(30))
		num.Paint = function(s, w, h)
			draw.RoundedBox(0, 0, 0, w, h, Color(100, 100, 100, 35))
			draw.SimpleText(i, "tarena20", w / 2, h / 2, i ~= 1 and Color(255, 255, 255) or Color(255, 255, 0), 1, 1)
		end

		if tarena.topstats.kills[i] then
			local name = vgui.Create("DPanel", info)
			name:Dock(LEFT)
			name:SetWide(tarena.ui.Scale(200))
			name.Paint = function(s, w, h)
				draw.SimpleText(tarena.topstats.kills[i].name, "tarena20", tarena.ui.Scale(10), h / 2, Color(255, 255, 255), 0, 1)
			end

			local kills = vgui.Create("DPanel", info)
			kills:Dock(RIGHT)
			kills:SetWide(tarena.ui.Scale(120))
			kills.Paint = function(s, w, h)
				draw.RoundedBox(0, 0, 0, w, h, Color(100, 100, 100, 10))
				draw.SimpleText(string.format(tarena.GetLanguage("menu_leaderboard_kills"), tarena.topstats.kills[i].kills), "tarena20", w / 2, h / 2, Color(255, 255, 255), 1, 1)
			end
		else
			local name = vgui.Create("DPanel", info)
			name:Dock(LEFT)
			name:SetWide(tarena.ui.Scale(200))
			name.Paint = function(s, w, h)
				draw.SimpleText(tarena.GetLanguage("menu_leaderboard_nodata"), "tarena20", tarena.ui.Scale(10), h / 2, Color(255, 255, 255), 0, 1)
			end
		end
	end

	frame.settings = tarena.ui.CreateHolder(frame)
	frame.settings:Dock(FILL)
	frame.settings:Hide()

	local settingsHeader = tarena.ui.CreateHolder(frame.settings)
	settingsHeader:Dock(TOP)
	settingsHeader:SetTall(tarena.ui.Scale(35))
	settingsHeader:DockMargin(margin, margin, margin, 0)
	settingsHeader.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
		draw.SimpleText(tarena.GetLanguage("menu_settings"), "tarena22b", margin, h / 2, Color(230, 230, 230), 0, 1)
	end

	local generalTitle = tarena.ui.CreateHolder(frame.settings)
	generalTitle:Dock(TOP)
	generalTitle:SetTall(tarena.ui.Scale(38))
	generalTitle:DockMargin(margin, margin, margin, 0)
	generalTitle.Paint = function(s, w, h)
		draw.SimpleText(tarena.GetLanguage("menu_settings_general"), "tarena22", 0, h / 2, Color(230, 230, 230), 0, 1)
		draw.RoundedBox(0, 0, h - 2, w, 2, design.secondarycolor)
	end

	local disinvites, disinvites_val = tarena.ui.CreateCheckBox(tarena.GetLanguage("menu_settings_general_invites"), tarena.GetLanguage("menu_settings_general_invites_tip"), "tarena_invites", frame.settings)
	disinvites:Dock(TOP)
	disinvites:DockMargin(margin, margin, margin, 0)
	disinvites_val:SetChecked(tarena.playersettings.invites)
	disinvites_val.OnChange = function()
		tarena.playersettings.invites = disinvites_val:GetChecked()
		tarena.SaveData()
	end

	local dissound, dissound_val = tarena.ui.CreateCheckBox(tarena.GetLanguage("menu_settings_general_sound"), tarena.GetLanguage("menu_settings_general_sound_tip"), "tarena_invitesound", frame.settings)
	dissound:Dock(TOP)
	dissound:DockMargin(margin, margin, margin, 0)
	dissound_val:SetChecked(tarena.playersettings.sound)
	dissound_val.OnChange = function()
		tarena.playersettings.sound = dissound_val:GetChecked()
		tarena.SaveData()
	end

	local blockTitle = tarena.ui.CreateHolder(frame.settings)
	blockTitle:Dock(TOP)
	blockTitle:SetTall(tarena.ui.Scale(38))
	blockTitle:DockMargin(margin, margin, margin, 0)
	blockTitle.Paint = function(s, w, h)
		draw.SimpleText(tarena.GetLanguage("menu_settings_block"), "tarena22", 0, h / 2, Color(230, 230, 230), 0, 1)
		draw.RoundedBox(0, 0, h - 2, w, 2, design.secondarycolor)
	end

	local blockScroll = tarena.ui.ScrollPanel(frame.settings)
	blockScroll:Dock(FILL)
	blockScroll.Paint = function(s, w, h)
		draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0, 150))
	end

	for k, v in pairs(player.GetAll()) do
		local playerHolder = tarena.ui.CreateHolder(blockScroll)
		playerHolder:Dock(TOP)
		playerHolder:SetTall(tarena.ui.Scale(40))
		playerHolder:DockMargin(margin, margin, margin, 0)
		playerHolder.Paint = function(s, w, h)
			draw.RoundedBox(0, 0, 0, w, h, design.buttoncolor)

			if s:IsHovered() then
				draw.RoundedBox(0, 0, 0, w, h, design.buttonhover)
			end

			draw.SimpleText(IsValid(v) and v:Nick() or tarena.GetLanguage("disconnected"), "tarena20b", margin, h / 2, Color(255, 255, 255), 0, 1)
		end

		local blockBtn = tarena.ui.CreateButton("", "tarena20b", Color(255, 255, 255), playerHolder)
		blockBtn:Dock(RIGHT)
		blockBtn.invited = false
		blockBtn:SetWide(tarena.ui.Scale(100))
		local p = blockBtn.Paint
		local a = design.headercolor
		blockBtn.DoClick = function()
			local ply = LocalPlayer()

			if tarena.playersettings.blocked[v:SteamID64()] then
				tarena.playersettings.blocked[v:SteamID64()] = nil
				tarena.Notify(string.format(tarena.GetLanguage("menu_settings_block_unblock_notif"), (IsValid(v) and v:Nick() or tarena.GetLanguage("disconnected"))))
			else
				tarena.playersettings.blocked[v:SteamID64()] = true
				tarena.Notify(string.format(tarena.GetLanguage("menu_settings_block_block_notif"), (IsValid(v) and v:Nick() or tarena.GetLanguage("disconnected"))))
			end

			tarena.SaveData()
		end
		blockBtn.Paint = function(s, w, h)
			p(s, w, h)

			local ply = LocalPlayer()

			if tarena.playersettings.blocked[v:SteamID64()] then
				draw.RoundedBoxEx(tarena.config.design.roundcorners, 0, 0, w, h, Color(0, 245, 100, 15), false, true, false, true)
				draw.SimpleText(tarena.GetLanguage("menu_settings_block_unblock"), "tarena20b", w / 2, h / 2, Color(240, 240, 240), 1, 1)
			else
				draw.RoundedBoxEx(tarena.config.design.roundcorners, 0, 0, w, h, Color(255, 50, 50, 15), false, true, false, true)
				draw.SimpleText(tarena.GetLanguage("menu_settings_block_block"), "tarena20b", w / 2, h / 2, Color(240, 240, 240), 1, 1)
			end
		end
	end

	net.Receive("tarena_createarena", function()
		if frame:IsValid() then
			frame:Close()
			tarena.ui.OpenInviteMenu()
		end
	end)

	if initialPage then
		if initialPage == "settings" then
			frame.page:Hide()
			frame.leaderboard:Hide()
			frame.settings:Show()
			frame.activepage = "settings"
		elseif initialPage == "leaderboard" then
			frame.page:Hide()
			frame.settings:Hide()
			frame.leaderboard:Show()
			frame.activepage = "leaderboard"
		end
	end

	return frame
end

function tarena.ArenaListMenu()
	local design = tarena.config.design

	local frame = tarena.ui.CreateMenu(800, 600, tarena.GetLanguage("menu_header"))
	local margin = tarena.ui.Scale(10)
	local margin2 = tarena.ui.Scale(5)

	local holder = tarena.ui.CreateHolder(frame)
	holder:Dock(TOP)
	holder:SetTall(tarena.ui.Scale(110))
	holder:DockMargin(margin, margin, margin, 0)
	holder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
	end

	local avatarholder = tarena.ui.CreateHolder(holder)
	avatarholder:Dock(LEFT)
	avatarholder:DockMargin(margin2, margin2, margin2, margin2)
	avatarholder:SetWide(holder:GetTall() - margin)
	avatarholder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	local avatar = vgui.Create("AvatarImage", avatarholder)
	avatar:Dock(FILL)
	avatar:SetPlayer(LocalPlayer(), 64)
	avatar:DockMargin(margin2, margin2, margin2, margin2)

	local infoholder = tarena.ui.CreateHolder(holder)
	infoholder:Dock(FILL)
	infoholder:DockMargin(0, margin2, 0, margin2)
	infoholder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
		local size = tarena.ui.Scale(24)

		surface.SetFont("tarena20b")

		local txt = tarena.GetLanguage("menu_playerinfo_name")..": "
		local txtx, txty = surface.GetTextSize(txt)

		CreateQuickIcon(margin, margin, size, size, tarena.ui.icons.idcard)
		draw.SimpleText(txt, "tarena20b", size + 2*margin, margin, Color(255, 255, 255))
		draw.SimpleText(PlyNick(LocalPlayer()), "tarena20", size + 2*margin + txtx, margin, Color(230, 230, 230))

		local gap = tarena.ui.Scale(30)
		local txt = tarena.GetLanguage("menu_playerinfo_wins")..": "
		local txtx, txty = surface.GetTextSize(txt)

		CreateQuickIcon(margin, margin + gap, size, size, tarena.ui.icons.trophy)
		draw.SimpleText(txt, "tarena20b", size + 2*margin, margin + gap, Color(255, 255, 255))
		draw.SimpleText(tarena.playerdata and tarena.playerdata.wins or 0, "tarena20", size + 2*margin + txtx + 2, margin + gap, Color(230, 230, 230))

		local gap = tarena.ui.Scale(60)
		local txt = tarena.GetLanguage("menu_playerinfo_kills")..": "
		local txtx, txty = surface.GetTextSize(txt)

		CreateQuickIcon(margin, margin + gap, size, size, tarena.ui.icons.skull)
		draw.SimpleText(txt, "tarena20b", size + 2*margin, margin + gap, Color(255, 255, 255))
		draw.SimpleText(tarena.playerdata and tarena.playerdata.kills or 0, "tarena20", size + 2*margin + txtx + 2, margin + gap, Color(230, 230, 230))
	end

	local settingsholder = tarena.ui.CreateHolder(holder)
	settingsholder:Dock(RIGHT)
	settingsholder:DockMargin(margin2, margin2, margin2, margin2)
	settingsholder:SetWide(holder:GetTall() - margin)
	settingsholder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	local settingsBtn = tarena.ui.CreateButton("", "tarena16", Color(220, 220, 220), settingsholder)
	settingsBtn:Dock(FILL)
	settingsBtn:DockMargin(margin2, margin2, margin2, margin2)
	settingsBtn.oldpaint = settingsBtn.Paint
	settingsBtn.Paint = function(s, w, h)
		settingsBtn.oldpaint(s, w, h)
		local size = tarena.ui.Scale(s:GetTall() - margin*2)

		if s:IsHovered() then
			CreateQuickIcon(margin, margin, size, size, tarena.ui.icons.settings, Color(240, 240, 240))
		else
			CreateQuickIcon(margin, margin, size, size, tarena.ui.icons.settings, Color(220, 220, 220))
		end
	end

	local leaderboardholder = tarena.ui.CreateHolder(holder)
	leaderboardholder:Dock(RIGHT)
	leaderboardholder:DockMargin(margin2, margin2, 0, margin2)
	leaderboardholder:SetWide(holder:GetTall() - margin)
	leaderboardholder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	local leaderboardBtn = tarena.ui.CreateButton("", "tarena16", Color(220, 220, 220), leaderboardholder)
	leaderboardBtn:Dock(FILL)
	leaderboardBtn:DockMargin(margin2, margin2, margin2, margin2)
	leaderboardBtn.oldpaint = leaderboardBtn.Paint
	leaderboardBtn.Paint = function(s, w, h)
		leaderboardBtn.oldpaint(s, w, h)
		local size = tarena.ui.Scale(s:GetTall() - margin*2)

		if s:IsHovered() then
			CreateQuickIcon(margin, margin, size, size, tarena.ui.icons.leaderboard, Color(240, 240, 240))
		else
			CreateQuickIcon(margin, margin, size, size, tarena.ui.icons.leaderboard, Color(220, 220, 220))
		end
	end

	settingsBtn.DoClick = function()
		frame:Close()
		tarena.MainMenu("settings")
	end

	leaderboardBtn.DoClick = function()
		frame:Close()
		tarena.MainMenu("leaderboard")
	end

	local contentHolder = tarena.ui.CreateHolder(frame)
	contentHolder:Dock(FILL)
	contentHolder:DockMargin(margin, margin, margin, margin)

	local leftPanel = tarena.ui.CreateHolder(contentHolder)
	leftPanel:Dock(LEFT)
	leftPanel:SetWide((frame:GetWide() - margin*4) / 2)
	leftPanel:DockMargin(0, 0, margin, 0)

	local rightPanel = tarena.ui.CreateHolder(contentHolder)
	rightPanel:Dock(RIGHT)
	rightPanel:SetWide((frame:GetWide() - margin*4) / 2)
	rightPanel:DockMargin(margin, 0, 0, 0)

	local waitingHeader = tarena.ui.CreateHolder(leftPanel)
	waitingHeader:Dock(TOP)
	waitingHeader:SetTall(tarena.ui.Scale(40))
	waitingHeader:DockMargin(0, 0, 0, margin)
	waitingHeader.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
		draw.SimpleText("Waiting for Players", "tarena22b", margin, h / 2, Color(230, 230, 230), 0, 1)
	end

	local waitingScroll = tarena.ui.ScrollPanel(leftPanel)
	waitingScroll:Dock(FILL)
	waitingScroll.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	local activeHeader = tarena.ui.CreateHolder(rightPanel)
	activeHeader:Dock(TOP)
	activeHeader:SetTall(tarena.ui.Scale(40))
	activeHeader:DockMargin(0, 0, 0, margin)
	activeHeader.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
		draw.SimpleText("Active Arenas", "tarena22b", margin, h / 2, Color(230, 230, 230), 0, 1)
	end

	local activeScroll = tarena.ui.ScrollPanel(rightPanel)
	activeScroll:Dock(FILL)
	activeScroll.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.primarycolor)
	end

	local waitingArenas = {}
	local activeArenas = {}

	for arenaName, arenaData in pairs(tarena.activearenas) do

		if not arenaData then continue end

		local isActive = false

		for _, player in pairs(player.GetAll()) do
			if player:GetNWString("tarena_arena", "") == arenaName then
				local startTime = player:GetNWInt("tarena_start", 0)
				if startTime > 0 then
					isActive = true
					break
				end
			end
		end

		if isActive then
			table.insert(activeArenas, {name = arenaName, data = arenaData})
		else
			table.insert(waitingArenas, {name = arenaName, data = arenaData})
		end
	end

	if #waitingArenas > 0 then
		for _, arena in ipairs(waitingArenas) do
			local arenaPanel = tarena.ui.CreateHolder(waitingScroll)
			arenaPanel:Dock(TOP)
			arenaPanel:DockMargin(margin, margin, margin, 0)
			arenaPanel:SetTall(tarena.ui.Scale(60))
			arenaPanel.Paint = function(s, w, h)
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)

				local formName = arena.name
				if mapAuthors[arena.name] then
					formName = mapAuthors[arena.name].map
				end
				draw.SimpleText(formName, "tarena22b", margin, margin, Color(255, 255, 255))

				local playerCount = 0
				for _, player in pairs(player.GetAll()) do
					if player:GetNWString("tarena_arena", "") == arena.name then
						playerCount = playerCount + 1
					end
				end

				draw.SimpleText("Players: " .. playerCount, "tarena18", margin, h - margin - tarena.ui.Scale(18), Color(200, 200, 200))
			end

			local joinBtn = tarena.ui.CreateButton("Join Arena", "tarena20b", Color(255, 255, 255), arenaPanel)
			joinBtn:Dock(RIGHT)
			joinBtn:DockMargin(0, margin, margin, margin)
			joinBtn:SetWide(tarena.ui.Scale(100))
			joinBtn.Paint = function(s, w, h)
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 30))
				if s:IsHovered() then
					draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 50))
				end
			end
			joinBtn.DoClick = function()
				net.Start("tarena_inviteresponse")
					net.WriteString(arena.name)
				net.SendToServer()

				frame:Close()
			end
		end
	else
		local emptyPanel = tarena.ui.CreateHolder(waitingScroll)
		emptyPanel:Dock(TOP)
		emptyPanel:DockMargin(margin, margin, margin, 0)
		emptyPanel:SetTall(tarena.ui.Scale(60))
		emptyPanel.Paint = function(s, w, h)
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)
			draw.SimpleText("No waiting arenas", "tarena20b", w/2, h/2, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	if #activeArenas > 0 then
		for _, arena in ipairs(activeArenas) do
			local arenaPanel = tarena.ui.CreateHolder(activeScroll)
			arenaPanel:Dock(TOP)
			arenaPanel:DockMargin(margin, margin, margin, 0)
			arenaPanel:SetTall(tarena.ui.Scale(60))
			arenaPanel.Paint = function(s, w, h)
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)

				draw.SimpleText(arena.name, "tarena22b", margin, margin, Color(255, 255, 255))

				local playerCount = 0
				local timeRemaining = 0

				for _, player in pairs(player.GetAll()) do
					if player:GetNWString("tarena_arena", "") == arena.name then
						playerCount = playerCount + 1

						local startTime = player:GetNWInt("tarena_start", 0)
						local duration = player:GetNWInt("tarena_duration", 0)
						if startTime > 0 and duration > 0 then
							timeRemaining = math.max(0, startTime + duration - CurTime())
						end
					end
				end

				draw.SimpleText("Players: " .. playerCount, "tarena18", margin, h - margin - tarena.ui.Scale(18), Color(200, 200, 200))

				if timeRemaining > 0 then
					draw.SimpleText("Time: " .. math.floor(timeRemaining) .. "s", "tarena18", w - margin - tarena.ui.Scale(100), h - margin - tarena.ui.Scale(18), Color(200, 200, 200), TEXT_ALIGN_RIGHT)
				end
			end

		end
	else
		local emptyPanel = tarena.ui.CreateHolder(activeScroll)
		emptyPanel:Dock(TOP)
		emptyPanel:DockMargin(margin, margin, margin, 0)
		emptyPanel:SetTall(tarena.ui.Scale(60))
		emptyPanel.Paint = function(s, w, h)
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)
			draw.SimpleText("No active arenas", "tarena20b", w/2, h/2, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	local createArenaBtn = tarena.ui.CreateButton("Create New Arena", "tarena24b", Color(255, 255, 255), frame)
	createArenaBtn:Dock(BOTTOM)
	createArenaBtn:SetTall(tarena.ui.Scale(60))
	createArenaBtn:DockMargin(margin, margin, margin, margin)
	createArenaBtn.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 50))
		if s:IsHovered() then
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(design.headercolor.r, design.headercolor.g, design.headercolor.b, 70))
		end
	end
	createArenaBtn.DoClick = function()
		frame:Close()
		tarena.MainMenu()
	end

	return frame
end

net.Receive("tarena_openmenu", function()
	local id = net.ReadInt(3)

	if id == 2 then
		tarena.AdminMenu()
	else
		tarena.ArenaListMenu()
	end
end)

net.Receive("tarena_sendinvite", function()
    local arena = net.ReadString()
    local info = net.ReadTable()
    local sender = info.creator

    if not IsValid(sender) then return end
    if tarena.playersettings and tarena.playersettings.blocked[sender:SteamID64()] then return end
    if tarena.playersettings and tarena.playersettings.invites == false then return end

    local design = tarena.config.design

    local w, h = tarena.ui.Scale(400), (info.bid > 0 and tarena.ui.Scale(150) or tarena.ui.Scale(130))
    local margin = tarena.ui.Scale(10)

    local frame = vgui.Create("EditablePanel")
    frame:SetSize(w, h)
    frame:SetPos((ScrW() / 2) - (w / 2), ScrH())
    frame:MoveTo((ScrW() / 2) - (w / 2), ScrH() - h - tarena.ui.Scale(10), 0.1, 0, 1, function()
        if tarena.playersettings and tarena.playersettings.sound == false then return end
        surface.PlaySound("buttons/button9.wav")
    end)
    frame.Paint = function(s, w, h)
        if design.bgblur then
            surface.BlurPanel(s, 5)
        end
        draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.bgcolor)
    end
    frame.Close = function(s)

        s:MoveTo((ScrW() / 2) - (w / 2), ScrH(), 0.1, 0, 1)
    end

    local steamid64 = sender:SteamID64()
    local waittime = tarena.config.waittime or 30

    timer.Create(steamid64.."_tarena_invtimer", waittime, 0, function()
        if frame:IsValid() then
            frame:Close()
        end
        timer.Remove(steamid64.."_tarena_invtimer")

        if tarena.currentArenaInvite and tarena.currentArenaInvite.name == arena then
            tarena.currentArenaInvite = nil
        end
    end)

    local header = vgui.Create("DPanel", frame)
    header:Dock(TOP)
    header:SetTall(tarena.ui.Scale(25))
    header.Paint = function(s, w, h)
        draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.headercolor, true, true, false, false)
    end

    local title = tarena.ui.CreateHolder(header)
    title:Dock(LEFT)
    title:SetWide(tarena.ui.Scale(300))
    title:DockMargin(tarena.ui.Scale(10), tarena.ui.Scale(2), 0, 0)
    title.Paint = function(s, w, h)
        local timeLeftStr = tarena.GetLanguage("expired")
        if timer.Exists(steamid64.."_tarena_invtimer") then
            local tLeft = math.Round(timer.TimeLeft(steamid64.."_tarena_invtimer") or 0)
            if tLeft > 1 then
                timeLeftStr = tostring(tLeft)
            end
        end
        draw.SimpleText(
          tarena.GetLanguage("invite_header").." - "..timeLeftStr.." | (!joinarena)",
          "tarena20b", 0, h / 2, Color(255, 255, 255),
          TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER
        )
    end

    frame.close = vgui.Create("DButton", header)
    frame.close:Dock(RIGHT)
    frame.close:SetText("X")
    frame.close:SetWide(header:GetTall())
    frame.close:SetTextColor(Color(255, 255, 255))
    frame.close:SetFont("tarena24b")
    frame.close.DoClick = function()
        frame:Close()

        if tarena.currentArenaInvite and tarena.currentArenaInvite.name == arena then
            tarena.currentArenaInvite = nil
        end
    end
    frame.close.Paint = function(s, w, h)
        if s:IsHovered() then
            draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.closehover, false, true, false, false)
            s:SetTextColor(Color(255, 255, 255))
        else
            s:SetTextColor(Color(230, 230, 230))
        end
    end

    local holder = tarena.ui.CreateHolder(frame)
    holder:Dock(LEFT)
    holder:SetWide(tarena.ui.Scale(280))
	local formName = arena
				if mapAuthors[arena] then
					formName = mapAuthors[arena].map
				end
    holder.Paint = function(s, w, h)
        draw.SimpleText(formName, "tarena24b", margin, margin, Color(240, 240, 240))

        surface.SetFont("tarena20b")
        local gap = 1

        local txt = tarena.GetLanguage("invite_from")..": "
        local txtx, txty = surface.GetTextSize(txt)
        draw.SimpleText(txt, "tarena20b", margin, tarena.ui.Scale(35), Color(220, 220, 220))
        draw.SimpleText(
          IsValid(sender) and sender:Nick() or tarena.GetLanguage("disconnected"),
          "tarena20", margin + txtx + gap, tarena.ui.Scale(35), Color(190, 190, 190)
        )

        local txt2 = tarena.GetLanguage("invite_class")..": "
        local txtx2, txty2 = surface.GetTextSize(txt2)
        draw.SimpleText(txt2, "tarena20b", margin, tarena.ui.Scale(55), Color(220, 220, 220))
        draw.SimpleText(info.class, "tarena20", margin + txtx2 + gap, tarena.ui.Scale(55), Color(190, 190, 190))

        local txt3 = tarena.GetLanguage("invite_duration")..": "
        local txtx3, txty3 = surface.GetTextSize(txt3)
        draw.SimpleText(txt3, "tarena20b", margin, tarena.ui.Scale(75), Color(220, 220, 220))
        draw.SimpleText(info.duration, "tarena20", margin + txtx3 + gap, tarena.ui.Scale(75), Color(190, 190, 190))

        if info.bid > 0 then
            local txt4 = tarena.GetLanguage("invite_bid")..": "
            local txtx4, txty4 = surface.GetTextSize(txt4)
            draw.SimpleText(txt4, "tarena20b", margin, tarena.ui.Scale(95), Color(220, 220, 220))
            draw.SimpleText(tarena.FormatCurrency(info.bid), "tarena20", margin + txtx4 + gap, tarena.ui.Scale(95), Color(190, 190, 190))
        end
    end

    local holder2 = tarena.ui.CreateHolder(frame)
    holder2:Dock(LEFT)
    holder2:SetWide(tarena.ui.Scale(120))

    local btn = tarena.ui.CreateButton(tarena.GetLanguage("invite_accept"), "tarena20b", Color(255, 255, 255), holder2)
    btn:Dock(TOP)
    btn:SetTall(info.bid > 0 and tarena.ui.Scale(90) or tarena.ui.Scale(70))
    btn:DockMargin(tarena.ui.Scale(10), tarena.ui.Scale(17), tarena.ui.Scale(15), 0)
    btn.Paint = function(s, w, h)
        local a = design.headercolor
        draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(a.r, a.g, a.b, 50))

        if s:IsHovered() then
            draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(a.r, a.g, a.b, 50))
        end
    end
    btn.DoClick = function()
        net.Start("tarena_inviteresponse")
            net.WriteString(arena)
        net.SendToServer()

        frame:Close()

        if tarena.currentArenaInvite and tarena.currentArenaInvite.name == arena then
            tarena.currentArenaInvite = nil
        end
    end

    tarena.currentArenaInvite = {
        name   = arena,
        expire = CurTime() + waittime,
        frame  = frame,
        timer  = steamid64.."_tarena_invtimer"
    }
end)

net.Receive("tarena_closeinvite", function()
    local arena = net.ReadString()
    if tarena.currentArenaInvite and tarena.currentArenaInvite.name == arena then
        if IsValid(tarena.currentArenaInvite.frame) then
            tarena.currentArenaInvite.frame:Remove()
        end
        if tarena.currentArenaInvite.timer and timer.Exists(tarena.currentArenaInvite.timer) then
            timer.Remove(tarena.currentArenaInvite.timer)
        end
        tarena.currentArenaInvite = nil
    end
end)

hook.Add("OnPlayerChat", "tarena_joinarenachathook", function(ply, text)
    if ply ~= LocalPlayer() then return end
    local lowerText = string.lower(text)

    if lowerText == "!joinarena" then
        if tarena.currentArenaInvite and tarena.currentArenaInvite.name then

            local invite = tarena.currentArenaInvite
            if CurTime() < (invite.expire or 0) then
                net.Start("tarena_inviteresponse")
                    net.WriteString(invite.name)
                net.SendToServer()

                if invite.frame and IsValid(invite.frame) then
                    invite.frame:Close()
                end

                tarena.currentArenaInvite = nil
            end
        end

        return true
    end
end)

hook.Add("HUDPaint", "tarena_hudpaint", function()
	local ply = LocalPlayer()

	local timeleft = ply:GetNWInt("tarena_wait", 0)
	local duration = ply:GetNWInt("tarena_duration", 0)
	local start = ply:GetNWInt("tarena_start", 0)
	local kills = ply:GetNWInt("tarena_kills", 0)
	local deaths = ply:GetNWInt("tarena_deaths", 0)
	local arena = ply:GetNWString("tarena_arena", "")

	local arenaStage = "Waiting for players"
	if arena and arena ~= "" and tarena.activearenas[arena] then
		if start > 0 and duration > 0 then
			local timeLeft = start + duration - CurTime()
			if timeLeft <= 5 then
				arenaStage = "Finishing"
			else
				arenaStage = "In progress"
			end
		end
	end

	if timeleft > CurTime() then
		local ss = ScrH() / 1080
		local txt = math.Round(timeleft - CurTime())

		surface.SetFont("tarena100b")
		local wi, he = surface.GetTextSize(txt)
		local px, py, margin = 10 * ss, 5 * ss, 100 * ss

		local boxX = (ScrW() / 2) - (wi / 2) - (px * 2.5)
		local boxY = he + margin - py
		local boxW = wi + (5*px)
		local boxH = he + (2*py)

		draw.RoundedBox(5 * ss, boxX, boxY, boxW, boxH, Color(0, 0, 0, 200))

		local textY = boxY + (boxH/2)
		draw.SimpleText(txt, "tarena100b", ScrW() / 2, textY, Color(0, 255, 50), 1, 1)

		local mapName = "Custom Arena"
		local mapAuthor = "Unknown"

		if arena and arena ~= "" then
			local lowerArena = string.lower(arena)
			for key, info in pairs(mapAuthors) do
				if string.find(lowerArena, key) then
					mapName = info.map
					mapAuthor = info.author
					break
				end
			end

			if mapName == "Custom Arena" then
				mapName = arena
			end
		end

		local mapInfo = "Map: " .. mapName .. " | By: " .. mapAuthor

		surface.SetFont("tarena24b")
		local mapWi, mapHe = surface.GetTextSize(mapInfo)

		draw.RoundedBox(5 * ss, (ScrW() / 2) - (mapWi / 2) - px, he + margin + he + 10 * ss, mapWi + (2*px), mapHe + (2*py), Color(0, 0, 0, 200))
		draw.SimpleText(mapInfo, "tarena24b", ScrW() / 2, he + margin + he + 10 * ss + py + mapHe/2, Color(255, 255, 255), 1, 1)

		surface.SetFont("tarena24b")
		local stageWi, stageHe = surface.GetTextSize(arenaStage)

		draw.RoundedBox(5 * ss, (ScrW() / 2) - (stageWi / 2) - px, he + margin + he + 10 * ss + mapHe + (2*py) + 5 * ss, stageWi + (2*px), stageHe + (2*py), Color(0, 0, 0, 200))
		draw.SimpleText(arenaStage, "tarena24b", ScrW() / 2, he + margin + he + 10 * ss + mapHe + (2*py) + 5 * ss + py + stageHe/2, Color(255, 200, 0), 1, 1)
	end

	if start > 0 and duration > 0 and (arena and arena != "" and tarena.activearenas[arena]) then

		local margin = tarena.ui.Scale(10)
		local spacing = tarena.ui.Scale(5)
		local ss = ScrH() / 1080
		local boxRadius = 5 * ss
		local boxAlpha = 240
		local boxColor = Color(0, 0, 0, boxAlpha)
		local textColor = Color(255, 255, 255)
		local accentColor = Color(0, 255, 50)
		local warningColor = Color(255, 200, 0)
		local px, py = 10 * ss, 5 * ss

		local timer = start + duration - CurTime()
		local timerTxt = string.format(tarena.GetLanguage("inarena_seconds"), math.Round(timer))

		surface.SetFont("tarena30b")
		local timerWi, timerHe = surface.GetTextSize(timerTxt)
		local timerBoxH = timerHe + (2*py)

		local statsTxt = string.format("Kills: %d | Deaths: %d", kills, deaths)
		surface.SetFont("tarena24b")
		local statsWi, statsHe = surface.GetTextSize(statsTxt)
		local statsBoxH = statsHe + (2*py)

		surface.SetFont("tarena22b")
		local stageWi, stageHe = surface.GetTextSize(arenaStage)
		local stageBoxH = stageHe + (2*py)

		local timerBoxY = ScrH() - timerBoxH - margin
		local timerBoxW = timerWi + (2*px)
		local timerBoxX = (ScrW() / 2) - (timerBoxW / 2)

		local statsBoxY = timerBoxY - statsBoxH - spacing
		local statsBoxW = statsWi + (2*px)
		local statsBoxX = (ScrW() / 2) - (statsBoxW / 2)

		local stageBoxY = statsBoxY - stageBoxH - spacing
		local stageBoxW = stageWi + (2*px)
		local stageBoxX = (ScrW() / 2) - (stageBoxW / 2)

		draw.RoundedBox(boxRadius, stageBoxX, stageBoxY, stageBoxW, stageBoxH, boxColor)
		draw.SimpleText(arenaStage, "tarena22b", ScrW() / 2, stageBoxY + (stageBoxH/2),
			arenaStage == "Finishing" and warningColor or textColor, 1, 1)

		draw.RoundedBox(boxRadius, statsBoxX, statsBoxY, statsBoxW, statsBoxH, boxColor)
		draw.SimpleText(statsTxt, "tarena24b", ScrW() / 2, statsBoxY + (statsBoxH/2), textColor, 1, 1)

		draw.RoundedBox(boxRadius, timerBoxX, timerBoxY, timerBoxW, timerBoxH, boxColor)
		draw.SimpleText(timerTxt, "tarena30b", ScrW() / 2, timerBoxY + (timerBoxH/2),
			timer <= 30 and warningColor or textColor, 1, 1)

		if timer <= 5 then
			if timer < 0 then timer = 0 end

			surface.SetFont("tarena100b")
			local countdownWi, countdownHe = surface.GetTextSize(tostring(math.Round(timer)))
			local countdownBoxY = (ScrH() / 2) - (countdownHe / 2) - py
			local countdownBoxW = countdownWi + (4*px)
			local countdownBoxH = countdownHe + (2*py)
			local countdownBoxX = (ScrW() / 2) - (countdownBoxW / 2)

			draw.RoundedBox(boxRadius, countdownBoxX, countdownBoxY, countdownBoxW, countdownBoxH,
				Color(0, 0, 0, 150))
			draw.SimpleText(tostring(math.Round(timer)), "tarena100b", ScrW() / 2,
				countdownBoxY + (countdownBoxH/2), accentColor, 1, 1)
		end
	end

	if arena and arena ~= "" and tarena.activearenas[arena] then

		local arenaPlayers = {}
		for _, p in ipairs(player.GetAll()) do
			if p:GetNWString("tarena_arena", "") == arena then
				table.insert(arenaPlayers, {
					player = p,
					kills = p:GetNWInt("tarena_kills", 0),
					deaths = p:GetNWInt("tarena_deaths", 0)
				})
			end
		end

		table.sort(arenaPlayers, function(a, b)
			if a.kills == b.kills then

				return a.deaths < b.deaths
			end
			return a.kills > b.kills
		end)

		local margin = tarena.ui.Scale(10)
		local padding = tarena.ui.Scale(5)
		local avatarSize = tarena.ui.Scale(32)
		local rowHeight = avatarSize + (padding * 2)
		local listWidth = tarena.ui.Scale(300)
		local headerHeight = tarena.ui.Scale(30)

		local listHeight = headerHeight + (rowHeight * #arenaPlayers) + margin

		local ss2 = ScrH() / 1080
		local boxX = margin
		local boxY = margin
		local boxRadius = 5 * ss2
		local boxAlpha = 240
		local boxColor = Color(0, 0, 0, boxAlpha)

		draw.RoundedBox(boxRadius, boxX, boxY, listWidth, listHeight, boxColor)

		draw.RoundedBoxEx(boxRadius, boxX, boxY, listWidth, headerHeight, Color(0, 0, 0, 250), true, true, false, false)

		surface.SetFont("tarena22b")
		local headerText = "Arena Players (" .. #arenaPlayers .. ")"
		local headerW, headerH = surface.GetTextSize(headerText)
		draw.SimpleText(headerText, "tarena22b", boxX + listWidth/2, boxY + headerHeight/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		local currentY = boxY + headerHeight

		for i, data in ipairs(arenaPlayers) do
			local p = data.player

			if IsValid(p) then

				local rowColor = i % 2 == 0 and Color(255, 255, 255, 5) or Color(0, 0, 0, 0)
				draw.RoundedBox(0, boxX, currentY, listWidth, rowHeight, rowColor)

				if p == LocalPlayer() then
					draw.RoundedBox(0, boxX, currentY, listWidth, rowHeight, Color(0, 255, 50, 15))
				end

				local rankX = boxX + padding
				local rankSize = tarena.ui.Scale(20)

				local rankColor = Color(255, 255, 255)
				if i == 1 then
					rankColor = Color(255, 215, 0)
				elseif i == 2 then
					rankColor = Color(192, 192, 192)
				elseif i == 3 then
					rankColor = Color(205, 127, 50)
				end

				draw.SimpleText("#" .. i, "tarena20b", rankX + rankSize/2, currentY + rowHeight/2, rankColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

				local avatarX = rankX + rankSize + padding
				local avatarY = currentY + padding

				draw.RoundedBox(4, avatarX - 1, avatarY - 1, avatarSize + 2, avatarSize + 2, Color(100, 100, 100, 100))

				tarena.avatarCache = tarena.avatarCache or {}
				local steamid = p:SteamID64()

				if not tarena.avatarCache[steamid] or not IsValid(tarena.avatarCache[steamid]) then
					local avatar = vgui.Create("AvatarImage")
					avatar:SetSize(avatarSize, avatarSize)
					avatar:SetPlayer(p, 32)
					avatar:SetPaintedManually(true)
					tarena.avatarCache[steamid] = avatar
				end

				if IsValid(tarena.avatarCache[steamid]) then
					tarena.avatarCache[steamid]:SetPos(avatarX, avatarY)
					tarena.avatarCache[steamid]:PaintManual()
				end

				local nameX = avatarX + avatarSize + padding
				local nameY = currentY + padding
				local maxNameWidth = listWidth - (nameX - boxX) - tarena.ui.Scale(80) - padding

				surface.SetFont("tarena18b")
				local name = p:Nick()
				local nameW, nameH = surface.GetTextSize(name)

				if nameW > maxNameWidth then
					while nameW > maxNameWidth and string.len(name) > 1 do
						name = string.sub(name, 1, -2)
						nameW, nameH = surface.GetTextSize(name .. "...")
					end
					name = name .. "..."
				end

				draw.SimpleText(name, "tarena18b", nameX, nameY, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

				local kdX = nameX
				local kdY = nameY + nameH + 2

				local killsText = "K: " .. data.kills
				local deathsText = " D: " .. data.deaths

				surface.SetFont("tarena16")
				local killsW, killsH = surface.GetTextSize(killsText)

				draw.SimpleText(killsText, "tarena16", kdX, kdY, Color(0, 255, 0), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				draw.SimpleText(deathsText, "tarena16", kdX + killsW, kdY, Color(255, 100, 100), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

				local ratio = data.deaths > 0 and math.Round(data.kills / data.deaths, 2) or data.kills
				local ratioText = "(" .. ratio .. ")"
				local ratioColor = ratio >= 1 and Color(0, 255, 50) or Color(255, 200, 0)

				draw.SimpleText(ratioText, "tarena16", boxX + listWidth - padding, currentY + rowHeight/2, ratioColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

				currentY = currentY + rowHeight
			end
		end

		draw.RoundedBoxEx(boxRadius, boxX, boxY + listHeight - 2, listWidth, 2, Color(0, 255, 50, 100), false, false, true, true)
	end

local partyPanel = LocalPlayer().partyTeamDisplay
if IsValid(partyPanel) then
    if arena and arena ~= "" then
        partyPanel:SetAlpha(0)
        if IsValid(partyPanel.toggleButton) then
            partyPanel.toggleButton:SetAlpha(0)
        end
    else
        partyPanel:SetAlpha(255)
        if IsValid(partyPanel.toggleButton) then
            partyPanel.toggleButton:SetAlpha(255)
        end
    end
end
end)

hook.Add("tArenaPlayerRemoved", "tarena_cleanup_avatars", function()
	tarena.avatarCache = {}
end)

hook.Add("PlayerDisconnected", "tarena_cleanup_avatar", function(ply)
	if tarena.avatarCache and tarena.avatarCache[ply:SteamID64()] then
		if IsValid(tarena.avatarCache[ply:SteamID64()]) then
			tarena.avatarCache[ply:SteamID64()]:Remove()
		end
		tarena.avatarCache[ply:SteamID64()] = nil
	end
end)

hook.Add("XeninInventory.CanUseInventory", "xenin_stopinventory", function(ply)
	if tarena.activearenas[ply:GetNWString("tarena_arena", "")] then
		return false
	end
end)

net.Receive("tarena_savesettings", function()
	local info = net.ReadTable()

	for k, v in pairs(info) do
		tarena.config[k] = v
	end
end)

net.Receive("tarena_sendtopdata", function()
	tarena.topstats = net.ReadTable()
end)

net.Receive("tarena_updateplayers", function()
	tarena.activearenas = net.ReadTable()
end)

net.Receive("tarena_sendplayerdata", function()
	tarena.playerdata = net.ReadTable()
end)

net.Receive("tarena_savearena", function()
	tarena.config.arenas = net.ReadTable()
end)

function tarena.ui.OpenWeaponMenu()
    local design = tarena.config.design

    local frame, header = tarena.ui.CreateMenu(800, 600, tarena.GetLanguage("weapon_header"))
    local margin = tarena.ui.Scale(10)

    local categoryPanel = vgui.Create("DPanel", frame)
    categoryPanel:Dock(LEFT)
    categoryPanel:SetWide(200)
    categoryPanel.Paint = function(s, w, h)
        draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.bgcolor)
    end

    local categoryList = vgui.Create("DScrollPanel", categoryPanel)
    categoryList:Dock(FILL)
    categoryList:DockMargin(margin, margin, margin, margin)

    local weaponPanel = vgui.Create("DPanel", frame)
    weaponPanel:Dock(FILL)
    weaponPanel:DockMargin(margin, margin, margin, margin)
    weaponPanel.Paint = function(s, w, h)
        draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.bgcolor)
    end

    local weaponList = vgui.Create("DScrollPanel", weaponPanel)
    weaponList:Dock(FILL)
    weaponList:DockMargin(margin, margin, margin, margin)

    local searchBar = vgui.Create("DTextEntry", header)
    searchBar:Dock(RIGHT)
    searchBar:SetWide(200)
    searchBar:SetPlaceholderText("Search weapons...")
    searchBar:DockMargin(margin, margin, margin, margin)

    local weaponCategories = {}
    for _, weapon in pairs(tarena.config.weapons) do
        local category = weapon.category or "Other"
        if not weaponCategories[category] then
            weaponCategories[category] = {}
        end
        table.insert(weaponCategories[category], weapon)
    end

    local selectedCategory = nil
    for category, weapons in pairs(weaponCategories) do
        local button = vgui.Create("DButton", categoryList)
        button:Dock(TOP)
        button:SetTall(40)
        button:DockMargin(0, 0, 0, margin)
        button:SetText(category)
        button.DoClick = function()
            selectedCategory = category

            weaponList:Clear()
            for _, weapon in pairs(weapons) do
                local weaponButton = vgui.Create("DButton", weaponList)
                weaponButton:Dock(TOP)
                weaponButton:SetTall(50)
                weaponButton:DockMargin(0, 0, 0, margin)
                weaponButton:SetText(weapon.name)
                weaponButton.DoClick = function()
                    net.Start("tarena_selectweapon")
                    net.WriteString(weapon.class)
                    net.SendToServer()
                    frame:Close()
                end
            end
        end
    end

    searchBar.OnChange = function()
        local searchText = searchBar:GetText():lower()
        weaponList:Clear()

        if selectedCategory then
            for _, weapon in pairs(weaponCategories[selectedCategory]) do
                if weapon.name:lower():find(searchText) then
                    local weaponButton = vgui.Create("DButton", weaponList)
                    weaponButton:Dock(TOP)
                    weaponButton:SetTall(50)
                    weaponButton:DockMargin(0, 0, 0, margin)
                    weaponButton:SetText(weapon.name)
                    weaponButton.DoClick = function()
                        net.Start("tarena_selectweapon")
                        net.WriteString(weapon.class)
                        net.SendToServer()
                        frame:Close()
                    end
                end
            end
        end
    end

    local firstCategory = next(weaponCategories)
    if firstCategory then
        for _, button in pairs(categoryList:GetChildren()) do
            if button:GetText() == firstCategory then
                button:DoClick()
                break
            end
        end
    end
end

function tarena.ui.OpenArenaMenu()
    local design = tarena.config.design

    local frame, header = tarena.ui.CreateMenu(800, 600, tarena.GetLanguage("arena_header"))
    local margin = tarena.ui.Scale(10)

    local arenaList = vgui.Create("DScrollPanel", frame)
    arenaList:Dock(FILL)
    arenaList:DockMargin(margin, margin, margin, margin)

    local searchBar = vgui.Create("DTextEntry", header)
    searchBar:Dock(RIGHT)
    searchBar:SetWide(200)
    searchBar:SetPlaceholderText("Search arenas...")
    searchBar:DockMargin(margin, margin, margin, margin)

    local function UpdateArenaList(searchText)
        arenaList:Clear()
        searchText = searchText and searchText:lower() or ""

        for arenaName, arenaData in pairs(tarena.clientDynamicArenas) do
            if arenaName:lower():find(searchText) then
                local button = vgui.Create("DButton", arenaList)
                button:Dock(TOP)
                button:SetTall(60)
                button:DockMargin(0, 0, 0, margin)
                button:SetText(arenaName)
                button.DoClick = function()
                    tarena:RequestArenaPreview(arenaName)
                end
            end
        end

        for arenaName, arenaData in pairs(tarena.config.arenas) do
            if arenaName:lower():find(searchText) then
                local button = vgui.Create("DButton", arenaList)
                button:Dock(TOP)
                button:SetTall(60)
                button:DockMargin(0, 0, 0, margin)
                button:SetText(arenaName)
                button.DoClick = function()
                    net.Start("tarena_selectarena")
                    net.WriteString(arenaName)
                    net.SendToServer()
                    frame:Close()
                end
            end
        end
    end

    UpdateArenaList()

    searchBar.OnChange = function()
        UpdateArenaList(searchBar:GetText())
    end
end


