-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/core/vote.lua
if CHIFUMAS_LOADED then return end

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local EntEmitSound = EntMeta.EmitSound
local PlyConCommand = PlyMeta.ConCommand
local LocalPlayer = LocalPlayer

local draw_RoundedBox = draw.RoundedBox
local draw_SimpleText = draw.SimpleText
local draw_DrawText = draw.DrawText

local totalheight = 0
local votes = {}
local questions = {}

local vote_yes = chifumas.GetLanguage("vote_yes")
local vote_no = chifumas.GetLanguage("vote_no")

local c363636 = chifumas.GetColor("c363636")
local c404040 = chifumas.GetColor("c404040")
local c242242242 = chifumas.GetColor("c242242242")

local function VoteScale()
	local _, _, scale = MutinyHUD.Origin("chifumas.votes")
	return MutinyHUD.DesignScale() * scale
end

local function VoteOffset()
	if not chifumas.Agenda then return 0 end
	return math.Round(164 * VoteScale())
end

function chifumas.SortVotes()

	local x, y = MutinyHUD.Origin("chifumas.votes")
	local hidden = MutinyHUD.Hidden("chifumas.votes")
	local gap = math.Round(20 * VoteScale())
	local base = y + VoteOffset()
	local number = base

	for k, v in SortedPairs(votes) do
		v:SetVisible(not hidden)
		v:SetAlpha(255 * MutinyHUD.Opacity("chifumas.votes"))
		v:SetPos(x, number)
		number = number + v:GetTall() + gap
	end

	totalheight = number - base

	for k, v in SortedPairs(questions) do
		v:SetVisible(not hidden)
		v:SetAlpha(255 * MutinyHUD.Opacity("chifumas.votes"))
		v:SetPos(x, number)
		number = number + v:GetTall() + gap
	end

end

local function DoVote(msg)

	if not IsValid(LocalPlayer()) then return end

	local question = msg:ReadString()
	local voteid = msg:ReadShort()
	local expires = msg:ReadFloat()

	if expires == 0 then
		expires = 100
	end

	local oldtime = CurTime()

	EntEmitSound(LocalPlayer(), "buttons/combine_button2.wav", 100, 100)

	local x, y = MutinyHUD.Origin("chifumas.votes")
	local ds = VoteScale()

	question = DarkRP.textWrap(question:gsub("\\n", "\n"), "chifumas_19r", math.Round(176 * ds))

	surface.SetFont("chifumas_19r")
	local width, height = surface.GetTextSize(question)

	local pnl = vgui.Create("DFrame")
	pnl:SetSize(math.Round(208 * ds), math.Round(56 * ds) + height)
	pnl:SetPos(x, y + VoteOffset() + totalheight)
	pnl:SetTitle("")
	pnl:ShowCloseButton(false)
	pnl:SetDraggable(false)
	pnl:SetVisible(not MutinyHUD.Hidden("chifumas.votes"))
	pnl.Paint = function(self, w, h)
		draw_RoundedBox(0, 0, 0, w, h, c363636)
		draw_DrawText(question, "chifumas_19r", w * 0.5, math.Round(12 * ds), c242242242, 1)
	end
	pnl.Close = function(self)
		votes[voteid] = nil

		chifumas.SortVotes()

		self:Remove()
	end
	pnl.Think = function(self)
		if expires - (CurTime() - oldtime) <= 0 then
			self:Close()
		end
	end

	local yeabtn = vgui.Create("DButton", pnl)
	yeabtn:SetSize(math.Round(48 * ds), math.Round(24 * ds))
	yeabtn:SetPos(math.Round(51 * ds), pnl:GetTall() - math.Round(34 * ds))
	yeabtn:SetText("")
	yeabtn.Paint = function(self, w, h)
		draw_RoundedBox(0, 0, 0, w, h, c404040)
		draw_SimpleText(vote_yes, "chifumas_19r", w * 0.5, h * 0.5 - 1, c242242242, 1, 1)
	end
	yeabtn.DoClick = function()
		PlyConCommand(LocalPlayer(), "vote " .. voteid .. " yea\n")
		pnl:Close()
	end

	local naybtn = vgui.Create("DButton", pnl)
	naybtn:SetSize(math.Round(48 * ds), math.Round(24 * ds))
	naybtn:SetPos(math.Round(109 * ds), pnl:GetTall() - math.Round(34 * ds))
	naybtn:SetText("")
	naybtn.Paint = function(self, w, h)
		draw_RoundedBox(0, 0, 0, w, h, c404040)
		draw_SimpleText(vote_no, "chifumas_19r", w * 0.5, h * 0.5 - 1, c242242242, 1, 1)
	end
	naybtn.DoClick = function()
		PlyConCommand(LocalPlayer(), "vote " .. voteid .. " nay\n")
		pnl:Close()
	end

	totalheight = totalheight + pnl:GetTall() + math.Round(20 * ds)
	votes[voteid] = pnl

end

local function KillVote(msg)

	local voteid = msg:ReadShort()
	local vote = votes[voteid]

	if vote and IsValid(vote) then
		vote:Close()
	end

end

local function DoQuestion(msg)

	if not IsValid(LocalPlayer()) then return end

	local question = msg:ReadString()
	local questionid = msg:ReadString()
	local expires = msg:ReadFloat()

	local panel = vgui.Create("PARTY.QuestionPopup")
	panel:SetTimeStarted(CurTime())
	panel:SetQuestionID(questionid)
	panel:SetMSG(question)
	panel:PostInit()
end

local function KillQuestion(msg)

	local questionid = msg:ReadString()
	local question = questions[questionid]

	if question and IsValid(question) then
		question:Close()
	end

end

hook.Add("InitPostEntity", "Chifumas_Vote", function()

	usermessage.Hook("DoVote", DoVote)
	usermessage.Hook("KillVoteVGUI", KillVote)
	usermessage.Hook("DoQuestion", DoQuestion)
	usermessage.Hook("KillQuestionVGUI", KillQuestion)

end)

MutinyHUD.Bind("chifumas.votes", function()
	chifumas.SortVotes()
end)
