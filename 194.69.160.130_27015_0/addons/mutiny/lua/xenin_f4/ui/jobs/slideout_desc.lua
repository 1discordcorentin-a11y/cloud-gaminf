-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/jobs/slideout_desc.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local S = MutinyUI.M

local PANEL = {}

F4Menu:CreateFont("F4Menu.Jobs.Slideout.Desc", 15)

function PANEL:Init()
	self:DockMargin(S(24), S(16), S(16), S(24))
end

function PANEL:SetContent(content, html)
	self.Content = self:Add(html and "DHTML" or "DLabel")

	if html then

		content = [[
			<header>
				<link href="https://fonts.googleapis.com/css?family=Montserrat&display=swap" rel="stylesheet">

				<style>
					body { padding: 0; margin: 0; overflow: hidden; color: rgb(212, 212, 212); font-family: "Montserrat", sans-serif; font-size: ]] .. S(13) .. [[px; }

					.container {
						width: 100%;
						height: 100%;
					}

					a {
						color: rgb(41, 128, 185);
					}

					h1, h2, h3, h4, h5, h6 {
						margin: ]] .. S(5) .. [[px 0px;
					}

					img {
						margin: ]] .. S(5) .. [[px 0px;
						display: block;
						width: 100%;
						height: auto;
					}

					.display-block {
						display: block;
					}

					.margin-top-5 {
						margin-top: ]] .. S(5) .. [[px;
					}

					ul {
						margin-left: ]] .. S(10) .. [[px;
						margin-top: ]] .. S(5) .. [[px;
						padding-left: ]] .. S(18) .. [[px;
					}

					ul > li {
						padding-left: 0px;
						margin-left: 0px;
					}

					ul > li > ul {
						margin-left: 0px;
					}
				</style>
			</header>
			<body>
				<div class="container">
					]] .. content .. [[
				</div>
			</body>
		]]

		self.Content:SetHTML(content)
	else
		self.Content:SetFont("F4Menu.Jobs.Slideout.Desc")
		self.Content:SetTextColor(Color(212, 212, 212))
		self.Content:SetWrap(true)
		self.Content:SetAutoStretchVertical(true)

		self.Content:SetText(content)
	end
end

function PANEL:PerformLayout(w, h)
	if not self.Content then return end
	self.Content:SetSize(w, h)
end

vgui.Register("F4Menu.Jobs.Slideout.Desc", PANEL, "Panel")

