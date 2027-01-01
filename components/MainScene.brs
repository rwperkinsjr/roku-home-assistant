sub init()
    m.BG = "0x0E1116FF"
    m.CARD = "0x1A222DFF"
    m.SELBG = "0x24364AFF"
    m.ACCENT = "0x4DA3FFFF"
    m.TEXT = "0xFFFFFFFF"
    m.MUTED = "0x9FB0C0FF"
    m.DIM = "0x6F8090FF"
    m.GOOD = "0x4CD97BFF"
    m.WARN = "0xFF6B6BFF"
    m.YELLOW = "0xFFD166FF"

    m.theme = settingGet("theme")
    ' Migrate the old "blue" (dark blue) theme to "dark".
    if m.theme = "blue" then
        m.theme = "dark"
        settingSet("theme", "dark")
    end if
    if m.theme = "" then m.theme = "dark"
    if m.theme <> "dark" and m.theme <> "royal" and m.theme <> "light" then m.theme = "dark"
    applyThemeColors()

    m.page = 0
    m.pageNames = ["Home", "Cameras", "Lights", "Climate", "Settings"]
    m.sel = 0
    m.scroll = 0
    m.climateSel = 0
    m.settingsSel = 0
    m.clockTick = 0
    m.online = false
    m.states = {}
    m.stateList = []
    m.lastUpdate = "--"
    m.camPoster1 = invalid
    m.camPoster2 = invalid

    m.base = haBase()
    m.token = haToken()
    m.entities = []
    m.cams = []
    m.climateId = ""
    m.weatherId = ""
    m.people = []
    m.connMsg = "Not tested yet"
    m.connOK = false
    m.keyboardActive = false
    m.keyboard = invalid
    m.keyboardField = ""
    m.camPage = 0
    m.camSel = 0
    m.live = false

    ' Configurable Home/Cameras selections (empty = auto-detect).
    m.thermostatId = settingGet("thermostat")
    m.weatherId = settingGet("weather")
    camsStr = settingGet("cameras")
    m.camList = []
    m.camNone = false
    m.timeFormat = settingGet("timeformat")
    if m.timeFormat = "" then m.timeFormat = "24"
    if camsStr = "none" then
        m.camNone = true
    else if camsStr <> "" then
        cur = ""
        for ci = 1 to Len(camsStr)
            ch = Mid(camsStr, ci, 1)
            if ch = "," then
                if cur <> "" then m.camList.push(cur)
                cur = ""
            else
                cur = cur + ch
            end if
        end for
        if cur <> "" then m.camList.push(cur)
    end if

    ' Picker state.
    m.pickerType = ""
    m.pickerCandidates = []
    m.pickerSel = 0
    m.pickerChecked = {}

    ' First start with no settings: open the Settings page.
    if not isConfigured() then m.page = 4

    ' Root group. Scene hides nodes added straight to the Scene node.
    m.root = CreateObject("roSGNode", "Group")
    m.root.translation = [0, 0]
    m.top.appendChild(m.root)

    ' Background
    m.bgRect = CreateObject("roSGNode", "Rectangle")
    m.bgRect.translation = [0, 0]
    m.bgRect.width = 1920
    m.bgRect.height = 1080
    m.bgRect.color = m.BG
    m.root.appendChild(m.bgRect)

    ' Title
    m.titleLabel = addLabel(m.root, "Home Assistant", 40, 22, 700, 52, "LargeBoldSystemFont", m.TEXT, "left")

    ' Clock
    m.clockLabel = addLabel(m.root, "", 1200, 24, 680, 50, "MediumSystemFont", m.MUTED, "right")

    ' Tabs
    m.tabLabels = []
    for i = 0 to m.pageNames.Count() - 1
        t = addLabel(m.root, m.pageNames[i], 40 + i * 210, 92, 200, 48, "MediumBoldSystemFont", m.MUTED, "left")
        m.tabLabels.push(t)
    end for
    m.tabLine = addRect(m.root, 40, 142, 150, 4, m.ACCENT)
    m.tabDivider = addRect(m.root, 40, 150, 1840, 2, m.DIVIDER)

    ' Content area
    m.content = CreateObject("roSGNode", "Group")
    m.content.translation = [0, 0]
    m.root.appendChild(m.content)

    ' Hint line
    m.hintLabel = addLabel(m.root, "", 40, 1030, 1840, 36, "SmallSystemFont", m.DIM, "left")

    ' Live video layer, on top of everything.
    m.video = CreateObject("roSGNode", "Video")
    m.video.translation = [0, 0]
    m.video.width = 1920
    m.video.height = 1080
    m.video.visible = false
    m.video.ObserveField("state", "onVideoState")
    m.root.appendChild(m.video)

    m.liveLabel = addLabel(m.root, "", 360, 500, 1200, 80, "LargeBoldSystemFont", m.TEXT, "center")
    m.liveLabel.visible = false

    m.statesBusy = false
    m.svcBusy = false
    m.svcQueue = []
    m.expect = {}
    m.expectDeadline = {}

    m.syncTimer = CreateObject("roSGNode", "Timer")
    m.syncTimer.duration = 2
    m.syncTimer.repeat = false
    m.syncTimer.ObserveField("fire", "onSyncTimer")
    m.top.appendChild(m.syncTimer)

    m.statesTask = CreateObject("roSGNode", "HttpTask")
    m.statesTask.ObserveField("done", "onStatesDone")
    m.top.appendChild(m.statesTask)

    m.serviceTask = CreateObject("roSGNode", "HttpTask")
    m.serviceTask.ObserveField("done", "onServiceDone")
    m.top.appendChild(m.serviceTask)

    m.camTask1 = CreateObject("roSGNode", "HttpTask")
    m.camTask1.ObserveField("done", "onCam1Done")
    m.top.appendChild(m.camTask1)
    m.camTask2 = CreateObject("roSGNode", "HttpTask")
    m.camTask2.ObserveField("done", "onCam2Done")
    m.top.appendChild(m.camTask2)

    m.wsTask = CreateObject("roSGNode", "WsTask")
    m.wsTask.ObserveField("done", "onWsDone")
    m.top.appendChild(m.wsTask)
    m.camBusy1 = false
    m.camBusy2 = false
    m.camSeq1 = 0
    m.camSeq2 = 0
    m.camFile1 = ""
    m.camFile2 = ""
    m.camCur1 = ""
    m.camCur2 = ""
    m.camEnt1 = ""
    m.camEnt2 = ""
    m.camReq1Ent = ""
    m.camReq2Ent = ""

    m.top.setFocus(true)
    startTimer()
    renderPage()
    if isConfigured() then requestStates()
