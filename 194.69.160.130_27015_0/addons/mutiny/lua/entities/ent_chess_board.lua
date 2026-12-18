-- oink.industries
-- lua source: addons/mutiny/lua/entities/ent_chess_board.lua

if SERVER then
	AddCSLuaFile()

	util.AddNetworkString( "Chess ClientRequestMove" )
	util.AddNetworkString( "Chess ClientWager" )
	util.AddNetworkString( "Chess ClientWager2" )
	util.AddNetworkString( "Chess ClientCallDraw" )

	util.AddNetworkString( "Chess ClientResign" )
	util.AddNetworkString( "Chess RequestSeat" )

	util.AddNetworkString( "Chess DrawOffer" )
	util.AddNetworkString( "Chess PromotionSelection" )
	util.AddNetworkString( "Chess Update" )

	util.AddNetworkString( "Chess GameOver" )
	util.AddNetworkString( "Chess Result" )
	util.AddNetworkString( "Chess Seat" )
end

local function SetChessSeat( ply, board )
	if not IsValid(ply) then return end
	local on = IsValid(board)
	ply:SetNWBool( "IsInChess", on )
	ply:SetNWEntity( "ActiveChessBoard", on and board or NULL )
	if SERVER and ply:IsPlayer() and not ply:IsBot() then
		net.Start( "Chess Seat" )
			net.WriteBool( on )
			net.WriteEntity( on and board or NULL )
		net.Send( ply )
	end
end

ENT.Type = "anim"
ENT.Model = Model("models/weapons/w_slam.mdl")

local UseHL2Model = false

ENT.Models = {
	["board"] = Model("models/props_phx/games/chess/board.mdl"),
	["table"] = (UseHL2Model and Model( "models/props_c17/furnituretable001a.mdl" ) or Model("models/props/de_tides/restaurant_table.mdl")),
	["hl2table"] = Model( "models/props_c17/furnituretable001a.mdl" ),

	["BlackPawn"] = Model("models/props_phx/games/chess/black_pawn.mdl"),      ["WhitePawn"] = Model("models/props_phx/games/chess/white_pawn.mdl"),
	["BlackRook"] = Model("models/props_phx/games/chess/black_rook.mdl"),      ["WhiteRook"] = Model("models/props_phx/games/chess/white_rook.mdl"),
	["BlackKnight"] = Model("models/props_phx/games/chess/black_knight.mdl"),  ["WhiteKnight"] = Model("models/props_phx/games/chess/white_knight.mdl"),
	["BlackBishop"] = Model("models/props_phx/games/chess/black_bishop.mdl"),  ["WhiteBishop"] = Model("models/props_phx/games/chess/white_bishop.mdl"),
	["BlackQueen"] = Model("models/props_phx/games/chess/black_queen.mdl"),    ["WhiteQueen"] = Model("models/props_phx/games/chess/white_queen.mdl"),
	["BlackKing"] = Model("models/props_phx/games/chess/black_king.mdl"),      ["WhiteKing"] = Model("models/props_phx/games/chess/white_king.mdl"),

	["dama"] = Model("models/props_phx/games/chess/white_dama.mdl"),
}

ENT.BoardHeight = Vector(0, 0, (UseHL2Model and 17 or 30))

ENT.TableOffset = Vector(0, 0, (UseHL2Model and 10 or 0))

ENT.PhysBox = {
	mins = Vector(-30, -30, -0),
	maxs = Vector(30, 30, 33)
}

ENT.PrintName		= "Chess"
ENT.Author			= "my_hat_stinks"
ENT.Information		= "A chess board"
ENT.Category		= "Game boards"

ENT.Game = "Chess"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.AdminSpawnable = true

ENT.IsChessBoard = true

ENT.TopLeft = Vector(2.5,-15.58,-15.89)
ENT.RealH = 3.932 ENT.RealW = 3.972
ENT.SquareH = ENT.RealH*20 ENT.SquareW = ENT.RealW*20

ENT.MoveTime = 0.3
ENT.MoveSound = Sound( "physics/wood/wood_solid_impact_soft1.wav" )
ENT.CheckSound = Sound( "physics/concrete/rock_impact_hard1.wav" )

local NumToLetter = {"a", "b", "c", "d", "e", "f", "g", "h", ["a"]=1, ["b"]=2, ["c"]=3, ["d"]=4, ["e"]=5, ["f"]=6, ["g"]=7, ["h"]=8}
local PassantFlags = {1,2,4,8,16,32,64,128}

local CHESS_INACTIVE = 0
local CHESS_WHITEMOVE = 1
local CHESS_BLACKMOVE = 2
local CHESS_WHITEPROMO = 3
local CHESS_BLACKPROMO = 4
local CHESS_WAGER = 5

local CHESS_WCAP1 = 10
local CHESS_WCAP2 = 11
local CHESS_BCAP1 = 12
local CHESS_BCAP2 = 13

local PLAYER_NONE  = 0
local PLAYER_WHITE = 1
local PLAYER_BLACK = 2

local CHESS_DRAW_50 = 0
local CHESS_DRAW_3 = 1

ENT.StartState = CHESS_WHITEMOVE

function ENT:SetupDataTables()
	self:NetworkVar( "Int", 0, "BlackPassant" )
	self:NetworkVar( "Int", 1, "WhitePassant" )

	self:NetworkVar( "Int", 2, "ChessState" )
	self:NetworkVar( "Bool", 0, "Playing" )
	self:NetworkVar( "Int", 3, "DrawOffer" )

	self:NetworkVar( "Float", 0, "WhiteWager" )
	self:NetworkVar( "Float", 1, "BlackWager" )

	self:NetworkVar( "Entity", 0, "WhitePlayer" )
	self:NetworkVar( "Entity", 1, "BlackPlayer" )
	self:NetworkVar( "Entity", 2, "TableEnt" )

	self:NetworkVar( "Int", 4, "MoveCount" )
	self:NetworkVar( "Bool", 1, "Repetition" )

	self:NetworkVar( "Bool", 2, "PSWager" )

	self:NetworkVar( "Float", 2, "WhiteTime" )
	self:NetworkVar( "Float", 3, "BlackTime" )
end
local ChessScale = Matrix({
	{0.1225,0,0,0},
	{0,0.1225,0,0},
	{0,0,0.1225,0},
	{0,0,0,0},
})

local SpawnedEnts = {}
function ENT:SpawnFunction( ply, tr, ClassName )
	if (not tr.Hit) then return end

	local SpawnPos = tr.HitPos

	local board = (IsValid(self) and self) or ents.Create( ClassName )
	board.SavePos = SpawnPos
	board:SetPos( SpawnPos )
	board:Spawn()

	SpawnedEnts[board]=true

	return board
end

function ENT:Initialize()
	if SERVER then
		local pos = self:GetPos()
		local ang = self:GetAngles()
		local originalYaw = ang.y

		local isDarkRPSpawn = not SpawnedEnts[self]

		local tbl = ents.Create("prop_physics")
		tbl:SetModel(self.Models["table"])
		tbl:SetPos(pos + self.TableOffset)
		tbl:SetAngles(Angle(0, originalYaw, 0))
		tbl:Spawn()
		tbl:SetCollisionGroup(COLLISION_GROUP_PLAYER)
		tbl:PhysicsInitBox(self.PhysBox.mins - self.TableOffset, self.PhysBox.maxs - self.TableOffset)
		tbl:SetMoveType(MOVETYPE_NONE)
		tbl:SetMaxHealth(1000000)
		tbl.IsChessEntity = true

		if not self.SkipBlackChair then
			local BlackSeat = ents.Create("prop_vehicle_prisoner_pod")
			BlackSeat:SetModel("models/nova/chair_plastic01.mdl")
			BlackSeat:SetPos(self.BlackChairPos or (pos + (self:GetRight() * 60)))
			BlackSeat:SetAngles(self.BlackChairAng or Angle(0, originalYaw, 0))
			BlackSeat:Spawn()
			BlackSeat:SetMoveType(MOVETYPE_NONE)
			BlackSeat:SetCollisionGroup(COLLISION_GROUP_WORLD)
			BlackSeat.IsChessEntity = true

			self.BlackSeat = BlackSeat
			BlackSeat:SetNWBool("IsChessSeat", true)
			BlackSeat:SetNWEntity("ChessBoard", self)

			BlackSeat.DoorData = {NonOwnable = true}
			if BlackSeat.setKeysNonOwnable then BlackSeat:setKeysNonOwnable(true) end
		end

		if not self.SkipWhiteChair then
			local WhiteSeat = ents.Create("prop_vehicle_prisoner_pod")
			WhiteSeat:SetModel("models/nova/chair_plastic01.mdl")
			WhiteSeat:SetPos(self.WhiteChairPos or (pos + (self:GetRight() * -60)))
			local whiteSeatAng = Angle(0, originalYaw + 180, 0)
			WhiteSeat:SetAngles(self.WhiteChairAng or whiteSeatAng)
			WhiteSeat:Spawn()
			WhiteSeat:SetMoveType(MOVETYPE_NONE)
			WhiteSeat:SetCollisionGroup(COLLISION_GROUP_WORLD)
			WhiteSeat.IsChessEntity = true

			self.WhiteSeat = WhiteSeat
			WhiteSeat:SetNWBool("IsChessSeat", true)
			WhiteSeat:SetNWEntity("ChessBoard", self)

			WhiteSeat.DoorData = {NonOwnable = true}
			if WhiteSeat.setKeysNonOwnable then WhiteSeat:setKeysNonOwnable(true) end
		end

		self.IsChessEntity = true

		self.TableEnt = tbl
		self:SetTableEnt(tbl)

		if isDarkRPSpawn then
			timer.Simple(0, function()
				if not IsValid(self) then return end

				local boardAng = Angle(0, originalYaw, 0)

				self:SetAngles(boardAng)
				local rightVec = self:GetRight()

				boardAng:RotateAroundAxis(rightVec, 90)

				self:SetPos(pos + self.BoardHeight + self.TableOffset)
				self:SetAngles(boardAng)

				self:SetParent(self.TableEnt)
			end)
		else

			ang:RotateAroundAxis(self:GetRight(), 90)
			self:SetPos(pos + self.BoardHeight + self.TableOffset)
			self:SetAngles(ang)
			self:SetParent(tbl)
		end

		self:SetChessState(CHESS_INACTIVE)
		self:SetPlaying(false)

		SpawnedEnts[self] = nil

		timer.Simple(1, function()
			if not IsValid(self) then return end

			local phys = self:GetPhysicsObject()
			if IsValid(phys) then
				phys:EnableCollisions(false)
				phys:Sleep()
			end

			local phys = IsValid(tbl) and tbl:GetPhysicsObject()
			if IsValid(phys) then
				phys:EnableCollisions(false)
				phys:Sleep()
			end

			local phys = IsValid(self.WhiteSeat) and self.WhiteSeat:GetPhysicsObject()
			if IsValid(phys) then
				phys:EnableCollisions(false)
				phys:Sleep()
			end

			local phys = IsValid(self.BlackSeat) and self.BlackSeat:GetPhysicsObject()
			if IsValid(phys) then
				phys:EnableCollisions(false)
				phys:Sleep()
			end
		end)
	end

	self.Pieces = { ["a"] = {}, ["b"] = {}, ["c"] = {}, ["d"] = {}, ["e"] = {}, ["f"] = {}, ["g"] = {}, ["h"] = {} }

	self:SetModel(self.Models["board"])
	self:DrawShadow(false)

	local mins = self:OBBMins() * 0.1
	local maxs = self:OBBMaxs() * 0.1
	self:PhysicsInit(SOLID_NONE)

	if CLIENT then
		self:EnableMatrix("RenderMultiply", ChessScale)
		hook.Add("KeyPress", self, self.GetSpectateUse)
		hook.Add("PrePlayerDraw", self, self.PrePlayerDraw)
	end

	self:ResetBoard()
