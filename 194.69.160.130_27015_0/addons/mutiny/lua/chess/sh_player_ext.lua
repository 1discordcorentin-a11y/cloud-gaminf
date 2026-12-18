-- oink.industries
-- lua source: addons/mutiny/lua/chess/sh_player_ext.lua

local PLAYER = FindMetaTable( "Player" )
if not PLAYER then return end

function PLAYER:GetChessElo()
	return self:GetNWInt( "ChessElo", 1400 ) or 1400
end
function PLAYER:GetDraughtsElo()
	return self:GetNWInt( "DraughtsElo", 1400 ) or 1400
end
if CLIENT then return end
function PLAYER:SetChessElo( num )
	self:SetNWInt( "ChessElo", num or Chess_GetElo(self:SteamID()) or 1400 )
	Chess_SetElo( self:SteamID(), num, false )
end
function PLAYER:SetDraughtsElo( num )
	self:SetNWInt( "DraughtsElo", num or Chess_GetElo(self:SteamID(), true) or 1400 )
	Chess_SetElo( self:SteamID(), num, true )
end

function PLAYER:RefreshChessElo()

	local pdChess = self:GetPData("ChessElo")
	if pdChess then
		Chess_SetElo( self:SteamID(), pdChess, false )
		self:RemovePData("ChessElo")
	end
	local pdDraughts = self:GetPData("DraughtsElo")
	if pdDraughts then
		Chess_SetElo( self:SteamID(), pdDraughts, true )
		self:RemovePData("DraughtsElo")
	end

	local SelStr = [[SELECT Elo, DraughtsElo FROM ChessLeaderboard WHERE SteamID==]].. sql.SQLStr(self:SteamID()) ..[[;]]
	sql.Begin()
		local Select = sql.Query( SelStr )
	sql.Commit()

	if Select and Select[1] then
		self:SetNWInt( "ChessElo", tonumber(Select[1].Elo) or 1400 )
		self:SetNWInt( "DraughtsElo", tonumber(Select[1].DraughtsElo) or 1400 )
	else
		self:SetChessElo( 1400 )
		self:SetDraughtsElo( 1400 )
	end
end
hook.Add( "PlayerInitialSpawn", "Chess InitialSpawn InitElo", function(ply)
	ply:RefreshChessElo()
end)

function PLAYER:ExpectedChessWin( against )
	return (1/ (1+( 10^( (against:GetChessElo() - self:GetChessElo())/400 ) )) )
end
function PLAYER:ExpectedDraughtsWin( against )
	return (1/ (1+( 10^( (against:GetDraughtsElo() - self:GetDraughtsElo())/400 ) )) )
end

function PLAYER:GetChessKFactor()
	local games = tonumber(self:GetPData( "ChessGamesPlayed", 0 )) or 0
	if games<30 then
		self:SetPData( "ChessEloKFactor", 15 )
		return 30
	end
	local k = self:GetChessElo()>=2400 and 10 or self:GetPData( "ChessEloKFactor", 15 ) or 15
	self:SetPData( "ChessEloKFactor", k )
	return k
end
function PLAYER:GetDraughtsKFactor()
	local games = tonumber(self:GetPData( "DraughtsGamesPlayed", 0 )) or 0
	if games<30 then
		self:SetPData( "DraughtsEloKFactor", 15 )
		return 30
	end
	local k = self:GetDraughtsElo()>=2400 and 10 or self:GetPData( "DraughtsEloKFactor", 15 ) or 15
	self:SetPData( "DraughtsEloKFactor", k )
	return k
end

local function CountGame( ply, key )
	if not IsValid( ply ) then return end
	ply:SetPData( key, (tonumber( ply:GetPData( key, 0 ) ) or 0) + 1 )
end

function PLAYER:DoChessElo( score, against )
	local mod = math.ceil(self:GetChessKFactor() * (score - self:ExpectedChessWin(against)))
	local NewElo = math.floor( self:GetChessElo() + mod )

	self:SetChessElo( NewElo )
	CountGame( self, "ChessGamesPlayed" )

	if IsValid(against) then
		against:SetChessElo( math.floor( against:GetChessElo() - mod ) )
		CountGame( against, "ChessGamesPlayed" )
	end

	Chess_UpdateElo( self )
	return mod, NewElo
end
function PLAYER:ChessWin( against )
	if not IsValid(against) then return end

	self:DoChessElo(1, against)
end
function PLAYER:ChessDraw( against ) self:DoChessElo(0.5, against) end

function PLAYER:DoDraughtsElo( score, against )
	local mod = math.ceil(self:GetDraughtsKFactor() * (score - self:ExpectedDraughtsWin(against)))
	local NewElo = math.floor( self:GetDraughtsElo() + mod )

	self:SetDraughtsElo( NewElo )
	CountGame( self, "DraughtsGamesPlayed" )

	if IsValid(against) then
		against:SetDraughtsElo( math.floor( against:GetDraughtsElo() - mod ) )
		CountGame( against, "DraughtsGamesPlayed" )
	end

	Chess_UpdateElo( self )
	return mod, NewElo
end
function PLAYER:DraughtsWin( against ) self:DoDraughtsElo(1, against) end
function PLAYER:DraughtsDraw( against ) self:DoDraughtsElo(0.5, against) end