end sub

' ---------- Theme ----------

sub applyThemeColors()
    if m.theme = "light" then
        m.BG = "0xF2F2F7FF"
        m.CARD = "0xFFFFFFFF"
        m.SELBG = "0xDCEBFFFF"
        m.ACCENT = "0x007AFFFF"
        m.TEXT = "0x1C1C1EFF"
        m.MUTED = "0x55555AFF"
        m.DIM = "0x8A8A8EFF"
        m.GOOD = "0x34C759FF"
        m.WARN = "0xFF3B30FF"
        m.YELLOW = "0xFF9500FF"
        m.DIVIDER = "0xD1D1D6FF"
    else if m.theme = "royal" then
        ' Royal blue, a little more subtle.
        m.BG = "0x0B1220FF"
        m.CARD = "0x141E33FF"
        m.SELBG = "0x1F2D4DFF"
        m.ACCENT = "0x4169E1FF"
        m.TEXT = "0xFFFFFFFF"
        m.MUTED = "0x9AA8C7FF"
        m.DIM = "0x6B7A99FF"
        m.GOOD = "0x4CD97BFF"
        m.WARN = "0xFF6B6BFF"
        m.YELLOW = "0xFFD166FF"
        m.DIVIDER = "0x23304FFF"
    else
        ' dark (original blue)
        m.BG = "0x0E1116FF"
        m.CARD = "0x1A222DFF"
        m.SELBG = "0x24364AFF"
        m.ACCENT = "0x4DA3FFFF"
        m.TEXT = "0xFFFFFFFF"
        m.MUTED = "0x9FB0C0FF"
        m.DIM = "0x6F8090FF"
        m.GOOD = "0x4CD97BFF"
        m.WARN = "0xFF6B6BFF"
        m.YELLOW = "0xFFD166FF"
        m.DIVIDER = "0x2A3644FF"
    end if
end sub

sub applyTheme()
    applyThemeColors()
    if m.bgRect <> invalid then m.bgRect.color = m.BG
    if m.tabDivider <> invalid then m.tabDivider.color = m.DIVIDER
    if m.tabLine <> invalid then m.tabLine.color = m.ACCENT
    if m.titleLabel <> invalid then m.titleLabel.color = m.TEXT
    if m.clockLabel <> invalid then
        if m.online then m.clockLabel.color = m.MUTED else m.clockLabel.color = m.WARN
    end if
    if m.hintLabel <> invalid then m.hintLabel.color = m.DIM
    if m.liveLabel <> invalid then m.liveLabel.color = m.TEXT
end sub

' ---------- UI helpers ----------

function addLabel(parent as object, text as string, x as integer, y as integer, w as integer, h as integer, size as string, color as string, align as string) as object
    l = CreateObject("roSGNode", "Label")
    l.translation = [x, y]
    l.width = w
    l.height = h
    l.text = text
    l.font = "font:" + size
    l.color = color
    l.horizAlign = align
    l.vertAlign = "center"
    l.wrap = false
    parent.appendChild(l)
    return l
end function

function addRect(parent as object, x as integer, y as integer, w as integer, h as integer, color as string) as object
    r = CreateObject("roSGNode", "Rectangle")
    r.translation = [x, y]
    r.width = w
    r.height = h
    r.color = color
    parent.appendChild(r)
    return r
end function

sub addCard(x as integer, y as integer, w as integer, h as integer)
    addRect(m.content, x, y, w, h, m.CARD)
end sub

sub clearContent()
    while m.content.getChildCount() > 0
        m.content.removeChild(m.content.getChild(0))
    end while
    m.camPoster1 = invalid
    m.camPoster2 = invalid
end sub

' ---------- Data helpers ----------

function st(id as string) as string
    x = m.states[id]
    if x = invalid then return "--"
    return toStr(x.state)
end function

function fa(id as string, name as string, default as dynamic) as dynamic
    x = m.states[id]
    if x = invalid then return default
    a = x.attributes
    if a = invalid then return default
    v = a[name]
    if v = invalid then return default
    return v
end function

function fname(id as string) as string
    v = fa(id, "friendly_name", "")
    s = toStr(v)
    if s = "" then return id
    return s
end function

function isOn(id as string) as boolean
    return st(id) = "on"
end function

function personText(id as string) as string
    s = st(id)
    if s = "home" then return "Home"
    if s = "not_home" then return "Away"
    return s
end function

function domainOf(id as string) as string
    p = Instr(1, id, ".")
    if p > 1 then return Left(id, p - 1)
    return ""
end function

function camUrl(entity as string) as string
    now = CreateObject("roDateTime")
    return haBase() + "/api/camera_proxy/" + entity + "?ts=" + iStr(now.AsSeconds())
end function

function camCanStream(id as string) as boolean
    item = m.states[id]
    if item = invalid then return false
    a = item.attributes
    if a = invalid then return true
    v = a.supported_features
    if v = invalid then return true
    sf = Int(Val(toStr(v)))
    return (sf And 2) <> 0
end function

' ---------- Network / refresh ----------

sub requestStates()
    if not isConfigured() then return
    if m.statesBusy then return
    m.statesBusy = true
    m.statesTask.done = false
    m.statesTask.method = "GET"
    m.statesTask.body = ""
    m.statesTask.url = haBase() + "/api/states"
    m.statesTask.token = m.token
    m.statesTask.control = "run"
end sub