end
function ENT:OnRemove()
	if SERVER then
		local WhitePly = self:GetPlayer( "White" )
		local BlackPly = self:GetPlayer( "Black" )

		if IsValid(WhitePly) then
			WhitePly.CanExitChess = true
			WhitePly:GodDisable()
			SetChessSeat( WhitePly )
		end
		if IsValid(BlackPly) then
			BlackPly.CanExitChess = true
			BlackPly:GodDisable()
			SetChessSeat( BlackPly )
		end

		if self:GetPlaying() then
			self:Announce( "icon16/error.png", "The game between ", WhitePly, " and ", BlackPly, " was cancelled." )
			self:EndGame( "Error" )
		end

		if IsValid( self.WhiteSeat ) then
			local seatPly = self.WhiteSeat:GetDriver()
			if IsValid(seatPly) and seatPly:IsPlayer() then seatPly.CanExitChess = true seatPly:GodDisable() end
			self.WhiteSeat:Remove()
		end
		if IsValid( self.BlackSeat ) then
			local seatPly = self.BlackSeat:GetDriver()
			if IsValid(seatPly) and seatPly:IsPlayer() then seatPly.CanExitChess = true seatPly:GodDisable() end
			self.BlackSeat:Remove()
		end
		if IsValid( self.TableEnt ) then self.TableEnt:Remove() end

		for GridLet,column in pairs( self.Pieces ) do
			for GridNum,square in pairs( column ) do
				if IsValid( square.Ent ) then
					square.Ent:Remove()
				end
			end
		end
	end
	if CLIENT then
		if IsValid( self.PiecesEnt ) then self.PiecesEnt:Remove() end
		if IsValid( self:GetTableEnt() ) and IsValid( self:GetTableEnt().ClientChessTable ) then
			self:GetTableEnt().ClientChessTable:Remove()
		end
	end
end
if SERVER then
	hook.Add( "ShutDown", "Chess Server Shutdown", function()
		local Ents = ents.FindByClass( "ent_chess_board" )
		for _,v in pairs( Ents ) do
			if IsValid(v) then
				v:EndGame( "Error" )
			end
		end
		local Ents = ents.FindByClass( "ent_draughts_board" )
		for _,v in pairs( Ents ) do
			if IsValid(v) then
				v:EndGame( "Error" )
			end
		end
	end)
end

function ENT:GetTableGrid( tbl, key1, key2 )
	if type(key1)=="number" then key1=NumToLetter[key1+1] end
	return tbl and tbl[key1] and tbl[key1][8-key2]
end
function ENT:GetTableKey( tbl, key1, key2 )
	if type(key1)=="string" then key1=NumToLetter[key1]-1 end
	return tbl and tbl[key1] and tbl[key1][8-key2]
end

function ENT:GetSquare( GridLet, GridNum, tbl )
	tbl = tbl or self.Pieces
	return tbl[GridLet] and tbl[GridLet][GridNum]
end
function ENT:SquareTeam( square )
	if square.Team then return square.Team end

	return (IsValid(square.Ent) and (square.Ent:GetWhite() and "White" or "Black"))
end
function ENT:SquareMoved( square )
	if square.Moved~=nil then return square.Moved end

	return (IsValid(square.Ent) and square.Ent:GetMoved())
end
function ENT:SquareClass( square )
	if square.Class~=nil then return square.Class end

	return (IsValid(square.Ent) and square.Ent:GetRole())
end
function ENT:SquareColor( GridLet, GridNum )
	local NumEven = ((GridNum/2) == math.floor(GridNum/2))
	local LetEven = ((NumToLetter[GridLet]/2) == math.floor(NumToLetter[GridLet]/2))

	return (NumEven==LetEven) and "Black" or "White"
end

function ENT:GetRookMoves( tbl, GridLet, GridNum, IsWhite, limit, CheckTable )
	limit = limit or 8
	local count = 0
	for TargetRow = GridNum+1,8 do
		local target = self:GetSquare( GridLet, TargetRow, CheckTable )
		if target then
			if ((self:SquareTeam(target)=="White")~=IsWhite) then
				tbl[GridLet][TargetRow] = true
			end
			break
		end
		tbl[GridLet][TargetRow] = true
		count = count+1 if count>=limit then break end
	end
	count = 0
	for TargetRow = GridNum-1,1,-1 do
		local target = self:GetSquare( GridLet, TargetRow, CheckTable )
		if target then
			if ((self:SquareTeam(target)=="White")~=IsWhite) then
				tbl[GridLet][TargetRow] = true
			end
			break
		end
		tbl[GridLet][TargetRow] = true
		count = count+1 if count>=limit then break end
	end
	count = 0
	for TargetColumn = NumToLetter[GridLet]+1,8 do
		local target = self:GetSquare( NumToLetter[TargetColumn], GridNum, CheckTable )
		if target then
			if ((self:SquareTeam(target)=="White")~=IsWhite) then
				tbl[NumToLetter[TargetColumn]][GridNum] = true
			end
			break
		end
		tbl[NumToLetter[TargetColumn]][GridNum] = true
		count = count+1 if count>=limit then break end
	end
	count = 0
	for TargetColumn = NumToLetter[GridLet]-1,1,-1 do
		local target = self:GetSquare( NumToLetter[TargetColumn], GridNum, CheckTable )
		if target then
			if ((self:SquareTeam(target)=="White")~=IsWhite) then
				tbl[NumToLetter[TargetColumn]][GridNum] = true
			end
			break
		end
		tbl[NumToLetter[TargetColumn]][GridNum] = true
		count = count+1 if count>=limit then break end
	end
end
function ENT:GetBishopMoves( tbl, GridLet, GridNum, IsWhite, limit, CheckTable )
	limit = limit or 8
	local TargetColumn, count = NumToLetter[GridLet], 0
	for TargetRow = GridNum+1,8 do
		TargetColumn = TargetColumn+1 if TargetColumn>8 then break end
		local target = self:GetSquare( NumToLetter[TargetColumn], TargetRow, CheckTable )
		if target then
			if ((self:SquareTeam(target)=="White")~=IsWhite) then tbl[NumToLetter[TargetColumn]][TargetRow] = true end
			break
		end
		tbl[NumToLetter[TargetColumn]][TargetRow] = true
		count = count+1 if count>=limit then break end
	end
	local TargetColumn, count = NumToLetter[GridLet], 0
	for TargetRow = GridNum+1,8 do
		TargetColumn = TargetColumn-1 if TargetColumn<1 then break end
		local target = self:GetSquare( NumToLetter[TargetColumn], TargetRow, CheckTable )
		if target then
			if ((self:SquareTeam(target)=="White")~=IsWhite) then tbl[NumToLetter[TargetColumn]][TargetRow] = true end
			break
		end
		tbl[NumToLetter[TargetColumn]][TargetRow] = true
		count = count+1 if count>=limit then break end
	end
	local TargetColumn, count = NumToLetter[GridLet], 0
	for TargetRow = GridNum-1,1,-1 do
		TargetColumn = TargetColumn+1 if TargetColumn>8 then break end
		local target = self:GetSquare( NumToLetter[TargetColumn], TargetRow, CheckTable )
		if target then
			if ((self:SquareTeam(target)=="White")~=IsWhite) then tbl[NumToLetter[TargetColumn]][TargetRow] = true end
			break
		end
		tbl[NumToLetter[TargetColumn]][TargetRow] = true
		count = count+1 if count>=limit then break end
	end
	local TargetColumn, count = NumToLetter[GridLet], 0
	for TargetRow = GridNum-1,1,-1 do
		TargetColumn = TargetColumn-1 if TargetColumn<1 then break end
		local target = self:GetSquare( NumToLetter[TargetColumn], TargetRow, CheckTable )
		if target then
			if ((self:SquareTeam(target)=="White")~=IsWhite) then tbl[NumToLetter[TargetColumn]][TargetRow] = true end
			break
		end
		tbl[NumToLetter[TargetColumn]][TargetRow] = true
		count = count+1 if count>=limit then break end
	end
end
function ENT:GetMove( GridLet, GridNum, IgnoreCheck, CheckTable )
	if not (GridLet and GridNum) then return {} end
	if not NumToLetter[GridLet] then return {} end
	if NumToLetter[GridLet]<1 or NumToLetter[GridLet]>8 then return {} end
	if GridNum<1 or GridNum>8 then return {} end

	local square = self:GetSquare( GridLet, GridNum, CheckTable )
	if not square then return {} end

	local class = square.Class or (IsValid(square.Ent) and square.Ent:GetRole())
	if not class then return {} end

	local IsWhite = self:SquareTeam(square)=="White"
	local Moved = self:SquareMoved(square)

	local ChecksPerformed = false
	local tbl = { ["a"] = {}, ["b"] = {}, ["c"] = {}, ["d"] = {}, ["e"] = {}, ["f"] = {}, ["g"] = {}, ["h"] = {} }
	if class=="Pawn" then
		local TargetRow = IsWhite and GridNum+1 or GridNum-1

		local CapOne = self:GetSquare( NumToLetter[NumToLetter[GridLet]-1], TargetRow, CheckTable )
		if CapOne then
			local TargetWhite = self:SquareTeam(CapOne)=="White"
			if TargetWhite~=IsWhite then
				tbl[NumToLetter[NumToLetter[GridLet]-1]][TargetRow] = true
			end
		elseif (IsWhite and TargetRow==6) or ((not IsWhite) and TargetRow==3) then
			local PassantCheck = IsWhite and self:GetBlackPassant() or self:GetWhitePassant()
			if (NumToLetter[GridLet]>1) and bit.band(PassantCheck, PassantFlags[ NumToLetter[GridLet]-1 ])==PassantFlags[NumToLetter[GridLet]-1]  then
				tbl[NumToLetter[NumToLetter[GridLet]-1]][TargetRow] = "ENPASSANT"
			end
		end

		local CapTwo = self:GetSquare( NumToLetter[NumToLetter[GridLet]+1], TargetRow, CheckTable )
		if CapTwo then
			local TargetWhite = self:SquareTeam(CapTwo)=="White"
			if TargetWhite~=IsWhite then
				tbl[NumToLetter[NumToLetter[GridLet]+1]][TargetRow] = true
			end
		elseif (IsWhite and TargetRow==6) or ((not IsWhite) and TargetRow==3) then
			local PassantCheck = IsWhite and self:GetBlackPassant() or self:GetWhitePassant()
			if (NumToLetter[GridLet]<8) and bit.band(PassantCheck, PassantFlags[ NumToLetter[GridLet]+1 ])==PassantFlags[NumToLetter[GridLet]+1] then
				tbl[NumToLetter[NumToLetter[GridLet]+1]][TargetRow] = "ENPASSANT"
			end
		end

		local FrontOne = self:GetSquare( GridLet, TargetRow, CheckTable )
		if (not FrontOne) then
			tbl[GridLet][TargetRow] = true
			if not Moved then
				TargetRow = IsWhite and TargetRow+1 or TargetRow-1
				if (TargetRow>0 and TargetRow<9) and (not self:GetSquare( GridLet, TargetRow, CheckTable )) then tbl[GridLet][TargetRow] = "PAWNDOUBLE" end
			end
		end
	elseif class=="Rook" then
		self:GetRookMoves( tbl, GridLet, GridNum, IsWhite, 8, CheckTable )
	elseif class=="Bishop" then
		self:GetBishopMoves( tbl, GridLet, GridNum, IsWhite, 8, CheckTable )
	elseif class=="Queen" then
		self:GetRookMoves( tbl, GridLet, GridNum, IsWhite, 8, CheckTable )
		self:GetBishopMoves( tbl, GridLet, GridNum, IsWhite, 8, CheckTable )
	elseif class=="King" then
		self:GetRookMoves( tbl, GridLet, GridNum, IsWhite, 1, CheckTable )
		self:GetBishopMoves( tbl, GridLet, GridNum, IsWhite, 1, CheckTable )

		ChecksPerformed = true

		local InCheck = true
		if not IgnoreCheck then
			for CheckLet,File in pairs(tbl) do
				for CheckNum,v in pairs(File) do
					local Positions = table.Copy( self.Pieces )
					Positions[GridLet][GridNum] = nil
					Positions[CheckLet][CheckNum] = {Team = IsWhite and "White" or "Black", Class = class, Moved = true}
					if self:CheckForCheck( Positions, IsWhite ) then
						tbl[CheckLet][CheckNum] = nil
					end
				end
			end

			InCheck = self:CheckForCheck( self.Pieces, IsWhite )
		end

		if (not Moved) and (not InCheck) then
			local Kingside = self:GetSquare( "h", GridNum, CheckTable )
			local Queenside = self:GetSquare( "a", GridNum, CheckTable )
			if Kingside and not self:SquareMoved(Kingside) then
				if not (self:GetSquare( "f", GridNum, CheckTable ) or self:GetSquare( "g", GridNum, CheckTable )) then
					local Positions = table.Copy( self.Pieces ) Positions[GridLet][GridNum] = nil Positions["f"][GridNum] = {Team = IsWhite and "White" or "Black", Class = class, Moved = true}
					local FSafe = not self:CheckForCheck( Positions, IsWhite )
					local Positions = table.Copy( self.Pieces ) Positions[GridLet][GridNum] = nil Positions["g"][GridNum] = {Team = IsWhite and "White" or "Black", Class = class, Moved = true}
					local GSafe = not self:CheckForCheck( Positions, IsWhite )
					if FSafe and GSafe then
						tbl["g"][GridNum] = "CASTLEKINGSIDE"
					end
				end
			end
			if Queenside and not self:SquareMoved(Queenside) then
				if not (self:GetSquare( "b", GridNum, CheckTable ) or self:GetSquare( "c", GridNum, CheckTable ) or self:GetSquare( "d", GridNum, CheckTable )) then
					local Positions = table.Copy( self.Pieces ) Positions[GridLet][GridNum] = nil Positions["c"][GridNum] = {Team = IsWhite and "White" or "Black", Class = class, Moved = true}
					local CSafe = not self:CheckForCheck( Positions, IsWhite )
					local Positions = table.Copy( self.Pieces ) Positions[GridLet][GridNum] = nil Positions["d"][GridNum] = {Team = IsWhite and "White" or "Black", Class = class, Moved = true}
					local DSafe = not self:CheckForCheck( Positions, IsWhite )
					if CSafe and DSafe then
						tbl["c"][GridNum] = "CASTLEQUEENSIDE"
					end
				end
			end
		end
	elseif class=="Knight" then
		local Up = NumToLetter[GridLet] + 2
		if Up and Up >=1 and Up<=8 then
			local Pos1 = self:GetSquare( NumToLetter[Up], GridNum-1, CheckTable )
			local Pos2 = self:GetSquare( NumToLetter[Up], GridNum+1, CheckTable )
			if (GridNum-1>=1) and ((not Pos1) or (self:SquareTeam(Pos1)==(IsWhite and "Black" or "White"))) then
				tbl[NumToLetter[Up]][GridNum-1] = true
			end
			if (GridNum+1<=8) and ((not Pos2) or (self:SquareTeam(Pos2)==(IsWhite and "Black" or "White"))) then
				tbl[NumToLetter[Up]][GridNum+1] = true
			end
		end

		local Down = NumToLetter[GridLet] - 2
		if Down and Down>=1 and Down<=8 then
			local Pos1 = self:GetSquare( NumToLetter[Down], GridNum-1, CheckTable )
			local Pos2 = self:GetSquare( NumToLetter[Down], GridNum+1, CheckTable )
			if (GridNum-1>=1) and ((not Pos1) or (self:SquareTeam(Pos1)==(IsWhite and "Black" or "White"))) then
				tbl[NumToLetter[Down]][GridNum-1] = true
			end
			if (GridNum+1<=8) and ((not Pos2) or (self:SquareTeam(Pos2)==(IsWhite and "Black" or "White"))) then
				tbl[NumToLetter[Down]][GridNum+1] = true
			end
		end

		local Let = NumToLetter[GridLet]

		local Left = GridNum - 2
		if Left and Left>=1 and Left<=8 then
			local Pos1 = self:GetSquare( NumToLetter[Let-1], Left, CheckTable )
			local Pos2 = self:GetSquare( NumToLetter[Let+1], Left, CheckTable )
			if Let>1 and ((not Pos1) or (self:SquareTeam(Pos1)==(IsWhite and "Black" or "White"))) then
				tbl[NumToLetter[Let-1]][Left] = true
			end
			if Let<8 and ((not Pos2) or (self:SquareTeam(Pos2)==(IsWhite and "Black" or "White"))) then
				tbl[NumToLetter[Let+1]][Left] = true
			end
		end

		local Right = GridNum + 2
		if Right and Right>=1 and Right<=8 then
			local Pos1 = self:GetSquare( NumToLetter[Let-1], Right, CheckTable )
			local Pos2 = self:GetSquare( NumToLetter[Let+1], Right, CheckTable )
			if Let>1 and ((not Pos1) or (self:SquareTeam(Pos1)==(IsWhite and "Black" or "White"))) then
				tbl[NumToLetter[Let-1]][Right] = true
			end
			if Let<8 and ((not Pos2) or (self:SquareTeam(Pos2)==(IsWhite and "Black" or "White"))) then
				tbl[NumToLetter[Let+1]][Right] = true
			end
		end
	end

	if not IgnoreCheck then
		for CheckLet,File in pairs(tbl) do
			for CheckNum,v in pairs(File) do
				local Positions = table.Copy( self.Pieces )
				Positions[GridLet][GridNum] = nil
				Positions[CheckLet][CheckNum] = {Team = IsWhite and "White" or "Black", Class = class, Moved = true}
				if self:CheckForCheck( Positions, IsWhite ) then
					tbl[CheckLet][CheckNum] = nil
				end
			end
		end
	end

	return tbl
