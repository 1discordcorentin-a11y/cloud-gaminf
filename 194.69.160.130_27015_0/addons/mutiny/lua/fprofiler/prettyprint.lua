-- oink.industries
-- lua source: addons/mutiny/lua/fprofiler/prettyprint.lua

if SERVER then AddCSLuaFile() end

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local type_weight = {
    [TYPE_FUNCTION] = 1,
    [TYPE_TABLE]    = 2,
}

local type_colors = {
    [TYPE_BOOL]     = Color(175, 130, 255),
    [TYPE_NUMBER]   = Color(175, 130, 255),
    [TYPE_STRING]   = Color(230, 220, 115),
    [TYPE_FUNCTION] = Color(100, 220, 240)
}

local color_neutral   = Color(220, 220, 220)
local color_name      = Color(260, 150,  30)

local color_reference = Color(150, 230,  50)
local color_comment   = Color( 30, 210,  30)

local NIL = {}

local pcall         = pcall

local string_len    = string.len
local string_sub    = string.sub
local string_find   = string.find

local table_concat  = table.concat
local table_insert  = table.insert
local table_sort    = table.sort

local gMsgF
local gMsgN
local gMsgC

local PrintLocals, gBegin, gFinish, PrintTableGrep

do
    local grep_color   = Color(235, 70, 70)

    local grep
    local grep_raw

    local grep_proximity

    local buffer
    local colors
    local markers

    local baseColor
    local currColor

    local length

    local history
    local remain

    local function gCheckMatch( buffer )
        local raw = table_concat(buffer)

        return raw, string_find(raw, grep, 0, grep_raw)
    end

    local function gFlushEx( raw, markers, colors, baseColor )

        local len = string_len(raw)

        local index  = 1
        local marker = 1

        local currColor = baseColor

        local function printToIndex( limit, color )
            local mark = markers and markers[marker]

            while mark and mark < limit do

                MsgC(color or currColor or color_neutral, string_sub(raw, index, mark))
                index = mark +1

                currColor = colors[marker]

                marker = marker +1
                mark   = markers[marker]

            end

            MsgC(color or currColor or color_neutral, string_sub(raw, index, limit))
            index = limit +1
        end

        local match, last = 1
        local from, to = string_find(raw, grep, 0, grep_raw)

        while from do
            printToIndex(from -1)
            printToIndex(to, grep_color)

            last     = to +1
            from, to = string_find(raw, grep, last, grep_raw)
        end

        printToIndex(len)
        MsgN()
    end

    local function gCommit()
        if grep_proximity then

            local raw, match = gCheckMatch(buffer)

            if match then

                if history[grep_proximity] then
                    MsgN("...")
                end

                if grep_proximity ~= 0 then
                    local len = #history

                    for index = len -1, 1, -1 do
                        local entry = history[index]
                            history[index] = nil

                        gFlushEx( entry[1], entry[2], entry[3], entry[4] )
                    end

                    history[len] = nil
                end

                gFlushEx( raw, markers, colors, baseColor )
                remain = grep_proximity -1

                history[grep_proximity +1] = nil
            elseif remain > 0 then

                gFlushEx( raw, markers, colors, baseColor )
                remain = remain -1
            else

                table_insert(history, 1, {raw, markers, colors, baseColor})
                history[grep_proximity +1] = nil
            end
        else

            gFlushEx( table_concat(buffer), markers, colors, baseColor )
        end

        length = 0
        buffer = {}

        markers = nil
        colors  = nil

        baseColor = nil
        currColor = nil
    end

    function gBegin( new, prox )
        grep = isstring(new) and new

        if grep then
            grep_raw       = not pcall(string_find, ' ', grep)
            grep_proximity = isnumber(prox) and prox

            buffer  = {}
            history = {}
        end

        length = 0
        remain = 0

        baseColor = nil
        currColor = nil
    end

    function gFinish()
        if grep_proximity and history and history[1] then
            MsgN("...")
        end

        buffer  = nil
        markers = nil
        colors  = nil

        history = nil
    end

    function gMsgC( color )
        if grep then

            if length == 0 then
                baseColor = color
                return
            end

            if color ~= currColor then
                if not markers then
                    markers = {}
                    colors  = {}
                end

                table_insert(markers, length)
                table_insert(colors,  color)
            end
        end

        currColor = color
    end

    function gMsgF( str )
        if grep then

            local fragColor = currColor or baseColor

            local last = 1
            local from, to = string_find(str, '\n')

            while from do
                local frag = string_sub(str, last, from -1)
                local len  = from - last

                length = length + len
                table_insert(buffer, frag)

                gCommit()

                baseColor = fragColor

                last     = to +1
                from, to = string_find(str, '\n', last)
            end

            local frag = string_sub(str, last)
            local len  = string_len(str) - last +1

            length = length + len
            table_insert(buffer, frag)
        else

            MsgC(currColor or baseColor or color_neutral, str)
        end
    end

    function gMsgN()

        if grep then
            gCommit()
        else
            MsgN()
        end

        baseColor = nil
        currColor = nil
    end
end