sub onStatesDone()
    if m.statesTask.done <> true then return
    m.statesBusy = false
    if m.statesTask.error <> "" then
        m.online = false
        m.connOK = false
        m.connMsg = "Failed: " + m.statesTask.error
        updateClock()
        if m.page = 4 and not m.keyboardActive then renderPage()
        return
    end if
    arr = invalid
    if m.statesTask.result <> "" then arr = ParseJson(m.statesTask.result)
    if arr = invalid then
        m.online = false
        m.connOK = false
        m.connMsg = "Failed: bad reply"
        updateClock()
        if m.page = 4 and not m.keyboardActive then renderPage()
        return
    end if
    m.online = true
    m.connOK = true
    m.connMsg = "Connected"
    m.states = {}
    m.stateList = arr
    m.entities = []
    m.cams = []
    m.climateId = ""
    m.weatherId = ""
    m.people = []
    climateIds = []
    weatherIds = []
    allCams = []
    for each item in arr
        id = toStr(item.entity_id)
        m.states[id] = item
        dom = domainOf(id)
        if dom = "light" or dom = "switch" then
            m.entities.push(id)
        else if dom = "camera" then
            ' Only cameras that can stream video belong on the Cameras page.
            if camCanStream(id) then allCams.push(id)
        else if dom = "climate" then
            climateIds.push(id)
        else if dom = "weather" then
            weatherIds.push(id)
        else if dom = "person" then
            m.people.push(id)
        end if
    end for
    ' Keep optimistic toggle states until Home Assistant reports them.
    expNow = CreateObject("roDateTime").AsSeconds()
    expIds = []
    for each eid in m.expect
        expIds.push(eid)
    end for
    expWaiting = false
    for each eid in expIds
        item = m.states[eid]
        expState = m.expect[eid]
        dl = m.expectDeadline[eid]
        if item = invalid then
            m.expect.Delete(eid)
            m.expectDeadline.Delete(eid)
        else if toStr(item.state) = expState then
            m.expect.Delete(eid)
            m.expectDeadline.Delete(eid)
        else if dl <> invalid and expNow >= dl then
            m.expect.Delete(eid)
            m.expectDeadline.Delete(eid)
        else
            item.state = expState
            expWaiting = true
        end if
    end for

    ' Apply user selections (empty = auto-detect first).
    if m.thermostatId <> "" and m.states[m.thermostatId] <> invalid then
        m.climateId = m.thermostatId
    else
        if climateIds.Count() > 0 then m.climateId = climateIds[0] else m.climateId = ""
    end if
    if m.weatherId <> "" and m.states[m.weatherId] <> invalid then
        ' keep user choice
    else
        if weatherIds.Count() > 0 then m.weatherId = weatherIds[0] else m.weatherId = ""
    end if
    if m.camNone then
        m.cams = []
    else if m.camList.Count() > 0 then
        m.cams = []
        for each c in m.camList
            if camCanStream(c) then m.cams.push(c)
        end for
        if m.cams.Count() = 0 then m.cams = allCams
    else
        m.cams = allCams
    end if
    now = CreateObject("roDateTime")
    now.ToLocalTime()
    m.lastUpdate = pad2(now.GetHours()) + ":" + pad2(now.GetMinutes()) + ":" + pad2(now.GetSeconds())
    if expWaiting then
        m.syncTimer.control = "stop"
        m.syncTimer.control = "start"
    end if
    if not m.keyboardActive then renderPage()
end sub

sub serviceCall(path as string, payload as dynamic)
    if m.svcBusy then
        if m.svcQueue.Count() < 5 then
            m.svcQueue.push({path: path, payload: payload})
        end if
        return
    end if
    m.svcBusy = true
    m.serviceTask.done = false
    m.serviceTask.method = "POST"
    m.serviceTask.url = haBase() + path
    m.serviceTask.body = FormatJson(payload)
    m.serviceTask.token = m.token
    m.serviceTask.control = "run"
end sub

sub onServiceDone()
    if m.serviceTask.done <> true then return
    m.svcBusy = false
    if m.serviceTask.error <> "" then
        m.expect = {}
        m.expectDeadline = {}
        requestStates()
    end if
    if m.svcQueue.Count() > 0 then
        nxt = m.svcQueue.Shift()
        serviceCall(nxt.path, nxt.payload)
        return
    end if
    m.syncTimer.control = "stop"
    m.syncTimer.control = "start"
end sub

sub onSyncTimer()
    requestStates()
end sub

sub startTimer()
    m.timer = CreateObject("roSGNode", "Timer")
    m.timer.duration = 5
    m.timer.repeat = true
    m.timer.ObserveField("fire", "onTimer")
    m.top.appendChild(m.timer)
    m.timer.control = "start"
end sub

sub onTimer()
    m.clockTick = m.clockTick + 1
    updateClock()
    if m.liveLabel.visible and not m.live then m.liveLabel.visible = false
    if m.page = 1 then
        refreshCameraPosters()
    else if (m.clockTick mod 3) = 0 then
        requestStates()
    end if
end sub

sub refreshCameraPosters()
    if m.page <> 1 then return
    if m.live then return
    if m.camPoster1 <> invalid then requestCam1()
    if m.camPoster2 <> invalid then requestCam2()
end sub

sub requestCam1()
    ent = camEntity(m.camPage)
    if ent = "" then return
    if m.camBusy1 then return
    m.camBusy1 = true
    m.camSeq1 = m.camSeq1 + 1
    m.camFile1 = "tmp:/cam_1_" + iStr(m.camSeq1) + ".jpg"
    m.camReq1Ent = ent
    m.camTask1.done = false
    m.camTask1.method = "FILE"
    m.camTask1.url = camUrl(ent)
    m.camTask1.filePath = m.camFile1
    m.camTask1.delPath = m.camCur1
    m.camTask1.token = m.token
    m.camTask1.control = "run"
end sub

sub onCam1Done()
    if m.camTask1.done <> true then return
    m.camBusy1 = false
    if m.camTask1.error <> "" then return
    m.camCur1 = m.camFile1
    m.camEnt1 = m.camReq1Ent
    if m.page = 1 and m.camPoster1 <> invalid then
        m.camPoster1.uri = m.camCur1
    end if
end sub

sub requestCam2()
    ent = camEntity(m.camPage + 1)
    if ent = "" then return
    if m.camBusy2 then return
    m.camBusy2 = true
    m.camSeq2 = m.camSeq2 + 1
    m.camFile2 = "tmp:/cam_2_" + iStr(m.camSeq2) + ".jpg"
    m.camReq2Ent = ent
    m.camTask2.done = false
    m.camTask2.method = "FILE"
    m.camTask2.url = camUrl(ent)
    m.camTask2.filePath = m.camFile2
    m.camTask2.delPath = m.camCur2
    m.camTask2.token = m.token
    m.camTask2.control = "run"
end sub

sub onCam2Done()
    if m.camTask2.done <> true then return
    m.camBusy2 = false
    if m.camTask2.error <> "" then return
    m.camCur2 = m.camFile2
    m.camEnt2 = m.camReq2Ent
    if m.page = 1 and m.camPoster2 <> invalid then
        m.camPoster2.uri = m.camCur2
    end if
end sub

function pad2(n as integer) as string
    if n < 10 then return "0" + iStr(n)
    return iStr(n)