end

function ENT:CastlingCheck( square, IsWhite )
	if not square then return false,false end

	local GridNum = IsWhite and 1 or 8
	local moved = self:SquareMoved( square )
	local InCheck = self:CheckForCheck( self.Pieces, IsWhite )
	local Queenside, Kingside = false, false
	if (not Moved) and (not InCheck) then
		local Kingside = self:GetSquare( "h", GridNum, CheckTable )
		local Queenside = self:GetSquare( "a", GridNum, CheckTable )
		if Kingside and not self:SquareMoved(Kingside) then
			if not (self:GetSquare( "f", GridNum, CheckTable ) or self:GetSquare( "g", GridNum, CheckTable )) then
				local Positions = table.Copy( self.Pieces ) Positions["d"][GridNum] = nil Positions["f"][GridNum] = {Team = IsWhite and "White" or "Black", Class = class, Moved = true}
				local FSafe = not self:CheckForCheck( Positions, IsWhite )
				local Positions = table.Copy( self.Pieces ) Positions["d"][GridNum] = nil Positions["g"][GridNum] = {Team = IsWhite and "White" or "Black", Class = class, Moved = true}
				local GSafe = not self:CheckForCheck( Positions, IsWhite )
				if FSafe and GSafe then
					Kingside = true
				end
			end
		end
		if Queenside and not self:SquareMoved(Queenside) then
			if not (self:GetSquare( "b", GridNum, CheckTable ) or self:GetSquare( "c", GridNum, CheckTable ) or self:GetSquare( "d", GridNum, CheckTable )) then
				local Positions = table.Copy( self.Pieces ) Positions["d"][GridNum] = nil Positions["c"][GridNum] = {Team = IsWhite and "White" or "Black", Class = class, Moved = true}
				local CSafe = not self:CheckForCheck( Positions, IsWhite )
				local Positions = table.Copy( self.Pieces ) Positions["d"][GridNum] = nil Positions["d"][GridNum] = {Team = IsWhite and "White" or "Black", Class = class, Moved = true}
				local DSafe = not self:CheckForCheck( Positions, IsWhite )
				if CSafe and DSafe then
					Queenside = true
				end
			end
		end
	end
	return Queenside, Kingside
end

function ENT:RefreshSquares()
	self.Squares = {}
	self.LastSquaresUpdatePos = self:GetPos()

	local pos = self:LocalToWorld( self.TopLeft )

	local forward = -self:GetRight() * self.RealH
	local right = self:GetUp() * self.RealW

	for i=0,7 do
		self.Squares[i] = {}
		for n=0,7 do
			local offsetX = ((right*i)+(right*0.5))
			local offsetY = ((forward*n)+(forward*0.5))

			self.Squares[i][n] = pos + (offsetX + offsetY)
		end
	end
	local HalfW = (self:GetRight() * self.RealW/2)
	self.Squares[CHESS_WCAP1] = {}
	self.Squares[CHESS_WCAP2] = {}
	self.Squares[CHESS_BCAP1] = {}
	self.Squares[CHESS_BCAP2] = {}
	for n=0,7 do
		local offsetXOne = ((right*8.5)+(right*0.5))
		local offsetXTwo = ((right*9.3)+(right*0.5))
		local offsetY = ((HalfW*-(7+n))+(forward*0.5))

		self.Squares[CHESS_WCAP1][n] = pos + (offsetXOne + offsetY)
		self.Squares[CHESS_WCAP2][n] = pos + (offsetXTwo + offsetY)
	end
	for n=0,7 do
		local offsetXOne = ((right*-1.4)+(right*0.5))
		local offsetXTwo = ((right*-2.2)+(right*0.5))
		local offsetY = ((HalfW*(n-7))+(forward*0.5))

		self.Squares[CHESS_BCAP1][n] = pos + (offsetXOne + offsetY)
		self.Squares[CHESS_BCAP2][n] = pos + (offsetXTwo + offsetY)
	end
end
function ENT:GetSquarePos( GridLetter, GridNumber)
	return self:GetTableKey( self.Squares, GridLetter, GridNumber )
end
function ENT:ResetBoard()
	if SERVER then
		self:SetDrawOffer( PLAYER_NONE )

		self:SetOffer( "White", -1 )
		self:SetOffer( "Black", -1 )

		self:SetWhitePassant( 0 )
		self:SetBlackPassant( 0 )

		self:SetWhiteTime( 600 )
		self:SetBlackTime( 600 )

		self:SetMoveCount( 0 )
		self:SetRepetition( false )
		self.RepetitionTable = {}
	end
	self:RefreshSquares()

	if self.Pieces then
		for _,File in pairs( self.Pieces ) do
			for _,Square in pairs(File) do
				if IsValid(Square.Ent) then Square.Ent:SetGridNum(-1) Square.Ent:Remove() end
			end
		end
	end
	self.Pieces = {
		["a"] = {
			[1] = {Team="White",Class="Rook",Moved=false}, [2] = {Team="White",Class="Pawn",Moved=false}, [7] = {Team="Black",Class="Pawn",Moved=false}, [8] = {Team="Black",Class="Rook",Moved=false},
		},
		["b"] = {
			[1] = {Team="White",Class="Knight",Moved=false}, [2] = {Team="White",Class="Pawn",Moved=false}, [7] = {Team="Black",Class="Pawn",Moved=false}, [8] = {Team="Black",Class="Knight",Moved=false},
		},
		["c"] = {
			[1] = {Team="White",Class="Bishop",Moved=false}, [2] = {Team="White",Class="Pawn",Moved=false}, [7] = {Team="Black",Class="Pawn",Moved=false}, [8] = {Team="Black",Class="Bishop",Moved=false},
		},
		["d"] = {
			[1] = {Team="White",Class="Queen",Moved=false}, [2] = {Team="White",Class="Pawn",Moved=false}, [7] = {Team="Black",Class="Pawn",Moved=false}, [8] = {Team="Black",Class="Queen",Moved=false},
		},
		["e"] = {
			[1] = {Team="White",Class="King",Moved=false}, [2] = {Team="White",Class="Pawn",Moved=false}, [7] = {Team="Black",Class="Pawn",Moved=false}, [8] = {Team="Black",Class="King",Moved=false},
		},
		["f"] = {
			[1] = {Team="White",Class="Bishop",Moved=false}, [2] = {Team="White",Class="Pawn",Moved=false}, [7] = {Team="Black",Class="Pawn",Moved=false}, [8] = {Team="Black",Class="Bishop",Moved=false},
		},
		["g"] = {
			[1] = {Team="White",Class="Knight",Moved=false}, [2] = {Team="White",Class="Pawn",Moved=false}, [7] = {Team="Black",Class="Pawn",Moved=false}, [8] = {Team="Black",Class="Knight",Moved=false},
		},
		["h"] = {
			[1] = {Team="White",Class="Rook",Moved=false}, [2] = {Team="White",Class="Pawn",Moved=false}, [7] = {Team="Black",Class="Pawn",Moved=false}, [8] = {Team="Black",Class="Rook",Moved=false},
		},
		[CHESS_WCAP1] = {}, [CHESS_WCAP2] = {}, [CHESS_BCAP1] = {}, [CHESS_BCAP2] = {},
	}
	self:Update()
end

function ENT:Update( Move1, Move2 )
	if CLIENT then return end
	Move1,Move2 = Move1 or {},Move2 or {}
	net.Start( "Chess Update" )
		net.WriteEntity( self )
		net.WriteTable( self.Pieces )
		if Move1 then
			net.WriteTable( Move1 )
			if Move2 then net.WriteTable( Move2 ) end
		end
	net.SendPVS(self:GetPos())
end

local TableFixupOffset = Vector(0,0,13)
local BoardFixupOffset = Vector(0,0,17)

