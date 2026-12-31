' Small WebSocket client for the Home Assistant API.
' Gets an HLS stream URL for one camera: camera/stream over the HA websocket.

sub init()
    m.top.functionName = "runWs"
end sub

sub runWs()
    m.top.result = ""
    m.top.error = ""
    m.buf = CreateObject("roByteArray")
    m.pos = 0
    m.sock = invalid
    m.port = CreateObject("roMessagePort")

    host = m.top.host
    if host = "" then
        fail("no server address")
        return
    end if
    addrHost = host
    if Instr(1, host, ":") = 0 then addrHost = host + ":80"

    sock = CreateObject("roStreamSocket")
    addr = CreateObject("roSocketAddress")
    addr.SetAddress(addrHost)
    sock.SetSendToAddress(addr)
    ok = false
    try
        ok = sock.Connect()
    catch e
        ok = false
    end try
    if not ok then
        fail("cannot connect")
        return
    end if
    m.sock = sock
    sock.SetMessagePort(m.port)
    sock.NotifyReadable(true)

    crlf = Chr(13) + Chr(10)
    req = "GET /api/websocket HTTP/1.1" + crlf
    req = req + "Host: " + host + crlf
    req = req + "Upgrade: websocket" + crlf
    req = req + "Connection: Upgrade" + crlf
    req = req + "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" + crlf
    req = req + "Sec-WebSocket-Version: 13" + crlf
    req = req + crlf
    if not sendAscii(req) then
        fail("handshake send failed")
        return
    end if

    ' Wait for the 101 reply headers.
    headerEnd = -1
    ts = CreateObject("roTimespan")
    ts.Mark()
    while headerEnd < 0 and ts.TotalMilliseconds() < 8000
        if readMore(1000) then
            p = Instr(1, m.buf.ToAsciiString(), crlf + crlf)
            if p > 0 then headerEnd = p
        end if
    end while
    if headerEnd < 0 then
        fail("no handshake reply")
        return
    end if
    if Instr(1, m.buf.ToAsciiString(), " 101") = 0 then
        fail("handshake rejected")
        return
    end if
    m.pos = headerEnd + 3

    ' HA sends auth_required first.
    msg = nextMessage(8000)
    if msg = invalid then
        fail("no auth request")
        return
    end if
    if not sendFrame(1, FormatJson({type: "auth", access_token: m.top.token})) then
        fail("auth send failed")
        return
    end if

    msg = nextMessage(8000)
    if msg = invalid then
        fail("no auth reply")
        return
    end if
    j = ParseJson(msg)
    if j = invalid then
        fail("bad auth reply")
        return
    end if
    if toStr(j.type) <> "auth_ok" then
        fail("auth rejected")
        return
    end if

    payload = {id: 1, type: "camera/stream", entity_id: m.top.entity, format: "hls"}
    if not sendFrame(1, FormatJson(payload)) then
        fail("stream request failed to send")
        return
    end if

    url = ""
    tries = 0
    while tries < 4 and url = ""
        msg = nextMessage(12000)
        if msg = invalid then
            exit while
        end if
        j = ParseJson(msg)
        if j <> invalid then
            if j.id = 1 then
                if j.success = true and j.result <> invalid then
                    url = toStr(j.result.url)
                else
                    fail("HA error: " + toStr(j.error))
                    return
                end if
            end if
        end if
        tries = tries + 1
    end while
    if url = "" then
        fail("no stream address")
        return
    end if

    try
        m.sock.Close()
    catch e
    end try
    m.top.result = url
    m.top.done = true
end sub

sub fail(msg as string)
    m.top.error = msg
    try
        if m.sock <> invalid then m.sock.Close()
    catch e
    end try
    m.top.done = true
end sub

function readMore(ms as integer) as boolean
    ev = wait(ms, m.port)
    if type(ev) <> "roSocketEvent" then return false
    tmp = CreateObject("roByteArray")
    tmp[4095] = 0
    n = m.sock.receive(tmp, 0, 4096)
    if n <= 0 then return false
    for i = 0 to n - 1
        m.buf.Push(tmp[i])
    end for
    return true
end function

' Try to parse one frame at m.pos. Returns invalid if more bytes are needed.
function tryParse() as dynamic
    if m.buf.Count() - m.pos < 2 then return invalid
    b0 = m.buf[m.pos]
    b1 = m.buf[m.pos + 1]
    opcode = b0 Mod 16
    plen = b1 Mod 128
    masked = false
    if b1 >= 128 then masked = true
    idx = m.pos + 2
    if plen = 126 then
        if m.buf.Count() < idx + 2 then return invalid
        plen = m.buf[idx] * 256 + m.buf[idx + 1]
        idx = idx + 2
    else if plen = 127 then
        if m.buf.Count() < idx + 8 then return invalid
        plen = 0
        for i = 0 to 7
            plen = plen * 256 + m.buf[idx + i]
        end for
        idx = idx + 8
    end if
    if masked then idx = idx + 4
    if m.buf.Count() < idx + plen then return invalid
    s = extractAscii(idx, plen)
    m.pos = idx + plen
    return {opcode: opcode, text: s}
end function

' Read one complete text message. Returns invalid on timeout or close.
function nextMessage(timeoutMs as integer) as dynamic
    ts = CreateObject("roTimespan")
    ts.Mark()
    while ts.TotalMilliseconds() < timeoutMs
        r = tryParse()
        if r = invalid then
            readMore(400)
        else
            if r.opcode = 1 then return r.text
            if r.opcode = 8 then return invalid
            if r.opcode = 9 then sendFrame(10, r.text)
            ' ignore pong and other frames
        end if
    end while
    return invalid
end function

function extractAscii(start as integer, len as integer) as string
    s = ""
    for i = 0 to len - 1
        s = s + Chr(m.buf[start + i])
    end for
    return s
end function

' Client frames must be masked.
function sendFrame(opcode as integer, s as string) as boolean
    n = Len(s)
    ba = CreateObject("roByteArray")
    ba.Push(128 + opcode)
    if n < 126 then
        ba.Push(128 + n)
    else
        ba.Push(128 + 126)
        ba.Push(Int(n / 256))
        ba.Push(n Mod 256)
    end if
    mask = [18, 52, 86, 120]
    for i = 0 to 3
        ba.Push(mask[i])
    end for
    for i = 1 to n
        ba.Push(xor8(Asc(Mid(s, i, 1)), mask[(i - 1) Mod 4]))
    end for
    sent = m.sock.send(ba, 0, ba.Count())
    return sent = ba.Count()
end function

function xor8(a as integer, b as integer) as integer
    return (a OR b) - (a AND b)
end function

function sendAscii(s as string) as boolean
    ba = CreateObject("roByteArray")
    for i = 1 to Len(s)
        ba.Push(Asc(Mid(s, i, 1)))
    end for
    sent = m.sock.send(ba, 0, ba.Count())
    return sent = ba.Count()
end function