end function

sub updateClock()
    now = CreateObject("roDateTime")
    now.ToLocalTime()
    h = now.GetHours()
    if m.timeFormat = "12" then
        if h = 0 then
            h = 12
        else if h > 12 then
            h = h - 12
        end if
        suffix = " AM"
        if now.GetHours() >= 12 then suffix = " PM"
        t = iStr(h) + ":" + pad2(now.GetMinutes()) + ":" + pad2(now.GetSeconds()) + suffix
    else
        t = pad2(h) + ":" + pad2(now.GetMinutes()) + ":" + pad2(now.GetSeconds())
    end if
    if m.online then
        m.clockLabel.text = t
        m.clockLabel.color = m.MUTED
    else
        m.clockLabel.text = "OFFLINE  " + t
        m.clockLabel.color = m.WARN
    end if
end sub

' ---------- Page rendering ----------

sub renderPage()
    if m.pickerType <> "" then
        renderPicker()
        return
    end if
    for i = 0 to m.tabLabels.Count() - 1
        if i = m.page then
            m.tabLabels[i].color = m.ACCENT
        else
            m.tabLabels[i].color = m.MUTED
        end if
    end for
    m.tabLine.translation = [40 + m.page * 210, 142]
    m.tabLine.width = 150

    if not m.live then m.liveLabel.visible = false
    clearContent()
    if m.page = 0 then
        m.hintLabel.text = "Left/Right: change page    Back: exit"
        renderHome()
    else if m.page = 1 then
        m.hintLabel.text = "Left/Right: change page    Up/Down: choose camera    OK: watch live    Back: exit"
        renderCameras()
    else if m.page = 2 then
        m.hintLabel.text = "Left/Right: change page    Up/Down: choose light    OK: toggle    Back: exit"
        renderLights()
    else if m.page = 3 then
        m.hintLabel.text = "Left/Right: change page    Up/Down: choose control    OK: apply    Back: exit"
        renderClimate()
    else if m.page = 4 then
        m.hintLabel.text = "Left/Right: change page    Up/Down: choose setting    OK: edit or test    Back: exit"
        renderSettings()
    end if
    updateClock()
end sub

sub renderHome()
    if not isConfigured() then
        addCard(40, 170, 1840, 200)
        addLabel(m.content, "Not set up yet", 70, 195, 1780, 50, "LargeBoldSystemFont", m.TEXT, "left")
        addLabel(m.content, "Go to the Settings page and enter your Home Assistant address and token.", 70, 255, 1780, 44, "MediumSystemFont", m.MUTED, "left")
        addLabel(m.content, "Press Right four times to open Settings.", 70, 305, 1780, 36, "SmallSystemFont", m.DIM, "left")
        return
    end if

    ' ----- Thermostat -----
    addCard(40, 170, 440, 390)
    addLabel(m.content, "THERMOSTAT", 70, 195, 380, 30, "SmallBoldSystemFont", m.MUTED, "left")
    if m.climateId = "" then
        addLabel(m.content, "None found", 70, 240, 380, 50, "MediumSystemFont", m.MUTED, "left")
    else
        id = m.climateId
        unit = toStr(fa(id, "temperature_unit", "°"))
        cur = toStr(fa(id, "current_temperature", "--"))
        addLabel(m.content, cur + unit, 70, 228, 380, 92, "ExtraLargeBoldSystemFont", m.TEXT, "left")
        mode = st(id)
        tgt = toStr(fa(id, "temperature", "--"))
        act = toStr(fa(id, "hvac_action", ""))
        hum = toStr(fa(id, "current_humidity", "--"))
        addLabel(m.content, "Mode " + mode + "   Target " + tgt + unit, 70, 332, 400, 40, "MediumSystemFont", m.ACCENT, "left")
        addLabel(m.content, "Action: " + act, 70, 380, 390, 40, "MediumSystemFont", m.TEXT, "left")
        addLabel(m.content, "Humidity: " + hum + "%", 70, 428, 390, 40, "SmallSystemFont", m.MUTED, "left")
        addLabel(m.content, fname(id), 70, 490, 390, 34, "SmallSystemFont", m.DIM, "left")
    end if

    ' ----- Weather -----
    addCard(500, 170, 440, 390)
    addLabel(m.content, "WEATHER", 530, 195, 380, 30, "SmallBoldSystemFont", m.MUTED, "left")
    if m.weatherId = "" then
        addLabel(m.content, "None found", 530, 240, 380, 50, "MediumSystemFont", m.MUTED, "left")
    else
        wid = m.weatherId
        wunit = toStr(fa(wid, "temperature_unit", "°"))
        otemp = toStr(fa(wid, "temperature", "--"))
        addLabel(m.content, otemp + wunit, 530, 228, 380, 92, "ExtraLargeBoldSystemFont", m.TEXT, "left")
        wstate = st(wid)
        addLabel(m.content, "Sky: " + wstate, 530, 332, 400, 40, "MediumSystemFont", m.ACCENT, "left")
        ohum = toStr(fa(wid, "humidity", "--"))
        addLabel(m.content, "Humidity: " + ohum + "%", 530, 380, 390, 40, "MediumSystemFont", m.TEXT, "left")
        owin = toStr(fa(wid, "wind_speed", "--"))
        addLabel(m.content, "Wind: " + owin + " mph", 530, 428, 390, 40, "SmallSystemFont", m.MUTED, "left")
    end if

    ' ----- People -----
    addCard(960, 170, 920, 390)
    addLabel(m.content, "PEOPLE", 990, 195, 800, 30, "SmallBoldSystemFont", m.MUTED, "left")
    if m.people.Count() = 0 then
        addLabel(m.content, "None found", 990, 240, 800, 50, "MediumSystemFont", m.MUTED, "left")
    else
        n = m.people.Count()
        if n > 4 then n = 4
        for i = 0 to n - 1
            pid = m.people[i]
            px = 990 + (i mod 2) * 430
            py = 240 + Int(i / 2) * 150
            addLabel(m.content, fname(pid), px, py, 400, 34, "SmallSystemFont", m.MUTED, "left")
            addLabel(m.content, personText(pid), px, py + 36, 400, 54, "LargeBoldSystemFont", m.TEXT, "left")
        end for
    end if

    ' ----- System -----
    addCard(40, 580, 1840, 180)
    addLabel(m.content, "SYSTEM", 70, 600, 800, 30, "SmallBoldSystemFont", m.MUTED, "left")
    if m.online then
        addLabel(m.content, "Home Assistant: Online", 70, 650, 500, 44, "MediumSystemFont", m.GOOD, "left")
    else
        addLabel(m.content, "Home Assistant: Offline", 70, 650, 500, 44, "MediumSystemFont", m.WARN, "left")
    end if
    addLabel(m.content, "Data updated: " + m.lastUpdate, 580, 650, 460, 44, "MediumSystemFont", m.TEXT, "left")
    addLabel(m.content, "Address: " + m.base, 1060, 650, 790, 44, "SmallSystemFont", m.DIM, "left")
