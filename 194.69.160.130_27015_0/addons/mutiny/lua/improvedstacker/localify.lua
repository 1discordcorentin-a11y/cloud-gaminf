-- oink.industries
-- lua source: addons/mutiny/lua/improvedstacker/localify.lua
--[[--------------------------------------------------------------------------
	Localify Module
	
	Author:
		Mista-Tea ([IJWTB] Thomas)
	
	License:
		The MIT License (MIT)

		Copyright (c) 2015 Mista-Tea

		Permission is hereby granted, free of charge, to any person obtaining a copy
		of this software and associated documentation files (the "Software"), to deal
		in the Software without restriction, including without limitation the rights
		to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
		copies of the Software, and to permit persons to whom the Software is
		furnished to do so, subject to the following conditions:

		The above copyright notice and this permission notice shall be included in all
		copies or substantial portions of the Software.

		THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
		IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
		FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
		AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
		LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
		OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
		SOFTWARE.
			
	Changelog:
----------------------------------------------------------------------------]]

module( "localify", package.seeall )

languages = {
	en        = "English",
}

localizations = localizations or {
	en        = {},
}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local error = error
local include = include
local tostring = tostring
local GetConVar = GetConVar
local AddCSLuaFile = AddCSLuaFile

FALLBACK = FALLBACK or "en"

function Bind( lang, key, value )
	if ( not IsValidLanguage( lang ) ) then error( "Invalid language provided ('"..tostring(lang).."')" ) return end

	localizations[ lang:lower() ][ key ] = value
end

function Localize( key, lang, returnKey )

	if ( lang and not IsValidLanguage( lang ) ) then
		ErrorNoHalt( "Invalid localify_language provided ('"..tostring(lang).."')\n" )
		lang = FALLBACK
	end

	local tbl = localizations[ (lang and lang:lower()) or GetLocale() ]

	return ( tbl and tbl[ key ] )
		or ( returnKey and key )
		or ( localizations[ FALLBACK ] and localizations[ FALLBACK ][ key ] )
		or nil
end

function AddLanguage( lang, name )
	if ( IsValidLanguage( lang ) ) then return end

	    languages[ lang:lower() ] = name
	localizations[ lang:lower() ] = {}
end

function RemoveLanguage( lang )
	if ( not IsValidLanguage( lang ) ) then return end

	    languages[ lang:lower() ] = nil
	localizations[ lang:lower() ] = nil

	if ( lang:lower() == FALLBACK ) then FALLBACK = "en" end
end

function IsValidLanguage( lang )
	return lang and languages[ lang:lower() ]
end

function SetFallbackLanguage( lang )
	if ( not IsValidLanguage( lang ) ) then error( "Invalid language provided ('"..tostring(lang).."')" ) return end

	FALLBACK = lang:lower()
end

function GetLocale( ply )
	return FALLBACK
end

function GetLanguages()
	return languages
end

function GetLocalizations( lang )
	return ( not lang and localizations ) or ( lang and localizations[ lang:lower() ] ) or nil
end

function GetFallbackLanguage()
	return FALLBACK
end

function LoadSharedFile( path )
	include( path )
	if ( SERVER ) then AddCSLuaFile( path ) end
end

function LoadServerFile( path )
	if ( CLIENT ) then return end
	include( path )
end

function LoadClientFile( path )
	if ( SERVER ) then AddCSLuaFile( path ) return end
	include( path )
end

if ( CLIENT ) then

	CreateClientConVar( "localify_language", "en", false, true )

end