local function InternalPrintValue( value )

    if value == NIL then
        gMsgC(color_comment)
        gMsgF("nil")
        return
    end

    local color = type_colors[ TypeID(value) ]

    if isstring(value) then
        if string_len(value) <= 1 then
            value = string.format([['%s']], value)
        else
            value = string.format([["%s"]], value)
        end

        gMsgC(color)
        gMsgF(value)
        return
    end

    if string_sub(tostring(value), 0, 8) == "userdata" then
        local meta = getmetatable(value)

        if meta and meta.MetaName then
            value = string.format("%s: %p", meta.MetaName, value)
        end
    end

    gMsgC(color)
    gMsgF(tostring(value))

    if isfunction(value) then
        local info = debug.getinfo(value, 'S')
        local aux

        if info.what == 'C' then
            aux = "\t-- [C]: -1"
        else
            if info.linedefined ~= info.lastlinedefined then
                aux = string.format("\t-- [%s]: %i-%i", info.short_src, info.linedefined, info.lastlinedefined)
            else
                aux = string.format("\t-- [%s]: %i", info.short_src, info.linedefined)
            end
        end

        gMsgC(color_comment)
        gMsgF(aux)
    end
end

local objID

local function isprimitive( value )
    local id = TypeID(value)

    return id <= TYPE_FUNCTION and id ~= TYPE_TABLE
end

local function InternalPrintTable( table, path, prefix, names, todo )

    local keyList  = {}
    local keyStr   = {}

    local keyCount = 0

    for key, value in pairs( table ) do

        table_insert(keyList, key)

        if isprimitive(key) then
            keyStr[key] = tostring(key)
        else

            local name = names[key]

            if not name then
                objID = objID +1
                name  = string.format("%s: obj #%i", tostring(key), objID)

                names[key] = name
                todo[key]  = true
            end

            keyStr[key] = name
        end

        keyCount = keyCount +1
    end

    if keyCount == 0 then
        return
    end

    local keyLen = 4

    for key, str in pairs(keyStr) do
        keyLen = math.max(keyLen, string.len(str))
    end

    if keyCount > 1 then
        table_sort( keyList, function( A, B )

            if isnumber(A) and isnumber(B) then
                return A < B
            end

            local wA = type_weight[ TypeID( table[A] ) ] or 0
            local wB = type_weight[ TypeID( table[B] ) ] or 0

            if wA ~= wB then
                return wA < wB
            end

            return keyStr[A] < keyStr[B]

        end )
    end

    local new_prefix = string.format( "%s║%s", prefix, string.rep(' ', keyLen) )

    todo[table] = nil

    for index, key in ipairs(keyList) do
        local value = table[key]

        local kName = names[key]
        local vName = names[value]

        local describe = not isprimitive(value) and ( not vName or todo[value] )

        gMsgF(prefix)

        local moreLines = (index ~= keyCount) or describe

        if index == 1 then
            gMsgF(moreLines and '╦ ' or '═ ')
        else
            gMsgF(moreLines and '╠ ' or '╚ ')
        end

        local sKey = kName or keyStr[key]

        gMsgC(kName and color_reference or color_name)
        gMsgF(sKey)

        describe = istable(value) and ( not names[value] or todo[value] ) and value ~= NIL

        local padding = keyLen - string.len(sKey)
        local postfix = string.format(describe and ":%s" or "%s = ", string.rep(' ', padding))

        gMsgC(color_neutral)
        gMsgF(postfix)

        if describe then
            gMsgN()

            local new_path = sKey

            if isnumber(key) or kName then
                new_path = string.format("%s[%s]", path or '', key)
            elseif path then
                new_path = string.format("%s.%s", path, new_path)
            end

            names[value] = names[value] or new_path

            InternalPrintTable(value, new_path, new_prefix, names, todo)
        else

            if vName and not todo[value] then
                gMsgC(color_reference)
                gMsgF(string.format("ref: %s",vName))
            else
                InternalPrintValue(value)
            end

            gMsgN()
        end
    end

end

function PrintTableGrep( table, grep, proximity )
    local base = {
        [_G]    = "_G",
        [table] = "root"
    }

    gBegin(grep, proximity)
        objID = 0
        InternalPrintTable(table, nil, "", base, {})
    gFinish()
end

function PrintLocals( level )
    local level = level or 2
    local hash  = {}

    for index = 1, 255 do
        local name, value = debug.getlocal(2, index)

        if not name then
            break
        end

        if value == nil then
            value = NIL
        end

        hash[name] = value
    end

    PrintTableGrep( hash )
end

function show(...)
    local n = select('#', ...)
    local tbl = {...}

    for i = 1, n do
        if istable(tbl[i]) then MsgN(tostring(tbl[i])) PrintTableGrep(tbl[i])
        else InternalPrintValue(tbl[i]) MsgN() end
    end
end

local strResult
local toStringMsgF = function(txt)
    table.insert(strResult, txt)
end

local toStringMsgN = function()
    table.insert(strResult, "\n")
end

local toStringMsgC = function(_, txt)
    table.insert(strResult, txt)
end

function showStr(...)
    local oldF, oldN, oldMsgC, oldMsgN = gMsgF, gMsgN, MsgC, MsgN
    gMsgF, gMsgN, MsgC, MsgN = toStringMsgF, toStringMsgN, toStringMsgC, toStringMsgN

    strResult = {}
    show(...)

    gMsgF, gMsgN, MsgC, MsgN = oldF, oldN, oldMsgC, oldMsgN

    return table.concat(strResult, "")
end