end sub

sub renderCameras()
    total = m.cams.Count()
    if total = 0 then
        if m.camNone then
            addLabel(m.content, "No cameras selected in Settings.", 60, 200, 1800, 50, "MediumSystemFont", m.MUTED, "left")
        else
            addLabel(m.content, "No streaming cameras found in Home Assistant.", 60, 200, 1800, 50, "MediumSystemFont", m.MUTED, "left")
        end if
        return
    end if
    if m.camSel < 0 or m.camSel >= total then m.camSel = 0
    first = m.camSel - (m.camSel mod 2)
    m.camPage = first

    addLabel(m.content, camName(first), 60, 170, 880, 44, "MediumBoldSystemFont", camColor(first), "left")
    if first + 1 < total then
        addLabel(m.content, camName(first + 1), 980, 170, 880, 44, "MediumBoldSystemFont", camColor(first + 1), "left")
    end if
    if m.camSel = first then
        addRect(m.content, 60, 214, 160, 4, m.ACCENT)
    else
        addRect(m.content, 980, 214, 160, 4, m.ACCENT)
    end if

    m.camPoster1 = CreateObject("roSGNode", "Poster")
    m.camPoster1.translation = [60, 220]
    m.camPoster1.width = 880
    m.camPoster1.height = 495
    m.content.appendChild(m.camPoster1)
    if m.camCur1 <> "" and m.camEnt1 = camEntity(first) then m.camPoster1.uri = m.camCur1

    m.camPoster2 = invalid
    if first + 1 < total then
        m.camPoster2 = CreateObject("roSGNode", "Poster")
        m.camPoster2.translation = [980, 220]
        m.camPoster2.width = 880
        m.camPoster2.height = 495
        m.content.appendChild(m.camPoster2)
        if m.camCur2 <> "" and m.camEnt2 = camEntity(first + 1) then m.camPoster2.uri = m.camCur2
    end if

    addLabel(m.content, "Still pictures refresh every 5 seconds. Press OK to watch " + camName(m.camSel) + " live.", 60, 740, 1800, 40, "SmallSystemFont", m.MUTED, "left")

    requestCam1()
    requestCam2()
end sub

sub renderLights()
    addLabel(m.content, "LIGHTS & SWITCHES", 60, 165, 1000, 36, "SmallBoldSystemFont", m.MUTED, "left")

    total = m.entities.Count()
    if total = 0 then
        addLabel(m.content, "No lights or switches found.", 60, 230, 1800, 50, "MediumSystemFont", m.MUTED, "left")
        return
    end if

    visible = 12
    if m.sel < m.scroll then m.scroll = m.sel
    if m.sel >= m.scroll + visible then m.scroll = m.sel - visible + 1
    if m.scroll < 0 then m.scroll = 0

    for i = m.scroll to (m.scroll + visible - 1)
        if i < total then
            id = m.entities[i]
            y = 228 + (i - m.scroll) * 62
            if i = m.sel then
                addRect(m.content, 40, y, 1840, 56, m.SELBG)
            end if
            addLabel(m.content, fname(id), 70, y, 1250, 56, "MediumSystemFont", m.TEXT, "left")
            s = st(id)
            if s = "on" or s = "off" then
                tg = CreateObject("roSGNode", "Poster")
                tg.translation = [1480, y + 8]
                tg.width = 88
                tg.height = 40
                if s = "on" then
                    tg.uri = "pkg:/images/toggle_on.png"
                else
                    tg.uri = "pkg:/images/toggle_off.png"
                end if
                m.content.appendChild(tg)
            else
                tx = s
                col = m.MUTED
                if s = "unavailable" then
                    tx = "UNAVAILABLE"
                    col = m.WARN
                else if s = "unknown" then
                    tx = "UNKNOWN"
                    col = m.WARN
                end if
                addLabel(m.content, tx, 1400, y, 440, 56, "MediumBoldSystemFont", col, "right")
            end if
        end if
    end for

    if total > visible then
        addLabel(m.content, "Showing " + iStr(m.scroll + 1) + " to " + iStr(m.scroll + visible) + " of " + iStr(total), 60, 985, 900, 32, "SmallSystemFont", m.DIM, "left")
    end if
end sub

sub renderClimate()
    if m.climateId = "" then
        addLabel(m.content, "No thermostat found in Home Assistant.", 60, 200, 1800, 50, "MediumSystemFont", m.MUTED, "left")
        return
    end if
    id = m.climateId
    unit = toStr(fa(id, "temperature_unit", "°"))
    cur = toStr(fa(id, "current_temperature", "--"))
    tgt = toStr(fa(id, "temperature", "--"))
    mode = st(id)
    act = toStr(fa(id, "hvac_action", ""))
    hum = toStr(fa(id, "current_humidity", "--"))
    fan = toStr(fa(id, "fan_mode", "--"))

    addCard(40, 170, 440, 390)
    addLabel(m.content, "THERMOSTAT", 70, 195, 380, 30, "SmallBoldSystemFont", m.MUTED, "left")
    addLabel(m.content, cur + unit, 70, 228, 380, 92, "ExtraLargeBoldSystemFont", m.TEXT, "left")
    addLabel(m.content, "Mode: " + mode, 70, 332, 390, 40, "MediumSystemFont", m.ACCENT, "left")
    addLabel(m.content, "Target: " + tgt + unit, 70, 380, 390, 40, "MediumSystemFont", m.TEXT, "left")
    addLabel(m.content, "Action: " + act, 70, 428, 390, 40, "MediumSystemFont", m.TEXT, "left")
    addLabel(m.content, "Humidity: " + hum + "%", 70, 476, 390, 36, "SmallSystemFont", m.MUTED, "left")
    addLabel(m.content, fname(id), 70, 520, 390, 32, "SmallSystemFont", m.DIM, "left")

    addLabel(m.content, "CONTROLS", 540, 170, 900, 36, "SmallBoldSystemFont", m.MUTED, "left")
    controls = [
        "Mode: " + mode + "    (OK toggles Heat / Off)",
        "Target temperature +1    (now " + tgt + unit + ")",
        "Target temperature -1    (now " + tgt + unit + ")",
        "Fan mode: " + fan + "    (OK cycles Auto / On / Circulate)"
    ]
    for i = 0 to controls.Count() - 1
        y = 230 + i * 78
        if i = m.climateSel then
            addRect(m.content, 530, y, 1350, 66, m.SELBG)
        end if
        addLabel(m.content, controls[i], 560, y, 1300, 66, "MediumSystemFont", m.TEXT, "left")
    end for
