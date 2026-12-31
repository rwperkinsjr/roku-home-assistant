function settingGet(key as string) as string
    sec = CreateObject("roRegistrySection", "settings")
    if sec.Exists(key) then return sec.Read(key)
    return ""
end function

sub settingSet(key as string, value as string)
    sec = CreateObject("roRegistrySection", "settings")
    sec.Write(key, value)
    sec.Flush()
end sub

function haBase() as string
    b = settingGet("base")
    while Len(b) > 0 and Right(b, 1) = "/"
        b = Left(b, Len(b) - 1)
    end while
    return b
end function

function haToken() as string
    return settingGet("token")
end function

function isConfigured() as boolean
    return haBase() <> "" and haToken() <> ""
end function

function iStr(n as integer) as string
    s = StrI(n)
    if Left(s, 1) = " " then s = Mid(s, 2)
    return s
end function

function toStr(v as dynamic) as string
    if v = invalid then return ""
    t = type(v)
    if t = "String" or t = "roString" then return v
    if t = "Integer" or t = "LongInteger" then return iStr(v)
    if t = "Float" or t = "Double" then
        s = Str(v)
        if Left(s, 1) = " " then s = Mid(s, 2)
        return s
    end if
    if t = "Boolean" then
        if v then return "true"
        return "false"
    end if
    return ""
end function
