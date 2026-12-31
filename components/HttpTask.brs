sub init()
    m.top.functionName = "runHttp"
end sub

sub runHttp()
    m.top.result = ""
    m.top.error = ""

    if m.top.method = "FILE" then
        fx = CreateObject("roUrlTransfer")
        fx.SetUrl(m.top.url)
        fx.AddHeader("Authorization", "Bearer " + m.top.token)
        code = fx.GetToFile(m.top.filePath)
        if code = 200 then
            if m.top.delPath <> "" then
                fs = CreateObject("roFileSystem")
                fs.Delete(m.top.delPath)
            end if
            m.top.result = "ok"
        else
            m.top.error = "file HTTP " + iStr(code)
        end if
        m.top.done = true
        return
    end if

    xfer = CreateObject("roUrlTransfer")
    xfer.SetUrl(m.top.url)
    xfer.AddHeader("Authorization", "Bearer " + m.top.token)
    xfer.AddHeader("Content-Type", "application/json")
    port = CreateObject("roMessagePort")
    xfer.SetMessagePort(port)

    if m.top.method = "POST" then
        ok = xfer.AsyncPostFromString(m.top.body)
    else
        ok = xfer.AsyncGetToString()
    end if
    if not ok then
        m.top.error = "request failed to start"
        m.top.done = true
        return
    end if

    msg = wait(12000, port)
    if type(msg) <> "roUrlEvent" then
        xfer.AsyncCancel()
        m.top.error = "timeout"
        m.top.done = true
        return
    end if

    code = msg.GetResponseCode()
    if code < 200 or code >= 300 then
        m.top.error = "HTTP " + iStr(code)
        m.top.done = true
        return
    end if

    if m.top.method = "POST" then
        m.top.result = "ok"
    else
        r = msg.GetString()
        if r = invalid then r = ""
        m.top.result = r
    end if
    m.top.done = true
end sub