end sub

' ---------- Entity pickers (Home/Cameras) ----------

sub openPicker(ptype as string)
    m.pickerType = ptype
    m.pickerCandidates = []
    m.pickerChecked = {}
    m.pickerSel = 0
    if ptype = "thermostat" then
        for each item in m.stateList
            id = toStr(item.entity_id)
            if domainOf(id) = "climate" then m.pickerCandidates.push(id)
        end for
        for i = 0 to m.pickerCandidates.Count() - 1
            if m.pickerCandidates[i] = m.thermostatId then m.pickerSel = i
        end for
    else if ptype = "weather" then
        for each item in m.stateList
            id = toStr(item.entity_id)
            if domainOf(id) = "weather" then m.pickerCandidates.push(id)
        end for
        for i = 0 to m.pickerCandidates.Count() - 1
            if m.pickerCandidates[i] = m.weatherId then m.pickerSel = i
        end for
    else if ptype = "cameras" then
        for each item in m.stateList
            id = toStr(item.entity_id)
            if domainOf(id) = "camera" and camCanStream(id) then
                m.pickerCandidates.push(id)
            end if
        end for
        for each id in m.pickerCandidates
            if m.camNone then
                m.pickerChecked[id] = false
            else if m.camList.Count() = 0 then
                m.pickerChecked[id] = true
            else
                for each c in m.camList
                    if c = id then m.pickerChecked[id] = true
                end for
            end if
        end for
    end if
    renderPicker()
end sub

sub closePicker(save as boolean)
    if save and m.pickerType = "cameras" then
        m.camList = []
        for each id in m.pickerCandidates
            if m.pickerChecked[id] = true then m.camList.push(id)
        end for
        if m.camList.Count() = 0 then
            settingSet("cameras", "none")
            m.camNone = true
        else
            cs = ""
            for ci = 0 to m.camList.Count() - 1
                if ci > 0 then cs = cs + ","
                cs = cs + m.camList[ci]
            end for
            settingSet("cameras", cs)
            m.camNone = false
        end if
    end if
    if save and m.pickerType = "thermostat" then
        if m.pickerCandidates.Count() > 0 then
            m.thermostatId = m.pickerCandidates[m.pickerSel]
            settingSet("thermostat", m.thermostatId)
        end if
    end if
    if save and m.pickerType = "weather" then
        if m.pickerCandidates.Count() > 0 then
            m.weatherId = m.pickerCandidates[m.pickerSel]
            settingSet("weather", m.weatherId)
        end if
    end if
    m.pickerType = ""
    if isConfigured() then requestStates() else renderPage()
end sub

sub pickerOk()
    if m.pickerType = "thermostat" then
        if m.pickerCandidates.Count() > 0 then
            m.thermostatId = m.pickerCandidates[m.pickerSel]
            settingSet("thermostat", m.thermostatId)
            if m.states[m.thermostatId] <> invalid then m.climateId = m.thermostatId
        end if
        closePicker(false)
    else if m.pickerType = "weather" then
        if m.pickerCandidates.Count() > 0 then
            m.weatherId = m.pickerCandidates[m.pickerSel]
            settingSet("weather", m.weatherId)
        end if
        closePicker(false)
    else if m.pickerType = "cameras" then
        if m.pickerCandidates.Count() > 0 then
            id = m.pickerCandidates[m.pickerSel]
            if m.pickerChecked[id] = true then
                m.pickerChecked[id] = false
            else
                m.pickerChecked[id] = true
            end if
        end if
        renderPicker()
    end if
end sub

sub renderPicker()
    clearContent()
    title = "SELECT"
    if m.pickerType = "thermostat" then title = "SELECT THERMOSTAT"
    if m.pickerType = "weather" then title = "SELECT WEATHER"
    if m.pickerType = "cameras" then title = "SELECT CAMERAS"
    addLabel(m.content, title, 60, 165, 1000, 36, "SmallBoldSystemFont", m.MUTED, "left")

    if m.pickerCandidates.Count() = 0 then
        addLabel(m.content, "No entities found. Load data first.", 70, 240, 1780, 44, "MediumSystemFont", m.MUTED, "left")
    else
        for i = 0 to m.pickerCandidates.Count() - 1
            y = 228 + i * 60
            if i = m.pickerSel then addRect(m.content, 40, y, 1840, 54, m.SELBG)
            id = m.pickerCandidates[i]
            nm = id
            if m.states[id] <> invalid then nm = fname(id)
            addLabel(m.content, nm, 70, y, 1500, 54, "MediumSystemFont", m.TEXT, "left")
            if m.pickerType = "cameras" then
                if m.pickerChecked[id] = true then
                    addLabel(m.content, "[x]", 1600, y, 200, 54, "MediumBoldSystemFont", m.GOOD, "right")
                else
                    addLabel(m.content, "[ ]", 1600, y, 200, 54, "MediumSystemFont", m.MUTED, "right")
                end if
            else
                if i = m.pickerSel then
                    addLabel(m.content, "*", 1700, y, 120, 54, "MediumBoldSystemFont", m.ACCENT, "right")
                end if
            end if
        end for
    end if

    if m.pickerType = "cameras" then
        m.hintLabel.text = "Up/Down: choose    OK: toggle    Back: done"
    else
        m.hintLabel.text = "Up/Down: choose    OK: select    Back: cancel"
    end if
end sub

