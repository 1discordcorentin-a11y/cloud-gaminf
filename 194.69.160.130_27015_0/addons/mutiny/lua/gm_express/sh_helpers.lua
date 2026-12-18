-- oink.industries
-- lua source: addons/mutiny/lua/gm_express/sh_helpers.lua
AddCSLuaFile()
express.version = 1
express.revision = 1
express._putCache = {}
express._maxCacheTime = ( 24 - 1 ) * 60 * 60
express._waitingForAccess = {}
express.domain = CreateConVar(
    "express_domain", "gmod.express", FCVAR_ARCHIVE + FCVAR_REPLICATED, "The domain of the Express server"
)

express.domain_cl = CreateConVar(
    "express_domain_cl", "", FCVAR_ARCHIVE + FCVAR_REPLICATED, "The client-specific domain of the Express server. If empty, express_domain will be used."
)

express.sendDelay = CreateConVar(
    "express_send_delay", 0.15, FCVAR_ARCHIVE + FCVAR_REPLICATED, "How long to wait (in seconds) before sending the Express Message ID to the recipient (longer delays will result in increased reliability)"
)

function express.shSend( target )
    if CLIENT then
        net.SendToServer()
    else
        net.Send( target )
    end
end

function express:getDomain()
    local domain = self.domain:GetString()
    if SERVER then return domain end

    local clDomain = self.domain_cl:GetString()
    if clDomain ~= "" then return clDomain end

    return domain
end

function express:makeBaseURL()
    local protocol = self._protocol
    local domain = self:getDomain()
    return string.format( "%s://%s/v%d", protocol, domain, self.version )
end

function express:makeAccessURL( action, ... )
    local url = self:makeBaseURL()
    local args = { action, self.access,  ... }

    return url .. "/" .. table.concat( args, "/" )
end

function express:SetAccess( access )
    self.access = access

    local waiting = self._waitingForAccess
    for _, callback in ipairs( waiting ) do
        callback()
    end

    self._waitingForAccess = {}
end

function express.CheckRevision()

    local suffix = " on version check! This is bad!"
    local err = function( msg )
        return "Express: " .. msg .. suffix
    end

    local url = express:makeBaseURL() .. "/revision"
    local success = function( body, _, _, code )
        assert( code >= 200 and code < 300, err( "Invalid response code (" .. code .. ")" ) )

        local dataHolder = util.JSONToTable( body )
        assert( dataHolder, err( "Invalid JSON response" ) )

        local revision = dataHolder.revision
        assert( revision, err( "Invalid JSON response" ) )

        local current = express.revision
        if revision ~= current then
            error( err( "Revision mismatch! Expected " .. current .. ", got " .. revision ) )
        end
    end

    http.Fetch( url, success, function( message )
        error( err( message ) )
    end, express.jsonHeaders )
end

function express:_get( id, cb )
    if self.access then
        return self:Get( id, cb )
    end

    table.insert( self._waitingForAccess, function()
        self:Get( id, cb )
    end )
end

function express:_getSize( id, cb )
    if self.access then
        return self:GetSize( id, cb )
    end

    table.insert( self._waitingForAccess, function()
        self:GetSize( id, cb )
    end )
end

function express:_put( data, cb )
    if table.Count( data ) == 0 then
        error( "Express: Tried to send empty data!" )
    end

    data = pon.encode( data )

    if string.len( data ) > self._maxDataSize then
        data = "<enc>" .. util.Compress( data )
        assert( data, "Express: Failed to compress data!" )

        local dataLen = string.len( data )
        if dataLen > self._maxDataSize then
            error( "Express: Data too large (" .. dataLen .. " bytes)" )
        end
    end

    local hash = util.SHA1( data )

    local cached = self._putCache[hash]
    if cached then
        local cachedAt = cached.cachedAt

        if os.time() <= ( cachedAt + self._maxCacheTime ) then

            timer.Simple( 0, function()
                cb( cached.id, hash )
            end )

            return
        end
    end

    local function wrapCb( id )
        self._putCache[hash] = { id = id, cachedAt = os.time() }
        cb( id, hash )
    end

    if self.access then
        return self:Put( data, wrapCb )
    end

    table.insert( self._waitingForAccess, function()
        self:Put( data, wrapCb )
    end )
end

function express:_putCallback( message, plys, onProof )
    return function( id, hash )
        if onProof then
            self:SetExpected( hash, onProof, plys )
        end

        timer.Simple( self.sendDelay:GetFloat(), function()
            net.Start( "express" )
            net.WriteString( message )
            net.WriteString( id )
            net.WriteBool( onProof ~= nil )

            express.shSend( plys )
        end )
    end
end

function express:_send( message, data, plys, onProof )
    self:_put( data, self:_putCallback( message, plys, onProof ) )
end

function express:_setReceiver( message, cb )
    message = string.lower( message )
    self._receivers[message] = cb
end

function express:_getReceiver( message )
    message = string.lower( message )
    return self._receivers[message]
end

function express:_getPreDlReceiver( message )
    message = string.lower( message )
    return self._preDlReceivers[message]
end

function express:_getTimeout()
    return CLIENT and 240 or 60
end

function express._checkResponseCode( code )
    local isOk = isnumber( code ) and code >= 200 and code < 300
    if isOk then return end

    error( "Express: Invalid response code (" .. tostring( code ) .. ")" )
end

cvars.AddChangeCallback( "express_domain", function()
    express._putCache = {}

    if SERVER then express:Register() end

    express:CheckRevision()
end, "domain_check" )

cvars.AddChangeCallback( "express_domain_cl", function( _, _, new )
    if CLIENT then express._putCache = {} end
    if new == "" then return end

    express:CheckRevision()
end, "domain_check" )

hook.Add( "ExpressLoaded", "Express_HTTPInit", function()
    hook.Add( "Tick", "Express_RevisionCheck", function()
        hook.Remove( "Tick", "Express_RevisionCheck" )
        if SERVER then express:Register() end
        express:CheckRevision()
    end )
end )