ENT.LastTick = 0
ENT.LastTickTeam = ""
function ENT:Think()
	if SERVER then
		if self.Removing then return end

		if not (IsValid(self.TableEnt)) then
			self.Removing = true
			self:Remove()
			return
		end

		self.TableEnt:SetHealth( 1000000 )
		self.TableEnt:SetVelocity( Vector(0,0,0) )

		if (not self.NextUnlock) or (CurTime()>self.NextUnlock) then
			if IsValid(self.WhiteSeat) then self.WhiteSeat:Fire( "Unlock", "", 0 ) end
			if IsValid(self.BlackSeat) then self.BlackSeat:Fire( "Unlock", "", 0 ) end

			self.NextUnlock = CurTime()+10

			if self:GetChessState()~=CHESS_WAGER then
				self:SetOffer( "White", -1 )
				self:SetOffer( "Black", -1 )
			end
		end

		if self:GetChessState()==CHESS_WHITEMOVE or self:GetChessState()==CHESS_WHITEPROMO then
			if self.LastTickTeam=="White" then self:SetWhiteTime( math.max(0,self:GetWhiteTime()-(CurTime()-self.LastTick)) ) end
			self.LastTickTeam = "White"

			if self:GetWhiteTime()<=0 then
				self:Announce( "icon16/clock.png", self:GetPlayer( "White" ), " ran out of time against ", self:GetPlayer( "Black" ), "." .. self:PotText() )
				self:EndGame( "Black", nil, 4 )
			end
		elseif self:GetChessState()==CHESS_BLACKMOVE or self:GetChessState()==CHESS_BLACKPROMO then
			if self.LastTickTeam=="Black" then self:SetBlackTime( math.max(0,self:GetBlackTime()-(CurTime()-self.LastTick)) ) end
			self.LastTickTeam = "Black"

			if self:GetBlackTime()<=0 then
				self:Announce( "icon16/clock.png", self:GetPlayer( "Black" ), " ran out of time against ", self:GetPlayer( "White" ), "." .. self:PotText() )
				self:EndGame( "White", nil, 4 )
			end
		else
			self.LastTickTeam = ""
		end
		self.LastTick = CurTime()
	else
		local tbl = self:GetTableEnt()
		if IsValid(tbl) then
			local IsErrorModel = tbl.ChessIsErrorModel
			if not IsErrorModel then
				local ctime = CurTime()
				if (tbl.ChessNextModelCheck or 0)<=ctime then
					tbl.ChessNextModelCheck = ctime+0.25
					IsErrorModel = tbl:GetModel()=="models/error.mdl"
				end
			end
			if IsErrorModel then
				tbl.ChessIsErrorModel = true
				self:SetParent( nil )
				tbl:SetNoDraw( true )

				tbl.ClientChessTable = IsValid(tbl.ClientChessTable) and tbl.ClientChessTable or ClientsideModel( self.Models["hl2table"] )
				local ent = tbl.ClientChessTable

				if not tbl.PerformedChessTableSetup then
					ent:SetPos( tbl:GetPos()+TableFixupOffset )

					tbl:SetMoveType( MOVETYPE_NONE )
					tbl:PhysicsInit( SOLID_NONE )
					tbl:SetCollisionGroup( COLLISION_GROUP_WORLD )

					ent:SetMoveType( MOVETYPE_NONE )
					ent:PhysicsInit( SOLID_VPHYSICS )
					ent:SetCollisionGroup( COLLISION_GROUP_WEAPON )

					self:SetMoveType( MOVETYPE_NONE )
					self:PhysicsInit( SOLID_NONE )
					self:SetCollisionGroup( COLLISION_GROUP_WEAPON )

					tbl.PerformedChessTableSetup = true
				end

				tbl:SetModel( self.Models["hl2table"] )
				tbl:SetPos( ent:GetPos() )
				tbl:SetNoDraw( true )
				self:SetPos( ent:GetPos()+BoardFixupOffset )
			elseif IsValid( tbl.ClientChessTable ) then
				tbl.ClientChessTable:Remove()
				tbl.PerformedChessTableSetup = nil
			end
		end
	end
end

function ENT:GetPlayer( team )
	if (team=="White" or team==true) then
		return (self:GetWhitePlayer())
	else
		return (self:GetBlackPlayer())
	end
end
ENT.WagerCap = 2000000000

function ENT:SetOffer( team, amount )
	amount = (amount and amount >= 0) and math.floor( amount ) or -1
	self.WagerOffers = self.WagerOffers or {}
	self.WagerOffers[team] = amount >= 0 and amount or nil
	if team == "White" then self:SetWhiteWager( amount ) else self:SetBlackWager( amount ) end
	self:SetNWString( "ChessOffer" .. team, amount >= 0 and tostring( amount ) or "" )
end
function ENT:GetOffer( team )
	if self.WagerOffers then return self.WagerOffers[team] end
	local v = team == "White" and self:GetWhiteWager() or self:GetBlackWager()
	return (v and v >= 0) and v or nil
end
function ENT:PlayerElo( ply )
	if not IsValid(ply) then return 0 end
	if self.IsDraughts then return ply:GetDraughtsElo() end
	return ply:GetChessElo()
end

