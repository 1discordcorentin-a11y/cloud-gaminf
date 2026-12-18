-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/mayorvoting/sh_config.lua
VOTING = VOTING or {}

VOTING.Theme = {
	Glass = Color(30, 30, 30, 175),
	GlassRim = Color(255, 255, 255, 18),
	Card = Color(13, 13, 13, 220),
	CardRim = Color(255, 255, 255, 14),
	CardDark = Color(22, 22, 22),
	Track = Color(255, 255, 255, 12),
	Well = Color(255, 255, 255, 16),
	Highlight = Color(255, 255, 255, 16),
	Text = Color(235, 235, 235),
	TextMuted = Color(160, 160, 160),
	TextDim = Color(110, 110, 110),
	Gold = Color(255, 205, 90),
	Green = Color(46, 204, 113),
	Red = Color(244, 67, 54),
	Chat = Color(150, 150, 150),
}

VOTING.Settings = {
	NPCEnabled = true,
	NPCUseDist = 220,
	MenuSounds = true,
	ShowVoteTickerUpdates = true,
	CloseTimeAfterVoteEnds = 5,
	OpenSound = "plats/elevbell1.wav",
	CastSound = "ui/buttonclick.wav",
	ResultSound = "ui/achievement_earned.wav",
	DenySound = "buttons/button10.wav",
}

VOTING.MinimumCandidates = 2
VOTING.MaximumCandidates = 5
VOTING.AutoStartTime = 300
VOTING.AboutToBeginTime = 60
VOTING.VoteTime = 15
VOTING.AllowCandidatesToVote = true
VOTING.MinutesUntilNextElection = 10
VOTING.RefundFailedElection = true

VOTING.PHASE_IDLE = 0
VOTING.PHASE_COUNTDOWN = 1
VOTING.PHASE_VOTING = 2

VOTING.RESULT_NOVOTES = 0
VOTING.RESULT_WINNER = 1
VOTING.RESULT_LEFT = 2
VOTING.RESULT_BLOCKED = 3

VOTING.Races = {
	{
		id = "mayor",
		teamName = "Mayor",
		label = "Mayor",
		title = "Mayor Election",
		resultsTitle = "The city has spoken",
		blurb = "The winner runs the city.",
		venue = "City Hall",
		office = "office",
		npcClass = "npc_mayorvoting",
		npcName = "Mayor's Secretary",
		npcModel = "models/player/mossman.mdl",
		npcSequence = "pose_standing_01",
		npcIcon = "icons/titlestore.png",
		winIcon = "icon16/award_star_gold_3.png",
		winSound = "garrysmod/balloon_pop_cute.wav",
		winLabel = "Elected Mayor",
		accent = Color(232, 196, 118),
		cost = 5000,
		demoteOnDeath = true,
		allowNewWithHolder = false,
		allowNewOnDeath = true,
		demoteOthersOnWin = true,
		hasCoup = true,
	},
	{
		id = "banker",
		teamName = "Banker",
		label = "Banker",
		title = "Banker Election",
		resultsTitle = "The board has decided",
		blurb = "The winner runs the bank and sets the fees.",
		venue = "Bank Board",
		office = "the bank",
		npcClass = "npc_bankervoting",
		npcName = "Bank Board Clerk",
		npcModel = "models/player/gman_high.mdl",
		npcSequence = "pose_standing_01",
		npcIcon = "icons/titlestore.png",
		winIcon = "icon16/coins.png",
		winSound = "ambient/levels/labs/coinslot1.wav",
		winLabel = "Elected Banker",
		defaultNPC = {
			["rp_downtown_mutiny_v1"] = {
				pos = Vector(-2895.968750, -1034.002563, -195.968750),
				ang = Angle(0, 1.211666, 0),
			},
		},
		accent = Color(96, 186, 255),
		cost = 5000,
		demoteOnDeath = false,
		allowNewWithHolder = false,
		allowNewOnDeath = true,
		demoteOthersOnWin = true,
		hasCoup = false,
	},
}

local carried = VOTING.RaceLookup or {}

VOTING.RaceLookup = {}
for i, race in ipairs(VOTING.Races) do
	race.index = i
	race.candidates = {}
	race.entered = {}
	race.voted = {}

	local old = carried[race.id]
	if old then
		race.candidates = old.candidates or race.candidates
		race.entered = old.entered or race.entered
		race.voted = old.voted or race.voted
		race.nextAllowed = old.nextAllowed
		race.autoStart = old.autoStart
		race.autoStartAt = old.autoStartAt
		race.team = old.team
		race.teamID = old.teamID
	end

	VOTING.RaceLookup[race.id] = race
end

if VOTING.LiveRace then
	VOTING.LiveRace = VOTING.RaceLookup[VOTING.LiveRace.id]
	if not VOTING.LiveRace then VOTING.Phase = VOTING.PHASE_IDLE end
end

function VOTING.RaceByID(id)
	return VOTING.RaceLookup[id]
end

function VOTING.RaceByIndex(i)
	return VOTING.Races[i]
end