sub renderSettings()
    addLabel(m.content, "SETTINGS", 60, 165, 1000, 36, "SmallBoldSystemFont", m.MUTED, "left")

    av = m.base
    if av = "" then av = "(not set)"
    tv = "(not set)"
    if m.token <> "" then tv = "saved, ends with " + Right(m.token, 4)

    tname = "(auto)"
    if m.thermostatId <> "" then
        if m.states[m.thermostatId] <> invalid then tname = fname(m.thermostatId) else tname = m.thermostatId
    end if
    wname = "(auto)"
    if m.weatherId <> "" then
        if m.states[m.weatherId] <> invalid then wname = fname(m.weatherId) else wname = m.weatherId
    end if
    cname = "(all cameras)"
    if m.camNone then
        cname = "(none)"
    else if m.camList.Count() > 0 then
        cname = iStr(m.camList.Count()) + " selected"
    end if
    tfname = "24 hour"
    if m.timeFormat = "12" then tfname = "12 hour"
    thname = "Dark"
    if m.theme = "royal" then thname = "Blue"
    if m.theme = "light" then thname = "Light"

    labels = ["Home Assistant address", "Access token", "Test connection", "Home thermostat", "Home weather", "Cameras page", "Time format", "Theme"]
    values = [av, tv, m.connMsg, tname, wname, cname, tfname, thname]
    for i = 0 to 7
        y = 228 + i * 78
        if i = m.settingsSel then addRect(m.content, 40, y, 1840, 66, m.SELBG)
        addLabel(m.content, labels[i], 70, y, 540, 66, "MediumSystemFont", m.TEXT, "left")
        col = m.TEXT
        if i = 2 then
            if m.connOK then
                col = m.GOOD
            else if m.connMsg <> "Not tested yet" and m.connMsg <> "Testing..." then
                col = m.WARN
            else
                col = m.MUTED
            end if
        else if i >= 3 then
            col = m.ACCENT
        end if
        addLabel(m.content, values[i], 640, y, 1220, 66, "MediumSystemFont", col, "left")
    end for

    addLabel(m.content, "Example address: http://homeassistant.local:8123", 60, 870, 1800, 36, "SmallSystemFont", m.DIM, "left")
    addLabel(m.content, "Live video needs an http:// address. Still pictures and controls work with http:// or https://.", 60, 908, 1800, 36, "SmallSystemFont", m.DIM, "left")
    addLabel(m.content, "Press OK on a row to type the address, type the token, or test the connection.", 60, 946, 1800, 36, "SmallSystemFont", m.DIM, "left")
    addLabel(m.content, "Support: https://buymeacoffee.com/rwperkinsj4    (Developer use only. No warranty.)", 60, 984, 1800, 36, "SmallSystemFont", m.ACCENT, "left")
end sub

' ---------- Settings text entry ----------

function trimStr(s as string) as string
    while Len(s) > 0 and Asc(Left(s, 1)) <= 32
        s = Mid(s, 2)
    end while
    while Len(s) > 0 and Asc(Right(s, 1)) <= 32
        s = Left(s, Len(s) - 1)
    end while
    return s
end function

sub openKeyboard(field as string)
    m.keyboardField = field
    m.keyboardActive = true
    m.keyboardSaved = false
    kb = CreateObject("roSGNode", "StandardKeyboardDialog")
    if field = "base" then
        kb.title = "Home Assistant address"
        kb.text = m.base
    else
        kb.title = "Access token"
        kb.text = m.token
    end if
    kb.message = ["Type the value, then choose Save."]
    kb.buttons = ["Save", "Cancel"]
    kb.keyboardDomain = "generic"
    kb.ObserveField("buttonSelected", "onKeyboardButton")
    kb.ObserveField("wasClosed", "onKeyboardClosed")
    m.keyboard = kb
    m.top.dialog = kb
end sub

sub closeKeyboard()
    m.keyboardActive = false
    if m.keyboard <> invalid then
        try
            m.keyboard.close = true
        catch e
        end try
        m.keyboard = invalid
    end if
end sub

sub onKeyboardButton()
    if not m.keyboardActive or m.keyboard = invalid then return
    idx = m.keyboard.buttonSelected
    if idx = 0 then
        txt = trimStr(m.keyboard.text)
        field = m.keyboardField
        m.keyboardSaved = true
        m.keyboard.close = true
        if field = "base" then
            settingSet("base", txt)
            m.base = haBase()
        else if field = "token" then
            settingSet("token", txt)
            m.token = haToken()
        end if
        m.states = {}
        m.entities = []
        m.cams = []
        m.climateId = ""
        m.weatherId = ""
        m.people = []
        m.online = false
        m.connMsg = "Not tested yet"
        m.connOK = false
        if isConfigured() then
            m.connMsg = "Testing..."
            requestStates()
        end if
        if m.page = 4 then renderPage()
    else
        m.keyboard.close = true
    end if
end sub

sub onKeyboardClosed()
    m.keyboardActive = false
    m.keyboard = invalid
    m.top.setFocus(true)
    if m.page = 4 and not m.keyboardActive then renderPage()
end sub

sub testConnection()
    if not isConfigured() then
        m.connMsg = "Enter address and token first"
        renderPage()
        return
    end if
    m.connMsg = "Testing..."
    m.connOK = false
    renderPage()
    requestStates()
end sub

' ---------- Camera live video ----------

function camName(i as integer) as string
    if i < 0 or i >= m.cams.Count() then return ""
    return fname(m.cams[i])
end function

function camEntity(i as integer) as string
    if i < 0 or i >= m.cams.Count() then return ""
    return m.cams[i]
end function

function camColor(i as integer) as string
    if i = m.camSel then return m.ACCENT
    return m.TEXT
end function

sub startLive()
    if m.live then return
    ent = camEntity(m.camSel)
    if ent = "" then return
    if LCase(Left(m.base, 7)) <> "http://" then
        showLiveError("Live video needs an http:// address in Settings")
        return
    end if
    m.live = true
    m.liveLabel.text = "Starting live video..."
    m.liveLabel.color = m.TEXT
    m.liveLabel.visible = true
    m.wsTask.entity = ent
    m.wsTask.host = Mid(m.base, 8)
    m.wsTask.token = m.token
    m.wsTask.result = ""
    m.wsTask.error = ""
    m.wsTask.done = false
    m.wsTask.control = "run"
end sub

sub onWsDone()
    if m.wsTask.done <> true then return
    if not m.live then return
    if m.wsTask.error <> "" then
        showLiveError("Live video failed: " + m.wsTask.error)
        return
    end if
    url = m.wsTask.result
    if url = "" then
        showLiveError("Live video failed: no stream address")
        return
    end if
    content = CreateObject("roSGNode", "ContentNode")
    content.url = m.base + url
    content.streamformat = "hls"
    content.title = camName(m.camSel)
    m.liveLabel.visible = false
    m.video.content = content
    m.video.visible = true
    m.video.control = "play"