local AnnounceTag, AnnounceName, AnnounceText, AnnounceDim = Color(158,53,210), Color(235,235,235), Color(200,200,200), Color(150,150,150)
function ENT:Announce( icon, ... )
	if CLIENT then return end
	local tbl = { AnnounceTag, "[" .. self:GameName() .. "] " }
	local args = { ... }
	for i = 1, select( "#", ... ) do
		local v = args[i]
		if isentity(v) then
			tbl[#tbl+1] = AnnounceName
			tbl[#tbl+1] = IsValid(v) and v:Nick() or "Someone"
			if IsValid(v) then
				tbl[#tbl+1] = AnnounceDim
				tbl[#tbl+1] = " (" .. self:PlayerElo(v) .. ")"
			end
		elseif v ~= nil then
			tbl[#tbl+1] = AnnounceText
			tbl[#tbl+1] = tostring(v)
		end
	end
	net.Start( "Chess GameOver" )
		net.WriteTable( tbl )
		net.WriteString( icon or "" )
	net.SendPVS( self:GetPos() )
end

function ENT:FormatWager( amount )
	if self:GetPSWager() then return string.Comma( amount ) .. " points" end
	if DarkRP and DarkRP.formatMoney then return DarkRP.formatMoney( amount ) end
	return "$" .. string.Comma( amount )
end

function ENT:PotText()
	local v = self.WagerValue
	if not v or v <= 0 then return "" end
	return " Pot " .. self:FormatWager( v*2 ) .. "."
end

local RESULT_LOSS, RESULT_WIN, RESULT_DRAW, RESULT_VOID = 0, 1, 2, 3
function ENT:SendResult( ply, team, outcome, reason, opponent, before, payout, wager )
	if not (IsValid(ply) and ply:IsPlayer()) then return end

	local rank = 0
	if outcome ~= RESULT_VOID and Chess_GetRank then
		rank = tonumber( (Chess_GetRank( ply, self.IsDraughts and "Draughts" or "Chess" )) ) or 0
	end

	net.Start( "Chess Result" )
		net.WriteUInt( outcome, 2 )
		net.WriteUInt( reason or 0, 4 )
		net.WriteString( IsValid(opponent) and opponent:Nick() or (self.LeaverName or "") )
		net.WriteInt( before or 0, 17 )
		net.WriteInt( self:PlayerElo(ply), 17 )
		net.WriteUInt( math.Clamp(rank, 0, 65535), 16 )
		net.WriteDouble( payout or 0 )
		net.WriteDouble( wager or 0 )
		net.WriteBool( self:GetPSWager() )
		net.WriteBool( self.IsDraughts == true )
		net.WriteBool( team == "White" )
	net.Send( ply )
end

function ENT:DispatchResults( winner, reason, White, Black, WhiteBefore, BlackBefore, wager )
	if winner == "Error" and not wager then return end

	local w, b
	if winner == "White" then
		w, b = RESULT_WIN, RESULT_LOSS
	elseif winner == "Black" then
		w, b = RESULT_LOSS, RESULT_WIN
	elseif winner == "Error" then
		w, b = RESULT_VOID, RESULT_VOID
	else
		w, b = RESULT_DRAW, RESULT_DRAW
	end

	local function payout( outcome )
		if not wager then return 0 end
		if outcome == RESULT_WIN then return wager*2 end
		if outcome == RESULT_LOSS then return -wager end
		return 0
	end

	self:SendResult( White, "White", w, reason, Black, WhiteBefore, payout(w), wager )
	self:SendResult( Black, "Black", b, reason, White, BlackBefore, payout(b), wager )
end

function ENT:EndGame( winner, HideMsg, reason )
	self:SetChessState( CHESS_INACTIVE )
	self:SetPlaying( false )
	self:SetNWInt( "ChessPot", 0 )

	local White = self:GetPlayer( "White" )
	local Black = self:GetPlayer( "Black" )
	local held = self.EloBefore or {}
	self.EloBefore = nil
	local WhiteBefore, BlackBefore = held.White or self:PlayerElo( White ), held.Black or self:PlayerElo( Black )
	local wager = self.WagerValue
	timer.Simple( 0.5, function()
		if IsValid(White) then
			SetChessSeat( White )

			if IsValid(self) and White:GetVehicle()==self.WhiteSeat then White:ExitVehicle() end
		end
		if IsValid(Black) then
			SetChessSeat( Black )

			if IsValid(self) and Black:GetVehicle()==self.BlackSeat then Black:ExitVehicle() end
		end
	end)

	self:SetWhitePlayer( NULL )
	self:SetBlackPlayer( NULL )

	local winnings = (self.WagerValue or 0)*2
	if IsValid( White ) then
		if winner=="White" then
			if IsValid(Black) then White:ChessWin( Black ) end
			if self.WagerValue then
				if self:GetPSWager() then
					White:PS_GivePoints( winnings )
				else
					if White.addMoney then White:addMoney( winnings, "Chess Wager Win Payout" ) else White:SetDarkRPVar( "money", (White:getDarkRPVar( "money" ) or 0) + winnings ) end
				end
			end
		elseif winner~="Black" then
			if winner~="Error" and IsValid(Black) then White:ChessDraw( Black ) end
			if self.WagerValue then
				if self:GetPSWager() then
					White:PS_GivePoints( self.WagerValue )
				else
					if White.addMoney then White:addMoney( self.WagerValue, "Chess Wager Draw Refund" ) else White:SetDarkRPVar( "money", (White:getDarkRPVar( "money" ) or 0) + self.WagerValue ) end
				end
			end
		end
	end
	if IsValid( Black ) then
		if winner=="Black" then
			if IsValid(White) then Black:ChessWin( White ) end
			if self.WagerValue then
				if self:GetPSWager() then
					Black:PS_GivePoints( winnings )
				else
					if Black.addMoney then Black:addMoney( winnings, "Chess Wager Win Payout" ) else Black:SetDarkRPVar( "money", (Black:getDarkRPVar( "money" ) or 0) + winnings ) end
				end
			end
		elseif winner~="White" then
			if self.WagerValue then
				if self:GetPSWager() then
					Black:PS_GivePoints( self.WagerValue )
				else
					if Black.addMoney then Black:addMoney( self.WagerValue, "Chess Wager Draw Refund" ) else Black:SetDarkRPVar( "money", (Black:getDarkRPVar( "money" ) or 0) + self.WagerValue ) end
				end
			end
		end
	end
	self.WagerValue = nil

	self:DispatchResults( winner, reason, White, Black, WhiteBefore, BlackBefore, wager )
	self.LeaverName = nil
end
function ENT:DoCapture( square, EndLet, EndNum )
	if not square then return end

	table.Empty( self.RepetitionTable )
	self:SetRepetition( false )

	self:SetMoveCount( 0 )

	local class = square.Class

	local made = false
	local CapLet,CapNum
	if square.Team=="White" then
		for i=CHESS_BCAP1,CHESS_BCAP2 do
			for n=1,8 do
				local CapSq = self:GetSquare( i, n )
				if not CapSq then
					self.Pieces[i][n] = {Team="White", Class=class, Moved=false}
					CapSq = self.Pieces[i][n]

					made = true
					CapLet,CapNum = i,n
					break
				end
			end
			if made then break end
		end
	else
		for i=CHESS_WCAP1,CHESS_WCAP2 do
			for n=1,8 do
				local CapSq = self:GetSquare( i, n )
				if not CapSq then
					self.Pieces[i][n] = {Team="Black", Class=class, Moved=false}
					CapSq = self.Pieces[i][n]

					made = true
					CapLet,CapNum = i,n
					break
				end
			end
			if made then break end
		end
	end

	return {From={EndLet,EndNum}, To={CapLet,CapNum}}
end

function ENT:CheckForCheck( tbl, CheckWhite )
	if not tbl then return true end

	local king, KingLet, KingNum
	for GridLet,File in pairs(tbl) do
		for GridNum,square in pairs(File) do
			if square and self:SquareClass(square)=="King" and ((CheckWhite and self:SquareTeam(square)=="White") or ((not CheckWhite) and self:SquareTeam(square)=="Black")) then
				king = square
				KingLet = GridLet
				KingNum = GridNum
				break
			end
		end
		if king then break end
	end
	if not king then return true end

	for GridLet,File in pairs(tbl) do
		for GridNum,square in pairs(File) do
			if square and ((CheckWhite and self:SquareTeam(square)=="Black") or ((not CheckWhite) and self:SquareTeam(square)=="White")) then
				local Moves = self:GetMove( GridLet, GridNum, true, tbl )
				if Moves[KingLet] and Moves[KingLet][KingNum] then return true end
			end
		end
	end

	return false
end
function ENT:IsCheckmate( CheckWhite )

	for GridLet,File in pairs(self.Pieces) do
		for GridNum,square in pairs(File) do
			if square and ((CheckWhite and self:SquareTeam(square)=="White") or ((not CheckWhite) and self:SquareTeam(square)=="Black")) then
				local Moves = self:GetMove( GridLet, GridNum, false, tbl )
				for MoveLet,File in pairs(Moves) do
					if table.Count(File)>0 then return false end
				end
			end
		end
	end

	return true
end
function ENT:NoMaterialCheck()
	local BlackMat = {}
	local WhiteMat = {}

	for GridLet,File in pairs(self.Pieces) do
		if GridLet==CHESS_WCAP1 or GridLet==CHESS_WCAP2 or GridLet==CHESS_BCAP1 or GridLet==CHESS_BCAP2 then continue end
		for GridNum,square in pairs(File) do
			if square then
				local IsWhite = self:SquareTeam(square)=="White"
				local Class = self:SquareClass(square)
				if Class=="Queen" or Class=="Rook" or Class=="Pawn" then return false end
				if Class=="King" then continue end

				if IsWhite then
					table.insert( WhiteMat, {Square=square, Class=Class, GridLet=GridLet, GridNum=GridNum} )
				else
					table.insert( BlackMat, {square=square, Class=Class, GridLet=GridLet, GridNum=GridNum} )
				end
			end
		end
	end

	if #BlackMat==0 and #WhiteMat==0 then return true end
	if #BlackMat==1 and #WhiteMat==0 and (BlackMat[1].Class=="Bishop" or BlackMat[1].Class=="Knight") then return true end
	if #BlackMat==0 and #WhiteMat==1 and (WhiteMat[1].Class=="Bishop" or WhiteMat[1].Class=="Knight") then return true end

	local BishopCol
	for i=1,#BlackMat do
		if BlackMat[i].Class~="Bishop" then return false end
		if not BishopCol then BishopCol = self:SquareColor(BlackMat[i].GridLet,BlackMat[i].GridNum) end
		if BishopCol~=self:SquareColor(BlackMat[i].GridLet,BlackMat[i].GridNum) then return false end
	end
	for i=1,#WhiteMat do
		if WhiteMat[i].Class~="Bishop" then return false end
		if not BishopCol then BishopCol = self:SquareColor(WhiteMat[i].GridLet,WhiteMat[i].GridNum) end
		if BishopCol~=self:SquareColor(WhiteMat[i].GridLet,WhiteMat[i].GridNum) then return false end
	end

	return true
end

function table.EqualsTable( CheckTable, MatchTable, depth )
	if not (CheckTable and MatchTable) then return false end
	depth = depth or 1
	if depth>=15 then error("Unable to match tables: Tables too deep!") end

	if table.Count( CheckTable ) ~= table.Count( MatchTable ) then return false end
	for k,v in pairs( CheckTable ) do
		if type(v)=="table" then
			if type(MatchTable[k])~="table" then return false end
			if not table.EqualsTable( v, MatchTable[k], depth+1 ) then return false end
		elseif type(v)=="Entity" then
		else
			if MatchTable[k]~=v then return false end
		end
	end
	return true
end
function ENT:DoRepetition()
	local Pieces = self.Pieces
	local WKing = self:GetSquare( "d", 1 )
	local BKing = self:GetSquare( "d", 8 )
	local WCQ, WCK = self:CastlingCheck( WKing, true )
	local BCQ, BCK = self:CastlingCheck( BKing, false )
	for _,Saved in pairs( self.RepetitionTable ) do
		if table.EqualsTable( Saved.Pieces, Pieces ) and Saved.WCQ==WCQ and Saved.WCK==WCK and Saved.BCQ==BCQ and Saved.BCK==BCK then
			Saved.Count = Saved.Count+1
			if Saved.Count>=3 then self:SetRepetition( true ) end
			return
		end
	end
	self:SetRepetition( false )

	table.insert( self.RepetitionTable, {
		WCQ = WCQ, WCK = WCK, BCQ = BCQ, BCK = BCK,
		Pieces = table.Copy( Pieces ), Count = 1
	})
end

function ENT:DoMove( StartLet, StartNum, EndLet, EndNum )
	if CLIENT then return end
	if not (StartLet and EndLet and StartNum and EndNum) then return end
	if (StartLet==EndLet) and (StartNum==EndNum) then return end

	local Start = self:GetSquare( StartLet, StartNum )
	if not Start then return end

	local Moves = self:GetMove( StartLet, StartNum )
	if not Moves[EndLet][EndNum] then return end
	local Move = Moves[EndLet][EndNum]

	self:SetWhitePassant( 0 )
	self:SetBlackPassant( 0 )
	self:SetRepetition( false )

	self:SetMoveCount( ((Start.Class=="Pawn") and 0) or self:GetMoveCount()+1 )
	local IgnoreRepetition

	local CapMove
	if Move=="PAWNDOUBLE" then
		if Start.Team=="White" then
			self:SetWhitePassant( PassantFlags[NumToLetter[StartLet]] )
		else
			self:SetBlackPassant( PassantFlags[NumToLetter[StartLet]] )
		end
	elseif Move=="ENPASSANT" then
		local Take = self:GetSquare( EndLet, StartNum )
		if Take and Take.Class then
			CapMove = self:DoCapture( Take, EndLet, StartNum )
		end
		self.Pieces[EndLet][StartNum] = nil
		IgnoreRepetition = true
	elseif Move=="CASTLEKINGSIDE" then
		CapMove = self:DoMove( "h", StartNum, "f", StartNum )
	elseif Move=="CASTLEQUEENSIDE" then
		CapMove = self:DoMove( "a", StartNum, "d", StartNum )
	end

	local End = self:GetSquare( EndLet, EndNum )
	if not End then
		self.Pieces[EndLet] = self.Pieces[EndLet] or {}
		self.Pieces[EndLet][EndNum] = self.Pieces[EndLet][EndNum] or {}
		End = self.Pieces[EndLet][EndNum]
	end
	if End.Class then
		CapMove = self:DoCapture( End, EndLet, EndNum )
	end

	End.Team=Start.Team
	End.Class=Start.Class
	End.Moved=true

	self.Pieces[StartLet][StartNum] = nil

	local ply = self:GetPlayer( End.Team )
	if (EndNum==1 or EndNum==8) and End.Class=="Pawn" and IsValid(ply) then
		net.Start( "Chess PromotionSelection" )
			net.WriteInt( NumToLetter[EndLet], 5 )
		net.Send( ply )
		self:SetChessState( End.Team=="White" and CHESS_WHITEPROMO or CHESS_BLACKPROMO )
	else
		self:SetChessState( End.Team=="White" and CHESS_BLACKMOVE or CHESS_WHITEMOVE )
	end

	local move = {From={StartLet,StartNum},To={EndLet,EndNum}}
	self:Update( move, CapMove )

	local IsCheck = self:CheckForCheck( self.Pieces, End.Team~="White" )
	local Checkmate = self:IsCheckmate( End.Team~="White" )
	if IsCheck and Checkmate then
		local Winner = self:GetPlayer( End.Team )
		local Loser = self:GetPlayer( End.Team=="White" and "Black" or "White" )
		self:Announce( "icon16/medal_gold_2.png", Winner, " checkmated ", Loser, "." .. self:PotText() )
		self:EndGame( End.Team, nil, 1 )

		return
	elseif Checkmate then
		self:Announce( "icon16/medal_silver_1.png", self:GetPlayer( "White" ), " and ", self:GetPlayer( "Black" ), " drew by stalemate." )
		self:EndGame( nil, nil, 2 )

		return
	end

	local NoMaterial = self:NoMaterialCheck()
	if NoMaterial then
		self:Announce( "icon16/medal_silver_1.png", self:GetPlayer( "White" ), " and ", self:GetPlayer( "Black" ), " drew. Not enough pieces left to mate." )
		self:EndGame( nil, nil, 3 )

		return
	end

	if IgnoreRepetition then
		self:SetRepetition( false )
	else
		self:DoRepetition()
	end
	return move
end
function ENT:GetElo( ply )
	return IsValid(ply) and " ("..ply:GetChessElo()..")" or ""
end
function ENT:GameName()
	return self.Game or "a board game"
end

if CLIENT then
	local EntMeta = FindMetaTable("Entity")
	local PlyGetNWBool = EntMeta.GetNWBool
	local EntGetNWEntity = EntMeta.GetNWEntity
	local FrameNumber = FrameNumber
	local LocalPlayer = LocalPlayer
	local IsValid = IsValid

	local TagCol, TextCol = Color(158,53,210), Color(200,200,200)

	for _, cls in ipairs( {"ent_chess_board", "ent_draughts_board"} ) do
		for _, ent in ipairs( ents.FindByClass( cls ) ) do
			if IsValid( ent.ChessPanel ) then ent.ChessPanel:Remove() end
			if IsValid( ent.WagerPanel ) then ent.WagerPanel:Remove() end
		end
	end

	local function EndSpec(board)
		if IsValid(LocalPlayer()) then
			if LocalPlayer().Chess_Spectating==board then
				LocalPlayer().Chess_Spectating = nil
			end
		end

		if not IsValid(board) then return end

		if board.SpectatingTable then MutinyChat.AddText("Chess",  TagCol, "[" .. board:GameName() .. "] ", TextCol, "You stopped watching." ) end
		board.SpectatingTable = false
	end
	function ENT:EndSpectating()
		EndSpec(self)
	end

	local ChessPanel
	function ENT:Refresh()
		for GridLet,column in pairs( self.Pieces ) do
			for GridNum,square in pairs( column ) do
				if (not IsValid( square.Ent )) or (NumToLetter[square.Ent:GetGridLet()]~=GridLet) or (square.Ent:GetGridNum()~=GridNum) then
					column[GridNum] = nil
				end
			end
		end
	end

	function ENT:RequestMove( StartLet, StartNum, EndLet, EndNum)
		if not (StartLet and StartNum and EndLet and EndNum) then return end

		net.Start( "Chess ClientRequestMove" )
			net.WriteInt( StartLet+1, 5 )
			net.WriteInt( 8-StartNum, 5 )
			net.WriteInt( EndLet+1, 5 )
			net.WriteInt( 8-EndNum, 5 )
		net.SendToServer()
	end

	function ENT:CreateChessPanel()
		EndSpec(self)
		return MutinyHUD.ChessUI.OpenHUD( self )
	end

	local IsInChess, ScreenPos, ScreenAng, ActiveBoard
	local function ChessSeatCam( ply, pos, ang, fov, nearz, farz )
		if ply:GetNWBool( "IsInChess", false ) or IsValid(ply.Chess_Spectating) then
			ActiveBoard = nil
			if ply:GetNWBool( "IsInChess", false ) then
				ActiveBoard = ply:GetNWEntity( "ActiveChessBoard", nil )
			else
				ActiveBoard = ply.Chess_Spectating
			end
			if not IsValid(ActiveBoard) then return end

			if ply:GetNWBool( "IsInChess", false ) then
				if not IsValid(ChessPanel) then
					ChessPanel = IsValid(ActiveBoard.ChessPanel) and ActiveBoard.ChessPanel or ActiveBoard:CreateChessPanel()
					ActiveBoard.ChessPanel = ChessPanel
				end
			end

			local ViewPos = ActiveBoard:GetPos() + Vector(0,0,30)
			if ply.Chess_Spectating then
				ply.Chess_ViewAngle = ply.Chess_ViewAngle or ActiveBoard:GetRight()*-20

				local ctime = RealTime()
				local delta = ctime - (ActiveBoard.LastCameraUpdate or ctime)
				ActiveBoard.LastCameraUpdate = ctime

				ply.Chess_ViewMomentum = ply.Chess_ViewMomentum or math.random(-100,100)

				ply.Chess_ViewAngle:Rotate( Angle(0,ply.Chess_ViewMomentum*delta,0) )
				ply.Chess_ViewMomentum = math.Approach( ply.Chess_ViewMomentum, 0, delta*150 )

				local hovered = vgui.GetHoveredPanel()
				local IsMouseDown = input.IsMouseDown( MOUSE_LEFT ) and not (IsValid(hovered) and hovered~=vgui.GetWorldPanel())
				local MouseClick = IsMouseDown and (not ActiveBoard.WasMouseDown)

				local mouseX = gui.MouseX()

				if IsMouseDown and not MouseClick then
					ply.Chess_ViewMomentum = ((ActiveBoard.LastX or mouseX) - mouseX) * delta * 500
				end

				ActiveBoard.LastX = mouseX
				ActiveBoard.WasMouseDown = IsMouseDown

				ViewPos = ViewPos + ply.Chess_ViewAngle
			elseif ply==ActiveBoard:GetBlackPlayer() then
				ViewPos = ViewPos + ActiveBoard:GetRight() * (ActiveBoard.FlipView and (-20) or 20)
			else
				ViewPos = ViewPos + ActiveBoard:GetRight() * (ActiveBoard.FlipView and 20 or (-20))
			end

			local ViewAng = (ActiveBoard:GetPos()-ViewPos):Angle()
			if input.IsKeyDown( KEY_LALT ) then
				ViewAng = ang
				gui.EnableScreenClicker(false)
			else
				gui.EnableScreenClicker(true)
			end
			local view = {
				origin = ViewPos,
				angles = ViewAng,
				fov = fov,
				znear = nearz,
				zfar = farz,
				drawviewer = true,
			}

			IsInChess = true
			ScreenPos = ViewPos
			ScreenAng = ViewAng

			return view
		elseif IsInChess then
			gui.EnableScreenClicker(false)

			IsInChess = false
			ScreenPos = nil
			ScreenAng = nil
			ActiveBoard = nil
		else
			if IsValid( ChessPanel ) then ChessPanel:Remove() end
			IsInChess = false
			ScreenPos = nil
			ScreenAng = nil
			ActiveBoard = nil
		end
	end
	hook.Add( "CalcView", "ChessBoardSeatCam", ChessSeatCam )

	function ENT:ResetHighlights()
		self.Highlight = {-1,-1}
		self.Selected = {-1,-1}
		self.Moves = {}
	end

	function ENT:TraceSquare( origin, dir )
		if not (origin and dir) then return -1,-1 end
		local hit = util.IntersectRayWithPlane( origin, dir, self:LocalToWorld( self.TopLeft ), self:GetForward() )
		if not hit then return -1,-1 end

		local pos = self:WorldToLocal( hit )
		local i = math.floor( (pos[3]-self.TopLeft[3]) / self.RealW )
		local n = math.floor( (pos[2]-self.TopLeft[2]) / self.RealH )
		if i<0 or i>7 or n<0 or n>7 then return -1,-1 end

		return i,n
	end

	function ENT:ClickSquare( i, n )
		if not (i and n) or i<0 or n<0 or i>7 or n>7 then
			self:ResetHighlights()
			return
		end

		local lp = LocalPlayer()
		local seat = (lp==self:GetWhitePlayer() and "White") or (lp==self:GetBlackPlayer() and "Black") or nil
		if not seat then return end

		if self.Selected and self.Selected[1]>=0 and self:GetTableGrid( self.Moves, i, n ) then
			self:RequestMove( self.Selected[1], self.Selected[2], i, n )
			self:ResetHighlights()
			return
		end

		if self.Selected and self.Selected[1]==i and self.Selected[2]==n then
			self:ResetHighlights()
			return
		end

		self:ResetHighlights()
		local square = self:GetTableGrid( self.Pieces, i, n )
		if square and square.Team==seat then
			self.Selected = {i,n}
			self.Moves = self:GetMove( NumToLetter[i+1], 8-n )
		end
	end

	hook.Add( "GUIMousePressed", "Chess BoardClick", function( code, aim )
		if code~=MOUSE_LEFT then return end
		if not (IsValid(ActiveBoard) and ScreenPos) then return end
		if IsValid(Chess_2DDermaPanel) then return end

		local i,n = ActiveBoard:TraceSquare( ScreenPos, aim )
		ActiveBoard:ClickSquare( i, n )
	end)

	local GridCvar = GetConVar( "chess_gridletters" )
	function ENT:DrawTableLabel( lp, dist )
		local white, black = self:GetWhitePlayer(), self:GetBlackPlayer()
		local line, sub
		if self:GetPlaying() then
			line = (IsValid(white) and white:Nick() or "White") .. "  vs  " .. (IsValid(black) and black:Nick() or "Black")
			sub = "Press E on the table to watch"
		elseif IsValid(white) or IsValid(black) then
			line = "Waiting for an opponent"
			sub = "Sit in the empty chair to play"
		else
			line = "Free table"
			sub = "Sit in a chair to play"
		end

		local alpha = math.Clamp( (62500-dist)/20000, 0, 1 )
		if alpha<=0 then return end

		local pos = self:GetPos() + Vector(0,0,18)
		local ang = Angle( 0, lp:EyeAngles().y-90, 90 )

		local pot = self:GetNWInt( "ChessPot", 0 )
		cam.Start3D2D( pos, ang, 0.08 )
			surface.SetAlphaMultiplier( alpha )
			MutinyHUD.ChessUI.PaintTableLabel( 0, 0, self:GameName(), line, sub, pot>0 and MutinyHUD.ChessUI.Money( pot*2, self:GetPSWager() ) or nil )
			surface.SetAlphaMultiplier( 1 )
		cam.End3D2D()
	end

	function ENT:Draw()
		local lp = LocalPlayer()
		local dist = IsValid(lp) and lp:GetPos():DistToSqr(self:GetPos()) or 0
		if dist > 1000000 then
			self:DrawModel()
			return
		end

		if self.IsInCheck then
			if not self.PlayedCheckSound then
				if not IsValid(Chess_2DDermaPanel) then sound.Play( self.CheckSound, self:GetPos() ) end
				self.PlayedCheckSound = true
			end
		else
			self.PlayedCheckSound = nil
		end

		local ctime = CurTime()

		if (self.LastReScaleTime or 0)+10<ctime then self:EnableMatrix("RenderMultiply", ChessScale) self.LastReScaleTime=ctime end

		if not self.PiecesEnts then
			self.PiecesEnts = {}
			for i=1,16 do
				self.PiecesEnts[i] = ClientsideModel( self.Models["WhitePawn"] )
				self.PiecesEnts[i]:SetNoDraw( true )
				self.PiecesEnts[i]:EnableMatrix( "RenderMultiply", ChessScale )
			end
		end

		if FrameTime()>=0.33 and not self.SpectatingTable then
			if self.FPSFailTimeout and self.FPSFailTimeout<ctime then
				self.FPSFailCount = 0
			end

			if (not self.FPSNextCheck) or self.FPSNextCheck<=ctime then
				self.FPSNextCheck = ctime+0.1
				self.FPSFailTimeout = ctime+2
				self.FPSFailCount = (self.FPSFailCount or 0)+1
				if self.FPSFailCount>=30 then
					self.LowFPSCheck = ctime+5
				end
			end
		end
		local InChessGame = PlyGetNWBool(lp, "IsInChess", false)

		if self:GetPos()~=self.LastSquaresUpdatePos then
			self:RefreshSquares()
		end

		if InChessGame or self.SpectatingTable or (not (self.LowFPSCheck and self.LowFPSCheck>ctime)) then
			local i=0
			for let,column in pairs( self.Pieces ) do
				for num,square in pairs( column ) do
					if not (square.Team and square.Class) then continue end
					i=(i or 0)+1
					local pos = self:GetSquarePos( let, num )

					if square.Moving and square.MoveStart then
						local delta = math.Clamp( (RealTime()-square.MoveStart)/self.MoveTime, 0,1 )
						if delta==1 or (not delta) then
							square.Moving = false
							if not IsValid(Chess_2DDermaPanel) then sound.Play( self.MoveSound, pos ) end
						else
							local Height = (delta*6)>=3 and (6-(delta*6)) or (delta*6)
							pos = Vector(
								square.MoveFrom[1] + (pos[1]-square.MoveFrom[1])*delta,
								square.MoveFrom[2] + (pos[2]-square.MoveFrom[2])*delta,
								pos[3] + Height
							)
						end
					end

					local pe = self.PiecesEnts[i]
					if not IsValid( pe ) then
						pe = ClientsideModel( self.Models["WhitePawn"] )
						pe:SetNoDraw( true )
						pe:EnableMatrix( "RenderMultiply", ChessScale )
						self.PiecesEnts[i] = pe
					end
					local mdl = self.Models[ square.Team .. square.Class ]
					if pe:GetPos()~=pos then pe:SetPos( pos ) end
					if pe:GetModel()~=mdl then
						pe:SetModel( mdl )
					end
					pe:DrawModel()
					if self.DrawDouble and self.DrawDouble[ square.Class ] then
						pe:SetModel( self.Models[ "dama" ] )
						pe:SetModel( mdl )
						pe:SetPos( pos + Vector(0,0,(pe:OBBMaxs()[3]-pe:OBBMins()[3])*0.1225) )
						pe:DrawModel()
					end
				end
			end
		end
		self:DrawModel()

		if ActiveBoard~=self then
			self.Highlight = nil
			self.Selected = nil
			self.Moves = nil
			self.FlipView = false

			if dist<62500 and not InChessGame and IsValid(lp) then self:DrawTableLabel( lp, dist ) end
			return
		end
		if IsValid(Chess_2DDermaPanel) then return end

		local seat = (lp==self:GetWhitePlayer() and "White") or (lp==self:GetBlackPlayer() and "Black") or nil
		self.Highlight = self.Highlight or {-1,-1}
		self.Selected = self.Selected or {-1,-1}
		self.Moves = self.Moves or {}

		if seat and ScreenPos and vgui.CursorVisible() then
			local hi, hn = self:TraceSquare( ScreenPos, gui.ScreenToVector( gui.MouseX(), gui.MouseY() ) )
			self.Highlight[1], self.Highlight[2] = hi, hn
		else
			self.Highlight[1], self.Highlight[2] = -1, -1
		end

		local flip = (seat=="Black") ~= (self.FlipView==true)
		local pos = self:LocalToWorld( self.TopLeft )
		local ang = self:GetUp():Angle()
		if flip then
			pos = pos + ang:Forward()*(self.SquareW*0.4) + ang:Right()*(self.SquareH*0.4)
			ang:RotateAroundAxis( ang:Up(), 180 )
		end

		cam.Start3D2D( pos, ang, 0.05 )
			MutinyHUD.ChessUI.DrawSquares( self, self.SquareW, self.SquareH, {
				flip = flip, coords = GridCvar and GridCvar:GetBool(), seat = seat,
				active = seat~=nil and MutinyHUD.ChessUI.TurnTeam( self )==seat, font = "JobCreator:20",
			})
		cam.End3D2D()
	end

	function ENT:GetSpectateUse(ply,key)
		if ply~=LocalPlayer() then return end
		if key~=IN_USE then return end
		if input.IsMouseDown( MOUSE_LEFT ) then return end

		if CurTime()<(self.Spec_LastPoll or 0)+1 then return end
		self.Spec_LastPoll = CurTime()

		if ply==self:GetWhitePlayer() or ply==self:GetBlackPlayer() then
			EndSpec(self)
			return
		end

		local tr = util.TraceLine( {start=ply:EyePos(), endpos=ply:EyePos()+(ply:GetAimVector()*150), filter=ply} )
		if not (tr.Hit and IsValid(tr.Entity)) then EndSpec(self) return end
		if (tr.Entity~=self:GetTableEnt()) then EndSpec(self) return end

		if not self.SpectatingTable then
			MutinyChat.AddText("Chess",  TagCol, "[" .. self:GameName() .. "] ", TextCol, "You are watching this game. Press E again to stop." )
		end
		self.SpectatingTable = true
		ply.Chess_Spectating = self

		MutinyHUD.ChessUI.OpenHUD( self, true )
	end

	local function CleanupPlayerDraw(ply)
		if ply.Chess_OldCol then
			ply:SetColor( ply.Chess_OldCol )
			ply.Chess_OldCol = nil
		end
		if ply.Chess_OldRenderMode then
			ply:SetRenderMode( ply.Chess_OldRenderMode )
			ply.Chess_OldRenderMode = nil
		end
	end
	local _chessCheckFrame = 0
	local _isInChess = false
	local _chessTransCol = Color(255,255,255,50)
	function ENT:PrePlayerDraw(ply)
		local frame = FrameNumber()
		if frame ~= _chessCheckFrame then
			_chessCheckFrame = frame
			local client = LocalPlayer()
			_isInChess = IsValid(client) and PlyGetNWBool(client, "IsInChess", false)
		end

		if not _isInChess then
			if (ply.Chess_OldCol or ply.Chess_OldRenderMode) and IsValid(ply) then
				CleanupPlayerDraw(ply)
			end
			return
		end

		if not IsValid(ply) then return end

		local board = EntGetNWEntity( ply, "ActiveChessBoard", nil )
		if board~=self then return end

		local c = ply:GetColor()
		ply.Chess_OldCol = ply.Chess_OldCol or c
		ply.Chess_OldRenderMode = ply.Chess_OldRenderMode or ply:GetRenderMode()

		_chessTransCol.r = c.r
		_chessTransCol.g = c.g
		_chessTransCol.b = c.b
		ply:SetColor( _chessTransCol )
		ply:SetRenderMode( RENDERMODE_TRANSALPHA )
	end

	net.Receive( "Chess GameOver", function()
		local tbl = net.ReadTable()
		local emote = net.ReadString()
		if HatsChat then
			local Mat
			if emote and emote~="" then
				Mat = Material(emote)
			end
			if (not Mat) then
				Mat = Material( "icon16/controller.png" )
			end
			if not Mat:IsError() then
				table.insert(tbl, 1, {"LINEICON", Icon=Mat} )
			end
		end
		MutinyChat.AddText("Chess",  unpack( tbl ) )
	end)

	net.Receive( "Chess PromotionSelection", function()
		local File = net.ReadInt( 5 )
		local board = LocalPlayer():GetNWEntity( "ActiveChessBoard", nil )
		MutinyHUD.ChessUI.OpenPromotion( board, File )
	end)

	net.Receive( "Chess Seat", function()
		local on = net.ReadBool()
		local board = net.ReadEntity()
		local lp = LocalPlayer()
		if not IsValid(lp) then return end
		lp:SetNWBool( "IsInChess", on )
		lp:SetNWEntity( "ActiveChessBoard", on and board or NULL )
	end)

	net.Receive( "Chess Result", function()
		local data = {}
		data.outcome = net.ReadUInt( 2 )
		data.reason = net.ReadUInt( 4 )
		data.opp = net.ReadString()
		data.before = net.ReadInt( 17 )
		data.after = net.ReadInt( 17 )
		data.rank = net.ReadUInt( 16 )
		data.payout = net.ReadDouble()
		data.wager = net.ReadDouble()
		data.ps = net.ReadBool()
		data.draughts = net.ReadBool()
		data.team = net.ReadBool() and "White" or "Black"
		MutinyHUD.ChessUI.ShowResult( data )
	end)

	net.Receive( "Chess Update", function()
		local board = net.ReadEntity()
		local pieces = net.ReadTable()

		local Move1 = net.ReadTable()
		local Move2 = net.ReadTable()

		if IsValid(board) and pieces then
			local old = board.Pieces
			board.Pieces = pieces
			if Move1.To then
				if Move1.From then
					board.Pieces[Move1.To[1]][Move1.To[2]].Moving = true
					board.Pieces[Move1.To[1]][Move1.To[2]].MoveStart = RealTime()
					board.Pieces[Move1.To[1]][Move1.To[2]].MoveFrom = board:GetSquarePos( Move1.From[1],Move1.From[2] )
					if isstring(Move1.From[1]) and isstring(Move1.To[1]) then
						board.LastMove = {From={Move1.From[1],Move1.From[2]}, To={Move1.To[1],Move1.To[2]}}
					end
				elseif not IsValid(Chess_2DDermaPanel) then
					sound.Play( board.MoveSound, board:GetSquarePos( Move1.To[1],Move1.To[2]) or board:GetPos() )
				end
			else
				board.LastMove = nil
			end
			if Move2.To then
				if Move2.From then
					board.Pieces[Move2.To[1]][Move2.To[2]].Moving = true
					board.Pieces[Move2.To[1]][Move2.To[2]].MoveStart = RealTime()
					board.Pieces[Move2.To[1]][Move2.To[2]].MoveFrom = board:GetSquarePos( Move2.From[1],Move2.From[2] )
				elseif not IsValid(Chess_2DDermaPanel) then
					sound.Play( board.MoveSound, board:GetSquarePos( Move2.To[1],Move2.To[2]) or board:GetPos()  )
				end
			end

			board.CheckSquare = nil
			if Move1.To and board.Pieces and board.Pieces[Move1.To[1]] and board.Pieces[Move1.To[1]][Move1.To[2]] then
				local mover = board.Pieces[Move1.To[1]][Move1.To[2]].Team
				board.IsInCheck = board:CheckForCheck( board.Pieces, mover~="White" )
				if board.IsInCheck and not board.IsDraughts then
					local target = mover=="White" and "Black" or "White"
					for let, column in pairs( board.Pieces ) do
						if isstring(let) then
							for num, sq in pairs( column ) do
								if sq.Class=="King" and sq.Team==target then board.CheckSquare = {let, num} end
							end
						end
					end
				end
			else
				board.IsInCheck = false
			end

			if board.Selected and board.Selected[1]>=0 then
				board.Moves = board:GetMove( NumToLetter[board.Selected[1]+1], 8-board.Selected[2] )
			end

			if MutinyHUD.ChessUI.OnUpdate then MutinyHUD.ChessUI.OnUpdate( board, old, Move1, Move2 ) end
		end
	end)
end
if SERVER then
	local F = MutinyNet.Field
	local SQUARE = F.Int( 5, 1, 8 )
	MutinyNet.Receive( "Chess ClientRequestMove", { SQUARE, SQUARE, SQUARE, SQUARE }, function( ply, a, b, c, d )
		if not (ply:GetNWBool( "IsInChess", false )) then return end

		local board = ply:GetNWEntity( "ActiveChessBoard", nil )
		if not IsValid(board) then return end

		local IsWhite = (ply==board:GetWhitePlayer())
		if (not IsWhite) and ply~=board:GetBlackPlayer() then return end

		if (not cvars.Bool( "chess_debug" )) and ((IsWhite and board:GetChessState()~=CHESS_WHITEMOVE) or ((not IsWhite) and board:GetChessState()~=CHESS_BLACKMOVE)) then return end

		local StartLet, StartNum =	NumToLetter[a], b
		local EndLet, EndNum =		NumToLetter[c], d

		local StartSquare = board:GetSquare( StartLet, StartNum )
		if not StartSquare then return end

		if (not cvars.Bool( "chess_debug" )) and ((IsWhite and board:SquareTeam(StartSquare)~="White") or ((not IsWhite) and board:SquareTeam(StartSquare)~="Black")) then return end

		if IsWhite and board:GetDrawOffer()==PLAYER_WHITE then
			board:SetDrawOffer( PLAYER_NONE )
		elseif (not IsWhite) and board:GetDrawOffer()==PLAYER_BLACK then
			board:SetDrawOffer( PLAYER_NONE )
		end

		board:DoMove( StartLet, StartNum, EndLet, EndNum )
	end, { rate = 5, burst = 10 } )

	MutinyNet.Receive( "Chess DrawOffer", {}, function( ply )
		if not (ply:GetNWBool( "IsInChess", false )) then return end

		local board = ply:GetNWEntity( "ActiveChessBoard", nil )
		if not IsValid(board) then return end

		local IsWhite = (ply==board:GetWhitePlayer())
		if (not IsWhite) and ply~=board:GetBlackPlayer() then return end
		if not board:GetPlaying() then return end

		if board:GetDrawOffer()==(IsWhite and PLAYER_BLACK or PLAYER_WHITE) then
			board:Announce( "icon16/medal_silver_1.png", board:GetPlayer( "White" ), " and ", board:GetPlayer( "Black" ), " agreed a draw." )
			board:EndGame( nil, nil, 7 )
		else
			board:SetDrawOffer( IsWhite and PLAYER_WHITE or PLAYER_BLACK )

		end
	end, { rate = 2, burst = 5 } )
	MutinyNet.Receive( "Chess ClientCallDraw", { F.UInt( 2 ) }, function( ply, DrawType )
		if not (ply:GetNWBool( "IsInChess", false )) then return end

		local board = ply:GetNWEntity( "ActiveChessBoard", nil )
		if not IsValid(board) then return end

		local IsWhite = (ply==board:GetWhitePlayer())
		if (not IsWhite) and ply~=board:GetBlackPlayer() then return end

		if DrawType==CHESS_DRAW_50 then
			if not cvars.Bool("chess_limitmoves") then ply:ChatPrint(MutinyChat.Format("Chess",  "The 50 move rule is off on this server." )) return end
			if board:GetMoveCount()<50 then ply:ChatPrint(MutinyChat.Format("Chess",  "You can claim this after 50 moves without a pawn move or capture." )) return end
			board:Announce( "icon16/medal_bronze_1.png", ply, " claimed a draw against ", IsWhite and board:GetPlayer( "Black" ) or board:GetPlayer( "White" ), " by the 50 move rule." )
			board:EndGame( nil, nil, 8 )
		elseif DrawType==CHESS_DRAW_3 then
			if not board:GetRepetition() then ply:ChatPrint(MutinyChat.Format("Chess",  "You can claim this when the same position comes up three times." )) return end
			board:Announce( "icon16/medal_bronze_1.png", ply, " claimed a draw against ", IsWhite and board:GetPlayer( "Black" ) or board:GetPlayer( "White" ), " by repetition." )
			board:EndGame( nil, nil, 9 )
		end
	end, { rate = 2, burst = 5 } )

	local PromotionClass = {["Queen"] = true, ["Bishop"] = true, ["Rook"] = true, ["Knight"] = true}
	MutinyNet.Receive( "Chess PromotionSelection", { F.String( 16 ), F.Int( 5, 1, 8 ) }, function( ply, Class, column )
		if not (ply:GetNWBool( "IsInChess", false )) then return end

		local board = ply:GetNWEntity( "ActiveChessBoard", nil )
		if not IsValid(board) then return end

		local IsWhite = (ply==board:GetWhitePlayer())
		if (not IsWhite) and ply~=board:GetBlackPlayer() then return end
		if (IsWhite and board:GetChessState()~=CHESS_WHITEPROMO) or ((not IsWhite) and board:GetChessState()~=CHESS_BLACKPROMO) then return end

		local GridNum = (IsWhite and 8) or 1

		local GridLetter = NumToLetter[column]
		if not PromotionClass[Class] then return end

		local square = board:GetSquare( GridLetter, GridNum )
		if not square then return end
		if (IsWhite and board:SquareTeam( square )~="White") or ((not IsWhite) and board:SquareTeam( square )~="Black") then return end
		if square.Class~="Pawn" then return end

		if IsValid(square.Ent) then square.Ent:SetGridNum(-1) square.Ent:Remove() end

		square.Class = Class

		board:Update( {To={GridLetter,GridNum}} )

		local IsCheck = board:CheckForCheck( board.Pieces, square.Team~="White" )
		local Checkmate = board:IsCheckmate( square.Team~="White" )
		if IsCheck and Checkmate then
			board:Announce( "icon16/medal_gold_2.png", board:GetPlayer( square.Team ), " checkmated ", board:GetPlayer( square.Team=="White" and "Black" or "White" ), "." .. board:PotText() )
			board:EndGame( square.Team, nil, 1 )
		elseif Checkmate then
			board:Announce( "icon16/medal_silver_1.png", board:GetPlayer( "White" ), " and ", board:GetPlayer( "Black" ), " drew by stalemate." )
			board:EndGame( nil, nil, 2 )
		else
			board:SetChessState( IsWhite and CHESS_BLACKMOVE or CHESS_WHITEMOVE )
		end
	end, { rate = 2, burst = 5 } )

	local function GameStart( ply, board )
		local IsWhite = (ply==board:GetWhitePlayer())
		local OtherPly = IsWhite and board:GetBlackPlayer() or board:GetWhitePlayer()

		if (board:GetPlaying() or not IsValid(OtherPly)) and not cvars.Bool( "chess_debug" ) then return end

		board:ResetBoard()
		board:SetPlaying( true )
		board:SetChessState( board.StartState )
		board:SetPSWager( false )
		board.WagerValue = nil
		board:SetNWInt( "ChessPot", 0 )

		board:Announce( "", board:GetPlayer( "White" ), " vs ", board:GetPlayer( "Black" ), " has started." )
	end

	hook.Add( "PlayerEnteredVehicle", "Chess PlayerEnter BeginGame", function( ply, seat )
		if not seat:GetNWBool("IsChessSeat", false) then return end

		local board = seat:GetNWEntity( "ChessBoard" )
		if not IsValid(board) then return end

		ply.CanExitChess = false
		ply:GodEnable()

		SetChessSeat( ply, board )

		local IsWhite = (seat==board.WhiteSeat)
		if (not IsWhite) and seat~=board.BlackSeat then return end
		if IsWhite then board:SetWhitePlayer( ply ) else board:SetBlackPlayer( ply ) end

		GameStart( ply, board )
	end)
	MutinyNet.Receive( "Chess RequestSeat", { F.Entity(), F.Bool() }, function( ply, board, IsWhite )
		if not board.IsChessBoard then return end

		if ply:GetPos():DistToSqr(board:GetPos()) > 20000 then
			ply:ChatPrint(MutinyChat.Format("Chess",  "Too far away." ))
			return
		end

		if ply:GetNWBool("IsInChess", false) then
			local onBoard = ply:GetNWEntity( "ActiveChessBoard", nil )
			if IsValid(onBoard) and (ply==onBoard:GetWhitePlayer() or ply==onBoard:GetBlackPlayer()) then
				ply:ChatPrint(MutinyChat.Format("Chess",  "You are already on a table." ))
				return
			end
		end

		local seat
		if IsWhite then
			if IsValid( board:GetWhitePlayer() ) then
				ply:ChatPrint(MutinyChat.Format("Chess",  "This seat is taken." ))
				return
			end

			seat = board.WhiteSeat
			board:SetWhitePlayer( ply )

			if board:GetBlackPlayer()==ply then board:SetBlackPlayer( NULL ) end
		else
			if IsValid( board:GetBlackPlayer() ) then
				ply:ChatPrint(MutinyChat.Format("Chess",  "This seat is taken." ))
				return
			end

			seat = board.BlackSeat
			board:SetBlackPlayer( ply )

			if board:GetWhitePlayer()==ply then board:SetWhitePlayer( NULL ) end
		end

		SetChessSeat( ply, board )

		if IsValid(seat) then
			local driver = seat:GetDriver()
			if IsValid(driver) and driver~=ply then
				driver.CanExitChess = true
				ply:ExitVehicle()
			end

			ply:EnterVehicle( seat )
		end

		GameStart( ply, board )
	end, { rate = 2, burst = 5 } )

	hook.Add( "CanExitVehicle", "Chess CanExitVehicle Anti-minge", function( seat, ply )
		if not (IsValid(ply) and IsValid(seat)) then return end
		if not (ply:GetNWBool( "IsInChess", false )) then return end
		if not seat:GetNWBool("IsChessSeat", false) then return end

		local board = ply:GetNWEntity( "ActiveChessBoard", nil )
		if not IsValid(board) then return end

		if board:GetPlaying() and (not ply.CanExitChess) then
			if (ply.ChessExitHint or 0)<CurTime() then
				ply.ChessExitHint = CurTime()+3
				if DarkRP and DarkRP.notify then DarkRP.notify( ply, 1, 3, "Resign to leave the table." ) else ply:ChatPrint(MutinyChat.Format("Chess",  "Resign to leave the table." )) end
			end
			return false
		end
	end)
	local function LeaveGame( ply, seat, board )
		local IsWhite = (ply==board:GetWhitePlayer())
		if (not IsWhite) and ply~=board:GetBlackPlayer() then return end

		SetChessSeat( ply )

		local OtherPly = IsWhite and board:GetBlackPlayer() or board:GetWhitePlayer()

		board:SetChessState( CHESS_INACTIVE )
		if not board:GetPlaying() then
			if IsWhite then
				board:SetWhitePlayer( NULL )
			else
				board:SetBlackPlayer( NULL )
			end
			return
		end
		board:SetPlaying( false )

		board:Announce( "icon16/medal_bronze_3.png", ply, " resigned against ", OtherPly, "." .. board:PotText() )
		board:EndGame( IsWhite and "Black" or "White", true, 5 )

		board:SetChessState( CHESS_INACTIVE )
		board:SetPlaying( false )

		if IsValid(OtherPly) then
			OtherPly:ExitVehicle()

			SetChessSeat( OtherPly )
		end
	end
	hook.Add( "PlayerLeaveVehicle", "Chess PlayerLeave ResignGame", function( ply, seat )
		if not (IsValid(ply) and IsValid(seat)) then return end
		if not seat:GetNWBool("IsChessSeat", false) then return end

		ply:SetPos( seat:GetPos() - (seat:GetForward()*10) )

		ply:GodDisable()

		SetChessSeat( ply )

		local board = seat:GetNWEntity( "ChessBoard" )
		if not IsValid(board) then return end

		if board:GetPlaying() and (not ply.CanExitChess) then
			timer.Simple(0, function() if IsValid(ply) and IsValid(seat) then ply:EnterVehicle(seat) end end)
			return
		end

		LeaveGame( ply, seat, board )
	end)
	MutinyNet.Receive( "Chess ClientResign", {}, function( ply )
		if not ply:GetNWBool( "IsInChess", false ) then return end

		local board = ply:GetNWEntity( "ActiveChessBoard" )
		if not IsValid(board) then return end

		LeaveGame( ply, seat, board )

		local seat = ply:GetVehicle()
		if IsValid(seat) then
			ply.CanExitChess = true
			ply:ExitVehicle()
		end
	end, { rate = 2, burst = 5 } )

	hook.Add( "PlayerDisconnected", "Chess PlayerDisconnect ResignGame", function( ply )
		if not (IsValid(ply)) then return end

		if not ply:GetNWBool( "IsInChess", false ) then return end
		local board = ply:GetNWEntity( "ActiveChessBoard" )

		SetChessSeat( ply )

		if not IsValid(board) then return end

		local IsWhite = (ply==board:GetWhitePlayer())
		if (not IsWhite) and ply~=board:GetBlackPlayer() then return end
		if IsWhite then board:SetWhitePlayer( NULL ) else board:SetBlackPlayer( NULL ) end

		board:SetChessState( CHESS_INACTIVE )
		if not board:GetPlaying() then return end
		board:SetPlaying( false )

		local OtherPly
		if IsWhite then OtherPly = board:GetBlackPlayer() else OtherPly = board:GetWhitePlayer() end

		board:Announce( "icon16/medal_gold_2.png", ply, " left the game. ", OtherPly, " wins." .. board:PotText() )
		board.LeaverName = ply:Nick()
		if IsValid( OtherPly ) then
			board.EloBefore = { [IsWhite and "Black" or "White"] = board:PlayerElo( OtherPly ) }
			if board.IsDraughts then OtherPly:DraughtsWin( ply ) else OtherPly:ChessWin( ply ) end
		end
		board:EndGame( IsWhite and "Black" or "White", true, 6 )

		board:SetChessState( CHESS_INACTIVE )
		board:SetPlaying( false )

		if IsValid( OtherPly ) then OtherPly:ExitVehicle() end
	end)
	hook.Add( "CanPlayerSuicide", "Chess PlayerSuicide Prevention", function( ply )
		if not (IsValid(ply)) then return end

		if not ply:GetNWBool( "IsInChess", false ) then return end

		return false
	end)

	local SaveSystem = {}
	local SaveFile = game.GetMap()
	SaveSystem.Load = function( self )
		if not SaveFile then SaveFile=game.GetMap() end
		if not file.IsDir( "chessboard", "DATA" ) then file.CreateDir( "chessboard", "DATA" ) end
		local data = file.Read( "chessboard/"..SaveFile..".txt", "DATA" )

		if data then
			local tbl = util.JSONToTable(data) or {}
			for _,v in pairs(tbl) do
				local ent = ents.Create( v.class )
				if IsValid(ent) then
					ent.SavePos = SpawnPos
					ent:SetPos( v.pos )

					if v.ang then ent:SetAngles( v.ang ) end

					if v.skipWhite then
						ent.SkipWhiteChair = true
					else
						ent.WhiteChairPos = v.posWhite
						ent.WhiteChairAng = v.angWhite
					end
					if v.skipBlack then
						ent.SkipBlackChair = true
					else
						ent.BlackChairPos = v.posBlack
						ent.BlackChairAng = v.angBlack
					end

					ent:Spawn()
				end
			end
		end

		if file.Exists( "chessboard/savedata.txt", "DATA" ) then
			local data = file.Read( "chessboard/savedata.txt", "DATA" )

			if data then
				local tbl = util.JSONToTable(data) or {}
				for _,v in pairs(tbl) do
					local ent = ents.Create( v.class )
					if IsValid(ent) then ent.SavePos = SpawnPos ent:SetPos( v.pos ) ent:Spawn() end
				end
			end

			file.Delete( "chessboard/savedata.txt", "DATA" )
			self:Save()
		end
		return true
	end

	local function GetSaveData(board)
		local ang = board:GetAngles()
		ang:RotateAroundAxis(board:GetRight(),-90)

		local pos
		if (board.BoardHeight and board.TableOffset) then
			pos = board:GetPos() - board.BoardHeight - board.TableOffset
		elseif (board.SavePos) then
			pos = board.SavePos
		else
			pos = board:GetPos()
		end

		local data = {
			class=board:GetClass(),
			pos = pos,
			ang = ang
		}
		if IsValid(board.WhiteSeat) then
			data.posWhite = board.WhiteSeat:GetPos()
			data.angWhite = board.WhiteSeat:GetAngles()
		else
			data.skipWhite = true
		end
		if IsValid(board.BlackSeat) then
			data.posBlack = board.BlackSeat:GetPos()
			data.angBlack = board.BlackSeat:GetAngles()
		else
			data.skipBlack = true
		end

		return data
	end
	SaveSystem.Save = function( self )
		if not SaveFile then SaveFile=game.GetMap() end

		local SaveTbl = {}
		local Ents = ents.FindByClass( "ent_chess_board" )
		for _,v in pairs( Ents ) do
			if IsValid(v) then
				table.insert(SaveTbl, GetSaveData(v))
			end
		end
		local Ents = ents.FindByClass( "ent_draughts_board" )
		for _,v in pairs( Ents ) do
			if IsValid(v) then
				table.insert(SaveTbl, GetSaveData(v))
			end
		end

		if not file.IsDir( "chessboard", "DATA" ) then file.CreateDir( "chessboard", "DATA" ) end
		file.Write( "chessboard/"..SaveFile..".txt", util.TableToJSON(SaveTbl) )
		return true
	end
	hook.Add( "InitPostEntity", "Chess InitPostEntity LoadBoards", function() SaveSystem:Load() end)
	hook.Add( "PostCleanupMap", "Chess PostCleanup LoadBoards", function() SaveSystem:Load() end)

	local SaveCommands = {
		["/chesssave"] = true, ["/savechess"] = true, ["!chesssave"] = true, ["!savechess"] = true,
		["/draughtssave"] = true, ["/savedraughts"] = true, ["!draughtssave"] = true, ["!savedraughts"] = true,
		["/checkerssave"] = true, ["/savecheckers"] = true, ["!checkerssave"] = true, ["!savecheckers"] = true,
	}
	hook.Add( "PlayerSay", "Chess PlayerSay SaveBoards", function( ply, str, tm )
		if not IsValid(ply) then return end
		if not ply:IsSuperAdmin() then return end

		if SaveCommands[str:lower()] then
			local saved = SaveSystem:Save()
			ply:ChatPrint(MutinyChat.Format("Chess",  saved and "Saved game board positions" or "Save failed!" ))
		end
	end)
	local function ChessSave( ply, c, a )
		if IsValid(ply) and not ply:IsSuperAdmin() then ply:ChatPrint(MutinyChat.Format("Chess",  "You can't do this" )) return end

		local saved = SaveSystem:Save()
		if IsValid(ply) then
			ply:ChatPrint(MutinyChat.Format("Chess",  saved and "Saved game board positions" or "Save failed!" ))
		else
			print( saved and "Saved game board positions" or "Save failed!" )
		end
	end
	concommand.Add( "chess_save", ChessSave ) concommand.Add( "draughts_save", ChessSave ) concommand.Add( "checkers_save", ChessSave )
end

hook.Add( "GravGunPickupAllowed", "Chess PreventGrav", function( ply, ent )
	if IsValid(ent) and ent.IsChessEntity then return false end
end)
hook.Add( "canPocket", "Chess DarkRP PreventPocket", function( ply, ent )
	if IsValid(ent) and ent.IsChessEntity then return false,"Please do not interfere with Chess." end
end)

local function CancelMovement( ply, mvData )
	if (not IsValid(ply)) or not (ply:GetNWBool("IsInChess", false) or IsValid(ply.Chess_Spectating)) then return end

	local board = ply:GetNWEntity( "ActiveChessBoard", nil )
	if (not IsValid(board)) or (ply~=board:GetWhitePlayer() and ply~=board:GetBlackPlayer()) then
		if SERVER or (not IsValid(ply.Chess_Spectating)) then
			return
		end
	end

	local zero = Vector()
	mvData:SetButtons( 0 )
	mvData:SetVelocity( zero )
	mvData:SetMaxSpeed( 0 )
	mvData:SetMaxClientSpeed( 0 )
	mvData:SetForwardSpeed( 0 )
	mvData:SetSideSpeed( 0 )

	return mvData
end

if CLIENT then

	local function CancelCommands( ply, cUserCmd )
		if not (IsValid(ply) and IsValid(ply.Chess_Spectating)) then return end

		cUserCmd:ClearMovement()
	end
	hook.Add( "CreateMove", "Chess_CancelMovement", function(cUserCmd) CancelCommands(LocalPlayer(), cUserCmd) end)
end