end sub

sub onVideoState()
    if not m.live then return
    s = m.video.state
    if s = "error" then
        showLiveError("Live video stopped: stream error")
    else if s = "finished" then
        showLiveError("Live video ended")
    end if
end sub

sub stopLive()
    m.live = false
    try
        m.video.control = "stop"
    catch e
    end try
    m.video.visible = false
    m.video.content = invalid
    m.liveLabel.visible = false
    m.top.setFocus(true)
end sub

sub showLiveError(msg as string)
    m.live = false
    try
        m.video.control = "stop"
    catch e
    end try
    m.video.visible = false
    m.video.content = invalid
    m.liveLabel.text = msg
    m.liveLabel.color = m.WARN
    m.liveLabel.visible = true
    m.top.setFocus(true)
end sub

' ---------- Actions ----------

sub toggleSelected()
    total = m.entities.Count()
    if total = 0 then return
    if m.sel < 0 or m.sel >= total then return
    id = m.entities[m.sel]
    dom = domainOf(id)
    if dom = "" then return
    cur = st(id)
    newState = ""
    if cur = "on" then newState = "off"
    if cur = "off" then newState = "on"
    svc = "/api/services/" + dom + "/toggle"
    if newState <> "" then
        m.expect[id] = newState
        m.expectDeadline[id] = CreateObject("roDateTime").AsSeconds() + 12
        if newState = "on" then
            svc = "/api/services/" + dom + "/turn_on"
        else
            svc = "/api/services/" + dom + "/turn_off"
        end if
    end if
    serviceCall(svc, {entity_id: id})
    if m.states[id] <> invalid and newState <> "" then
        m.states[id].state = newState
    end if
    if m.page = 2 then renderPage()
end sub

sub climateAct()
    id = m.climateId
    if id = "" then return
    if m.climateSel = 0 then
        cur = st(id)
        newMode = "off"
        if cur = "off" then newMode = "heat"
        serviceCall("/api/services/climate/set_hvac_mode", {entity_id: id, hvac_mode: newMode})
    else if m.climateSel = 1 or m.climateSel = 2 then
        cur = fa(id, "temperature", 70)
        delta = 1
        if m.climateSel = 2 then delta = -1
        serviceCall("/api/services/climate/set_temperature", {entity_id: id, temperature: cur + delta})
    else if m.climateSel = 3 then
        fan = LCase(toStr(fa(id, "fan_mode", "auto")))
        nf = "auto"
        if fan = "auto" then
            nf = "on"
        else if fan = "on" then
            nf = "Circulate"
        else
            nf = "auto"
        end if
        serviceCall("/api/services/climate/set_fan_mode", {entity_id: id, fan_mode: nf})
    end if
end sub

' ---------- Remote keys ----------

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    k = LCase(key)

    if m.keyboardActive then
        if k = "back" then
            closeKeyboard()
            renderPage()
            return true
        end if
        return false
    end if

    if m.pickerType <> "" then
        if k = "back" then
            if m.pickerType = "cameras" then
                closePicker(true)
            else
                closePicker(false)
            end if
            return true
        else if k = "up" then
            if m.pickerSel > 0 then m.pickerSel = m.pickerSel - 1
            renderPicker()
            return true
        else if k = "down" then
            if m.pickerSel < (m.pickerCandidates.Count() - 1) then m.pickerSel = m.pickerSel + 1
            renderPicker()
            return true
        else if k = "ok" then
            pickerOk()
            return true
        end if
        return true
    end if

    if m.live then
        if k = "back" then
            stopLive()
        end if
        return true
    end if

    if k = "right" then
        if m.page < (m.pageNames.Count() - 1) then m.page = m.page + 1
        if m.page = 2 then m.scroll = 0
        renderPage()
        return true
    else if k = "left" then
        if m.page > 0 then m.page = m.page - 1
        if m.page = 2 then m.scroll = 0
        renderPage()
        return true
    else if k = "up" then
        if m.page = 1 then
            if m.camSel > 0 then m.camSel = m.camSel - 1
            renderPage()
            return true
        else if m.page = 2 then
            if m.sel > 0 then m.sel = m.sel - 1
            renderPage()
            return true
        else if m.page = 3 then
            if m.climateSel > 0 then m.climateSel = m.climateSel - 1
            renderPage()
            return true
        else if m.page = 4 then
            if m.settingsSel > 0 then m.settingsSel = m.settingsSel - 1
            renderPage()
            return true
        end if
        return false
    else if k = "down" then
        if m.page = 1 then
            if m.camSel < (m.cams.Count() - 1) then m.camSel = m.camSel + 1
            renderPage()
            return true
        else if m.page = 2 then
            if m.sel < (m.entities.Count() - 1) then m.sel = m.sel + 1
            renderPage()
            return true
        else if m.page = 3 then
            if m.climateSel < 3 then m.climateSel = m.climateSel + 1
            renderPage()
            return true
        else if m.page = 4 then
            if m.settingsSel < 7 then m.settingsSel = m.settingsSel + 1
            renderPage()
            return true
        end if
        return false
    else if k = "ok" then
        if m.page = 1 then
            startLive()
            return true
        else if m.page = 2 then
            toggleSelected()
            return true
        else if m.page = 3 then
            climateAct()
            return true
        else if m.page = 4 then
            if m.settingsSel = 0 then
                openKeyboard("base")
            else if m.settingsSel = 1 then
                openKeyboard("token")
            else if m.settingsSel = 2 then
                testConnection()
            else if m.settingsSel = 3 then
                openPicker("thermostat")
            else if m.settingsSel = 4 then
                openPicker("weather")
            else if m.settingsSel = 5 then
                openPicker("cameras")
            else if m.settingsSel = 6 then
                if m.timeFormat = "12" then
                    m.timeFormat = "24"
                else
                    m.timeFormat = "12"
                end if
                settingSet("timeformat", m.timeFormat)
                updateClock()
                renderPage()
            else if m.settingsSel = 7 then
                if m.theme = "dark" then
                    m.theme = "royal"
                else if m.theme = "royal" then
                    m.theme = "light"
                else
                    m.theme = "dark"
                end if
                settingSet("theme", m.theme)
                applyTheme()
                renderPage()
            end if
            return true
        end if
        return false
    end if

    return false
end function
