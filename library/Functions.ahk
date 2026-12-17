;startup
CloseMiscScripts()
{
	DetectHiddenWindows 1
	scripts := WinGetList("ahk_class AutoHotkey")

	if scripts.Length {
		for hwnd in scripts {
			title := WinGetTitle(hwnd)
			if (InStr(title, "*") || InStr(title, "DetectBuffs") || InStr(title, "RemoteControl"))
				try WinClose("ahk_id " hwnd)
		}
	}

	DetectHiddenWindows 0
}
ShowLoading(percent:=0, timeLeft:="", Message:="") {
    global LoadingGui, LoadingBar, LoadingText, LoadingTime, GuiLoadstart

    if !IsSet(LoadingGui) {
		GuiLoadstart := A_TickCount
        LoadingGui := Gui("-ToolWindow -Caption")
        LoadingGui.BackColor := "202020"
        LoadingGui.SetFont("s10 cFFFFFF Bold")

        LoadingText := LoadingGui.Add("Text", "x10 y8 w180 Center", Message "... 0%")
        LoadingBar  := LoadingGui.Add("Progress", "x10 y32 w180 h12 cGreen Background404040", percent)
        LoadingTime := LoadingGui.Add("Text", "x10 y52 w180 Center", "Time Left: --")

        LoadingGui.Show("w200 h80 Center")
    }

	if (A_TickCount - GuiLoadstart > 60000)
	{
		MsgBox("An Error Has Occured`n`nTry Reloading",, "T10"), LoadingGui.Destroy()
		ExitApp
		return
	}

    LoadingText.Value := Message "... " percent "%"
    LoadingBar.Value  := percent
    LoadingTime.Value := "Time Left: " timeLeft

    if percent >= 100 {
        LoadingGui.Destroy()
        LoadingGui := ""
    }
}
;startup check
GetServerInvite(Token, ChannelId)
{
	MainGui["DiscordButton"].Text := "Fetching"
    endpoint := "https://discord.com/api/v10/channels/" ChannelId "/invites"

    ; --- 1) Try to GET existing invites ---
    existing := DiscordRequest("GET", endpoint, Token)
    
    if (existing && existing != "") {
        try {
            invites := JSON.parse(existing)
            
            ; Handle Map objects (AHK v2 JSON.parse returns Maps)
            if (invites is Map) {
                ; Check if it's an array-like Map (has Length property)
                if (invites.Has("Length") && invites["Length"] > 0) {
                    ; Get first invite from the Map
                    if (invites.Has(1)) {
                        firstInvite := invites[1]
                        if (firstInvite is Map && firstInvite.Has("code")) {
                            inviteLink := "https://discord.gg/" firstInvite["code"]
                            try Run(inviteLink)  ; Open the link
							MainGui["DiscordButton"].Text := "Discord"
                            return inviteLink
                        }
                    }
                }
                ; Handle single invite Map
                else if (invites.Has("code")) {
                    inviteLink := "https://discord.gg/" invites["code"]
                    try Run(inviteLink)  ; Open the link
					MainGui["DiscordButton"].Text := "Discord"
                    return inviteLink
                }
            } 
            ; Handle Array objects
            else if (invites is Array && invites.Length > 0) {
                if (invites[1] is Map && invites[1].Has("code")) {
                    inviteLink := "https://discord.gg/" invites[1]["code"]
                    try Run(inviteLink)  ; Open the link
					MainGui["DiscordButton"].Text := "Discord"
                    return inviteLink
                } else if (invites[1] is Object && invites[1].HasOwnProp("code")) {
                    inviteLink := "https://discord.gg/" invites[1].code
                    try Run(inviteLink)  ; Open the link
					MainGui["DiscordButton"].Text := "Discord"
                    return inviteLink
                }
            }
        } catch {
            ; Parse error, continue to create new invite
        }
    }

    ; --- 2) Create new invite if none exist ---
    body := '{"max_age":0,"max_uses":0,"temporary":false,"unique":true}'
    create := DiscordRequest("POST", endpoint, Token, body)
    
    if (create && create != "") {
        try {
            newInvite := JSON.parse(create)
            
            ; Handle Map object
            if (newInvite is Map && newInvite.Has("code")) {
                inviteLink := "https://discord.gg/" newInvite["code"]
                try Run(inviteLink)  ; Open the link
				MainGui["DiscordButton"].Text := "Discord"
                return inviteLink
            }
            ; Handle regular object
            else if (newInvite is Object && newInvite.HasOwnProp("code")) {
                inviteLink := "https://discord.gg/" newInvite.code
                try Run(inviteLink)  ; Open the link
				MainGui["DiscordButton"].Text := "Discord"
                return inviteLink
            }
        } catch {
            ; Failed to parse
        }
    }

	MainGui["DiscordButton"].Text := "Discord"
    return ""  ; Failed
}

DiscordRequest(method, url, token, body := "") {
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.Open(method, url, false)
        req.SetRequestHeader("User-Agent", "DiscordBot (AHK, " A_AhkVersion ")")
        req.SetRequestHeader("Authorization", "Bot " token)
        req.SetRequestHeader("Content-Type", "application/json")
        
        if (body != "") {
            req.Send(body)
        } else {
            req.Send()
        }
        
        if (req.Status >= 400) {
            return ""
        }
        
        return req.ResponseText
        
    } catch {
        return ""
    }
}
WmiQuery(Query, Field) {
    col := ComObject("winmgmts:").ExecQuery(Query)
    enum := col._NewEnum()
    item := unset
    while enum[item]
        return item.%Field%
    return ""
}
GetUpdateMessages()
{
	DiscordApiEndpoint := "https://discord.com/api/v10/channels/1360690272358633523/messages?limit=100"

	try
	{
		HttpRequest := ComObject("WinHttp.WinHttpRequest.5.1")
		HttpRequest.Open("GET", DiscordApiEndpoint, false)
		HttpRequest.SetRequestHeader("User-Agent", "DiscordBot (AHK, " . A_AhkVersion . ")")
		HttpRequest.SetRequestHeader("Authorization", "Bot " . Token)
		HttpRequest.SetRequestHeader("Content-Type", "application/json")
		HttpRequest.Send()
		Status := HttpRequest.Status
		Response := HttpRequest.ResponseText

		if (Status = 200)
		{
			RecentMessages := Jxon_Load(&Response)
			if (Type(RecentMessages) = "Array")
			{
				for _, Message in RecentMessages {
					Messages .= Message["content"] "`n"
					ids .= Message["id"] "`n"
				}
			
				if Messages = ""
					Return 0
				else
					Return [Messages, RecentMessages]
			}
		}

		else
			return 0
	}

	catch as error
		return 0
}
ShowUpdateUi(CheckForUpdate:=1)
{
	global

	if CheckForUpdate
	{
		if !CheckUpdate()
			Return
	}

	Extract := 0
	UpdaterLauncher := Gui("+Border +OwnDialogs +AlwaysOnTop +ToolWindow -LastFound -MinimizeBox", "Updater Launcher")
	OnExit(UpdaterGetOut)
	UpdaterLauncher.SetFont("s10", "Segoe UI")
	UpdaterLauncher.Add("Text", "x20 y15 w260 h40 Center c000000", "Update Available!")
	UpdaterLauncher.Add("Text", "x20 y45 w260 h55 Center", "Your current version of the macro is out of date. Would you like to download the newest version?")
	UpdaterLauncher.Add("Button", "x15 y140 w80 h30 vUpdate", "Update").OnEvent("Click", UpdateMacro)
	UpdaterLauncher.Add("Button", "x112 y140 w80 h30 vNextTime", "Later").OnEvent("Click", UpdaterGetOut)
	UpdaterLauncher.Add("Button", "x205 y140 w80 h30 vSkip", "Skip (90)").OnEvent("Click", UpdaterGetOut)

	UpdaterLauncher.Add("CheckBox", "x35 y110 vExtract", "Extract Folder")
	UpdaterLauncher.Add("CheckBox", "x165 y110 vSaveSettings Disabled", "Save Settings")
	UpdaterLauncher.Show("w300 h180 Center")

	loop
	{
		UpdaterLauncher["Skip"].Text := "Skip (" 91-A_Index ")"

		sleep(1000)
		if (A_Index > 89)
			UpdaterLauncher.destroy()
	}

	UpdateMacro(*)
	{
		global UpdaterLauncher
		IniWrite("Updated", "config.ini", "settings", "UpdateUiPid")
		Extract := UpdaterLauncher["Extract"].value
		UpdaterLauncher.destroy()
		Update(Extract)
	}
	
	UpdaterGetOut(ctrl, info)
	{
		if ctrl.name = "Skip"
			IniWrite("Skip", "config.ini", "settings", "UpdateUiPid")

		if ctrl.name = "NextTime"
			IniWrite("Later", "config.ini", "settings", "UpdateUiPid")

		UpdaterLauncher.destroy()
		Return 1
	}

	Return 1
}
CheckUpdate()
{
	global Version

	Attempt := IniRead("config.ini", "settings", "UpdateUiPid")
	if (Attempt = "Skip" || Attempt = "Updated")
		Return 0

	AllMessages := GetUpdateMessages()
	Messages := AllMessages[1], RecentMessages := AllMessages[2]
	if !Messages
		Return

	CurrentVersion := StrReplace(StrReplace(Version, "v"), ".")
	MessageContents := StrSplit(Messages, "`n")
	for k, v in MessageContents
	{
		if (InStr(v, "Version - v") && !InStr(v, "Old"))
		{
			MainGui["DiscordButton"].visible := 0
			MainGui["UpdateButton"].visible := 1
			Return 1
		}
	}

	Return 0
}
Update(Extract)
{
	global Version
	AllMessages := GetUpdateMessages()
	Messages := AllMessages[1], RecentMessages := AllMessages[2]
	if !Messages
		Return

	CurrentVersion := StrReplace(StrReplace(Version, "v"), ".")
	MessageContents := StrSplit(Messages, "`n")
	for k, v in MessageContents
	{
		if (InStr(v, "Version - v") && !InStr(v, "Old"))
		{
			NewVersion := StrSplit(StrReplace(StrReplace(StrReplace(v, " "), "v"), "."), "-")

			if NewVersion[2] < CurrentVersion
			{
				MsgObj := RecentMessages[k]
				attachments := MsgObj["attachments"]

				if (Type(attachments) = "Array" && attachments.Length > 0)
				{
					Links := ""
					for _, att in attachments
						Links .= att["filename"] ": " att["url"] "`n"
				}

				for _, att in attachments
				{
					url := att["url"]
					filename := att["filename"]
					SavePath := A_ScriptDir "\" filename
					
					try
					{
						; --- Download ---
						http := ComObject("WinHttp.WinHttpRequest.5.1")
						http.Open("GET", url, false)
						http.SetRequestHeader("User-Agent", "AHK-Updater")
						http.Send()

						if (http.Status != 200)
							throw Error("HTTP " http.Status)

						; --- Save binary ---
						stream := ComObject("ADODB.Stream")
						stream.Type := 1  ; binary
						stream.Open()
						stream.Write(http.ResponseBody)
						stream.SaveToFile(SavePath, 2)  ; overwrite if same filename
						stream.Close()

						; --- Extract ZIP into same folder ---
						if Extract
						{
							if InStr(filename, ".zip")
							{
								shell := ComObject("Shell.Application")
								zipFolder := shell.NameSpace(SavePath)
								destFolder := shell.NameSpace(A_ScriptDir)

								if zipFolder && destFolder
									destFolder.CopyHere(zipFolder.Items)
								else
									MsgBox("Failed to extract ZIP: " SavePath)

								MsgBox("ZIP extracted to: " A_ScriptDir)
							}
						}

						else
							MsgBox("File Downloaded to: " A_ScriptDir)
					}
					catch as error
						MsgBox("Failed to download " filename)
				}

				Else
					Return
			}
			
			else
				Continue
		}
	}

	Return
}
;ui
ClearStatus(*)
{
	global

	IniWrite("", "config.ini", "settings", "Status")
	StatusLog := []
	UpdateMacroStatus("Cleared")
}
MacroHotkeys(Mode)
{
	try
	{
		Hotkey f1, Mode
		Hotkey f2, Mode
		Hotkey f3, Mode
		Hotkey f4, Mode
	}
}
NextPage(*)
{
	global
	if CurrentPage = 0
	{
		for k, v in FieldSettings
			loop 2
				MainGui[v (A_Index = 2 ? "Text" : "")].visible := 0

		for k, v in FieldSettings2
			loop 2
				MainGui[v (A_Index = 2 ? "Text" : "")].visible := 1

		CurrentPage := 1, MainGui["NextPage"].enabled := 0, MainGui["PrevPage"].enabled := 1
	}
}
PrevPage(*)
{
	global
	if CurrentPage = 1
	{
		for k, v in FieldSettings
			loop 2
				MainGui[v (A_Index = 2 ? "Text" : "")].visible := 1

		for k, v in FieldSettings2
			loop 2
				MainGui[v (A_Index = 2 ? "Text" : "")].visible := 0

		CurrentPage := 0, MainGui["NextPage"].enabled := 1, MainGui["PrevPage"].enabled := 0
	}
}
SettingsNextPage(*)
{
	global
	if CurrentSettingsPage = 0
	{
		for k, v in AltSettings
			loop 2
				MainGui[v (A_Index = 2 ? "Text" : "")].visible := 0

		for k, v in AltDiscordSettings
			loop 2
				MainGui[v (A_Index = 2 ? "Text" : "")].visible := 1

		CurrentSettingsPage := 1, MainGui["SettingsNextPage"].enabled := 0, MainGui["SettingsPrevPage"].enabled := 1, MainGui["DiscordText"].visible := 1
	}
}
SettingsPrevPage(*)
{
	global
	for k, v in AltDiscordBotSettings
		loop 2
			MainGui[v (A_Index = 2 ? "Text" : "")].visible := 0

	for k, v in AltDiscordWebhookSettings
		MainGui[v].visible := 0

	if CurrentSettingsPage = 1
	{
		for k, v in AltSettings
			loop 2
				MainGui[v (A_Index = 2 ? "Text" : "")].visible := 1

		for k, v in AltDiscordSettings
			loop 2
				MainGui[v (A_Index = 2 ? "Text" : "")].visible := 0

		CurrentSettingsPage := 0, MainGui["SettingsNextPage"].enabled := 1, MainGui["SettingsPrevPage"].enabled := 0, MainGui["DiscordText"].visible := 0
	}
}

SetTrayMenu()
{
	A_TrayMenu.Add()
	A_TrayMenu.Add("Start Script", f1)
	A_TrayMenu.Add("Pause Script", f2)
	A_TrayMenu.Add("Reload Script", f3)
	A_TrayMenu.Default := "Start Script"
}
GetGUIPos()
{
	global MainGuiXValue, MainGuiYValue
	wp := Buffer(44)
	DllCall("GetWindowPlacement", "UInt", MainGui.Hwnd, "Ptr", wp)
	x := NumGet(wp, 28, "Int"), y := NumGet(wp, 32, "Int")
	if (x > 0)
		try IniWrite x, "config.ini", "Settings", "MainGuiXValue"
	if (y > 0)
		try IniWrite y, "config.ini", "Settings", "MainGuiYValue"
}
UpdateMacroStatus(Message:="")
{
	global
	if Message = LastStatus
		Return

	LastStatus := Message, LogText := ""
	try SendMessageToDiscord(Message)
	UpdateLog(Message)
}
UpdateLog(Message)
{
	global

	if (!IsObject(StatusLog) || (Type(StatusLog) != "Array"))
   		StatusLog := []

	StatusLog.Push(Message)

	if StatusLog.Length > 9
	{
		loop StatusLog.Length-9
			StatusLog.RemoveAt(A_Index)
	}

	For k, v in StatusLog
		LogText .= (k = 1 ? "" : "`n") v

	MainGui["Status"].Text := LogText
	LogText := StrReplace(LogText, "`n", "|")
	IniDelete("config.ini", "settings", "Status")
	IniWrite(LogText, "config.ini", "settings", "Status")
}
;settings
CreateSettingsFolder()
{
	global
	defaults := Map()

	defaults := Map("MoveSpeedNum", 29
		, "Vip", "None"
		, "Gumdrops", 0
		, "AlignDrops", 0
		, "CommunicationType", "Sockets"
		, "HiveSlot", 6
		, "Field", "Pepper"
		, "AltRole", "Fuzzy 1"
		, "Pattern", "ModDiamond"
		, "MovementType", "Walk"
		, "SatAlignType", "Fast"
		, "SetPlanter", "Locked"
		, "Mobs", "Ignore"
		, "Guiding", "Locked"
		, "BotToken", ""
		, "ChannelID", ""
		, "LogText", ""
		, "HotBar1", "None"
		, "HotBar2", "None"
		, "HotBar3", "None"
		, "HotBar4", "None"
		, "HotBar5", "None"
		, "HotBar6", "None"
		, "HotBar7", "None"
		, "HotBarTimer1", 0
		, "HotBarTimer2", 0
		, "HotBarTimer3", 0
		, "HotBarTimer4", 0
		, "HotBarTimer5", 0
		, "HotBarTimer6", 0
		, "HotBarTimer7", 0
		, "HotBarOnStar1", 0
		, "HotBarOnStar2", 0
		, "HotBarOnStar3", 0
		, "HotBarOnStar4", 0
		, "HotBarOnStar5", 0
		, "HotBarOnStar6", 0
		, "HotBarOnStar7", 0
		, "Combo", "Disabled"
		, "MainGuiXValue", A_ScreenWidth//2
		, "MainGuiYValue", A_ScreenHeight//2)

	for k, v in defaults
       	IniWrite(v, "config.ini", "settings", k)
}
Init()
{
	global

	MacroHotkeys("Off")
	(!FileExist("config.ini") || !IniRead("config.ini", "settings")) && CreateSettingsFolder()
	HotBar2 := IniRead("config.ini", "settings", "HotBar2"), HotBar3 := IniRead("config.ini", "settings", "HotBar3"), HotBar4 := IniRead("config.ini", "settings", "HotBar4"), HotBar5 := IniRead("config.ini", "settings", "HotBar5"), HotBar6 := IniRead("config.ini", "settings", "HotBar6"), HotBar7 := IniRead("config.ini", "settings", "HotBar7")
	HotBarTimer2 := IniRead("config.ini", "settings", "HotBarTimer2"), HotBarTimer3 := IniRead("config.ini", "settings", "HotBarTimer3"), HotBarTimer4 := IniRead("config.ini", "settings", "HotBarTimer4"), HotBarTimer5 := IniRead("config.ini", "settings", "HotBarTimer5"), HotBarTimer6 := IniRead("config.ini", "settings", "HotBarTimer6"), HotBarTimer7 := IniRead("config.ini", "settings", "HotBarTimer7")
	LastHotBarTimer2 := 0, LastHotBarTimer3 := 0, LastHotBarTimer4 := 0, LastHotBarTimer5 := 0, LastHotBarTimer6 := 0, LastHotBarTimer7 := 0
	HotBarOnStar2 := IniRead("config.ini", "settings", "HotBarOnStar2"), HotBarOnStar3 := IniRead("config.ini", "settings", "HotBarOnStar3"), HotBarOnStar4 := IniRead("config.ini", "settings", "HotBarOnStar4"), HotBarOnStar5 := IniRead("config.ini", "settings", "HotBarOnStar5"), HotBarOnStar6 := IniRead("config.ini", "settings", "HotBarOnStar6"), HotBarOnStar7 := IniRead("config.ini", "settings", "HotBarOnStar7")
	MoveSpeedNum := IniRead("config.ini", "settings", "MoveSpeedNum"), ((MoveSpeedNum = "" || MoveSpeedNum < 0 || MoveSpeedNum > 100 || !MoveSpeedNum) && MoveSpeedNum := 29)
	Vip := IniRead("config.ini", "settings", "Vip"), (Vip = "" && Vip := "None")
	Gumdrops := IniRead("config.ini", "settings", "Gumdrops"), ((Gumdrops = "" || Gumdrops > 7 || Gumdrops < 0) && Gumdrops := 0)
	AlignDrops := IniRead("config.ini", "settings", "AlignDrops"), (AlignDrops = "" && AlignDrops := 0)
	CommunicationType := IniRead("config.ini", "settings", "CommunicationType"), (CommunicationType = "" && CommunicationType := "Sockets")
	HiveSlot := IniRead("config.ini", "settings", "HiveSlot"), (HiveSlot = "" && HiveSlot := 6)
	Field := IniRead("config.ini", "settings", "Field"), (Field = "" && Field := "Spider")
	AltRole := IniRead("config.ini", "settings", "AltRole"), (AltRole = "" && AltRole := "Fuzzy 1")
	Pattern := IniRead("config.ini", "settings", "Pattern"), (Pattern = "" && Pattern := "ModDiamond")
	MovementType := IniRead("config.ini", "settings", "MovementType"), (MovementType = "" && MovementType := "Walk")
	SatAlignType := IniRead("config.ini", "settings", "SatAlignType"), (SatAlignType = "" && SatAlignType := "Fast")
	SetPlanter := IniRead("config.ini", "settings", "SetPlanter"), (SetPlanter = "" && SetPlanter := "Locked")
	Mobs := IniRead("config.ini", "settings", "Mobs"), (Mobs = "" && Mobs := "Ignore")
	Guiding := IniRead("config.ini", "settings", "Guiding"), (Guiding = "" && Guiding := "Locked")
	BotToken := IniRead("config.ini", "settings", "BotToken")
	ChannelID := IniRead("config.ini", "settings", "ChannelID")
	MainGuiXValue := IniRead("config.ini", "settings", "MainGuiXValue"), ((MainGuiXValue <= 0 || MainGuiXValue = "" || MainGuiXValue > A_ScreenWidth-75) && MainGuiXValue := A_ScreenWidth//2)
	MainGuiYValue := IniRead("config.ini", "settings", "MainGuiYValue"), ((MainGuiYValue <= 0 || MainGuiYValue = "" || MainGuiYValue > A_ScreenHeight-75) && MainGuiYValue := A_ScreenHeight//2)
	LogText := IniRead("config.ini", "settings", "Status")
	Combo := IniRead("config.ini", "settings", "Combo")
	FieldSettings := ["Field", "AltRole", "Pattern", "MovementType", "SatAlignType", "Combo"]
	FieldSettings2 := ["SetPlanter", "Mobs", "Guiding"]
	AltSettings := ["MoveSpeedNum", "Vip", "Gumdrops", "AlignDrops", "CommunicationType", "HiveSlot"]
	AltDiscordSettings := ["BotBtn", "WebhookBtn"]
	AltDiscordBotSettings := ["BotToken", "ChannelID", "ConnectBtn"]
	AltDiscordWebhookSettings := ["WebhookText"]
	StartRemoteControl()

	if (LogText != "")
	{
		LogText := StrReplace(LogText, "|", "`n")
		StatusLog := StrSplit(LogText, "`n")
		MainGui["Status"].Text := LogText
	}
	else
		StatusLog := []

	pToken := Gdip_Startup()

	(bmp := Map()).CaseSense := 0
	bmp["Pollen"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAC8AAAASCAYAAADLw4ffAAAAAXNSR0IArs4c6QAAAFtJREFUSEtjZBjCgHEIu51h+DheSFT8Pywm3r1+Oeg9huLAIe/4oRDisNSBEfKjjqdTETa80vyQLm1G0/xApHk62Uk1awZ9LYrPp6OOp1o6INGg0ZAnMcCophwAMrskE17dtboAAAAASUVORK5CYII=")
	bmp["Pollen2"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAAXNSR0IArs4c6QAAAA1JREFUGFdj+P///38ACfsD/QVDRcoAAAAASUVORK5CYII=")
	bmp["E"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAUAAAAeCAYAAADkftS9AAAANklEQVR4AeyROw4AIAhDlUNqPKHRSwJh4bMxQ9Mub+yDdTbGweD8+6adQOaulWC/pOqT3uN1BAAA///Zu8y1AAAABklEQVQDAAi2KlZfZvnKAAAAAElFTkSuQmCC")
	bmp["MakeHoney"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAB0AAAAQCAYAAADqDXTRAAAAVUlEQVR4AeyUMQoAIAhF0yW6/2GjyXBw/qDiosGnIe3JG+QrT7KywDEOg7q0ZwXaZ2VQA+rdDHpokyeqypNmej2KIj2jN2IP9o5eqChSUKZXN54N+gEAAP//MaPl7AAAAAZJREFUAwCOgVej4TbiEAAAAABJRU5ErkJggg==")
	bmp["Make"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAABgAAAAMCAYAAAB4MH11AAAAZUlEQVR4AexRQQoAIAirLtH/HxudigWFjeySl6Bg4Jw4ciHXUiUcPamhJnmh0BlhmbgkyUfP6AayyR4njWd3vBvsBKveOwYc7uAmP8AymdWocWYTAyzS8A20y8y+yYkQKoJmwKUBAAD//+CkiZcAAAAGSURBVAMAQ8hjiXrLWKUAAAAASUVORK5CYII=")
	bmp["MobHealthBar"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAgAAAACCAYAAABllJ3tAAAAAXNSR0IArs4c6QAAABNJREFUGFdjlH/u8p8BD2AkpAAA1XYElV55JcEAAAAASUVORK5CYII=")
	bmp["ClaimHive"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAADMAAAAUCAMAAAFg0cUAAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAGUExURff/+QAAAJz6Ds8AAAACdFJOU/8A5bcwSgAAAAlwSFlzAAAOwgAADsIBFShKgAAAAGNJREFUKFPtj9sKgDAMQ+3//7TNZbYbok8KgoexLEk32BaBlVDzZA2QTmqBujlzMnnEcwN35tbZVspQ2EqIsseq3iAEw0jJRcPto82UzRMd/r1wShZbaPTAKVls0Yr/zlt3InZhnwMqg6pSYgAAAABJRU5ErkJggg==")
	bmp["Inventory"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAABMAAAAXCAYAAADpwXTaAAAAcklEQVR4AeySUQoAIAhDq/vfuZoQDIo0RPAjSRpm+pJacVoncxdjlvhiIOeOVh1LBqo6zUrDebFk3OlV5yHDfJk+DxlTQQsZcJcjuLS2I5e94QIHPFrI5h+9LmsDKWZN1vJ+MW1C+3nymeHj3nx/0DkyAAAA///tGi3dAAAABklEQVQDANRdb+OgVjzpAAAAAElFTkSuQmCC")
	bmp["CloseBee"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAABkAAAAdCAYAAABfeMd1AAAAp0lEQVR4AeyR0QmAMBBD1XFcwG8n99sFXEfJR0COpqQtCMIJJfbq5dXcMn3wJKQp5Izrp3Gt236rq9fO2GMN/jqPWZnhjGZKLQiaYaZAOK8tGwITgKBcLrQJQnNqhLIedQgSzdS+C+LGRGgXhM2udkHcWfASXRA2u9oEibOIewW1ITCMMcX9MEQZAq7MWbf/hA1RFfz93TDkbabeE6KSKdYzrmIsqvgAAAD//1sgrfIAAAAGSURBVAMAfbMoOwR5FOgAAAAASUVORK5CYII=")
	bmp["CPU"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAA0AAAAHCAYAAADTcMcaAAAAQUlEQVR4AYSQUQoAMAhCV/e/89aDfUmZEFFpRnkG3A8d0x5FkKNA1kiU2tzqrGWxkXRunborMLFOENSF2j4CQhcPAAD//0sj6f4AAAAGSURBVAMARnEYC0jnLzkAAAAASUVORK5CYII=")
	bmp["GPU"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAA0AAAAHCAYAAADTcMcaAAAAR0lEQVR4AYyQAQoAIAgDy///uTwo0JGVMKI5T9BaUWOVtrHLIcLdi1dlTKr5+pvD+g79AtKmCABUQdImglEKoYd3PQShkyYAAAD//9pf344AAAAGSURBVAMAWvYcC9I+Dx8AAAAASUVORK5CYII=")
	bmp["Mem"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAABEAAAAHCAYAAADu4qZ8AAAASElEQVR4AaRPQQ4AIAhK//9ngxsztly5uQkJSRZqfVZ2PTyrczecgdIlwFA8mZ/i6LWcjzjuZy6y3Ru5kQkjsilwPTJxQuU2AAAA//+r3Qj/AAAABklEQVQDAOhIHAOkXtImAAAAAElFTkSuQmCC")
	bmp["Sent"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAABMAAAAGCAYAAAAhS6XkAAAATElEQVR4AayOQQoAIAgEy///2ZzDgh5CoYStRdcp86j1WIFwEMbxQwBtR01hLCibPb3A7PKzHMBLhCcqMOhawkvqdXeBdeHbnEeZHQAAAP//JtCRTAAAAAZJREFUAwDkPiQFQAhgsgAAAABJRU5ErkJggg==")
	bmp["ShiftLockOn"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACQAAAAiCAYAAAA3WXuFAAABWUlEQVR4AeyTi27CMAxFAW3sL7dv2/5ygIAeRCUrdZyb1EIIgXTJy745dtvd5sl+b6DWA3mdDu3/zhf0dR+Zt6pXzqUO7X9Pl9Ls8L3bov/7yLyMGVk3gaj88POxHTEnh3xGVSEQZmsrJx+f1UCYYKYaRXH44BfFzGfVDmEyB2WMqp8LpFYzg35OX9o8j0bF1wVSqrEQx+lLs+salOLrAtUM7T4Q5VqBsjnefAgo42IPhr0hoLI7GKHaPmeqhoCseXa3VgNldMUWuACKPs2MbkT+gC2AlE+TxEgReMt/ARRd9IizLiD1fVHjvAK7gKwBj8XKnq2Zu0CtF48L6YIVexlygXjxFKgMgNLDBSIoG0otsAqUCQUMBeLZUghEsmpErKceGPKbQASNCBDyegtSgPC9iUtK3Q6mP7s/LTe9IOSgLiAuKYUJsvusR9UFNHpJT94bqNWtp+vQFQAA//8aM7bnAAAABklEQVQDAJnSsEUaVD+5AAAAAElFTkSuQmCC")
	bmp["BlueBoost"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAABIAAAABCAYAAADTjP5iAAAAIElEQVR4AYyLsQkAAAzCSv9H/FhxczQQyJKnoPZG+kkbAAD//4S0Gv0AAAAGSURBVAMAiYgY43IN83wAAAAASUVORK5CYII=")
	bmp["BabyLove"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAgAAAABCAYAAADjAO9DAAAAD0lEQVR4AWLqffL5Pz4MAAAA///QNj2iAAAABklEQVQDALnqGxtRPj1+AAAAAElFTkSuQmCC")
	bmp["Balloon"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACYAAAABCAYAAACylNwgAAAAHElEQVR4AczDMQkAAAACQTCV/WMJojV+OKUe0QEAAP//nyF+awAAAAZJREFUAwAsw3jXMD7neAAAAABJRU5ErkJggg==")
	bmp["Focus"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACYAAAABCAYAAACylNwgAAAAHElEQVR4AczDMQ0AAADCsIQDIfj3OGzsaEYxOgAAAP//UTzr0wAAAAZJREFUAwBJ+1GnAv26tgAAAABJRU5ErkJggg==")
	bmp["Clock"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACYAAAABCAYAAACylNwgAAAAHElEQVR4AczDQREAAAABwRmdtJZKEWrcY9V4RAcAAP//aoAXoAAAAAZJREFUAwBW8mjPSLuiIAAAAABJRU5ErkJggg==")
	bmp["Inspire"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACAAAAABCAYAAAC/iqxnAAAAKElEQVR4AZyMsQkAAAzCpDf0/xe7dG9xcHRRkAyB1E6fDjP5lCYL9h4AAP//adwCWAAAAAZJREFUAwCDZDs7i+kXWwAAAABJRU5ErkJggg==")
	bmp["BlueExtract"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACYAAAABCAYAAACylNwgAAAAI0lEQVR4AayNMQ0AAAzClimc6skCggIemvTq0cUfk1Mm/dwFAAD//zacjnEAAAAGSURBVAMAj/k3WTv9zDgAAAAASUVORK5CYII=")
	bmp["PuppyLove"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACYAAAABCAYAAACylNwgAAAAHElEQVR4AczDMQ0AAADCsATzmMQJB9jYUTUe0QEAAP//zY5VIQAAAAZJREFUAwA6f3/RLyrbvQAAAABJRU5ErkJggg==")
	bmp["Bomb"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACYAAAABCAYAAACylNwgAAAAKUlEQVR4AXSLwQkAAAgCo2Xcf8LCnwgnCIrnTknSkQvFmn+EYkje2dMDAAD//2/DTMkAAAAGSURBVAMAJ5kUW6tSIL8AAAAASUVORK5CYII=")
	bmp["PopStar"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACYAAAABCAYAAACylNwgAAAAHElEQVR4AczDQREAAAABwRlZdRFBXGrcY+V0RAcAAP//HGNlkQAAAAZJREFUAwBOl18pSmQz4gAAAABJRU5ErkJggg==")
	bmp["ScienceBuff"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAABAAAAABCAYAAADXeS5fAAAAHElEQVR4AaTDIQ0AAAACwQ1P/wz0w0OIF6fGIw4AAP//0QT0BwAAAAZJREFUAwBsLiqT8yxG6QAAAABJRU5ErkJggg==")
	bmp["LeaveShop"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACYAAAAPCAYAAACInr1QAAAAZ0lEQVR4AeyUsQrAIBBDq0vp/39s6WSJILg8Th10iRDUoF54wuW3fOXaOEbr5Y2Zpko5WI9L3xnpCLEn3SnSkWA9PVo7GJEh38SIDPkmRmTIN7FGRo1VXb/taa7EdDASPbDiK1x07wcAAP//1lTzOQAAAAZJREFUAwAyIFNrn/ur4wAAAABJRU5ErkJggg==")
	bmp["RedCannon"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAABEAAAAJCAYAAADU6McMAAAAUElEQVR4AcxPQQoAIAgrL9H/HxudjAleQpfHgjFyc0NZurUlj2m+Ao/4J+LZR4/m94yGwIwmMMMzhC27ZiFoy1A5yUJgzOBtjC2EGSraPyEHAAD//5dv4/4AAAAGSURBVAMA4aor70qLlwUAAAAASUVORK5CYII=")
	bmp["Standing"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACIAAAAGCAYAAACmekziAAAAdUlEQVR4AayPUQ6AIAxDhT8v4P3P5wX8REryEli2kBmNzVhZS1eP/t1Pa6C3yy9+ITaN5i2sxN6rH0GusxRgRV96vKjWA56q+xFEhyy0BchopfHm00EwYhtVzzjLbYP89RDBIr+qDWcgiGpkFM17/Pyezpp5AQAA///wJR/vAAAABklEQVQDAG0FasPkmpZ8AAAAAElFTkSuQmCC")
	bmp["No"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAABwAAAALCAYAAABs3u23AAAAa0lEQVR4AbSRQQrAMAgEm1xK///Y0lPKHLy5JrSbgAiuOi7p93jGsfBmfeiEWoVGdNXwpX61s6m50FIgl6jBv/UUyDW7oCkQF0DJ7pBAQDtclkBcuqElEJdu6BQYULIjloAOUOywAqv/Du0FAAD//3XLOi8AAAAGSURBVAMAjoozq+IpK2AAAAAASUVORK5CYII=")
	bmp["Cancel"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAFAAAAAMCAYAAAD1XTohAAAAvElEQVR4AeyX0Q6DIBRD516W/f/HLnvCnER8ooUIKiomDeaWektFEt+v5fqFf1huTxnon4Mz5rROF7mUPnJqRLMGqCYdWf9On0nB+WAhSkfdaeGUnjq8Q1cBOqN7cYSkQqYO73o/PkAXTgk3AixJycxpGiDbXcF4OJ1SnqnzGTuDTQOkEQ1TgOsVKb+xlvPcPMBcw7vxI8DKNzoCvEqAHMiVXruUrzuQQ5NFOpSsQOlLtFvn5Lzb54a6P9gZAAD//+gFFD4AAAAGSURBVAMAm30AQPbWt1gAAAAASUVORK5CYII=")
	bmp["RedX"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAwAAAAQCAYAAAAiYZ4HAAAAjUlEQVR4AYSQyw2AQAhE1Y6swLMVe7YBLUkdkreZJfiJhFmYB67T8Dzzsl6KR5avego1A5BQUJR+iwDOfRvfDAzBE4CbMXjNdQOY4M0KbsCX0Yd1gDeYni/XAb4FfaQf8gsAkn8BPq0EaOouCkye2wY3u0GannQDdMhRbQnAJ2SIM54AKFYTc60DAL/yDQAA//+/CsblAAAABklEQVQDALdGNwGl0HydAAAAAElFTkSuQmCC")
	bmp["ClickToContinue"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAC0AAAAGCAYAAABXcRdvAAAAeUlEQVR4AbSQUQrAIAxDp3+7wO5/vl1gn44MHgShbFYnBDVpY2w9r9a2ySUP4FbiuPsZrt9VA1zruepi5izDYy8FRB7SIw1eNQDO/eGmQ2MU7XpUiPQM/3toJrcyeJVp5rejPSvfeSatKThGAinM117VvXn3Ne5P7w0AAP//8FvP3QAAAAZJREFUAwBXUmqBii2WMAAAAABJRU5ErkJggg==")
	bmp["StickerX"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAYAAADED76LAAAASUlEQVR4AYzOgQkAIQxDUa8DuPLhyi6gPEEQUVD40CYxNErODWl7NMRf67d5iUHjheEEkz4CFr8mdiZGwHDjPaB2srZdG9wj2AEAAP//X9rRKwAAAAZJREFUAwBRLSGt0b4crAAAAABJRU5ErkJggg==")
	bmp["MoveSpeed"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACMAAAAICAYAAABzskasAAAAxElEQVR4AZxT0Q7CIAwUN9gwOo0x/v8nqg+yAQtSQxwdxY0tNG0v1/ZIx37nv+vt7rxLTg7nXJD8uuYkXlU1iQvRIPwrJlGxABijGUWx1pD4OFoS13pA+CYxsRApD+h2rZQoj7lLcYkYcohSbzSjVwrdtjtf5nWQJ8YYcyVi0NC1yev5QOJCHWDInHOsRAwUh16T82uZkhA17d9VkX2gtEQM8BObrwUIQ49XBVhsuVe3SUyuWTzQx/BfeJee+NUdT92P9wEAAP//3111FwAAAAZJREFUAwAfeje4ssNaqwAAAABJRU5ErkJggg==")
	bmp["Load"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAF4AAAAQCAYAAACfgMhyAAAAoUlEQVR4AeyX0QqAIAxF05fo/z82ejIWyJ6Gm9hW4wYjsbmTp0FYz3a17eXLwrDkSq9NNbQh1bDOa3k9r1oBf8g/yl40sXovGiblEDeleNrY1wPig74QxEN8kIEgLDoe4oMMBGHR8RC/zkA/pIzu64j2Smk7ng4qo7DrElZMTKcVP+HCdQnEu+pmGMSzC9cRxLvqZtgjfvT3l55zGYysBm4AAAD//+kitJoAAAAGSURBVAMAPE3Gp6HPdGcAAAAASUVORK5CYII=")
	bmp["QuestMenu"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACwAAAAhCAYAAACiGknfAAAAwUlEQVR4AeyYUQ6EIAxEwfsfeWG2fLnbRLAw6M80NrGBTidPTQwHZqIWoCUqno4jzUS2tpYpz3Qv9djkWH8mRWzquTts+Gx9506Gd3MXYRF2BPRKOCD0UoTpSJ1gmLD/2XF628uw4e2OBgNkeABoeVmEewh/P9jevt6aCPfoMNaWCbfHzDByV2PZ8N1BrH2XhlkD2DoyzCbq9UTYE2HXIswm6vVE2BNh13Y+XBJQTReWcxeG0c6RLWtJtXz+EsHZXwAAAP//KNne5wAAAAZJREFUAwCEEhFnS/Tq9wAAAABJRU5ErkJggg==")
	bmp["Disconnected"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAADcAAAAICAYAAABd92c+AAAAsUlEQVR4AcyRgQrDIAxEt/r/fyy4PplwHAnOtaUVriaXi8nRre3nlZy91LwUcWjgHfAO15D/oxk92k+s2IYouxFnNeffdrzOWybpqep+0aiemB7u/tj3Qz41h+gpGCZ8H/w4Rz41lzXSrEDHcKD8iDN+1K+4p+ZWhmIQ3GEk2jM1d2RBDPqwiHPN2XlortbaWAacPfDIe6v7dHP8JUUpZXkH7SeOHmA5ag7VRhqtr8QfAAAA//9kTQbAAAAABklEQVQDAKsKy7m7LHURAAAAAElFTkSuQmCC")
	bmp["Keep"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAEIAAAAcCAYAAADV0GlvAAABw0lEQVR4AeyYzW7DMAyD11y2vv/DDjtl+IpwYFT/KKkPSZcBhGyJomzGu3T6nn9m4aPxJw6xQTttaTrtyQcfPGWEv4L77fM2+AyHkOsa8R9M4Es0jTirCZxb4JIZNI2QwNn/HWRKjLofsWoETRD2gv4aspq1fvJbNGpc1yka4YQ9r8H7S4fo1enpcXp1NDKQzpMRKmREShzvx8SIUk/MjdBwzXgG9l5nvTLCD0DxFZSGoad8Zpa49DmUH6Eh3ZURSnrMDBN/C1c9MY7QiJq9PTOfjMBtoSdw9jr31B1WRnhBBCKOEbeAnhqkQ13rUqReg/jUtX4lroyIQm7MqIFxxlH2TSM4pJvB/l3RNcIvvuVVYGALqrl+XIvTi7Fvz36TEXsGHLnHP2zKCL6ILuTNyr1DTBmRvWjGMIwENc0RGq5dm+V5ZqaNgKwBLqJcKcKLEI+81q0IL0J88lq3IryIP/48P5ZpI2C7GexLyHDoa/FaNXqFLE/8GOm/T1+PX9w2GeFCOOx7XzPA93Hdq8PvcXp1NAC8GqgLk5OUbMUs33lx3dL3WuzzvfNGrHe/iBHDj6RxGbF8jcuIy4jFgSVcL2Ix4hcAAP//YeZO6wAAAAZJREFUAwA5TI4SFHhsbAAAAABJRU5ErkJggg==")
	bmp["Feed"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAD0AAAATCAYAAAAjxAWvAAABMklEQVR4AexViwqDMAzUOhhj7P9/VCYDxXHCQVrShzZsFhxkbZO75s5KddP6WfdG1+iPPl2j+qtke6Yf/b0viaqOJyB7pk+g5ycSLtMWj5mXRTiW7h3yuK7lYx/uYXrScmM24JiqlWBq+eyB0TONjbUAMBfgARO7CFEjBvMwWNP48zJvcGK2RfDHmsZnjhTPNJNnG1+3Z2+pycS0fMo5ccRKHHM4EZnX5sTK2rhMq1zn5iam2QSCYkFMaoxxkU/xBrfPhofGk9Yi1bDFmme6RQNHNJua1t4SLRcTqmG1XIxfmjc1Xdr03zhT07kLJ2f2KB9vQ25vWTcxvbepFIC55I/LO/X5Abw6TExDBYXjtFIBrBbkD27oavglXDPTMELhmIeBGiLMy3WqjhpC4sN5rk78FwAA///kSzWIAAAABklEQVQDAApbeYZDEK7xAAAAAElFTkSuQmCC")
	bmp["Coco"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACMAAAAICAYAAABzskasAAAAh0lEQVR4AayRQQ6AIAwEhaMf8P/P8wNeMXNo0mxoXAwmFXYZ2o32+xnjMB9YLb36dQ6vDBq/81qp62wtqroX56wrjB2G9NocjZ8H4mWte3hl0Ph2GG060zSc+a63NYw7tOK2huFzV4Mc3w7DIP0NaPw8CC9r3cMrg8bvvBBa2iR05sLT9S/zAgAA//8+FtvaAAAABklEQVQDAJG9mXiARUixAAAAAElFTkSuQmCC")
	bmp["JoinedFriend1"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAABgAAAAGCAYAAADZq14TAAAAW0lEQVR4AcSQQQoAIQwD3Z7W/z9Wb8oUhVAoeBGFaExSi7XW+ihrKV+SH+gKF8OGH6SCZrX+HwTAY4g7uoIs+gmM0C6GK7KHyGee1sO9AeQW3jbIRsF48E5+PQEAAP//snm+GwAAAAZJREFUAwAYYTuh97nJTwAAAABJRU5ErkJggg==")
	bmp["itemmenu"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACcAAAAuAQAAAACD1z1QAAAAAnRSTlMAAHaTzTgAAAB4SURBVHjanc2hDcJQGAbAex9NQCCQyA6CqGMswiaM0lGACSoQDWn6I5A4zNnDiY32aCPbuoujA1rNUIsggqZRrgmGdJAd+qwN2YdDdEiPXUCgy3lGQJ6I8VK1ZoT4cQBjVa2tUAH/uTHwvZbcMWfClBduVK2i9/YB0wgl4MlLHxIAAAAASUVORK5CYII=")
	bmp["questlog"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACoAAAAnAQAAAABRJucoAAAAAnRSTlMAAHaTzTgAAACASURBVHjajczBCcJAEEbhl42wuSUVmFjJphRL2dLGEuxAxQIiePCw+MswBRgY+OANMxgUoJG1gZj1Bd0lWeIIkKCrgBqjxzcfjxs4/GcKhiBXVyL7M0WEIZiCJVgDoJPPJUGtcV5ksWMHB6jCWQv0dl46ToxqzJZePHnQw9W4/QAf0C04CGYsYgAAAABJRU5ErkJggg==")
	bmp["beemenu"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACsAAAAsAQAAAADUI3zVAAAAAnRSTlMAAHaTzTgAAACaSURBVHjadc5BDgIhDAXQT9U4y1m6G24inkyO4lGaOUm9AW7MzMY6HyQxJjaBFwotxdW3UAEjNhCc+/1z+mXGmgCH22Ti/S5bIRoXSMgtmTASBeOFsx6td/lDIgGIJ8Czl6kVRAguGL4mW9NcC8zJUjRvlCXXZH3kxiUYW+sBgewhRPq3exIwEOhYiZHl/nS3HdIBePQBlfvtDUnsNfflK46tAAAAAElFTkSuQmCC")
	bmp["badgelist"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACcAAAAwAQAAAAC6C167AAAAAnRSTlMAAHaTzTgAAAAXdEVYdFNvZnR3YXJlAFBob3RvRGVtb24gOS4wzRzYMQAAAAlwSFlzAAAOwwAADsMBx2+oZAAAA7VpVFh0WE1MOmNvbS5hZG9iZS54bXAAAAAAADw/eHBhY2tldCBiZWdpbj0n77u/JyBpZD0nVzVNME1wQ2VoaUh6cmVTek5UY3prYzlkJz8+Cjx4OnhtcG1ldGEgeG1sbnM6eD0nYWRvYmU6bnM6bWV0YS8nIHg6eG1wdGs9J0ltYWdlOjpFeGlmVG9vbCAxMi40NCc+CjxyZGY6UkRGIHhtbG5zOnJkZj0naHR0cDovL3d3dy53My5vcmcvMTk5OS8wMi8yMi1yZGYtc3ludGF4LW5zIyc+CgogPHJkZjpEZXNjcmlwdGlvbiByZGY6YWJvdXQ9JycKICB4bWxuczpleGlmPSdodHRwOi8vbnMuYWRvYmUuY29tL2V4aWYvMS4wLyc+CiAgPGV4aWY6UGl4ZWxYRGltZW5zaW9uPjM5PC9leGlmOlBpeGVsWERpbWVuc2lvbj4KICA8ZXhpZjpQaXhlbFlEaW1lbnNpb24+NDg8L2V4aWY6UGl4ZWxZRGltZW5zaW9uPgogPC9yZGY6RGVzY3JpcHRpb24+CgogPHJkZjpEZXNjcmlwdGlvbiByZGY6YWJvdXQ9JycKICB4bWxuczpleGlmRVg9J2h0dHA6Ly9jaXBhLmpwL2V4aWYvMS4wLyc+CiAgPGV4aWZFWDpHYW1tYT4xMS81PC9leGlmRVg6R2FtbWE+CiA8L3JkZjpEZXNjcmlwdGlvbj4KCiA8cmRmOkRlc2NyaXB0aW9uIHJkZjphYm91dD0nJwogIHhtbG5zOnRpZmY9J2h0dHA6Ly9ucy5hZG9iZS5jb20vdGlmZi8xLjAvJz4KICA8dGlmZjpJbWFnZUxlbmd0aD40ODwvdGlmZjpJbWFnZUxlbmd0aD4KICA8dGlmZjpJbWFnZVdpZHRoPjM5PC90aWZmOkltYWdlV2lkdGg+CiAgPHRpZmY6T3JpZW50YXRpb24+MTwvdGlmZjpPcmllbnRhdGlvbj4KICA8dGlmZjpSZXNvbHV0aW9uVW5pdD4yPC90aWZmOlJlc29sdXRpb25Vbml0PgogIDx0aWZmOlhSZXNvbHV0aW9uPjU3MzA0LzU5NzwvdGlmZjpYUmVzb2x1dGlvbj4KICA8dGlmZjpZUmVzb2x1dGlvbj41NzMwNC81OTc8L3RpZmY6WVJlc29sdXRpb24+CiA8L3JkZjpEZXNjcmlwdGlvbj4KPC9yZGY6UkRGPgo8L3g6eG1wbWV0YT4KPD94cGFja2V0IGVuZD0ncic/PiU0/dgAAAC0SURBVHjaXcsxagJBGEfx9/3dmCUsyZSWc4SkSxHIHCUHCeJRPMrqCTzCYGXnCiIiszPiIBY2v+q9CZNsvWgA+C0DItCClZLRFGcLUQD72L/0o8hjQA7wKg04eQDxsFOATJ1S9b/6o5vo8tSHKszBklYLhAg0x3sTH+WggW+ivcbZ5iBmfPZKAMoekHZssamd10UtlKUAaN5OFqJ8i3cCXEfq+MpSV68/3iV6RkQkIQbOADiuiOE2csGn3KwAAAAASUVORK5CYII=")
	bmp["settingsmenu"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAADQAAAA0AQAAAADtAyZGAAAAAnRSTlMAAHaTzTgAAAAXdEVYdFNvZnR3YXJlAFBob3RvRGVtb24gOS4wzRzYMQAAAAlwSFlzAAAOwwAADsMBx2+oZAAAA7VpVFh0WE1MOmNvbS5hZG9iZS54bXAAAAAAADw/eHBhY2tldCBiZWdpbj0n77u/JyBpZD0nVzVNME1wQ2VoaUh6cmVTek5UY3prYzlkJz8+Cjx4OnhtcG1ldGEgeG1sbnM6eD0nYWRvYmU6bnM6bWV0YS8nIHg6eG1wdGs9J0ltYWdlOjpFeGlmVG9vbCAxMi40NCc+CjxyZGY6UkRGIHhtbG5zOnJkZj0naHR0cDovL3d3dy53My5vcmcvMTk5OS8wMi8yMi1yZGYtc3ludGF4LW5zIyc+CgogPHJkZjpEZXNjcmlwdGlvbiByZGY6YWJvdXQ9JycKICB4bWxuczpleGlmPSdodHRwOi8vbnMuYWRvYmUuY29tL2V4aWYvMS4wLyc+CiAgPGV4aWY6UGl4ZWxYRGltZW5zaW9uPjUyPC9leGlmOlBpeGVsWERpbWVuc2lvbj4KICA8ZXhpZjpQaXhlbFlEaW1lbnNpb24+NTI8L2V4aWY6UGl4ZWxZRGltZW5zaW9uPgogPC9yZGY6RGVzY3JpcHRpb24+CgogPHJkZjpEZXNjcmlwdGlvbiByZGY6YWJvdXQ9JycKICB4bWxuczpleGlmRVg9J2h0dHA6Ly9jaXBhLmpwL2V4aWYvMS4wLyc+CiAgPGV4aWZFWDpHYW1tYT4xMS81PC9leGlmRVg6R2FtbWE+CiA8L3JkZjpEZXNjcmlwdGlvbj4KCiA8cmRmOkRlc2NyaXB0aW9uIHJkZjphYm91dD0nJwogIHhtbG5zOnRpZmY9J2h0dHA6Ly9ucy5hZG9iZS5jb20vdGlmZi8xLjAvJz4KICA8dGlmZjpJbWFnZUxlbmd0aD41MjwvdGlmZjpJbWFnZUxlbmd0aD4KICA8dGlmZjpJbWFnZVdpZHRoPjUyPC90aWZmOkltYWdlV2lkdGg+CiAgPHRpZmY6T3JpZW50YXRpb24+MTwvdGlmZjpPcmllbnRhdGlvbj4KICA8dGlmZjpSZXNvbHV0aW9uVW5pdD4yPC90aWZmOlJlc29sdXRpb25Vbml0PgogIDx0aWZmOlhSZXNvbHV0aW9uPjU3MzA0LzU5NzwvdGlmZjpYUmVzb2x1dGlvbj4KICA8dGlmZjpZUmVzb2x1dGlvbj41NzMwNC81OTc8L3RpZmY6WVJlc29sdXRpb24+CiA8L3JkZjpEZXNjcmlwdGlvbj4KPC9yZGY6UkRGPgo8L3g6eG1wbWV0YT4KPD94cGFja2V0IGVuZD0ncic/Pht04fIAAACCSURBVHjahdAxCsMwEETRJxGIO13BR3CZUkf3EXwUpzMmWElULARDvM1nh2WGHaQNGZyJ+4GsDsmIuTQTqX1mE/cZbvIBr9D/8Jl+90XtnEFqlE1Pvx/i7gFp1r56W0O/YgXLyW9PDLueOwldaqv4r7O08BtO/lc9UEszEn0CLvp/A7WmKNIpIQUGAAAAAElFTkSuQmCC")
	bmp["shopmenu"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAADIAAAAuAQAAAABCUHf8AAAAAnRSTlMAAHaTzTgAAAAXdEVYdFNvZnR3YXJlAFBob3RvRGVtb24gOS4wzRzYMQAAAAlwSFlzAAAOwwAADsMBx2+oZAAAA7VpVFh0WE1MOmNvbS5hZG9iZS54bXAAAAAAADw/eHBhY2tldCBiZWdpbj0n77u/JyBpZD0nVzVNME1wQ2VoaUh6cmVTek5UY3prYzlkJz8+Cjx4OnhtcG1ldGEgeG1sbnM6eD0nYWRvYmU6bnM6bWV0YS8nIHg6eG1wdGs9J0ltYWdlOjpFeGlmVG9vbCAxMi40NCc+CjxyZGY6UkRGIHhtbG5zOnJkZj0naHR0cDovL3d3dy53My5vcmcvMTk5OS8wMi8yMi1yZGYtc3ludGF4LW5zIyc+CgogPHJkZjpEZXNjcmlwdGlvbiByZGY6YWJvdXQ9JycKICB4bWxuczpleGlmPSdodHRwOi8vbnMuYWRvYmUuY29tL2V4aWYvMS4wLyc+CiAgPGV4aWY6UGl4ZWxYRGltZW5zaW9uPjUwPC9leGlmOlBpeGVsWERpbWVuc2lvbj4KICA8ZXhpZjpQaXhlbFlEaW1lbnNpb24+NDY8L2V4aWY6UGl4ZWxZRGltZW5zaW9uPgogPC9yZGY6RGVzY3JpcHRpb24+CgogPHJkZjpEZXNjcmlwdGlvbiByZGY6YWJvdXQ9JycKICB4bWxuczpleGlmRVg9J2h0dHA6Ly9jaXBhLmpwL2V4aWYvMS4wLyc+CiAgPGV4aWZFWDpHYW1tYT4xMS81PC9leGlmRVg6R2FtbWE+CiA8L3JkZjpEZXNjcmlwdGlvbj4KCiA8cmRmOkRlc2NyaXB0aW9uIHJkZjphYm91dD0nJwogIHhtbG5zOnRpZmY9J2h0dHA6Ly9ucy5hZG9iZS5jb20vdGlmZi8xLjAvJz4KICA8dGlmZjpJbWFnZUxlbmd0aD40NjwvdGlmZjpJbWFnZUxlbmd0aD4KICA8dGlmZjpJbWFnZVdpZHRoPjUwPC90aWZmOkltYWdlV2lkdGg+CiAgPHRpZmY6T3JpZW50YXRpb24+MTwvdGlmZjpPcmllbnRhdGlvbj4KICA8dGlmZjpSZXNvbHV0aW9uVW5pdD4yPC90aWZmOlJlc29sdXRpb25Vbml0PgogIDx0aWZmOlhSZXNvbHV0aW9uPjU3MzA0LzU5NzwvdGlmZjpYUmVzb2x1dGlvbj4KICA8dGlmZjpZUmVzb2x1dGlvbj41NzMwNC81OTc8L3RpZmY6WVJlc29sdXRpb24+CiA8L3JkZjpEZXNjcmlwdGlvbj4KPC9yZGY6UkRGPgo8L3g6eG1wbWV0YT4KPD94cGFja2V0IGVuZD0ncic/PjV3i+oAAACVSURBVHjahc+xDcIwEIXh/5IUKZDiDfAIGYDCo2UVNgmbuKSkpAg+9DARlijyJOvzO1knGegfoEwb0EHoqtGqr1C9PBepHAuT+9bOZ+jbjkdkKrC0c+4ons1X9ewgV6QBRHWMZp8uBMR+ihwARvXkICNyJMPw28s3Zwcv//+KYFi7fx1kYh5h6eAUmvfmH25770ni+gaovR6HzkdY3gAAAABJRU5ErkJggg==")
	bmp["ComboStrawberry"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAB8AAAAHCAYAAADwK5bPAAAAbElEQVR4AbSQ0QnAIAxE2wzSLTpGp+0Y3aKLKE8IHPkIKiocJrmcZ2LPfZUjOfDAWzT2Wu8dtfZ+/5mJ4UHWM8vZrLBXp9PqENS3m6uhfpj6EnOm0IdjHHnPmzmJIop35c2cFShGzdCOauivAAAA//+mjjv5AAAABklEQVQDAA7xMOyUQZ0aAAAAAElFTkSuQmCC")
	bmp["ComboIcon"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAoAAAAJCAYAAAALpr0TAAAAZ0lEQVR4AXTMwQ2AIAyFYXAuN/Du0asTOIUTePXo3Q3cC/M3eaSUQPICbT86pXCu5y0ktFMHBcBEdQf3dckacgsbPLe50BwFbBDgMVsJfaVCNfztcQPZSiLmQwM9iG+Dx/1lEoe+/gEAAP//I4w7OAAAAAZJREFUAwARZyRbHg7v6wAAAABJRU5ErkJggg==")
	bmp["Died"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAB8AAAALCAYAAACH6Va0AAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAJcEhZcwAADsMAAA7DAcdvqGQAAAB1SURBVDhPpY9LCsAgDES9/1F7gS4tdjGkj4mf5kHA+USxNcN1906vCu+kFmlQgHdSizQowDulx4ETi59y0Ks+h3nUwgXOO4H7r6apYOJVc2maCibeOLtx3ZlnzZXHR38/7nBF552Q7vMHrkhvp89hZ5vScsIDJ7QuAnKcawoAAAAASUVORK5CYII=")

	;popup detection
	bmp["JoinedFriend2"] := Gdip_CreateBitmap(30, 2), G := Gdip_GraphicsFromImage(bmp["JoinedFriend2"]), Gdip_GraphicsClear(G, 0xFF272930), Gdip_DeleteGraphics(G)
	bmp["WhiteFill"] := Gdip_CreateBitmap(10, 1), G := Gdip_GraphicsFromImage(bmp["WhiteFill"]), Gdip_GraphicsClear(G, 0xFFFFFFFF), Gdip_DeleteGraphics(G)
	bmp["PollenWhiteFill"] := Gdip_CreateBitmap(1, 1), G := Gdip_GraphicsFromImage(bmp["PollenWhiteFill"]), Gdip_GraphicsClear(G, 0xFFFFFFFF), Gdip_DeleteGraphics(G)
	bmp["EggShop"] := Gdip_CreateBitmap(10, 1), G := Gdip_GraphicsFromImage(bmp["EggShop"]), Gdip_GraphicsClear(G, 0xFF6A2725), Gdip_DeleteGraphics(G)
	bmp["Badges"] := Gdip_CreateBitmap(30, 15), G := Gdip_GraphicsFromImage(bmp["Badges"]), Gdip_GraphicsClear(G, 0xFFD9F7D4), Gdip_DeleteGraphics(G)
	bmp["Settings"] := Gdip_CreateBitmap(30, 15), G := Gdip_GraphicsFromImage(bmp["Settings"]), Gdip_GraphicsClear(G, 0xFFCBDBF2), Gdip_DeleteGraphics(G)
	bmp["Shop"] := Gdip_CreateBitmap(50, 30), G := Gdip_GraphicsFromImage(bmp["Shop"]), Gdip_GraphicsClear(G, 0xFF89FD99), Gdip_DeleteGraphics(G)
	bmp["PlanterBar"] := Gdip_CreateBitmap(10, 1), G := Gdip_GraphicsFromImage(bmp["PlanterBar"]), Gdip_GraphicsClear(G, 0xFF567848), Gdip_DeleteGraphics(G)

	;sprinkler detection
	bmp["SaturatorEmpty"] := Gdip_CreateBitmap(2, 1), G := Gdip_GraphicsFromImage(bmp["SaturatorEmpty"]), Gdip_GraphicsClear(G, 0xFF01D8FF), Gdip_DeleteGraphics(G)
	bmp["SaturatorFuzzy"] := Gdip_CreateBitmap(2, 1), G := Gdip_GraphicsFromImage(bmp["SaturatorFuzzy"]), Gdip_GraphicsClear(G, 0xFF07D9FF), Gdip_DeleteGraphics(G)
	bmp["SaturatorNight"] := Gdip_CreateBitmap(2, 1), G := Gdip_GraphicsFromImage(bmp["SaturatorNight"]), Gdip_GraphicsClear(G, 0xFF01D8FF), Gdip_DeleteGraphics(G)
	bmp["SaturatorSnowStorm"] := Gdip_CreateBitmap(2, 1), G := Gdip_GraphicsFromImage(bmp["SaturatorSnowStorm"]), Gdip_GraphicsClear(G, 0xFF22D9FF), Gdip_DeleteGraphics(G)

	;hive detection
	bmp["hiveday"] := Gdip_CreateBitmap(22, 4), G := Gdip_GraphicsFromImage(bmp["hiveday"]), Gdip_GraphicsClear(G, 0xffd28f0c), Gdip_DeleteGraphics(G)
	bmp["hivenight"] := Gdip_CreateBitmap(22, 4), G := Gdip_GraphicsFromImage(bmp["hivenight"]), Gdip_GraphicsClear(G, 0xffc08200), Gdip_DeleteGraphics(G)
	bmp["hiveday-altUI"] := Gdip_CreateBitmap(22, 4), G := Gdip_GraphicsFromImage(bmp["hiveday-altUI"]), Gdip_GraphicsClear(G, 0xff916507), Gdip_DeleteGraphics(G)
	bmp["hivenight-altUI"] := Gdip_CreateBitmap(22, 4), G := Gdip_GraphicsFromImage(bmp["hivenight-altUI"]), Gdip_GraphicsClear(G, 0xff845c00), Gdip_DeleteGraphics(G)
	bmp["hiveday-gifted"] := Gdip_CreateBitmap(22, 4), G := Gdip_GraphicsFromImage(bmp["hiveday-gifted"]), Gdip_GraphicsClear(G, 0xffb97e03), Gdip_DeleteGraphics(G)
	bmp["hivenight-gifted"] := Gdip_CreateBitmap(22, 4), G := Gdip_GraphicsFromImage(bmp["hivenight-gifted"]), Gdip_GraphicsClear(G, 0xffaa7400), Gdip_DeleteGraphics(G)
	bmp["hivenoshadow-day"] := Gdip_CreateBitmap(22, 4), G := Gdip_GraphicsFromImage(bmp["hivenoshadow-day"]), Gdip_GraphicsClear(G, 0xffffb325), Gdip_DeleteGraphics(G)
	bmp["hivenoshadow-night"] := Gdip_CreateBitmap(22, 4), G := Gdip_GraphicsFromImage(bmp["hivenoshadow-night"]), Gdip_GraphicsClear(G, 0xff694a00), Gdip_DeleteGraphics(G)
	bmp["hivenoshadow-gifted"] := Gdip_CreateBitmap(22, 4), G := Gdip_GraphicsFromImage(bmp["hivenoshadow-gifted"]), Gdip_GraphicsClear(G, 0xffe39d1f), Gdip_DeleteGraphics(G)
	bmp["hivewing"] := Gdip_CreateBitmap(22, 4), G := Gdip_GraphicsFromImage(bmp["hivewing"]), Gdip_GraphicsClear(G, 0xffa28645), Gdip_DeleteGraphics(G)
	
	HiveConfirmed := 0, Ramp := 0, SprinklerNotSet := 0, ToggleGumdrops := 1, Started := 0, files := Map(), Fields := Map(), Patterns := Map(), MoveUp := "SC011", MoveLeft := "SC01E", MoveDown := "SC01F", MoveRight := "SC020", TurnLeft := "SC033", TurnRight := "SC034", Space := "SC039", e := "SC012", YChange := GetYChange()
	SetSpeedVars(), GetPaths(), GetPatterns()
	HotKeysBound := [], KeysBoundToHk := Map(), GumdropsPid := "", WalkPid := "", Reloading := 0, CurrentPage := 0, CurrentSettingsPage := 0, InField := 0, YChange := 0, StartedDrops := 0, GumdropsAligned := 0, Gumdropping := 0
	PollenCounter := 0, ConnectedToDiscord := 0, LastStarHotbar := 0

	loop 6
		KeysBoundToHk[A_Index] := []

	AltRoleOptions := ["Fuzzy 1", "Fuzzy 2", "Guiding 1", "Guiding 2"]
	(Field = "Spider") && AltRoleOptions.Push("Dropper 1", "Dropper 2", "Dropper 3", "Dropper 4")

	
	;homography points
REF_POINTS_PIXELS :=
[
[1912.9, 1003.8],
[1886.4, 1003.8],
[1860.0, 1003.8],
[1833.5, 1003.8],
[1807.0, 1003.8],
[1780.6, 1003.8],
[1754.1, 1003.8],
[1727.6, 1003.8],
[1701.2, 1003.8],
[1674.7, 1003.8],
[1648.2, 1003.8],
[1621.7, 1003.8],
[1595.3, 1003.8],
[1568.8, 1003.8],
[1542.3, 1003.8],
[1515.9, 1003.8],
[1489.4, 1003.8],
[1462.9, 1003.8],
[1436.5, 1003.8],
[1410.0, 1003.8],
[1383.5, 1003.8],
[1357.0, 1003.8],
[1330.6, 1003.8],
[1304.1, 1003.8],
[1277.6, 1003.8],
[1251.2, 1003.8],
[1224.7, 1003.8],
[1198.2, 1003.8],
[1171.8, 1003.8],
[1145.3, 1003.8],
[1118.8, 1003.8],
[1092.3, 1003.8],
[1065.9, 1003.8],
[1039.4, 1003.8],
[1012.9, 1003.8],
[986.5, 1003.8],
[960.0, 1003.8],
[933.5, 1003.8],
[907.1, 1003.8],
[880.6, 1003.8],
[854.1, 1003.8],
[827.7, 1003.8],
[801.2, 1003.8],
[774.7, 1003.8],
[748.2, 1003.8],
[721.8, 1003.8],
[695.3, 1003.8],
[668.8, 1003.8],
[642.4, 1003.8],
[615.9, 1003.8],
[589.4, 1003.8],
[563.0, 1003.8],
[536.5, 1003.8],
[510.0, 1003.8],
[483.5, 1003.8],
[457.1, 1003.8],
[430.6, 1003.8],
[404.1, 1003.8],
[377.7, 1003.8],
[351.2, 1003.8],
[324.7, 1003.8],
[298.3, 1003.8],
[271.8, 1003.8],
[245.3, 1003.8],
[218.8, 1003.8],
[192.4, 1003.8],
[165.9, 1003.8],
[139.4, 1003.8],
[113.0, 1003.8],
[86.5, 1003.8],
[60.0, 1003.8],
[33.6, 1003.8],
[7.1, 1003.8],
[1906.0, 975.9],
[1879.8, 975.9],
[1853.5, 975.9],
[1827.2, 975.9],
[1800.9, 975.9],
[1774.7, 975.9],
[1748.4, 975.9],
[1722.1, 975.9],
[1695.8, 975.9],
[1669.5, 975.9],
[1643.3, 975.9],
[1617.0, 975.9],
[1590.7, 975.9],
[1564.4, 975.9],
[1538.1, 975.9],
[1511.9, 975.9],
[1485.6, 975.9],
[1459.3, 975.9],
[1433.0, 975.9],
[1406.7, 975.9],
[1380.5, 975.9],
[1354.2, 975.9],
[1327.9, 975.9],
[1301.6, 975.9],
[1275.3, 975.9],
[1249.1, 975.9],
[1222.8, 975.9],
[1196.5, 975.9],
[1170.2, 975.9],
[1144.0, 975.9],
[1117.7, 975.9],
[1091.4, 975.9],
[1065.1, 975.9],
[1038.8, 975.9],
[1012.6, 975.9],
[986.3, 975.9],
[960.0, 975.9],
[933.7, 975.9],
[907.4, 975.9],
[881.2, 975.9],
[854.9, 975.9],
[828.6, 975.9],
[802.3, 975.9],
[776.0, 975.9],
[749.8, 975.9],
[723.5, 975.9],
[697.2, 975.9],
[670.9, 975.9],
[644.7, 975.9],
[618.4, 975.9],
[592.1, 975.9],
[565.8, 975.9],
[539.5, 975.9],
[513.3, 975.9],
[487.0, 975.9],
[460.7, 975.9],
[434.4, 975.9],
[408.1, 975.9],
[381.9, 975.9],
[355.6, 975.9],
[329.3, 975.9],
[303.0, 975.9],
[276.7, 975.9],
[250.5, 975.9],
[224.2, 975.9],
[197.9, 975.9],
[171.6, 975.9],
[145.3, 975.9],
[119.1, 975.9],
[92.8, 975.9],
[66.5, 975.9],
[40.2, 975.9],
[14.0, 975.9],
[1899.3, 948.3],
[1873.2, 948.3],
[1847.1, 948.3],
[1821.0, 948.3],
[1794.9, 948.3],
[1768.8, 948.3],
[1742.7, 948.3],
[1716.6, 948.3],
[1690.5, 948.3],
[1664.5, 948.3],
[1638.4, 948.3],
[1612.3, 948.3],
[1586.2, 948.3],
[1560.1, 948.3],
[1534.0, 948.3],
[1507.9, 948.3],
[1481.8, 948.3],
[1455.7, 948.3],
[1429.6, 948.3],
[1403.5, 948.3],
[1377.5, 948.3],
[1351.4, 948.3],
[1325.3, 948.3],
[1299.2, 948.3],
[1273.1, 948.3],
[1247.0, 948.3],
[1220.9, 948.3],
[1194.8, 948.3],
[1168.7, 948.3],
[1142.6, 948.3],
[1116.5, 948.3],
[1090.5, 948.3],
[1064.4, 948.3],
[1038.3, 948.3],
[1012.2, 948.3],
[986.1, 948.3],
[960.0, 948.3],
[933.9, 948.3],
[907.8, 948.3],
[881.7, 948.3],
[855.6, 948.3],
[829.5, 948.3],
[803.5, 948.3],
[777.4, 948.3],
[751.3, 948.3],
[725.2, 948.3],
[699.1, 948.3],
[673.0, 948.3],
[646.9, 948.3],
[620.8, 948.3],
[594.7, 948.3],
[568.6, 948.3],
[542.5, 948.3],
[516.5, 948.3],
[490.4, 948.3],
[464.3, 948.3],
[438.2, 948.3],
[412.1, 948.3],
[386.0, 948.3],
[359.9, 948.3],
[333.8, 948.3],
[307.7, 948.3],
[281.6, 948.3],
[255.5, 948.3],
[229.5, 948.3],
[203.4, 948.3],
[177.3, 948.3],
[151.2, 948.3],
[125.1, 948.3],
[99.0, 948.3],
[72.9, 948.3],
[46.8, 948.3],
[20.7, 948.3],
[1918.5, 921.2],
[1892.6, 921.2],
[1866.7, 921.2],
[1840.8, 921.2],
[1814.9, 921.2],
[1789.0, 921.2],
[1763.1, 921.2],
[1737.2, 921.2],
[1711.3, 921.2],
[1685.4, 921.2],
[1659.5, 921.2],
[1633.5, 921.2],
[1607.6, 921.2],
[1581.7, 921.2],
[1555.8, 921.2],
[1529.9, 921.2],
[1504.0, 921.2],
[1478.1, 921.2],
[1452.2, 921.2],
[1426.3, 921.2],
[1400.4, 921.2],
[1374.5, 921.2],
[1348.6, 921.2],
[1322.7, 921.2],
[1296.8, 921.2],
[1270.9, 921.2],
[1245.0, 921.2],
[1219.1, 921.2],
[1193.2, 921.2],
[1167.2, 921.2],
[1141.3, 921.2],
[1115.4, 921.2],
[1089.5, 921.2],
[1063.6, 921.2],
[1037.7, 921.2],
[1011.8, 921.2],
[985.9, 921.2],
[960.0, 921.2],
[934.1, 921.2],
[908.2, 921.2],
[882.3, 921.2],
[856.4, 921.2],
[830.5, 921.2],
[804.6, 921.2],
[778.7, 921.2],
[752.8, 921.2],
[726.8, 921.2],
[700.9, 921.2],
[675.0, 921.2],
[649.1, 921.2],
[623.2, 921.2],
[597.3, 921.2],
[571.4, 921.2],
[545.5, 921.2],
[519.6, 921.2],
[493.7, 921.2],
[467.8, 921.2],
[441.9, 921.2],
[416.0, 921.2],
[390.1, 921.2],
[364.2, 921.2],
[338.3, 921.2],
[312.4, 921.2],
[286.5, 921.2],
[260.5, 921.2],
[234.6, 921.2],
[208.7, 921.2],
[182.8, 921.2],
[156.9, 921.2],
[131.0, 921.2],
[105.1, 921.2],
[79.2, 921.2],
[53.3, 921.2],
[27.4, 921.2],
[1.5, 921.2],
[1911.7, 894.4],
[1886.0, 894.4],
[1860.3, 894.4],
[1834.6, 894.4],
[1808.9, 894.4],
[1783.1, 894.4],
[1757.4, 894.4],
[1731.7, 894.4],
[1706.0, 894.4],
[1680.2, 894.4],
[1654.5, 894.4],
[1628.8, 894.4],
[1603.1, 894.4],
[1577.3, 894.4],
[1551.6, 894.4],
[1525.9, 894.4],
[1500.2, 894.4],
[1474.5, 894.4],
[1448.7, 894.4],
[1423.0, 894.4],
[1397.3, 894.4],
[1371.6, 894.4],
[1345.8, 894.4],
[1320.1, 894.4],
[1294.4, 894.4],
[1268.7, 894.4],
[1243.0, 894.4],
[1217.2, 894.4],
[1191.5, 894.4],
[1165.8, 894.4],
[1140.1, 894.4],
[1114.3, 894.4],
[1088.6, 894.4],
[1062.9, 894.4],
[1037.2, 894.4],
[1011.4, 894.4],
[985.7, 894.4],
[960.0, 894.4],
[934.3, 894.4],
[908.6, 894.4],
[882.8, 894.4],
[857.1, 894.4],
[831.4, 894.4],
[805.7, 894.4],
[779.9, 894.4],
[754.2, 894.4],
[728.5, 894.4],
[702.8, 894.4],
[677.0, 894.4],
[651.3, 894.4],
[625.6, 894.4],
[599.9, 894.4],
[574.2, 894.4],
[548.4, 894.4],
[522.7, 894.4],
[497.0, 894.4],
[471.3, 894.4],
[445.5, 894.4],
[419.8, 894.4],
[394.1, 894.4],
[368.4, 894.4],
[342.7, 894.4],
[316.9, 894.4],
[291.2, 894.4],
[265.5, 894.4],
[239.8, 894.4],
[214.0, 894.4],
[188.3, 894.4],
[162.6, 894.4],
[136.9, 894.4],
[111.1, 894.4],
[85.4, 894.4],
[59.7, 894.4],
[34.0, 894.4],
[8.3, 894.4],
[1905.1, 868.0],
[1879.5, 868.0],
[1854.0, 868.0],
[1828.4, 868.0],
[1802.9, 868.0],
[1777.4, 868.0],
[1751.8, 868.0],
[1726.3, 868.0],
[1700.7, 868.0],
[1675.2, 868.0],
[1649.7, 868.0],
[1624.1, 868.0],
[1598.6, 868.0],
[1573.0, 868.0],
[1547.5, 868.0],
[1521.9, 868.0],
[1496.4, 868.0],
[1470.9, 868.0],
[1445.3, 868.0],
[1419.8, 868.0],
[1394.2, 868.0],
[1368.7, 868.0],
[1343.1, 868.0],
[1317.6, 868.0],
[1292.1, 868.0],
[1266.5, 868.0],
[1241.0, 868.0],
[1215.4, 868.0],
[1189.9, 868.0],
[1164.3, 868.0],
[1138.8, 868.0],
[1113.3, 868.0],
[1087.7, 868.0],
[1062.2, 868.0],
[1036.6, 868.0],
[1011.1, 868.0],
[985.5, 868.0],
[960.0, 868.0],
[934.5, 868.0],
[908.9, 868.0],
[883.4, 868.0],
[857.8, 868.0],
[832.3, 868.0],
[806.7, 868.0],
[781.2, 868.0],
[755.7, 868.0],
[730.1, 868.0],
[704.6, 868.0],
[679.0, 868.0],
[653.5, 868.0],
[627.9, 868.0],
[602.4, 868.0],
[576.9, 868.0],
[551.3, 868.0],
[525.8, 868.0],
[500.2, 868.0],
[474.7, 868.0],
[449.1, 868.0],
[423.6, 868.0],
[398.1, 868.0],
[372.5, 868.0],
[347.0, 868.0],
[321.4, 868.0],
[295.9, 868.0],
[270.3, 868.0],
[244.8, 868.0],
[219.3, 868.0],
[193.7, 868.0],
[168.2, 868.0],
[142.6, 868.0],
[117.1, 868.0],
[91.6, 868.0],
[66.0, 868.0],
[40.5, 868.0],
[14.9, 868.0],
[1898.5, 841.9],
[1873.1, 841.9],
[1847.8, 841.9],
[1822.4, 841.9],
[1797.0, 841.9],
[1771.7, 841.9],
[1746.3, 841.9],
[1720.9, 841.9],
[1695.6, 841.9],
[1670.2, 841.9],
[1644.9, 841.9],
[1619.5, 841.9],
[1594.1, 841.9],
[1568.8, 841.9],
[1543.4, 841.9],
[1518.0, 841.9],
[1492.7, 841.9],
[1467.3, 841.9],
[1441.9, 841.9],
[1416.6, 841.9],
[1391.2, 841.9],
[1365.8, 841.9],
[1340.5, 841.9],
[1315.1, 841.9],
[1289.7, 841.9],
[1264.4, 841.9],
[1239.0, 841.9],
[1213.6, 841.9],
[1188.3, 841.9],
[1162.9, 841.9],
[1137.6, 841.9],
[1112.2, 841.9],
[1086.8, 841.9],
[1061.5, 841.9],
[1036.1, 841.9],
[1010.7, 841.9],
[985.4, 841.9],
[960.0, 841.9],
[934.6, 841.9],
[909.3, 841.9],
[883.9, 841.9],
[858.5, 841.9],
[833.2, 841.9],
[807.8, 841.9],
[782.4, 841.9],
[757.1, 841.9],
[731.7, 841.9],
[706.4, 841.9],
[681.0, 841.9],
[655.6, 841.9],
[630.3, 841.9],
[604.9, 841.9],
[579.5, 841.9],
[554.2, 841.9],
[528.8, 841.9],
[503.4, 841.9],
[478.1, 841.9],
[452.7, 841.9],
[427.3, 841.9],
[402.0, 841.9],
[376.6, 841.9],
[351.2, 841.9],
[325.9, 841.9],
[300.5, 841.9],
[275.1, 841.9],
[249.8, 841.9],
[224.4, 841.9],
[199.1, 841.9],
[173.7, 841.9],
[148.3, 841.9],
[123.0, 841.9],
[97.6, 841.9],
[72.2, 841.9],
[46.9, 841.9],
[21.5, 841.9],
[1917.2, 816.3],
[1892.0, 816.3],
[1866.8, 816.3],
[1841.6, 816.3],
[1816.4, 816.3],
[1791.3, 816.3],
[1766.1, 816.3],
[1740.9, 816.3],
[1715.7, 816.3],
[1690.5, 816.3],
[1665.3, 816.3],
[1640.1, 816.3],
[1614.9, 816.3],
[1589.7, 816.3],
[1564.6, 816.3],
[1539.4, 816.3],
[1514.2, 816.3],
[1489.0, 816.3],
[1463.8, 816.3],
[1438.6, 816.3],
[1413.4, 816.3],
[1388.2, 816.3],
[1363.0, 816.3],
[1337.8, 816.3],
[1312.7, 816.3],
[1287.5, 816.3],
[1262.3, 816.3],
[1237.1, 816.3],
[1211.9, 816.3],
[1186.7, 816.3],
[1161.5, 816.3],
[1136.3, 816.3],
[1111.1, 816.3],
[1085.9, 816.3],
[1060.8, 816.3],
[1035.6, 816.3],
[1010.4, 816.3],
[985.2, 816.3],
[960.0, 816.3],
[934.8, 816.3],
[909.6, 816.3],
[884.4, 816.3],
[859.2, 816.3],
[834.1, 816.3],
[808.9, 816.3],
[783.7, 816.3],
[758.5, 816.3],
[733.3, 816.3],
[708.1, 816.3],
[682.9, 816.3],
[657.7, 816.3],
[632.5, 816.3],
[607.3, 816.3],
[582.2, 816.3],
[557.0, 816.3],
[531.8, 816.3],
[506.6, 816.3],
[481.4, 816.3],
[456.2, 816.3],
[431.0, 816.3],
[405.8, 816.3],
[380.6, 816.3],
[355.4, 816.3],
[330.3, 816.3],
[305.1, 816.3],
[279.9, 816.3],
[254.7, 816.3],
[229.5, 816.3],
[204.3, 816.3],
[179.1, 816.3],
[153.9, 816.3],
[128.7, 816.3],
[103.6, 816.3],
[78.4, 816.3],
[53.2, 816.3],
[28.0, 816.3],
[2.8, 816.3],
[1910.6, 791.0],
[1885.6, 791.0],
[1860.6, 791.0],
[1835.6, 791.0],
[1810.6, 791.0],
[1785.6, 791.0],
[1760.5, 791.0],
[1735.5, 791.0],
[1710.5, 791.0],
[1685.5, 791.0],
[1660.5, 791.0],
[1635.5, 791.0],
[1610.4, 791.0],
[1585.4, 791.0],
[1560.4, 791.0],
[1535.4, 791.0],
[1510.4, 791.0],
[1485.4, 791.0],
[1460.3, 791.0],
[1435.3, 791.0],
[1410.3, 791.0],
[1385.3, 791.0],
[1360.3, 791.0],
[1335.3, 791.0],
[1310.2, 791.0],
[1285.2, 791.0],
[1260.2, 791.0],
[1235.2, 791.0],
[1210.2, 791.0],
[1185.2, 791.0],
[1160.1, 791.0],
[1135.1, 791.0],
[1110.1, 791.0],
[1085.1, 791.0],
[1060.1, 791.0],
[1035.1, 791.0],
[1010.0, 791.0],
[985.0, 791.0],
[960.0, 791.0],
[935.0, 791.0],
[910.0, 791.0],
[884.9, 791.0],
[859.9, 791.0],
[834.9, 791.0],
[809.9, 791.0],
[784.9, 791.0],
[759.9, 791.0],
[734.8, 791.0],
[709.8, 791.0],
[684.8, 791.0],
[659.8, 791.0],
[634.8, 791.0],
[609.8, 791.0],
[584.7, 791.0],
[559.7, 791.0],
[534.7, 791.0],
[509.7, 791.0],
[484.7, 791.0],
[459.7, 791.0],
[434.6, 791.0],
[409.6, 791.0],
[384.6, 791.0],
[359.6, 791.0],
[334.6, 791.0],
[309.6, 791.0],
[284.5, 791.0],
[259.5, 791.0],
[234.5, 791.0],
[209.5, 791.0],
[184.5, 791.0],
[159.5, 791.0],
[134.4, 791.0],
[109.4, 791.0],
[84.4, 791.0],
[59.4, 791.0],
[34.4, 791.0],
[9.4, 791.0],
[1904.2, 766.0],
[1879.3, 766.0],
[1854.5, 766.0],
[1829.6, 766.0],
[1804.8, 766.0],
[1779.9, 766.0],
[1755.1, 766.0],
[1730.2, 766.0],
[1705.4, 766.0],
[1680.5, 766.0],
[1655.7, 766.0],
[1630.9, 766.0],
[1606.0, 766.0],
[1581.2, 766.0],
[1556.3, 766.0],
[1531.5, 766.0],
[1506.6, 766.0],
[1481.8, 766.0],
[1456.9, 766.0],
[1432.1, 766.0],
[1407.2, 766.0],
[1382.4, 766.0],
[1357.5, 766.0],
[1332.7, 766.0],
[1307.8, 766.0],
[1283.0, 766.0],
[1258.2, 766.0],
[1233.3, 766.0],
[1208.5, 766.0],
[1183.6, 766.0],
[1158.8, 766.0],
[1133.9, 766.0],
[1109.1, 766.0],
[1084.2, 766.0],
[1059.4, 766.0],
[1034.5, 766.0],
[1009.7, 766.0],
[984.8, 766.0],
[960.0, 766.0],
[935.2, 766.0],
[910.3, 766.0],
[885.5, 766.0],
[860.6, 766.0],
[835.8, 766.0],
[810.9, 766.0],
[786.1, 766.0],
[761.2, 766.0],
[736.4, 766.0],
[711.5, 766.0],
[686.7, 766.0],
[661.8, 766.0],
[637.0, 766.0],
[612.2, 766.0],
[587.3, 766.0],
[562.5, 766.0],
[537.6, 766.0],
[512.8, 766.0],
[487.9, 766.0],
[463.1, 766.0],
[438.2, 766.0],
[413.4, 766.0],
[388.5, 766.0],
[363.7, 766.0],
[338.8, 766.0],
[314.0, 766.0],
[289.1, 766.0],
[264.3, 766.0],
[239.5, 766.0],
[214.6, 766.0],
[189.8, 766.0],
[164.9, 766.0],
[140.1, 766.0],
[115.2, 766.0],
[90.4, 766.0],
[65.5, 766.0],
[40.7, 766.0],
[15.8, 766.0],
[1897.8, 741.3],
[1873.1, 741.3],
[1848.4, 741.3],
[1823.7, 741.3],
[1799.1, 741.3],
[1774.4, 741.3],
[1749.7, 741.3],
[1725.0, 741.3],
[1700.3, 741.3],
[1675.7, 741.3],
[1651.0, 741.3],
[1626.3, 741.3],
[1601.6, 741.3],
[1577.0, 741.3],
[1552.3, 741.3],
[1527.6, 741.3],
[1502.9, 741.3],
[1478.2, 741.3],
[1453.6, 741.3],
[1428.9, 741.3],
[1404.2, 741.3],
[1379.5, 741.3],
[1354.9, 741.3],
[1330.2, 741.3],
[1305.5, 741.3],
[1280.8, 741.3],
[1256.1, 741.3],
[1231.5, 741.3],
[1206.8, 741.3],
[1182.1, 741.3],
[1157.4, 741.3],
[1132.7, 741.3],
[1108.1, 741.3],
[1083.4, 741.3],
[1058.7, 741.3],
[1034.0, 741.3],
[1009.4, 741.3],
[984.7, 741.3],
[960.0, 741.3],
[935.3, 741.3],
[910.6, 741.3],
[886.0, 741.3],
[861.3, 741.3],
[836.6, 741.3],
[811.9, 741.3],
[787.3, 741.3],
[762.6, 741.3],
[737.9, 741.3],
[713.2, 741.3],
[688.5, 741.3],
[663.9, 741.3],
[639.2, 741.3],
[614.5, 741.3],
[589.8, 741.3],
[565.2, 741.3],
[540.5, 741.3],
[515.8, 741.3],
[491.1, 741.3],
[466.4, 741.3],
[441.8, 741.3],
[417.1, 741.3],
[392.4, 741.3],
[367.7, 741.3],
[343.0, 741.3],
[318.4, 741.3],
[293.7, 741.3],
[269.0, 741.3],
[244.3, 741.3],
[219.7, 741.3],
[195.0, 741.3],
[170.3, 741.3],
[145.6, 741.3],
[120.9, 741.3],
[96.3, 741.3],
[71.6, 741.3],
[46.9, 741.3],
[22.2, 741.3],
[1916.0, 717.0],
[1891.5, 717.0],
[1867.0, 717.0],
[1842.4, 717.0],
[1817.9, 717.0],
[1793.4, 717.0],
[1768.9, 717.0],
[1744.4, 717.0],
[1719.9, 717.0],
[1695.4, 717.0],
[1670.9, 717.0],
[1646.3, 717.0],
[1621.8, 717.0],
[1597.3, 717.0],
[1572.8, 717.0],
[1548.3, 717.0],
[1523.8, 717.0],
[1499.3, 717.0],
[1474.8, 717.0],
[1450.2, 717.0],
[1425.7, 717.0],
[1401.2, 717.0],
[1376.7, 717.0],
[1352.2, 717.0],
[1327.7, 717.0],
[1303.2, 717.0],
[1278.7, 717.0],
[1254.1, 717.0],
[1229.6, 717.0],
[1205.1, 717.0],
[1180.6, 717.0],
[1156.1, 717.0],
[1131.6, 717.0],
[1107.1, 717.0],
[1082.6, 717.0],
[1058.0, 717.0],
[1033.5, 717.0],
[1009.0, 717.0],
[984.5, 717.0],
[960.0, 717.0],
[935.5, 717.0],
[911.0, 717.0],
[886.5, 717.0],
[862.0, 717.0],
[837.4, 717.0],
[812.9, 717.0],
[788.4, 717.0],
[763.9, 717.0],
[739.4, 717.0],
[714.9, 717.0],
[690.4, 717.0],
[665.9, 717.0],
[641.3, 717.0],
[616.8, 717.0],
[592.3, 717.0],
[567.8, 717.0],
[543.3, 717.0],
[518.8, 717.0],
[494.3, 717.0],
[469.8, 717.0],
[445.2, 717.0],
[420.7, 717.0],
[396.2, 717.0],
[371.7, 717.0],
[347.2, 717.0],
[322.7, 717.0],
[298.2, 717.0],
[273.7, 717.0],
[249.1, 717.0],
[224.6, 717.0],
[200.1, 717.0],
[175.6, 717.0],
[151.1, 717.0],
[126.6, 717.0],
[102.1, 717.0],
[77.6, 717.0],
[53.0, 717.0],
[28.5, 717.0],
[4.0, 717.0],
[1909.6, 693.1],
[1885.2, 693.1],
[1860.9, 693.1],
[1836.5, 693.1],
[1812.2, 693.1],
[1787.8, 693.1],
[1763.5, 693.1],
[1739.2, 693.1],
[1714.8, 693.1],
[1690.5, 693.1],
[1666.1, 693.1],
[1641.8, 693.1],
[1617.4, 693.1],
[1593.1, 693.1],
[1568.7, 693.1],
[1544.4, 693.1],
[1520.0, 693.1],
[1495.7, 693.1],
[1471.3, 693.1],
[1447.0, 693.1],
[1422.6, 693.1],
[1398.3, 693.1],
[1373.9, 693.1],
[1349.6, 693.1],
[1325.2, 693.1],
[1300.9, 693.1],
[1276.5, 693.1],
[1252.2, 693.1],
[1227.8, 693.1],
[1203.5, 693.1],
[1179.1, 693.1],
[1154.8, 693.1],
[1130.4, 693.1],
[1106.1, 693.1],
[1081.7, 693.1],
[1057.4, 693.1],
[1033.0, 693.1],
[1008.7, 693.1],
[984.3, 693.1],
[960.0, 693.1],
[935.7, 693.1],
[911.3, 693.1],
[887.0, 693.1],
[862.6, 693.1],
[838.3, 693.1],
[813.9, 693.1],
[789.6, 693.1],
[765.2, 693.1],
[740.9, 693.1],
[716.5, 693.1],
[692.2, 693.1],
[667.8, 693.1],
[643.5, 693.1],
[619.1, 693.1],
[594.8, 693.1],
[570.4, 693.1],
[546.1, 693.1],
[521.7, 693.1],
[497.4, 693.1],
[473.0, 693.1],
[448.7, 693.1],
[424.3, 693.1],
[400.0, 693.1],
[375.6, 693.1],
[351.3, 693.1],
[326.9, 693.1],
[302.6, 693.1],
[278.2, 693.1],
[253.9, 693.1],
[229.5, 693.1],
[205.2, 693.1],
[180.8, 693.1],
[156.5, 693.1],
[132.2, 693.1],
[107.8, 693.1],
[83.5, 693.1],
[59.1, 693.1],
[34.8, 693.1],
[10.4, 693.1],
[1903.3, 669.4],
[1879.1, 669.4],
[1854.9, 669.4],
[1830.7, 669.4],
[1806.5, 669.4],
[1782.4, 669.4],
[1758.2, 669.4],
[1734.0, 669.4],
[1709.8, 669.4],
[1685.6, 669.4],
[1661.4, 669.4],
[1637.2, 669.4],
[1613.0, 669.4],
[1588.9, 669.4],
[1564.7, 669.4],
[1540.5, 669.4],
[1516.3, 669.4],
[1492.1, 669.4],
[1467.9, 669.4],
[1443.7, 669.4],
[1419.6, 669.4],
[1395.4, 669.4],
[1371.2, 669.4],
[1347.0, 669.4],
[1322.8, 669.4],
[1298.6, 669.4],
[1274.4, 669.4],
[1250.2, 669.4],
[1226.1, 669.4],
[1201.9, 669.4],
[1177.7, 669.4],
[1153.5, 669.4],
[1129.3, 669.4],
[1105.1, 669.4],
[1080.9, 669.4],
[1056.7, 669.4],
[1032.6, 669.4],
[1008.4, 669.4],
[984.2, 669.4],
[960.0, 669.4],
[935.8, 669.4],
[911.6, 669.4],
[887.4, 669.4],
[863.3, 669.4],
[839.1, 669.4],
[814.9, 669.4],
[790.7, 669.4],
[766.5, 669.4],
[742.3, 669.4],
[718.1, 669.4],
[693.9, 669.4],
[669.8, 669.4],
[645.6, 669.4],
[621.4, 669.4],
[597.2, 669.4],
[573.0, 669.4],
[548.8, 669.4],
[524.6, 669.4],
[500.4, 669.4],
[476.3, 669.4],
[452.1, 669.4],
[427.9, 669.4],
[403.7, 669.4],
[379.5, 669.4],
[355.3, 669.4],
[331.1, 669.4],
[307.0, 669.4],
[282.8, 669.4],
[258.6, 669.4],
[234.4, 669.4],
[210.2, 669.4],
[186.0, 669.4],
[161.8, 669.4],
[137.6, 669.4],
[113.5, 669.4],
[89.3, 669.4],
[65.1, 669.4],
[40.9, 669.4],
[16.7, 669.4],
[1897.1, 646.0],
[1873.0, 646.0],
[1849.0, 646.0],
[1825.0, 646.0],
[1801.0, 646.0],
[1776.9, 646.0],
[1752.9, 646.0],
[1728.9, 646.0],
[1704.9, 646.0],
[1680.8, 646.0],
[1656.8, 646.0],
[1632.8, 646.0],
[1608.7, 646.0],
[1584.7, 646.0],
[1560.7, 646.0],
[1536.7, 646.0],
[1512.6, 646.0],
[1488.6, 646.0],
[1464.6, 646.0],
[1440.6, 646.0],
[1416.5, 646.0],
[1392.5, 646.0],
[1368.5, 646.0],
[1344.4, 646.0],
[1320.4, 646.0],
[1296.4, 646.0],
[1272.4, 646.0],
[1248.3, 646.0],
[1224.3, 646.0],
[1200.3, 646.0],
[1176.2, 646.0],
[1152.2, 646.0],
[1128.2, 646.0],
[1104.2, 646.0],
[1080.1, 646.0],
[1056.1, 646.0],
[1032.1, 646.0],
[1008.1, 646.0],
[984.0, 646.0],
[960.0, 646.0],
[936.0, 646.0],
[911.9, 646.0],
[887.9, 646.0],
[863.9, 646.0],
[839.9, 646.0],
[815.8, 646.0],
[791.8, 646.0],
[767.8, 646.0],
[743.8, 646.0],
[719.7, 646.0],
[695.7, 646.0],
[671.7, 646.0],
[647.6, 646.0],
[623.6, 646.0],
[599.6, 646.0],
[575.6, 646.0],
[551.5, 646.0],
[527.5, 646.0],
[503.5, 646.0],
[479.4, 646.0],
[455.4, 646.0],
[431.4, 646.0],
[407.4, 646.0],
[383.3, 646.0],
[359.3, 646.0],
[335.3, 646.0],
[311.3, 646.0],
[287.2, 646.0],
[263.2, 646.0],
[239.2, 646.0],
[215.1, 646.0],
[191.1, 646.0],
[167.1, 646.0],
[143.1, 646.0],
[119.0, 646.0],
[95.0, 646.0],
[71.0, 646.0],
[47.0, 646.0],
[22.9, 646.0],
[1914.8, 623.0],
[1890.9, 623.0],
[1867.1, 623.0],
[1843.2, 623.0],
[1819.3, 623.0],
[1795.5, 623.0],
[1771.6, 623.0],
[1747.7, 623.0],
[1723.8, 623.0],
[1700.0, 623.0],
[1676.1, 623.0],
[1652.2, 623.0],
[1628.4, 623.0],
[1604.5, 623.0],
[1580.6, 623.0],
[1556.8, 623.0],
[1532.9, 623.0],
[1509.0, 623.0],
[1485.1, 623.0],
[1461.3, 623.0],
[1437.4, 623.0],
[1413.5, 623.0],
[1389.7, 623.0],
[1365.8, 623.0],
[1341.9, 623.0],
[1318.1, 623.0],
[1294.2, 623.0],
[1270.3, 623.0],
[1246.4, 623.0],
[1222.6, 623.0],
[1198.7, 623.0],
[1174.8, 623.0],
[1151.0, 623.0],
[1127.1, 623.0],
[1103.2, 623.0],
[1079.4, 623.0],
[1055.5, 623.0],
[1031.6, 623.0],
[1007.7, 623.0],
[983.9, 623.0],
[960.0, 623.0],
[936.1, 623.0],
[912.3, 623.0],
[888.4, 623.0],
[864.5, 623.0],
[840.6, 623.0],
[816.8, 623.0],
[792.9, 623.0],
[769.0, 623.0],
[745.2, 623.0],
[721.3, 623.0],
[697.4, 623.0],
[673.6, 623.0],
[649.7, 623.0],
[625.8, 623.0],
[601.9, 623.0],
[578.1, 623.0],
[554.2, 623.0],
[530.3, 623.0],
[506.5, 623.0],
[482.6, 623.0],
[458.7, 623.0],
[434.9, 623.0],
[411.0, 623.0],
[387.1, 623.0],
[363.2, 623.0],
[339.4, 623.0],
[315.5, 623.0],
[291.6, 623.0],
[267.8, 623.0],
[243.9, 623.0],
[220.0, 623.0],
[196.2, 623.0],
[172.3, 623.0],
[148.4, 623.0],
[124.5, 623.0],
[100.7, 623.0],
[76.8, 623.0],
[52.9, 623.0],
[29.1, 623.0],
[5.2, 623.0],
[1908.6, 600.3],
[1884.9, 600.3],
[1861.2, 600.3],
[1837.5, 600.3],
[1813.7, 600.3],
[1790.0, 600.3],
[1766.3, 600.3],
[1742.6, 600.3],
[1718.9, 600.3],
[1695.2, 600.3],
[1671.4, 600.3],
[1647.7, 600.3],
[1624.0, 600.3],
[1600.3, 600.3],
[1576.6, 600.3],
[1552.9, 600.3],
[1529.2, 600.3],
[1505.4, 600.3],
[1481.7, 600.3],
[1458.0, 600.3],
[1434.3, 600.3],
[1410.6, 600.3],
[1386.9, 600.3],
[1363.2, 600.3],
[1339.4, 600.3],
[1315.7, 600.3],
[1292.0, 600.3],
[1268.3, 600.3],
[1244.6, 600.3],
[1220.9, 600.3],
[1197.1, 600.3],
[1173.4, 600.3],
[1149.7, 600.3],
[1126.0, 600.3],
[1102.3, 600.3],
[1078.6, 600.3],
[1054.9, 600.3],
[1031.1, 600.3],
[1007.4, 600.3],
[983.7, 600.3],
[960.0, 600.3],
[936.3, 600.3],
[912.6, 600.3],
[888.9, 600.3],
[865.1, 600.3],
[841.4, 600.3],
[817.7, 600.3],
[794.0, 600.3],
[770.3, 600.3],
[746.6, 600.3],
[722.9, 600.3],
[699.1, 600.3],
[675.4, 600.3],
[651.7, 600.3],
[628.0, 600.3],
[604.3, 600.3],
[580.6, 600.3],
[556.8, 600.3],
[533.1, 600.3],
[509.4, 600.3],
[485.7, 600.3],
[462.0, 600.3],
[438.3, 600.3],
[414.6, 600.3],
[390.8, 600.3],
[367.1, 600.3],
[343.4, 600.3],
[319.7, 600.3],
[296.0, 600.3],
[272.3, 600.3],
[248.6, 600.3],
[224.8, 600.3],
[201.1, 600.3],
[177.4, 600.3],
[153.7, 600.3],
[130.0, 600.3],
[106.3, 600.3],
[82.5, 600.3],
[58.8, 600.3],
[35.1, 600.3],
[11.4, 600.3],
[1902.5, 577.8],
[1878.9, 577.8],
[1855.3, 577.8],
[1831.8, 577.8],
[1808.2, 577.8],
[1784.7, 577.8],
[1761.1, 577.8],
[1737.5, 577.8],
[1714.0, 577.8],
[1690.4, 577.8],
[1666.9, 577.8],
[1643.3, 577.8],
[1619.7, 577.8],
[1596.2, 577.8],
[1572.6, 577.8],
[1549.0, 577.8],
[1525.5, 577.8],
[1501.9, 577.8],
[1478.4, 577.8],
[1454.8, 577.8],
[1431.2, 577.8],
[1407.7, 577.8],
[1384.1, 577.8],
[1360.5, 577.8],
[1337.0, 577.8],
[1313.4, 577.8],
[1289.9, 577.8],
[1266.3, 577.8],
[1242.7, 577.8],
[1219.2, 577.8],
[1195.6, 577.8],
[1172.1, 577.8],
[1148.5, 577.8],
[1124.9, 577.8],
[1101.4, 577.8],
[1077.8, 577.8],
[1054.2, 577.8],
[1030.7, 577.8],
[1007.1, 577.8],
[983.6, 577.8],
[960.0, 577.8],
[936.4, 577.8],
[912.9, 577.8],
[889.3, 577.8],
[865.8, 577.8],
[842.2, 577.8],
[818.6, 577.8],
[795.1, 577.8],
[771.5, 577.8],
[747.9, 577.8],
[724.4, 577.8],
[700.8, 577.8],
[677.3, 577.8],
[653.7, 577.8],
[630.1, 577.8],
[606.6, 577.8],
[583.0, 577.8],
[559.5, 577.8],
[535.9, 577.8],
[512.3, 577.8],
[488.8, 577.8],
[465.2, 577.8],
[441.6, 577.8],
[418.1, 577.8],
[394.5, 577.8],
[371.0, 577.8],
[347.4, 577.8],
[323.8, 577.8],
[300.3, 577.8],
[276.7, 577.8],
[253.1, 577.8],
[229.6, 577.8],
[206.0, 577.8],
[182.5, 577.8],
[158.9, 577.8],
[135.3, 577.8],
[111.8, 577.8],
[88.2, 577.8],
[64.7, 577.8],
[41.1, 577.8],
[17.5, 577.8],
[1919.8, 555.6],
[1896.4, 555.6],
[1873.0, 555.6],
[1849.6, 555.6],
[1826.2, 555.6],
[1802.8, 555.6],
[1779.4, 555.6],
[1756.0, 555.6],
[1732.5, 555.6],
[1709.1, 555.6],
[1685.7, 555.6],
[1662.3, 555.6],
[1638.9, 555.6],
[1615.5, 555.6],
[1592.1, 555.6],
[1568.7, 555.6],
[1545.3, 555.6],
[1521.8, 555.6],
[1498.4, 555.6],
[1475.0, 555.6],
[1451.6, 555.6],
[1428.2, 555.6],
[1404.8, 555.6],
[1381.4, 555.6],
[1358.0, 555.6],
[1334.6, 555.6],
[1311.2, 555.6],
[1287.7, 555.6],
[1264.3, 555.6],
[1240.9, 555.6],
[1217.5, 555.6],
[1194.1, 555.6],
[1170.7, 555.6],
[1147.3, 555.6],
[1123.9, 555.6],
[1100.5, 555.6],
[1077.1, 555.6],
[1053.6, 555.6],
[1030.2, 555.6],
[1006.8, 555.6],
[983.4, 555.6],
[960.0, 555.6],
[936.6, 555.6],
[913.2, 555.6],
[889.8, 555.6],
[866.4, 555.6],
[842.9, 555.6],
[819.5, 555.6],
[796.1, 555.6],
[772.7, 555.6],
[749.3, 555.6],
[725.9, 555.6],
[702.5, 555.6],
[679.1, 555.6],
[655.7, 555.6],
[632.3, 555.6],
[608.8, 555.6],
[585.4, 555.6],
[562.0, 555.6],
[538.6, 555.6],
[515.2, 555.6],
[491.8, 555.6],
[468.4, 555.6],
[445.0, 555.6],
[421.6, 555.6],
[398.2, 555.6],
[374.7, 555.6],
[351.3, 555.6],
[327.9, 555.6],
[304.5, 555.6],
[281.1, 555.6],
[257.7, 555.6],
[234.3, 555.6],
[210.9, 555.6],
[187.5, 555.6],
[164.0, 555.6],
[140.6, 555.6],
[117.2, 555.6],
[93.8, 555.6],
[70.4, 555.6],
[47.0, 555.6],
[23.6, 555.6],
[0.2, 555.6],
[1913.7, 533.8],
[1890.4, 533.8],
[1867.2, 533.8],
[1843.9, 533.8],
[1820.7, 533.8],
[1797.4, 533.8],
[1774.1, 533.8],
[1750.9, 533.8],
[1727.6, 533.8],
[1704.4, 533.8],
[1681.1, 533.8],
[1657.8, 533.8],
[1634.6, 533.8],
[1611.3, 533.8],
[1588.0, 533.8],
[1564.8, 533.8],
[1541.5, 533.8],
[1518.3, 533.8],
[1495.0, 533.8],
[1471.7, 533.8],
[1448.5, 533.8],
[1425.2, 533.8],
[1402.0, 533.8],
[1378.7, 533.8],
[1355.4, 533.8],
[1332.2, 533.8],
[1308.9, 533.8],
[1285.7, 533.8],
[1262.4, 533.8],
[1239.1, 533.8],
[1215.9, 533.8],
[1192.6, 533.8],
[1169.3, 533.8],
[1146.1, 533.8],
[1122.8, 533.8],
[1099.6, 533.8],
[1076.3, 533.8],
[1053.0, 533.8],
[1029.8, 533.8],
[1006.5, 533.8],
[983.3, 533.8],
[960.0, 533.8],
[936.7, 533.8],
[913.5, 533.8],
[890.2, 533.8],
[867.0, 533.8],
[843.7, 533.8],
[820.4, 533.8],
[797.2, 533.8],
[773.9, 533.8],
[750.7, 533.8],
[727.4, 533.8],
[704.1, 533.8],
[680.9, 533.8],
[657.6, 533.8],
[634.3, 533.8],
[611.1, 533.8],
[587.8, 533.8],
[564.6, 533.8],
[541.3, 533.8],
[518.0, 533.8],
[494.8, 533.8],
[471.5, 533.8],
[448.3, 533.8],
[425.0, 533.8],
[401.7, 533.8],
[378.5, 533.8],
[355.2, 533.8],
[332.0, 533.8],
[308.7, 533.8],
[285.4, 533.8],
[262.2, 533.8],
[238.9, 533.8],
[215.6, 533.8],
[192.4, 533.8],
[169.1, 533.8],
[145.9, 533.8],
[122.6, 533.8],
[99.3, 533.8],
[76.1, 533.8],
[52.8, 533.8],
[29.6, 533.8],
[6.3, 533.8],
[1907.7, 512.2],
[1884.5, 512.2],
[1861.4, 512.2],
[1838.3, 512.2],
[1815.2, 512.2],
[1792.1, 512.2],
[1769.0, 512.2],
[1745.9, 512.2],
[1722.7, 512.2],
[1699.6, 512.2],
[1676.5, 512.2],
[1653.4, 512.2],
[1630.3, 512.2],
[1607.2, 512.2],
[1584.1, 512.2],
[1561.0, 512.2],
[1537.8, 512.2],
[1514.7, 512.2],
[1491.6, 512.2],
[1468.5, 512.2],
[1445.4, 512.2],
[1422.3, 512.2],
[1399.2, 512.2],
[1376.0, 512.2],
[1352.9, 512.2],
[1329.8, 512.2],
[1306.7, 512.2],
[1283.6, 512.2],
[1260.5, 512.2],
[1237.4, 512.2],
[1214.2, 512.2],
[1191.1, 512.2],
[1168.0, 512.2],
[1144.9, 512.2],
[1121.8, 512.2],
[1098.7, 512.2],
[1075.6, 512.2],
[1052.5, 512.2],
[1029.3, 512.2],
[1006.2, 512.2],
[983.1, 512.2],
[960.0, 512.2],
[936.9, 512.2],
[913.8, 512.2],
[890.7, 512.2],
[867.5, 512.2],
[844.4, 512.2],
[821.3, 512.2],
[798.2, 512.2],
[775.1, 512.2],
[752.0, 512.2],
[728.9, 512.2],
[705.8, 512.2],
[682.6, 512.2],
[659.5, 512.2],
[636.4, 512.2],
[613.3, 512.2],
[590.2, 512.2],
[567.1, 512.2],
[544.0, 512.2],
[520.8, 512.2],
[497.7, 512.2],
[474.6, 512.2],
[451.5, 512.2],
[428.4, 512.2],
[405.3, 512.2],
[382.2, 512.2],
[359.0, 512.2],
[335.9, 512.2],
[312.8, 512.2],
[289.7, 512.2],
[266.6, 512.2],
[243.5, 512.2],
[220.4, 512.2],
[197.3, 512.2],
[174.1, 512.2],
[151.0, 512.2],
[127.9, 512.2],
[104.8, 512.2],
[81.7, 512.2],
[58.6, 512.2],
[35.5, 512.2],
[12.3, 512.2],
[1901.7, 490.8],
[1878.7, 490.8],
[1855.7, 490.8],
[1832.8, 490.8],
[1809.8, 490.8],
[1786.8, 490.8],
[1763.9, 490.8],
[1740.9, 490.8],
[1717.9, 490.8],
[1695.0, 490.8],
[1672.0, 490.8],
[1649.0, 490.8],
[1626.1, 490.8],
[1603.1, 490.8],
[1580.1, 490.8],
[1557.2, 490.8],
[1534.2, 490.8],
[1511.2, 490.8],
[1488.3, 490.8],
[1465.3, 490.8],
[1442.3, 490.8],
[1419.4, 490.8],
[1396.4, 490.8],
[1373.4, 490.8],
[1350.5, 490.8],
[1327.5, 490.8],
[1304.5, 490.8],
[1281.6, 490.8],
[1258.6, 490.8],
[1235.6, 490.8],
[1212.6, 490.8],
[1189.7, 490.8],
[1166.7, 490.8],
[1143.7, 490.8],
[1120.8, 490.8],
[1097.8, 490.8],
[1074.8, 490.8],
[1051.9, 490.8],
[1028.9, 490.8],
[1005.9, 490.8],
[983.0, 490.8],
[960.0, 490.8],
[937.0, 490.8],
[914.1, 490.8],
[891.1, 490.8],
[868.1, 490.8],
[845.2, 490.8],
[822.2, 490.8],
[799.2, 490.8],
[776.3, 490.8],
[753.3, 490.8],
[730.3, 490.8],
[707.4, 490.8],
[684.4, 490.8],
[661.4, 490.8],
[638.4, 490.8],
[615.5, 490.8],
[592.5, 490.8],
[569.5, 490.8],
[546.6, 490.8],
[523.6, 490.8],
[500.6, 490.8],
[477.7, 490.8],
[454.7, 490.8],
[431.7, 490.8],
[408.8, 490.8],
[385.8, 490.8],
[362.8, 490.8],
[339.9, 490.8],
[316.9, 490.8],
[293.9, 490.8],
[271.0, 490.8],
[248.0, 490.8],
[225.0, 490.8],
[202.1, 490.8],
[179.1, 490.8],
[156.1, 490.8],
[133.2, 490.8],
[110.2, 490.8],
[87.2, 490.8],
[64.3, 490.8],
[41.3, 490.8],
[18.3, 490.8],
[1918.6, 469.8],
[1895.8, 469.8],
[1873.0, 469.8],
[1850.1, 469.8],
[1827.3, 469.8],
[1804.5, 469.8],
[1781.7, 469.8],
[1758.8, 469.8],
[1736.0, 469.8],
[1713.2, 469.8],
[1690.4, 469.8],
[1667.5, 469.8],
[1644.7, 469.8],
[1621.9, 469.8],
[1599.1, 469.8],
[1576.3, 469.8],
[1553.4, 469.8],
[1530.6, 469.8],
[1507.8, 469.8],
[1485.0, 469.8],
[1462.1, 469.8],
[1439.3, 469.8],
[1416.5, 469.8],
[1393.7, 469.8],
[1370.8, 469.8],
[1348.0, 469.8],
[1325.2, 469.8],
[1302.4, 469.8],
[1279.5, 469.8],
[1256.7, 469.8],
[1233.9, 469.8],
[1211.1, 469.8],
[1188.2, 469.8],
[1165.4, 469.8],
[1142.6, 469.8],
[1119.8, 469.8],
[1096.9, 469.8],
[1074.1, 469.8],
[1051.3, 469.8],
[1028.5, 469.8],
[1005.6, 469.8],
[982.8, 469.8],
[960.0, 469.8],
[937.2, 469.8],
[914.4, 469.8],
[891.5, 469.8],
[868.7, 469.8],
[845.9, 469.8],
[823.1, 469.8],
[800.2, 469.8],
[777.4, 469.8],
[754.6, 469.8],
[731.8, 469.8],
[708.9, 469.8],
[686.1, 469.8],
[663.3, 469.8],
[640.5, 469.8],
[617.6, 469.8],
[594.8, 469.8],
[572.0, 469.8],
[549.2, 469.8],
[526.3, 469.8],
[503.5, 469.8],
[480.7, 469.8],
[457.9, 469.8],
[435.0, 469.8],
[412.2, 469.8],
[389.4, 469.8],
[366.6, 469.8],
[343.7, 469.8],
[320.9, 469.8],
[298.1, 469.8],
[275.3, 469.8],
[252.5, 469.8],
[229.6, 469.8],
[206.8, 469.8],
[184.0, 469.8],
[161.2, 469.8],
[138.3, 469.8],
[115.5, 469.8],
[92.7, 469.8],
[69.9, 469.8],
[47.0, 469.8],
[24.2, 469.8],
[1.4, 469.8],
[1912.6, 449.0],
[1890.0, 449.0],
[1867.3, 449.0],
[1844.6, 449.0],
[1821.9, 449.0],
[1799.2, 449.0],
[1776.6, 449.0],
[1753.9, 449.0],
[1731.2, 449.0],
[1708.5, 449.0],
[1685.8, 449.0],
[1663.1, 449.0],
[1640.5, 449.0],
[1617.8, 449.0],
[1595.1, 449.0],
[1572.4, 449.0],
[1549.7, 449.0],
[1527.1, 449.0],
[1504.4, 449.0],
[1481.7, 449.0],
[1459.0, 449.0],
[1436.3, 449.0],
[1413.6, 449.0],
[1391.0, 449.0],
[1368.3, 449.0],
[1345.6, 449.0],
[1322.9, 449.0],
[1300.2, 449.0],
[1277.5, 449.0],
[1254.9, 449.0],
[1232.2, 449.0],
[1209.5, 449.0],
[1186.8, 449.0],
[1164.1, 449.0],
[1141.5, 449.0],
[1118.8, 449.0],
[1096.1, 449.0],
[1073.4, 449.0],
[1050.7, 449.0],
[1028.0, 449.0],
[1005.4, 449.0],
[982.7, 449.0],
[960.0, 449.0],
[937.3, 449.0],
[914.6, 449.0],
[892.0, 449.0],
[869.3, 449.0],
[846.6, 449.0],
[823.9, 449.0],
[801.2, 449.0],
[778.5, 449.0],
[755.9, 449.0],
[733.2, 449.0],
[710.5, 449.0],
[687.8, 449.0],
[665.1, 449.0],
[642.5, 449.0],
[619.8, 449.0],
[597.1, 449.0],
[574.4, 449.0],
[551.7, 449.0],
[529.0, 449.0],
[506.4, 449.0],
[483.7, 449.0],
[461.0, 449.0],
[438.3, 449.0],
[415.6, 449.0],
[392.9, 449.0],
[370.3, 449.0],
[347.6, 449.0],
[324.9, 449.0],
[302.2, 449.0],
[279.5, 449.0],
[256.9, 449.0],
[234.2, 449.0],
[211.5, 449.0],
[188.8, 449.0],
[166.1, 449.0],
[143.4, 449.0],
[120.8, 449.0],
[98.1, 449.0],
[75.4, 449.0],
[52.7, 449.0],
[30.0, 449.0],
[7.4, 449.0],
[1906.8, 428.4],
[1884.2, 428.4],
[1861.7, 428.4],
[1839.1, 428.4],
[1816.6, 428.4],
[1794.0, 428.4],
[1771.5, 428.4],
[1749.0, 428.4],
[1726.4, 428.4],
[1703.9, 428.4],
[1681.3, 428.4],
[1658.8, 428.4],
[1636.3, 428.4],
[1613.7, 428.4],
[1591.2, 428.4],
[1568.6, 428.4],
[1546.1, 428.4],
[1523.5, 428.4],
[1501.0, 428.4],
[1478.5, 428.4],
[1455.9, 428.4],
[1433.4, 428.4],
[1410.8, 428.4],
[1388.3, 428.4],
[1365.8, 428.4],
[1343.2, 428.4],
[1320.7, 428.4],
[1298.1, 428.4],
[1275.6, 428.4],
[1253.0, 428.4],
[1230.5, 428.4],
[1208.0, 428.4],
[1185.4, 428.4],
[1162.9, 428.4],
[1140.3, 428.4],
[1117.8, 428.4],
[1095.3, 428.4],
[1072.7, 428.4],
[1050.2, 428.4],
[1027.6, 428.4],
[1005.1, 428.4],
[982.5, 428.4],
[960.0, 428.4],
[937.5, 428.4],
[914.9, 428.4],
[892.4, 428.4],
[869.8, 428.4],
[847.3, 428.4],
[824.7, 428.4],
[802.2, 428.4],
[779.7, 428.4],
[757.1, 428.4],
[734.6, 428.4],
[712.0, 428.4],
[689.5, 428.4],
[667.0, 428.4],
[644.4, 428.4],
[621.9, 428.4],
[599.3, 428.4],
[576.8, 428.4],
[554.2, 428.4],
[531.7, 428.4],
[509.2, 428.4],
[486.6, 428.4],
[464.1, 428.4],
[441.5, 428.4],
[419.0, 428.4],
[396.5, 428.4],
[373.9, 428.4],
[351.4, 428.4],
[328.8, 428.4],
[306.3, 428.4],
[283.7, 428.4],
[261.2, 428.4],
[238.7, 428.4],
[216.1, 428.4],
[193.6, 428.4],
[171.0, 428.4],
[148.5, 428.4],
[126.0, 428.4],
[103.4, 428.4],
[80.9, 428.4],
[58.3, 428.4],
[35.8, 428.4],
[13.2, 428.4],
[1900.9, 408.1],
[1878.5, 408.1],
[1856.1, 408.1],
[1833.7, 408.1],
[1811.3, 408.1],
[1788.9, 408.1],
[1766.5, 408.1],
[1744.1, 408.1],
[1721.7, 408.1],
[1699.3, 408.1],
[1676.9, 408.1],
[1654.5, 408.1],
[1632.1, 408.1],
[1609.7, 408.1],
[1587.3, 408.1],
[1564.9, 408.1],
[1542.5, 408.1],
[1520.1, 408.1],
[1497.7, 408.1],
[1475.3, 408.1],
[1452.9, 408.1],
[1430.5, 408.1],
[1408.1, 408.1],
[1385.7, 408.1],
[1363.3, 408.1],
[1340.9, 408.1],
[1318.5, 408.1],
[1296.1, 408.1],
[1273.6, 408.1],
[1251.2, 408.1],
[1228.8, 408.1],
[1206.4, 408.1],
[1184.0, 408.1],
[1161.6, 408.1],
[1139.2, 408.1],
[1116.8, 408.1],
[1094.4, 408.1],
[1072.0, 408.1],
[1049.6, 408.1],
[1027.2, 408.1],
[1004.8, 408.1],
[982.4, 408.1],
[960.0, 408.1],
[937.6, 408.1],
[915.2, 408.1],
[892.8, 408.1],
[870.4, 408.1],
[848.0, 408.1],
[825.6, 408.1],
[803.2, 408.1],
[780.8, 408.1],
[758.4, 408.1],
[736.0, 408.1],
[713.6, 408.1],
[691.2, 408.1],
[668.8, 408.1],
[646.4, 408.1],
[623.9, 408.1],
[601.5, 408.1],
[579.1, 408.1],
[556.7, 408.1],
[534.3, 408.1],
[511.9, 408.1],
[489.5, 408.1],
[467.1, 408.1],
[444.7, 408.1],
[422.3, 408.1],
[399.9, 408.1],
[377.5, 408.1],
[355.1, 408.1],
[332.7, 408.1],
[310.3, 408.1],
[287.9, 408.1],
[265.5, 408.1],
[243.1, 408.1],
[220.7, 408.1],
[198.3, 408.1],
[175.9, 408.1],
[153.5, 408.1],
[131.1, 408.1],
[108.7, 408.1],
[86.3, 408.1],
[63.9, 408.1],
[41.5, 408.1],
[19.1, 408.1],
[1917.5, 388.1],
[1895.2, 388.1],
[1872.9, 388.1],
[1850.7, 388.1],
[1828.4, 388.1],
[1806.1, 388.1],
[1783.9, 388.1],
[1761.6, 388.1],
[1739.3, 388.1],
[1717.1, 388.1],
[1694.8, 388.1],
[1672.5, 388.1],
[1650.3, 388.1],
[1628.0, 388.1],
[1605.7, 388.1],
[1583.5, 388.1],
[1561.2, 388.1],
[1538.9, 388.1],
[1516.7, 388.1],
[1494.4, 388.1],
[1472.1, 388.1],
[1449.9, 388.1],
[1427.6, 388.1],
[1405.3, 388.1],
[1383.1, 388.1],
[1360.8, 388.1],
[1338.5, 388.1],
[1316.3, 388.1],
[1294.0, 388.1],
[1271.7, 388.1],
[1249.5, 388.1],
[1227.2, 388.1],
[1204.9, 388.1],
[1182.7, 388.1],
[1160.4, 388.1],
[1138.1, 388.1],
[1115.9, 388.1],
[1093.6, 388.1],
[1071.3, 388.1],
[1049.1, 388.1],
[1026.8, 388.1],
[1004.5, 388.1],
[982.3, 388.1],
[960.0, 388.1],
[937.7, 388.1],
[915.5, 388.1],
[893.2, 388.1],
[870.9, 388.1],
[848.7, 388.1],
[826.4, 388.1],
[804.1, 388.1],
[781.9, 388.1],
[759.6, 388.1],
[737.3, 388.1],
[715.1, 388.1],
[692.8, 388.1],
[670.5, 388.1],
[648.3, 388.1],
[626.0, 388.1],
[603.7, 388.1],
[581.5, 388.1],
[559.2, 388.1],
[536.9, 388.1],
[514.7, 388.1],
[492.4, 388.1],
[470.1, 388.1],
[447.9, 388.1],
[425.6, 388.1],
[403.3, 388.1],
[381.1, 388.1],
[358.8, 388.1],
[336.5, 388.1],
[314.3, 388.1],
[292.0, 388.1],
[269.7, 388.1],
[247.5, 388.1],
[225.2, 388.1],
[202.9, 388.1],
[180.7, 388.1],
[158.4, 388.1],
[136.1, 388.1],
[113.9, 388.1],
[91.6, 388.1],
[69.3, 388.1],
[47.1, 388.1],
[24.8, 388.1],
[2.5, 388.1],
[1911.6, 368.3],
[1889.5, 368.3],
[1867.4, 368.3],
[1845.3, 368.3],
[1823.1, 368.3],
[1801.0, 368.3],
[1778.9, 368.3],
[1756.7, 368.3],
[1734.6, 368.3],
[1712.5, 368.3],
[1690.3, 368.3],
[1668.2, 368.3],
[1646.1, 368.3],
[1623.9, 368.3],
[1601.8, 368.3],
[1579.7, 368.3],
[1557.5, 368.3],
[1535.4, 368.3],
[1513.3, 368.3],
[1491.2, 368.3],
[1469.0, 368.3],
[1446.9, 368.3],
[1424.8, 368.3],
[1402.6, 368.3],
[1380.5, 368.3],
[1358.4, 368.3],
[1336.2, 368.3],
[1314.1, 368.3],
[1292.0, 368.3],
[1269.8, 368.3],
[1247.7, 368.3],
[1225.6, 368.3],
[1203.4, 368.3],
[1181.3, 368.3],
[1159.2, 368.3],
[1137.1, 368.3],
[1114.9, 368.3],
[1092.8, 368.3],
[1070.7, 368.3],
[1048.5, 368.3],
[1026.4, 368.3],
[1004.3, 368.3],
[982.1, 368.3],
[960.0, 368.3],
[937.9, 368.3],
[915.7, 368.3],
[893.6, 368.3],
[871.5, 368.3],
[849.3, 368.3],
[827.2, 368.3],
[805.1, 368.3],
[782.9, 368.3],
[760.8, 368.3],
[738.7, 368.3],
[716.6, 368.3],
[694.4, 368.3],
[672.3, 368.3],
[650.2, 368.3],
[628.0, 368.3],
[605.9, 368.3],
[583.8, 368.3],
[561.6, 368.3],
[539.5, 368.3],
[517.4, 368.3],
[495.2, 368.3],
[473.1, 368.3],
[451.0, 368.3],
[428.8, 368.3],
[406.7, 368.3],
[384.6, 368.3],
[362.5, 368.3],
[340.3, 368.3],
[318.2, 368.3],
[296.1, 368.3],
[273.9, 368.3],
[251.8, 368.3],
[229.7, 368.3],
[207.5, 368.3],
[185.4, 368.3],
[163.3, 368.3],
[141.1, 368.3],
[119.0, 368.3],
[96.9, 368.3],
[74.7, 368.3],
[52.6, 368.3],
[30.5, 368.3],
[8.4, 368.3],
[1905.9, 348.7],
[1883.9, 348.7],
[1861.9, 348.7],
[1839.9, 348.7],
[1817.9, 348.7],
[1795.9, 348.7],
[1773.9, 348.7],
[1751.9, 348.7],
[1729.9, 348.7],
[1707.9, 348.7],
[1685.9, 348.7],
[1663.9, 348.7],
[1641.9, 348.7],
[1619.9, 348.7],
[1597.9, 348.7],
[1575.9, 348.7],
[1553.9, 348.7],
[1531.9, 348.7],
[1509.9, 348.7],
[1487.9, 348.7],
[1466.0, 348.7],
[1444.0, 348.7],
[1422.0, 348.7],
[1400.0, 348.7],
[1378.0, 348.7],
[1356.0, 348.7],
[1334.0, 348.7],
[1312.0, 348.7],
[1290.0, 348.7],
[1268.0, 348.7],
[1246.0, 348.7],
[1224.0, 348.7],
[1202.0, 348.7],
[1180.0, 348.7],
[1158.0, 348.7],
[1136.0, 348.7],
[1114.0, 348.7],
[1092.0, 348.7],
[1070.0, 348.7],
[1048.0, 348.7],
[1026.0, 348.7],
[1004.0, 348.7],
[982.0, 348.7],
[960.0, 348.7],
[938.0, 348.7],
[916.0, 348.7],
[894.0, 348.7],
[872.0, 348.7],
[850.0, 348.7],
[828.0, 348.7],
[806.0, 348.7],
[784.0, 348.7],
[762.0, 348.7],
[740.0, 348.7],
[718.0, 348.7],
[696.0, 348.7],
[674.0, 348.7],
[652.0, 348.7],
[630.0, 348.7],
[608.0, 348.7],
[586.0, 348.7],
[564.0, 348.7],
[542.0, 348.7],
[520.0, 348.7],
[498.0, 348.7],
[476.0, 348.7],
[454.1, 348.7],
[432.1, 348.7],
[410.1, 348.7],
[388.1, 348.7],
[366.1, 348.7],
[344.1, 348.7],
[322.1, 348.7],
[300.1, 348.7],
[278.1, 348.7],
[256.1, 348.7],
[234.1, 348.7],
[212.1, 348.7],
[190.1, 348.7],
[168.1, 348.7],
[146.1, 348.7],
[124.1, 348.7],
[102.1, 348.7],
[80.1, 348.7],
[58.1, 348.7],
[36.1, 348.7],
[14.1, 348.7],
[1900.2, 329.4],
[1878.4, 329.4],
[1856.5, 329.4],
[1834.6, 329.4],
[1812.8, 329.4],
[1790.9, 329.4],
[1769.0, 329.4],
[1747.2, 329.4],
[1725.3, 329.4],
[1703.4, 329.4],
[1681.6, 329.4],
[1659.7, 329.4],
[1637.8, 329.4],
[1616.0, 329.4],
[1594.1, 329.4],
[1572.2, 329.4],
[1550.4, 329.4],
[1528.5, 329.4],
[1506.6, 329.4],
[1484.8, 329.4],
[1462.9, 329.4],
[1441.0, 329.4],
[1419.2, 329.4],
[1397.3, 329.4],
[1375.5, 329.4],
[1353.6, 329.4],
[1331.7, 329.4],
[1309.9, 329.4],
[1288.0, 329.4],
[1266.1, 329.4],
[1244.3, 329.4],
[1222.4, 329.4],
[1200.5, 329.4],
[1178.7, 329.4],
[1156.8, 329.4],
[1134.9, 329.4],
[1113.1, 329.4],
[1091.2, 329.4],
[1069.3, 329.4],
[1047.5, 329.4],
[1025.6, 329.4],
[1003.7, 329.4],
[981.9, 329.4],
[960.0, 329.4],
[938.1, 329.4],
[916.3, 329.4],
[894.4, 329.4],
[872.5, 329.4],
[850.7, 329.4],
[828.8, 329.4],
[806.9, 329.4],
[785.1, 329.4],
[763.2, 329.4],
[741.3, 329.4],
[719.5, 329.4],
[697.6, 329.4],
[675.7, 329.4],
[653.9, 329.4],
[632.0, 329.4],
[610.1, 329.4],
[588.3, 329.4],
[566.4, 329.4],
[544.5, 329.4],
[522.7, 329.4],
[500.8, 329.4],
[479.0, 329.4],
[457.1, 329.4],
[435.2, 329.4],
[413.4, 329.4],
[391.5, 329.4],
[369.6, 329.4],
[347.8, 329.4],
[325.9, 329.4],
[304.0, 329.4],
[282.2, 329.4],
[260.3, 329.4],
[238.4, 329.4],
[216.6, 329.4],
[194.7, 329.4],
[172.8, 329.4],
[151.0, 329.4],
[129.1, 329.4],
[107.2, 329.4],
[85.4, 329.4],
[63.5, 329.4],
[41.6, 329.4],
[19.8, 329.4],
[1916.4, 310.3],
[1894.6, 310.3],
[1872.9, 310.3],
[1851.2, 310.3],
[1829.4, 310.3],
[1807.7, 310.3],
[1785.9, 310.3],
[1764.2, 310.3],
[1742.5, 310.3],
[1720.7, 310.3],
[1699.0, 310.3],
[1677.3, 310.3],
[1655.5, 310.3],
[1633.8, 310.3],
[1612.1, 310.3],
[1590.3, 310.3],
[1568.6, 310.3],
[1546.9, 310.3],
[1525.1, 310.3],
[1503.4, 310.3],
[1481.7, 310.3],
[1459.9, 310.3],
[1438.2, 310.3],
[1416.4, 310.3],
[1394.7, 310.3],
[1373.0, 310.3],
[1351.2, 310.3],
[1329.5, 310.3],
[1307.8, 310.3],
[1286.0, 310.3],
[1264.3, 310.3],
[1242.6, 310.3],
[1220.8, 310.3],
[1199.1, 310.3],
[1177.4, 310.3],
[1155.6, 310.3],
[1133.9, 310.3],
[1112.1, 310.3],
[1090.4, 310.3],
[1068.7, 310.3],
[1046.9, 310.3],
[1025.2, 310.3],
[1003.5, 310.3],
[981.7, 310.3],
[960.0, 310.3],
[938.3, 310.3],
[916.5, 310.3],
[894.8, 310.3],
[873.1, 310.3],
[851.3, 310.3],
[829.6, 310.3],
[807.9, 310.3],
[786.1, 310.3],
[764.4, 310.3],
[742.6, 310.3],
[720.9, 310.3],
[699.2, 310.3],
[677.4, 310.3],
[655.7, 310.3],
[634.0, 310.3],
[612.2, 310.3],
[590.5, 310.3],
[568.8, 310.3],
[547.0, 310.3],
[525.3, 310.3],
[503.6, 310.3],
[481.8, 310.3],
[460.1, 310.3],
[438.3, 310.3],
[416.6, 310.3],
[394.9, 310.3],
[373.1, 310.3],
[351.4, 310.3],
[329.7, 310.3],
[307.9, 310.3],
[286.2, 310.3],
[264.5, 310.3],
[242.7, 310.3],
[221.0, 310.3],
[199.3, 310.3],
[177.5, 310.3],
[155.8, 310.3],
[134.1, 310.3],
[112.3, 310.3],
[90.6, 310.3],
[68.8, 310.3],
[47.1, 310.3],
[25.4, 310.3],
[3.6, 310.3],
[1910.7, 291.4],
[1889.1, 291.4],
[1867.5, 291.4],
[1845.9, 291.4],
[1824.3, 291.4],
[1802.7, 291.4],
[1781.1, 291.4],
[1759.4, 291.4],
[1737.8, 291.4],
[1716.2, 291.4],
[1694.6, 291.4],
[1673.0, 291.4],
[1651.4, 291.4],
[1629.8, 291.4],
[1608.2, 291.4],
[1586.6, 291.4],
[1565.0, 291.4],
[1543.4, 291.4],
[1521.8, 291.4],
[1500.2, 291.4],
[1478.6, 291.4],
[1457.0, 291.4],
[1435.3, 291.4],
[1413.7, 291.4],
[1392.1, 291.4],
[1370.5, 291.4],
[1348.9, 291.4],
[1327.3, 291.4],
[1305.7, 291.4],
[1284.1, 291.4],
[1262.5, 291.4],
[1240.9, 291.4],
[1219.3, 291.4],
[1197.7, 291.4],
[1176.1, 291.4],
[1154.5, 291.4],
[1132.9, 291.4],
[1111.2, 291.4],
[1089.6, 291.4],
[1068.0, 291.4],
[1046.4, 291.4],
[1024.8, 291.4],
[1003.2, 291.4],
[981.6, 291.4],
[960.0, 291.4],
[938.4, 291.4],
[916.8, 291.4],
[895.2, 291.4],
[873.6, 291.4],
[852.0, 291.4],
[830.4, 291.4],
[808.8, 291.4],
[787.1, 291.4],
[765.5, 291.4],
[743.9, 291.4],
[722.3, 291.4],
[700.7, 291.4],
[679.1, 291.4],
[657.5, 291.4],
[635.9, 291.4],
[614.3, 291.4],
[592.7, 291.4],
[571.1, 291.4],
[549.5, 291.4],
[527.9, 291.4],
[506.3, 291.4],
[484.7, 291.4],
[463.0, 291.4],
[441.4, 291.4],
[419.8, 291.4],
[398.2, 291.4],
[376.6, 291.4],
[355.0, 291.4],
[333.4, 291.4],
[311.8, 291.4],
[290.2, 291.4],
[268.6, 291.4],
[247.0, 291.4],
[225.4, 291.4],
[203.8, 291.4],
[182.2, 291.4],
[160.6, 291.4],
[138.9, 291.4],
[117.3, 291.4],
[95.7, 291.4],
[74.1, 291.4],
[52.5, 291.4],
[30.9, 291.4],
[9.3, 291.4],
[1905.1, 272.8],
[1883.6, 272.8],
[1862.1, 272.8],
[1840.7, 272.8],
[1819.2, 272.8],
[1797.7, 272.8],
[1776.2, 272.8],
[1754.7, 272.8],
[1733.3, 272.8],
[1711.8, 272.8],
[1690.3, 272.8],
[1668.8, 272.8],
[1647.3, 272.8],
[1625.9, 272.8],
[1604.4, 272.8],
[1582.9, 272.8],
[1561.4, 272.8],
[1539.9, 272.8],
[1518.5, 272.8],
[1497.0, 272.8],
[1475.5, 272.8],
[1454.0, 272.8],
[1432.5, 272.8],
[1411.1, 272.8],
[1389.6, 272.8],
[1368.1, 272.8],
[1346.6, 272.8],
[1325.1, 272.8],
[1303.7, 272.8],
[1282.2, 272.8],
[1260.7, 272.8],
[1239.2, 272.8],
[1217.8, 272.8],
[1196.3, 272.8],
[1174.8, 272.8],
[1153.3, 272.8],
[1131.8, 272.8],
[1110.4, 272.8],
[1088.9, 272.8],
[1067.4, 272.8],
[1045.9, 272.8],
[1024.4, 272.8],
[1003.0, 272.8],
[981.5, 272.8],
[960.0, 272.8],
[938.5, 272.8],
[917.0, 272.8],
[895.6, 272.8],
[874.1, 272.8],
[852.6, 272.8],
[831.1, 272.8],
[809.6, 272.8],
[788.2, 272.8],
[766.7, 272.8],
[745.2, 272.8],
[723.7, 272.8],
[702.2, 272.8],
[680.8, 272.8],
[659.3, 272.8],
[637.8, 272.8],
[616.3, 272.8],
[594.9, 272.8],
[573.4, 272.8],
[551.9, 272.8],
[530.4, 272.8],
[508.9, 272.8],
[487.5, 272.8],
[466.0, 272.8],
[444.5, 272.8],
[423.0, 272.8],
[401.5, 272.8],
[380.1, 272.8],
[358.6, 272.8],
[337.1, 272.8],
[315.6, 272.8],
[294.1, 272.8],
[272.7, 272.8],
[251.2, 272.8],
[229.7, 272.8],
[208.2, 272.8],
[186.7, 272.8],
[165.3, 272.8],
[143.8, 272.8],
[122.3, 272.8],
[100.8, 272.8],
[79.3, 272.8],
[57.9, 272.8],
[36.4, 272.8],
[14.9, 272.8],
[1899.6, 254.4],
[1878.2, 254.4],
[1856.9, 254.4],
[1835.5, 254.4],
[1814.1, 254.4],
[1792.8, 254.4],
[1771.4, 254.4],
[1750.1, 254.4],
[1728.7, 254.4],
[1707.4, 254.4],
[1686.0, 254.4],
[1664.7, 254.4],
[1643.3, 254.4],
[1622.0, 254.4],
[1600.6, 254.4],
[1579.3, 254.4],
[1557.9, 254.4],
[1536.5, 254.4],
[1515.2, 254.4],
[1493.8, 254.4],
[1472.5, 254.4],
[1451.1, 254.4],
[1429.8, 254.4],
[1408.4, 254.4],
[1387.1, 254.4],
[1365.7, 254.4],
[1344.4, 254.4],
[1323.0, 254.4],
[1301.7, 254.4],
[1280.3, 254.4],
[1259.0, 254.4],
[1237.6, 254.4],
[1216.2, 254.4],
[1194.9, 254.4],
[1173.5, 254.4],
[1152.2, 254.4],
[1130.8, 254.4],
[1109.5, 254.4],
[1088.1, 254.4],
[1066.8, 254.4],
[1045.4, 254.4],
[1024.1, 254.4],
[1002.7, 254.4],
[981.4, 254.4],
[960.0, 254.4],
[938.6, 254.4],
[917.3, 254.4],
[895.9, 254.4],
[874.6, 254.4],
[853.2, 254.4],
[831.9, 254.4],
[810.5, 254.4],
[789.2, 254.4],
[767.8, 254.4],
[746.5, 254.4],
[725.1, 254.4],
[703.8, 254.4],
[682.4, 254.4],
[661.0, 254.4],
[639.7, 254.4],
[618.3, 254.4],
[597.0, 254.4],
[575.6, 254.4],
[554.3, 254.4],
[532.9, 254.4],
[511.6, 254.4],
[490.2, 254.4],
[468.9, 254.4],
[447.5, 254.4],
[426.2, 254.4],
[404.8, 254.4],
[383.5, 254.4],
[362.1, 254.4],
[340.7, 254.4],
[319.4, 254.4],
[298.0, 254.4],
[276.7, 254.4],
[255.3, 254.4],
[234.0, 254.4],
[212.6, 254.4],
[191.3, 254.4],
[169.9, 254.4],
[148.6, 254.4],
[127.2, 254.4],
[105.9, 254.4],
[84.5, 254.4],
[63.1, 254.4],
[41.8, 254.4],
[20.4, 254.4],
[1915.3, 236.1],
[1894.1, 236.1],
[1872.9, 236.1],
[1851.6, 236.1],
[1830.4, 236.1],
[1809.2, 236.1],
[1787.9, 236.1],
[1766.7, 236.1],
[1745.5, 236.1],
[1724.3, 236.1],
[1703.0, 236.1],
[1681.8, 236.1],
[1660.6, 236.1],
[1639.3, 236.1],
[1618.1, 236.1],
[1596.9, 236.1],
[1575.6, 236.1],
[1554.4, 236.1],
[1533.2, 236.1],
[1512.0, 236.1],
[1490.7, 236.1],
[1469.5, 236.1],
[1448.3, 236.1],
[1427.0, 236.1],
[1405.8, 236.1],
[1384.6, 236.1],
[1363.4, 236.1],
[1342.1, 236.1],
[1320.9, 236.1],
[1299.7, 236.1],
[1278.4, 236.1],
[1257.2, 236.1],
[1236.0, 236.1],
[1214.8, 236.1],
[1193.5, 236.1],
[1172.3, 236.1],
[1151.1, 236.1],
[1129.8, 236.1],
[1108.6, 236.1],
[1087.4, 236.1],
[1066.1, 236.1],
[1044.9, 236.1],
[1023.7, 236.1],
[1002.5, 236.1],
[981.2, 236.1],
[960.0, 236.1],
[938.8, 236.1],
[917.5, 236.1],
[896.3, 236.1],
[875.1, 236.1],
[853.9, 236.1],
[832.6, 236.1],
[811.4, 236.1],
[790.2, 236.1],
[768.9, 236.1],
[747.7, 236.1],
[726.5, 236.1],
[705.2, 236.1],
[684.0, 236.1],
[662.8, 236.1],
[641.6, 236.1],
[620.3, 236.1],
[599.1, 236.1],
[577.9, 236.1],
[556.6, 236.1],
[535.4, 236.1],
[514.2, 236.1],
[493.0, 236.1],
[471.7, 236.1],
[450.5, 236.1],
[429.3, 236.1],
[408.0, 236.1],
[386.8, 236.1],
[365.6, 236.1],
[344.4, 236.1],
[323.1, 236.1],
[301.9, 236.1],
[280.7, 236.1],
[259.4, 236.1],
[238.2, 236.1],
[217.0, 236.1],
[195.7, 236.1],
[174.5, 236.1],
[153.3, 236.1],
[132.1, 236.1],
[110.8, 236.1],
[89.6, 236.1],
[68.4, 236.1],
[47.1, 236.1],
[25.9, 236.1],
[4.7, 236.1],
[1909.8, 218.1],
[1888.7, 218.1],
[1867.6, 218.1],
[1846.5, 218.1],
[1825.4, 218.1],
[1804.3, 218.1],
[1783.1, 218.1],
[1762.0, 218.1],
[1740.9, 218.1],
[1719.8, 218.1],
[1698.7, 218.1],
[1677.6, 218.1],
[1656.5, 218.1],
[1635.4, 218.1],
[1614.3, 218.1],
[1593.2, 218.1],
[1572.1, 218.1],
[1551.0, 218.1],
[1529.9, 218.1],
[1508.8, 218.1],
[1487.7, 218.1],
[1466.6, 218.1],
[1445.4, 218.1],
[1424.3, 218.1],
[1403.2, 218.1],
[1382.1, 218.1],
[1361.0, 218.1],
[1339.9, 218.1],
[1318.8, 218.1],
[1297.7, 218.1],
[1276.6, 218.1],
[1255.5, 218.1],
[1234.4, 218.1],
[1213.3, 218.1],
[1192.2, 218.1],
[1171.1, 218.1],
[1150.0, 218.1],
[1128.9, 218.1],
[1107.7, 218.1],
[1086.6, 218.1],
[1065.5, 218.1],
[1044.4, 218.1],
[1023.3, 218.1],
[1002.2, 218.1],
[981.1, 218.1],
[960.0, 218.1],
[938.9, 218.1],
[917.8, 218.1],
[896.7, 218.1],
[875.6, 218.1],
[854.5, 218.1],
[833.4, 218.1],
[812.3, 218.1],
[791.1, 218.1],
[770.0, 218.1],
[748.9, 218.1],
[727.8, 218.1],
[706.7, 218.1],
[685.6, 218.1],
[664.5, 218.1],
[643.4, 218.1],
[622.3, 218.1],
[601.2, 218.1],
[580.1, 218.1],
[559.0, 218.1],
[537.9, 218.1],
[516.8, 218.1],
[495.7, 218.1],
[474.6, 218.1],
[453.4, 218.1],
[432.3, 218.1],
[411.2, 218.1],
[390.1, 218.1],
[369.0, 218.1],
[347.9, 218.1],
[326.8, 218.1],
[305.7, 218.1],
[284.6, 218.1],
[263.5, 218.1],
[242.4, 218.1],
[221.3, 218.1],
[200.2, 218.1],
[179.1, 218.1],
[158.0, 218.1],
[136.9, 218.1],
[115.7, 218.1],
[94.6, 218.1],
[73.5, 218.1],
[52.4, 218.1],
[31.3, 218.1],
[10.2, 218.1],
[1904.3, 200.3],
[1883.3, 200.3],
[1862.3, 200.3],
[1841.4, 200.3],
[1820.4, 200.3],
[1799.4, 200.3],
[1778.4, 200.3],
[1757.4, 200.3],
[1736.4, 200.3],
[1715.5, 200.3],
[1694.5, 200.3],
[1673.5, 200.3],
[1652.5, 200.3],
[1631.5, 200.3],
[1610.5, 200.3],
[1589.5, 200.3],
[1568.6, 200.3],
[1547.6, 200.3],
[1526.6, 200.3],
[1505.6, 200.3],
[1484.6, 200.3],
[1463.6, 200.3],
[1442.7, 200.3],
[1421.7, 200.3],
[1400.7, 200.3],
[1379.7, 200.3],
[1358.7, 200.3],
[1337.7, 200.3],
[1316.7, 200.3],
[1295.8, 200.3],
[1274.8, 200.3],
[1253.8, 200.3],
[1232.8, 200.3],
[1211.8, 200.3],
[1190.8, 200.3],
[1169.8, 200.3],
[1148.9, 200.3],
[1127.9, 200.3],
[1106.9, 200.3],
[1085.9, 200.3],
[1064.9, 200.3],
[1043.9, 200.3],
[1023.0, 200.3],
[1002.0, 200.3],
[981.0, 200.3],
[960.0, 200.3],
[939.0, 200.3],
[918.0, 200.3],
[897.0, 200.3],
[876.1, 200.3],
[855.1, 200.3],
[834.1, 200.3],
[813.1, 200.3],
[792.1, 200.3],
[771.1, 200.3],
[750.2, 200.3],
[729.2, 200.3],
[708.2, 200.3],
[687.2, 200.3],
[666.2, 200.3],
[645.2, 200.3],
[624.2, 200.3],
[603.3, 200.3],
[582.3, 200.3],
[561.3, 200.3],
[540.3, 200.3],
[519.3, 200.3],
[498.3, 200.3],
[477.3, 200.3],
[456.4, 200.3],
[435.4, 200.3],
[414.4, 200.3],
[393.4, 200.3],
[372.4, 200.3],
[351.4, 200.3],
[330.5, 200.3],
[309.5, 200.3],
[288.5, 200.3],
[267.5, 200.3],
[246.5, 200.3],
[225.5, 200.3],
[204.5, 200.3],
[183.6, 200.3],
[162.6, 200.3],
[141.6, 200.3],
[120.6, 200.3],
[99.6, 200.3],
[78.6, 200.3],
[57.7, 200.3],
[36.7, 200.3],
[15.7, 200.3],
[1919.8, 182.8],
[1898.9, 182.8],
[1878.0, 182.8],
[1857.2, 182.8],
[1836.3, 182.8],
[1815.5, 182.8],
[1794.6, 182.8],
[1773.7, 182.8],
[1752.9, 182.8],
[1732.0, 182.8],
[1711.1, 182.8],
[1690.3, 182.8],
[1669.4, 182.8],
[1648.5, 182.8],
[1627.7, 182.8],
[1606.8, 182.8],
[1585.9, 182.8],
[1565.1, 182.8],
[1544.2, 182.8],
[1523.3, 182.8],
[1502.5, 182.8],
[1481.6, 182.8],
[1460.8, 182.8],
[1439.9, 182.8],
[1419.0, 182.8],
[1398.2, 182.8],
[1377.3, 182.8],
[1356.4, 182.8],
[1335.6, 182.8],
[1314.7, 182.8],
[1293.8, 182.8],
[1273.0, 182.8],
[1252.1, 182.8],
[1231.2, 182.8],
[1210.4, 182.8],
[1189.5, 182.8],
[1168.6, 182.8],
[1147.8, 182.8],
[1126.9, 182.8],
[1106.1, 182.8],
[1085.2, 182.8],
[1064.3, 182.8],
[1043.5, 182.8],
[1022.6, 182.8],
[1001.7, 182.8],
[980.9, 182.8],
[960.0, 182.8],
[939.1, 182.8],
[918.3, 182.8],
[897.4, 182.8],
[876.5, 182.8],
[855.7, 182.8],
[834.8, 182.8],
[813.9, 182.8],
[793.1, 182.8],
[772.2, 182.8],
[751.4, 182.8],
[730.5, 182.8],
[709.6, 182.8],
[688.8, 182.8],
[667.9, 182.8],
[647.0, 182.8],
[626.2, 182.8],
[605.3, 182.8],
[584.4, 182.8],
[563.6, 182.8],
[542.7, 182.8],
[521.8, 182.8],
[501.0, 182.8],
[480.1, 182.8],
[459.2, 182.8],
[438.4, 182.8],
[417.5, 182.8],
[396.7, 182.8],
[375.8, 182.8],
[354.9, 182.8],
[334.1, 182.8],
[313.2, 182.8],
[292.3, 182.8],
[271.5, 182.8],
[250.6, 182.8],
[229.7, 182.8],
[208.9, 182.8],
[188.0, 182.8],
[167.1, 182.8],
[146.3, 182.8],
[125.4, 182.8],
[104.5, 182.8],
[83.7, 182.8],
[62.8, 182.8],
[42.0, 182.8],
[21.1, 182.8],
[0.2, 182.8],
[1914.3, 165.4],
[1893.6, 165.4],
[1872.8, 165.4],
[1852.1, 165.4],
[1831.3, 165.4],
[1810.6, 165.4],
[1789.8, 165.4],
[1769.1, 165.4],
[1748.3, 165.4],
[1727.6, 165.4],
[1706.9, 165.4],
[1686.1, 165.4],
[1665.4, 165.4],
[1644.6, 165.4],
[1623.9, 165.4],
[1603.1, 165.4],
[1582.4, 165.4],
[1561.6, 165.4],
[1540.9, 165.4],
[1520.1, 165.4],
[1499.4, 165.4],
[1478.7, 165.4],
[1457.9, 165.4],
[1437.2, 165.4],
[1416.4, 165.4],
[1395.7, 165.4],
[1374.9, 165.4],
[1354.2, 165.4],
[1333.4, 165.4],
[1312.7, 165.4],
[1291.9, 165.4],
[1271.2, 165.4],
[1250.4, 165.4],
[1229.7, 165.4],
[1209.0, 165.4],
[1188.2, 165.4],
[1167.5, 165.4],
[1146.7, 165.4],
[1126.0, 165.4],
[1105.2, 165.4],
[1084.5, 165.4],
[1063.7, 165.4],
[1043.0, 165.4],
[1022.2, 165.4],
[1001.5, 165.4],
[980.7, 165.4],
[960.0, 165.4],
[939.3, 165.4],
[918.5, 165.4],
[897.8, 165.4],
[877.0, 165.4],
[856.3, 165.4],
[835.5, 165.4],
[814.8, 165.4],
[794.0, 165.4],
[773.3, 165.4],
[752.5, 165.4],
[731.8, 165.4],
[711.0, 165.4],
[690.3, 165.4],
[669.6, 165.4],
[648.8, 165.4],
[628.1, 165.4],
[607.3, 165.4],
[586.6, 165.4],
[565.8, 165.4],
[545.1, 165.4],
[524.3, 165.4],
[503.6, 165.4],
[482.8, 165.4],
[462.1, 165.4],
[441.3, 165.4],
[420.6, 165.4],
[399.9, 165.4],
[379.1, 165.4],
[358.4, 165.4],
[337.6, 165.4],
[316.9, 165.4],
[296.1, 165.4],
[275.4, 165.4],
[254.6, 165.4],
[233.9, 165.4],
[213.1, 165.4],
[192.4, 165.4],
[171.7, 165.4],
[150.9, 165.4],
[130.2, 165.4],
[109.4, 165.4],
[88.7, 165.4],
[67.9, 165.4],
[47.2, 165.4],
[26.4, 165.4],
[5.7, 165.4],
[1908.9, 148.2],
[1888.3, 148.2],
[1867.7, 148.2],
[1847.0, 148.2],
[1826.4, 148.2],
[1805.8, 148.2],
[1785.1, 148.2],
[1764.5, 148.2],
[1743.9, 148.2],
[1723.3, 148.2],
[1702.6, 148.2],
[1682.0, 148.2],
[1661.4, 148.2],
[1640.7, 148.2],
[1620.1, 148.2],
[1599.5, 148.2],
[1578.9, 148.2],
[1558.2, 148.2],
[1537.6, 148.2],
[1517.0, 148.2],
[1496.3, 148.2],
[1475.7, 148.2],
[1455.1, 148.2],
[1434.5, 148.2],
[1413.8, 148.2],
[1393.2, 148.2],
[1372.6, 148.2],
[1351.9, 148.2],
[1331.3, 148.2],
[1310.7, 148.2],
[1290.1, 148.2],
[1269.4, 148.2],
[1248.8, 148.2],
[1228.2, 148.2],
[1207.5, 148.2],
[1186.9, 148.2],
[1166.3, 148.2],
[1145.7, 148.2],
[1125.0, 148.2],
[1104.4, 148.2],
[1083.8, 148.2],
[1063.1, 148.2],
[1042.5, 148.2],
[1021.9, 148.2],
[1001.3, 148.2],
[980.6, 148.2],
[960.0, 148.2],
[939.4, 148.2],
[918.7, 148.2],
[898.1, 148.2],
[877.5, 148.2],
[856.9, 148.2],
[836.2, 148.2],
[815.6, 148.2],
[795.0, 148.2],
[774.3, 148.2],
[753.7, 148.2],
[733.1, 148.2],
[712.5, 148.2],
[691.8, 148.2],
[671.2, 148.2],
[650.6, 148.2],
[629.9, 148.2],
[609.3, 148.2],
[588.7, 148.2],
[568.1, 148.2],
[547.4, 148.2],
[526.8, 148.2],
[506.2, 148.2],
[485.5, 148.2],
[464.9, 148.2],
[444.3, 148.2],
[423.7, 148.2],
[403.0, 148.2],
[382.4, 148.2],
[361.8, 148.2],
[341.1, 148.2],
[320.5, 148.2],
[299.9, 148.2],
[279.3, 148.2],
[258.6, 148.2],
[238.0, 148.2],
[217.4, 148.2],
[196.7, 148.2],
[176.1, 148.2],
[155.5, 148.2],
[134.9, 148.2],
[114.2, 148.2],
[93.6, 148.2],
[73.0, 148.2],
[52.3, 148.2],
[31.7, 148.2],
[11.1, 148.2],
[1903.6, 131.2],
[1883.1, 131.2],
[1862.6, 131.2],
[1842.0, 131.2],
[1821.5, 131.2],
[1801.0, 131.2],
[1780.5, 131.2],
[1760.0, 131.2],
[1739.5, 131.2],
[1719.0, 131.2],
[1698.5, 131.2],
[1677.9, 131.2],
[1657.4, 131.2],
[1636.9, 131.2],
[1616.4, 131.2],
[1595.9, 131.2],
[1575.4, 131.2],
[1554.9, 131.2],
[1534.4, 131.2],
[1513.8, 131.2],
[1493.3, 131.2],
[1472.8, 131.2],
[1452.3, 131.2],
[1431.8, 131.2],
[1411.3, 131.2],
[1390.8, 131.2],
[1370.3, 131.2],
[1349.7, 131.2],
[1329.2, 131.2],
[1308.7, 131.2],
[1288.2, 131.2],
[1267.7, 131.2],
[1247.2, 131.2],
[1226.7, 131.2],
[1206.2, 131.2],
[1185.6, 131.2],
[1165.1, 131.2],
[1144.6, 131.2],
[1124.1, 131.2],
[1103.6, 131.2],
[1083.1, 131.2],
[1062.6, 131.2],
[1042.1, 131.2],
[1021.5, 131.2],
[1001.0, 131.2],
[980.5, 131.2],
[960.0, 131.2],
[939.5, 131.2],
[919.0, 131.2],
[898.5, 131.2],
[877.9, 131.2],
[857.4, 131.2],
[836.9, 131.2],
[816.4, 131.2],
[795.9, 131.2],
[775.4, 131.2],
[754.9, 131.2],
[734.4, 131.2],
[713.8, 131.2],
[693.3, 131.2],
[672.8, 131.2],
[652.3, 131.2],
[631.8, 131.2],
[611.3, 131.2],
[590.8, 131.2],
[570.3, 131.2],
[549.7, 131.2],
[529.2, 131.2],
[508.7, 131.2],
[488.2, 131.2],
[467.7, 131.2],
[447.2, 131.2],
[426.7, 131.2],
[406.2, 131.2],
[385.6, 131.2],
[365.1, 131.2],
[344.6, 131.2],
[324.1, 131.2],
[303.6, 131.2],
[283.1, 131.2],
[262.6, 131.2],
[242.1, 131.2],
[221.5, 131.2],
[201.0, 131.2],
[180.5, 131.2],
[160.0, 131.2],
[139.5, 131.2],
[119.0, 131.2],
[98.5, 131.2],
[78.0, 131.2],
[57.4, 131.2],
[36.9, 131.2],
[16.4, 131.2],
[1918.7, 114.4],
[1898.3, 114.4],
[1877.9, 114.4],
[1857.5, 114.4],
[1837.1, 114.4],
[1816.7, 114.4],
[1796.3, 114.4],
[1775.9, 114.4],
[1755.5, 114.4],
[1735.1, 114.4],
[1714.7, 114.4],
[1694.3, 114.4],
[1673.9, 114.4],
[1653.5, 114.4],
[1633.1, 114.4],
[1612.7, 114.4],
[1592.3, 114.4],
[1571.9, 114.4],
[1551.5, 114.4],
[1531.1, 114.4],
[1510.7, 114.4],
[1490.3, 114.4],
[1469.9, 114.4],
[1449.5, 114.4],
[1429.1, 114.4],
[1408.8, 114.4],
[1388.4, 114.4],
[1368.0, 114.4],
[1347.6, 114.4],
[1327.2, 114.4],
[1306.8, 114.4],
[1286.4, 114.4],
[1266.0, 114.4],
[1245.6, 114.4],
[1225.2, 114.4],
[1204.8, 114.4],
[1184.4, 114.4],
[1164.0, 114.4],
[1143.6, 114.4],
[1123.2, 114.4],
[1102.8, 114.4],
[1082.4, 114.4],
[1062.0, 114.4],
[1041.6, 114.4],
[1021.2, 114.4],
[1000.8, 114.4],
[980.4, 114.4],
[960.0, 114.4],
[939.6, 114.4],
[919.2, 114.4],
[898.8, 114.4],
[878.4, 114.4],
[858.0, 114.4],
[837.6, 114.4],
[817.2, 114.4],
[796.8, 114.4],
[776.4, 114.4],
[756.0, 114.4],
[735.6, 114.4],
[715.2, 114.4],
[694.8, 114.4],
[674.4, 114.4],
[654.0, 114.4],
[633.6, 114.4],
[613.2, 114.4],
[592.8, 114.4],
[572.4, 114.4],
[552.0, 114.4],
[531.6, 114.4],
[511.2, 114.4],
[490.9, 114.4],
[470.5, 114.4],
[450.1, 114.4],
[429.7, 114.4],
[409.3, 114.4],
[388.9, 114.4],
[368.5, 114.4],
[348.1, 114.4],
[327.7, 114.4],
[307.3, 114.4],
[286.9, 114.4],
[266.5, 114.4],
[246.1, 114.4],
[225.7, 114.4],
[205.3, 114.4],
[184.9, 114.4],
[164.5, 114.4],
[144.1, 114.4],
[123.7, 114.4],
[103.3, 114.4],
[82.9, 114.4],
[62.5, 114.4],
[42.1, 114.4],
[21.7, 114.4],
[1.3, 114.4],
[1913.4, 97.7],
[1893.1, 97.7],
[1872.8, 97.7],
[1852.5, 97.7],
[1832.2, 97.7],
[1811.9, 97.7],
[1791.7, 97.7],
[1771.4, 97.7],
[1751.1, 97.7],
[1730.8, 97.7],
[1710.5, 97.7],
[1690.2, 97.7],
[1670.0, 97.7],
[1649.7, 97.7],
[1629.4, 97.7],
[1609.1, 97.7],
[1588.8, 97.7],
[1568.5, 97.7],
[1548.2, 97.7],
[1528.0, 97.7],
[1507.7, 97.7],
[1487.4, 97.7],
[1467.1, 97.7],
[1446.8, 97.7],
[1426.5, 97.7],
[1406.3, 97.7],
[1386.0, 97.7],
[1365.7, 97.7],
[1345.4, 97.7],
[1325.1, 97.7],
[1304.8, 97.7],
[1284.5, 97.7],
[1264.3, 97.7],
[1244.0, 97.7],
[1223.7, 97.7],
[1203.4, 97.7],
[1183.1, 97.7],
[1162.8, 97.7],
[1142.6, 97.7],
[1122.3, 97.7],
[1102.0, 97.7],
[1081.7, 97.7],
[1061.4, 97.7],
[1041.1, 97.7],
[1020.9, 97.7],
[1000.6, 97.7],
[980.3, 97.7],
[960.0, 97.7],
[939.7, 97.7],
[919.4, 97.7],
[899.1, 97.7],
[878.9, 97.7],
[858.6, 97.7],
[838.3, 97.7],
[818.0, 97.7],
[797.7, 97.7],
[777.4, 97.7],
[757.2, 97.7],
[736.9, 97.7],
[716.6, 97.7],
[696.3, 97.7],
[676.0, 97.7],
[655.7, 97.7],
[635.5, 97.7],
[615.2, 97.7],
[594.9, 97.7],
[574.6, 97.7],
[554.3, 97.7],
[534.0, 97.7],
[513.7, 97.7],
[493.5, 97.7],
[473.2, 97.7],
[452.9, 97.7],
[432.6, 97.7],
[412.3, 97.7],
[392.0, 97.7],
[371.8, 97.7],
[351.5, 97.7],
[331.2, 97.7],
[310.9, 97.7],
[290.6, 97.7],
[270.3, 97.7],
[250.0, 97.7],
[229.8, 97.7],
[209.5, 97.7],
[189.2, 97.7],
[168.9, 97.7],
[148.6, 97.7],
[128.3, 97.7],
[108.1, 97.7],
[87.8, 97.7],
[67.5, 97.7],
[47.2, 97.7],
[26.9, 97.7],
[6.6, 97.7],
[1908.1, 81.3],
[1887.9, 81.3],
[1867.7, 81.3],
[1847.6, 81.3],
[1827.4, 81.3],
[1807.2, 81.3],
[1787.1, 81.3],
[1766.9, 81.3],
[1746.7, 81.3],
[1726.5, 81.3],
[1706.4, 81.3],
[1686.2, 81.3],
[1666.0, 81.3],
[1645.9, 81.3],
[1625.7, 81.3],
[1605.5, 81.3],
[1585.3, 81.3],
[1565.2, 81.3],
[1545.0, 81.3],
[1524.8, 81.3],
[1504.6, 81.3],
[1484.5, 81.3],
[1464.3, 81.3],
[1444.1, 81.3],
[1424.0, 81.3],
[1403.8, 81.3],
[1383.6, 81.3],
[1363.4, 81.3],
[1343.3, 81.3],
[1323.1, 81.3],
[1302.9, 81.3],
[1282.8, 81.3],
[1262.6, 81.3],
[1242.4, 81.3],
[1222.2, 81.3],
[1202.1, 81.3],
[1181.9, 81.3],
[1161.7, 81.3],
[1141.5, 81.3],
[1121.4, 81.3],
[1101.2, 81.3],
[1081.0, 81.3],
[1060.9, 81.3],
[1040.7, 81.3],
[1020.5, 81.3],
[1000.3, 81.3],
[980.2, 81.3],
[960.0, 81.3],
[939.8, 81.3],
[919.7, 81.3],
[899.5, 81.3],
[879.3, 81.3],
[859.1, 81.3],
[839.0, 81.3],
[818.8, 81.3],
[798.6, 81.3],
[778.5, 81.3],
[758.3, 81.3],
[738.1, 81.3],
[717.9, 81.3],
[697.8, 81.3],
[677.6, 81.3],
[657.4, 81.3],
[637.2, 81.3],
[617.1, 81.3],
[596.9, 81.3],
[576.7, 81.3],
[556.6, 81.3],
[536.4, 81.3],
[516.2, 81.3],
[496.0, 81.3],
[475.9, 81.3],
[455.7, 81.3],
[435.5, 81.3],
[415.4, 81.3],
[395.2, 81.3],
[375.0, 81.3],
[354.8, 81.3],
[334.7, 81.3],
[314.5, 81.3],
[294.3, 81.3],
[274.1, 81.3],
[254.0, 81.3],
[233.8, 81.3],
[213.6, 81.3],
[193.5, 81.3],
[173.3, 81.3],
[153.1, 81.3],
[132.9, 81.3],
[112.8, 81.3],
[92.6, 81.3],
[72.4, 81.3],
[52.3, 81.3],
[32.1, 81.3],
[11.9, 81.3],
[1902.9, 65.0],
[1882.8, 65.0],
[1862.7, 65.0],
[1842.7, 65.0],
[1822.6, 65.0],
[1802.6, 65.0],
[1782.5, 65.0],
[1762.4, 65.0],
[1742.4, 65.0],
[1722.3, 65.0],
[1702.3, 65.0],
[1682.2, 65.0],
[1662.1, 65.0],
[1642.1, 65.0],
[1622.0, 65.0],
[1602.0, 65.0],
[1581.9, 65.0],
[1561.8, 65.0],
[1541.8, 65.0],
[1521.7, 65.0],
[1501.6, 65.0],
[1481.6, 65.0],
[1461.5, 65.0],
[1441.5, 65.0],
[1421.4, 65.0],
[1401.3, 65.0],
[1381.3, 65.0],
[1361.2, 65.0],
[1341.2, 65.0],
[1321.1, 65.0],
[1301.0, 65.0],
[1281.0, 65.0],
[1260.9, 65.0],
[1240.9, 65.0],
[1220.8, 65.0],
[1200.7, 65.0],
[1180.7, 65.0],
[1160.6, 65.0],
[1140.5, 65.0],
[1120.5, 65.0],
[1100.4, 65.0],
[1080.4, 65.0],
[1060.3, 65.0],
[1040.2, 65.0],
[1020.2, 65.0],
[1000.1, 65.0],
[980.1, 65.0],
[960.0, 65.0],
[939.9, 65.0],
[919.9, 65.0],
[899.8, 65.0],
[879.8, 65.0],
[859.7, 65.0],
[839.6, 65.0],
[819.6, 65.0],
[799.5, 65.0],
[779.5, 65.0],
[759.4, 65.0],
[739.3, 65.0],
[719.3, 65.0],
[699.2, 65.0],
[679.1, 65.0],
[659.1, 65.0],
[639.0, 65.0],
[619.0, 65.0],
[598.9, 65.0],
[578.8, 65.0],
[558.8, 65.0],
[538.7, 65.0],
[518.7, 65.0],
[498.6, 65.0],
[478.5, 65.0],
[458.5, 65.0],
[438.4, 65.0],
[418.4, 65.0],
[398.3, 65.0],
[378.2, 65.0],
[358.2, 65.0],
[338.1, 65.0],
[318.0, 65.0],
[298.0, 65.0],
[277.9, 65.0],
[257.9, 65.0],
[237.8, 65.0],
[217.7, 65.0],
[197.7, 65.0],
[177.6, 65.0],
[157.6, 65.0],
[137.5, 65.0],
[117.4, 65.0],
[97.4, 65.0],
[77.3, 65.0],
[57.3, 65.0],
[37.2, 65.0],
[17.1, 65.0],
[1917.7, 48.9],
[1897.7, 48.9],
[1877.8, 48.9],
[1857.8, 48.9],
[1837.9, 48.9],
[1817.9, 48.9],
[1798.0, 48.9],
[1778.0, 48.9],
[1758.1, 48.9],
[1738.1, 48.9],
[1718.1, 48.9],
[1698.2, 48.9],
[1678.2, 48.9],
[1658.3, 48.9],
[1638.3, 48.9],
[1618.4, 48.9],
[1598.4, 48.9],
[1578.5, 48.9],
[1558.5, 48.9],
[1538.6, 48.9],
[1518.6, 48.9],
[1498.7, 48.9],
[1478.7, 48.9],
[1458.8, 48.9],
[1438.8, 48.9],
[1418.9, 48.9],
[1398.9, 48.9],
[1379.0, 48.9],
[1359.0, 48.9],
[1339.1, 48.9],
[1319.1, 48.9],
[1299.2, 48.9],
[1279.2, 48.9],
[1259.3, 48.9],
[1239.3, 48.9],
[1219.4, 48.9],
[1199.4, 48.9],
[1179.5, 48.9],
[1159.5, 48.9],
[1139.6, 48.9],
[1119.6, 48.9],
[1099.7, 48.9],
[1079.7, 48.9],
[1059.8, 48.9],
[1039.8, 48.9],
[1019.9, 48.9],
[999.9, 48.9],
[980.0, 48.9],
[960.0, 48.9],
[940.0, 48.9],
[920.1, 48.9],
[900.1, 48.9],
[880.2, 48.9],
[860.2, 48.9],
[840.3, 48.9],
[820.3, 48.9],
[800.4, 48.9],
[780.4, 48.9],
[760.5, 48.9],
[740.5, 48.9],
[720.6, 48.9],
[700.6, 48.9],
[680.7, 48.9],
[660.7, 48.9],
[640.8, 48.9],
[620.8, 48.9],
[600.9, 48.9],
[580.9, 48.9],
[561.0, 48.9],
[541.0, 48.9],
[521.1, 48.9],
[501.1, 48.9],
[481.2, 48.9],
[461.2, 48.9],
[441.3, 48.9],
[421.3, 48.9],
[401.4, 48.9],
[381.4, 48.9],
[361.5, 48.9],
[341.5, 48.9],
[321.6, 48.9],
[301.6, 48.9],
[281.7, 48.9],
[261.7, 48.9],
[241.8, 48.9],
[221.8, 48.9],
[201.9, 48.9],
[181.9, 48.9],
[161.9, 48.9],
[142.0, 48.9],
[122.0, 48.9],
[102.1, 48.9],
[82.1, 48.9],
[62.2, 48.9],
[42.2, 48.9],
[22.3, 48.9],
[2.3, 48.9],
[1912.4, 33.0],
[1892.6, 33.0],
[1872.8, 33.0],
[1852.9, 33.0],
[1833.1, 33.0],
[1813.2, 33.0],
[1793.4, 33.0],
[1773.6, 33.0],
[1753.7, 33.0],
[1733.9, 33.0],
[1714.0, 33.0],
[1694.2, 33.0],
[1674.3, 33.0],
[1654.5, 33.0],
[1634.7, 33.0],
[1614.8, 33.0],
[1595.0, 33.0],
[1575.1, 33.0],
[1555.3, 33.0],
[1535.4, 33.0],
[1515.6, 33.0],
[1495.8, 33.0],
[1475.9, 33.0],
[1456.1, 33.0],
[1436.2, 33.0],
[1416.4, 33.0],
[1396.5, 33.0],
[1376.7, 33.0],
[1356.9, 33.0],
[1337.0, 33.0],
[1317.2, 33.0],
[1297.3, 33.0],
[1277.5, 33.0],
[1257.6, 33.0],
[1237.8, 33.0],
[1218.0, 33.0],
[1198.1, 33.0],
[1178.3, 33.0],
[1158.4, 33.0],
[1138.6, 33.0],
[1118.7, 33.0],
[1098.9, 33.0],
[1079.1, 33.0],
[1059.2, 33.0],
[1039.4, 33.0],
[1019.5, 33.0],
[999.7, 33.0],
[979.8, 33.0],
[960.0, 33.0],
[940.2, 33.0],
[920.3, 33.0],
[900.5, 33.0],
[880.6, 33.0],
[860.8, 33.0],
[840.9, 33.0],
[821.1, 33.0],
[801.3, 33.0],
[781.4, 33.0],
[761.6, 33.0],
[741.7, 33.0],
[721.9, 33.0],
[702.0, 33.0],
[682.2, 33.0],
[662.4, 33.0],
[642.5, 33.0],
[622.7, 33.0],
[602.8, 33.0],
[583.0, 33.0],
[563.1, 33.0],
[543.3, 33.0],
[523.5, 33.0],
[503.6, 33.0],
[483.8, 33.0],
[463.9, 33.0],
[444.1, 33.0],
[424.2, 33.0],
[404.4, 33.0],
[384.6, 33.0],
[364.7, 33.0],
[344.9, 33.0],
[325.0, 33.0],
[305.2, 33.0],
[285.3, 33.0],
[265.5, 33.0],
[245.7, 33.0],
[225.8, 33.0],
[206.0, 33.0],
[186.1, 33.0],
[166.3, 33.0],
[146.4, 33.0],
[126.6, 33.0],
[106.8, 33.0],
[86.9, 33.0],
[67.1, 33.0],
[47.2, 33.0],
[27.4, 33.0],
[7.6, 33.0],
[1907.3, 17.3],
[1887.6, 17.3],
[1867.8, 17.3],
[1848.1, 17.3],
[1828.4, 17.3],
[1808.6, 17.3],
[1788.9, 17.3],
[1769.1, 17.3],
[1749.4, 17.3],
[1729.7, 17.3],
[1709.9, 17.3],
[1690.2, 17.3],
[1670.5, 17.3],
[1650.7, 17.3],
[1631.0, 17.3],
[1611.3, 17.3],
[1591.5, 17.3],
[1571.8, 17.3],
[1552.1, 17.3],
[1532.3, 17.3],
[1512.6, 17.3],
[1492.9, 17.3],
[1473.1, 17.3],
[1453.4, 17.3],
[1433.6, 17.3],
[1413.9, 17.3],
[1394.2, 17.3],
[1374.4, 17.3],
[1354.7, 17.3],
[1335.0, 17.3],
[1315.2, 17.3],
[1295.5, 17.3],
[1275.8, 17.3],
[1256.0, 17.3],
[1236.3, 17.3],
[1216.6, 17.3],
[1196.8, 17.3],
[1177.1, 17.3],
[1157.4, 17.3],
[1137.6, 17.3],
[1117.9, 17.3],
[1098.1, 17.3],
[1078.4, 17.3],
[1058.7, 17.3],
[1038.9, 17.3],
[1019.2, 17.3],
[999.5, 17.3],
[979.7, 17.3],
[960.0, 17.3],
[940.3, 17.3],
[920.5, 17.3],
[900.8, 17.3],
[881.1, 17.3],
[861.3, 17.3],
[841.6, 17.3],
[821.9, 17.3],
[802.1, 17.3],
[782.4, 17.3],
[762.6, 17.3],
[742.9, 17.3],
[723.2, 17.3],
[703.4, 17.3],
[683.7, 17.3],
[664.0, 17.3],
[644.2, 17.3],
[624.5, 17.3],
[604.8, 17.3],
[585.0, 17.3],
[565.3, 17.3],
[545.6, 17.3],
[525.8, 17.3],
[506.1, 17.3],
[486.4, 17.3],
[466.6, 17.3],
[446.9, 17.3],
[427.1, 17.3],
[407.4, 17.3],
[387.7, 17.3],
[367.9, 17.3],
[348.2, 17.3],
[328.5, 17.3],
[308.7, 17.3],
[289.0, 17.3],
[269.3, 17.3],
[249.5, 17.3],
[229.8, 17.3],
[210.1, 17.3],
[190.3, 17.3],
[170.6, 17.3],
[150.9, 17.3],
[131.1, 17.3],
[111.4, 17.3],
[91.6, 17.3],
[71.9, 17.3],
[52.2, 17.3],
[32.4, 17.3],
[12.7, 17.3],
[1902.2, 1.7],
[1882.6, 1.7],
[1862.9, 1.7],
[1843.3, 1.7],
[1823.7, 1.7],
[1804.0, 1.7],
[1784.4, 1.7],
[1764.8, 1.7],
[1745.2, 1.7],
[1725.5, 1.7],
[1705.9, 1.7],
[1686.3, 1.7],
[1666.6, 1.7],
[1647.0, 1.7],
[1627.4, 1.7],
[1607.8, 1.7],
[1588.1, 1.7],
[1568.5, 1.7],
[1548.9, 1.7],
[1529.2, 1.7],
[1509.6, 1.7],
[1490.0, 1.7],
[1470.4, 1.7],
[1450.7, 1.7],
[1431.1, 1.7],
[1411.5, 1.7],
[1391.8, 1.7],
[1372.2, 1.7],
[1352.6, 1.7],
[1333.0, 1.7],
[1313.3, 1.7],
[1293.7, 1.7],
[1274.1, 1.7],
[1254.4, 1.7],
[1234.8, 1.7],
[1215.2, 1.7],
[1195.5, 1.7],
[1175.9, 1.7],
[1156.3, 1.7],
[1136.7, 1.7],
[1117.0, 1.7],
[1097.4, 1.7],
[1077.8, 1.7],
[1058.1, 1.7],
[1038.5, 1.7],
[1018.9, 1.7],
[999.3, 1.7],
[979.6, 1.7],
[960.0, 1.7],
[940.4, 1.7],
[920.7, 1.7],
[901.1, 1.7],
[881.5, 1.7],
[861.9, 1.7],
[842.2, 1.7],
[822.6, 1.7],
[803.0, 1.7],
[783.3, 1.7],
[763.7, 1.7],
[744.1, 1.7],
[724.5, 1.7],
[704.8, 1.7],
[685.2, 1.7],
[665.6, 1.7],
[645.9, 1.7],
[626.3, 1.7],
[606.7, 1.7],
[587.0, 1.7],
[567.4, 1.7],
[547.8, 1.7],
[528.2, 1.7],
[508.5, 1.7],
[488.9, 1.7],
[469.3, 1.7],
[449.6, 1.7],
[430.0, 1.7],
[410.4, 1.7],
[390.8, 1.7],
[371.1, 1.7],
[351.5, 1.7],
[331.9, 1.7],
[312.2, 1.7],
[292.6, 1.7],
[273.0, 1.7],
[253.4, 1.7],
[233.7, 1.7],
[214.1, 1.7],
[194.5, 1.7],
[174.8, 1.7],
[155.2, 1.7],
[135.6, 1.7],
[116.0, 1.7],
[96.3, 1.7],
[76.7, 1.7],
[57.1, 1.7],
[37.4, 1.7],
[17.8, 1.7]
]

REF_POINTS_STUDS :=
[
[-149.8, 253.3],
[-148.8, 253.3],
[-147.8, 253.3],
[-146.8, 253.3],
[-145.8, 253.3],
[-144.8, 253.3],
[-143.8, 253.3],
[-142.8, 253.3],
[-141.8, 253.3],
[-140.8, 253.3],
[-139.8, 253.3],
[-138.8, 253.3],
[-137.8, 253.3],
[-136.8, 253.3],
[-135.8, 253.3],
[-134.8, 253.3],
[-133.8, 253.3],
[-132.8, 253.3],
[-131.8, 253.3],
[-130.8, 253.3],
[-129.8, 253.3],
[-128.8, 253.3],
[-127.8, 253.3],
[-126.8, 253.3],
[-125.8, 253.3],
[-124.8, 253.3],
[-123.8, 253.3],
[-122.8, 253.3],
[-121.8, 253.3],
[-120.8, 253.3],
[-119.8, 253.3],
[-118.8, 253.3],
[-117.8, 253.3],
[-116.8, 253.3],
[-115.8, 253.3],
[-114.8, 253.3],
[-113.8, 253.3],
[-112.8, 253.3],
[-111.8, 253.3],
[-110.8, 253.3],
[-109.8, 253.3],
[-108.8, 253.3],
[-107.8, 253.3],
[-106.8, 253.3],
[-105.8, 253.3],
[-104.8, 253.3],
[-103.8, 253.3],
[-102.8, 253.3],
[-101.8, 253.3],
[-100.8, 253.3],
[-99.8, 253.3],
[-98.8, 253.3],
[-97.8, 253.3],
[-96.8, 253.3],
[-95.8, 253.3],
[-94.8, 253.3],
[-93.8, 253.3],
[-92.8, 253.3],
[-91.8, 253.3],
[-90.8, 253.3],
[-89.8, 253.3],
[-88.8, 253.3],
[-87.8, 253.3],
[-86.8, 253.3],
[-85.8, 253.3],
[-84.8, 253.3],
[-83.8, 253.3],
[-82.8, 253.3],
[-81.8, 253.3],
[-80.8, 253.3],
[-79.8, 253.3],
[-78.8, 253.3],
[-77.8, 253.3],
[-149.8, 254.3],
[-148.8, 254.3],
[-147.8, 254.3],
[-146.8, 254.3],
[-145.8, 254.3],
[-144.8, 254.3],
[-143.8, 254.3],
[-142.8, 254.3],
[-141.8, 254.3],
[-140.8, 254.3],
[-139.8, 254.3],
[-138.8, 254.3],
[-137.8, 254.3],
[-136.8, 254.3],
[-135.8, 254.3],
[-134.8, 254.3],
[-133.8, 254.3],
[-132.8, 254.3],
[-131.8, 254.3],
[-130.8, 254.3],
[-129.8, 254.3],
[-128.8, 254.3],
[-127.8, 254.3],
[-126.8, 254.3],
[-125.8, 254.3],
[-124.8, 254.3],
[-123.8, 254.3],
[-122.8, 254.3],
[-121.8, 254.3],
[-120.8, 254.3],
[-119.8, 254.3],
[-118.8, 254.3],
[-117.8, 254.3],
[-116.8, 254.3],
[-115.8, 254.3],
[-114.8, 254.3],
[-113.8, 254.3],
[-112.8, 254.3],
[-111.8, 254.3],
[-110.8, 254.3],
[-109.8, 254.3],
[-108.8, 254.3],
[-107.8, 254.3],
[-106.8, 254.3],
[-105.8, 254.3],
[-104.8, 254.3],
[-103.8, 254.3],
[-102.8, 254.3],
[-101.8, 254.3],
[-100.8, 254.3],
[-99.8, 254.3],
[-98.8, 254.3],
[-97.8, 254.3],
[-96.8, 254.3],
[-95.8, 254.3],
[-94.8, 254.3],
[-93.8, 254.3],
[-92.8, 254.3],
[-91.8, 254.3],
[-90.8, 254.3],
[-89.8, 254.3],
[-88.8, 254.3],
[-87.8, 254.3],
[-86.8, 254.3],
[-85.8, 254.3],
[-84.8, 254.3],
[-83.8, 254.3],
[-82.8, 254.3],
[-81.8, 254.3],
[-80.8, 254.3],
[-79.8, 254.3],
[-78.8, 254.3],
[-77.8, 254.3],
[-149.8, 255.3],
[-148.8, 255.3],
[-147.8, 255.3],
[-146.8, 255.3],
[-145.8, 255.3],
[-144.8, 255.3],
[-143.8, 255.3],
[-142.8, 255.3],
[-141.8, 255.3],
[-140.8, 255.3],
[-139.8, 255.3],
[-138.8, 255.3],
[-137.8, 255.3],
[-136.8, 255.3],
[-135.8, 255.3],
[-134.8, 255.3],
[-133.8, 255.3],
[-132.8, 255.3],
[-131.8, 255.3],
[-130.8, 255.3],
[-129.8, 255.3],
[-128.8, 255.3],
[-127.8, 255.3],
[-126.8, 255.3],
[-125.8, 255.3],
[-124.8, 255.3],
[-123.8, 255.3],
[-122.8, 255.3],
[-121.8, 255.3],
[-120.8, 255.3],
[-119.8, 255.3],
[-118.8, 255.3],
[-117.8, 255.3],
[-116.8, 255.3],
[-115.8, 255.3],
[-114.8, 255.3],
[-113.8, 255.3],
[-112.8, 255.3],
[-111.8, 255.3],
[-110.8, 255.3],
[-109.8, 255.3],
[-108.8, 255.3],
[-107.8, 255.3],
[-106.8, 255.3],
[-105.8, 255.3],
[-104.8, 255.3],
[-103.8, 255.3],
[-102.8, 255.3],
[-101.8, 255.3],
[-100.8, 255.3],
[-99.8, 255.3],
[-98.8, 255.3],
[-97.8, 255.3],
[-96.8, 255.3],
[-95.8, 255.3],
[-94.8, 255.3],
[-93.8, 255.3],
[-92.8, 255.3],
[-91.8, 255.3],
[-90.8, 255.3],
[-89.8, 255.3],
[-88.8, 255.3],
[-87.8, 255.3],
[-86.8, 255.3],
[-85.8, 255.3],
[-84.8, 255.3],
[-83.8, 255.3],
[-82.8, 255.3],
[-81.8, 255.3],
[-80.8, 255.3],
[-79.8, 255.3],
[-78.8, 255.3],
[-77.8, 255.3],
[-150.8, 256.3],
[-149.8, 256.3],
[-148.8, 256.3],
[-147.8, 256.3],
[-146.8, 256.3],
[-145.8, 256.3],
[-144.8, 256.3],
[-143.8, 256.3],
[-142.8, 256.3],
[-141.8, 256.3],
[-140.8, 256.3],
[-139.8, 256.3],
[-138.8, 256.3],
[-137.8, 256.3],
[-136.8, 256.3],
[-135.8, 256.3],
[-134.8, 256.3],
[-133.8, 256.3],
[-132.8, 256.3],
[-131.8, 256.3],
[-130.8, 256.3],
[-129.8, 256.3],
[-128.8, 256.3],
[-127.8, 256.3],
[-126.8, 256.3],
[-125.8, 256.3],
[-124.8, 256.3],
[-123.8, 256.3],
[-122.8, 256.3],
[-121.8, 256.3],
[-120.8, 256.3],
[-119.8, 256.3],
[-118.8, 256.3],
[-117.8, 256.3],
[-116.8, 256.3],
[-115.8, 256.3],
[-114.8, 256.3],
[-113.8, 256.3],
[-112.8, 256.3],
[-111.8, 256.3],
[-110.8, 256.3],
[-109.8, 256.3],
[-108.8, 256.3],
[-107.8, 256.3],
[-106.8, 256.3],
[-105.8, 256.3],
[-104.8, 256.3],
[-103.8, 256.3],
[-102.8, 256.3],
[-101.8, 256.3],
[-100.8, 256.3],
[-99.8, 256.3],
[-98.8, 256.3],
[-97.8, 256.3],
[-96.8, 256.3],
[-95.8, 256.3],
[-94.8, 256.3],
[-93.8, 256.3],
[-92.8, 256.3],
[-91.8, 256.3],
[-90.8, 256.3],
[-89.8, 256.3],
[-88.8, 256.3],
[-87.8, 256.3],
[-86.8, 256.3],
[-85.8, 256.3],
[-84.8, 256.3],
[-83.8, 256.3],
[-82.8, 256.3],
[-81.8, 256.3],
[-80.8, 256.3],
[-79.8, 256.3],
[-78.8, 256.3],
[-77.8, 256.3],
[-76.8, 256.3],
[-150.8, 257.3],
[-149.8, 257.3],
[-148.8, 257.3],
[-147.8, 257.3],
[-146.8, 257.3],
[-145.8, 257.3],
[-144.8, 257.3],
[-143.8, 257.3],
[-142.8, 257.3],
[-141.8, 257.3],
[-140.8, 257.3],
[-139.8, 257.3],
[-138.8, 257.3],
[-137.8, 257.3],
[-136.8, 257.3],
[-135.8, 257.3],
[-134.8, 257.3],
[-133.8, 257.3],
[-132.8, 257.3],
[-131.8, 257.3],
[-130.8, 257.3],
[-129.8, 257.3],
[-128.8, 257.3],
[-127.8, 257.3],
[-126.8, 257.3],
[-125.8, 257.3],
[-124.8, 257.3],
[-123.8, 257.3],
[-122.8, 257.3],
[-121.8, 257.3],
[-120.8, 257.3],
[-119.8, 257.3],
[-118.8, 257.3],
[-117.8, 257.3],
[-116.8, 257.3],
[-115.8, 257.3],
[-114.8, 257.3],
[-113.8, 257.3],
[-112.8, 257.3],
[-111.8, 257.3],
[-110.8, 257.3],
[-109.8, 257.3],
[-108.8, 257.3],
[-107.8, 257.3],
[-106.8, 257.3],
[-105.8, 257.3],
[-104.8, 257.3],
[-103.8, 257.3],
[-102.8, 257.3],
[-101.8, 257.3],
[-100.8, 257.3],
[-99.8, 257.3],
[-98.8, 257.3],
[-97.8, 257.3],
[-96.8, 257.3],
[-95.8, 257.3],
[-94.8, 257.3],
[-93.8, 257.3],
[-92.8, 257.3],
[-91.8, 257.3],
[-90.8, 257.3],
[-89.8, 257.3],
[-88.8, 257.3],
[-87.8, 257.3],
[-86.8, 257.3],
[-85.8, 257.3],
[-84.8, 257.3],
[-83.8, 257.3],
[-82.8, 257.3],
[-81.8, 257.3],
[-80.8, 257.3],
[-79.8, 257.3],
[-78.8, 257.3],
[-77.8, 257.3],
[-76.8, 257.3],
[-150.8, 258.3],
[-149.8, 258.3],
[-148.8, 258.3],
[-147.8, 258.3],
[-146.8, 258.3],
[-145.8, 258.3],
[-144.8, 258.3],
[-143.8, 258.3],
[-142.8, 258.3],
[-141.8, 258.3],
[-140.8, 258.3],
[-139.8, 258.3],
[-138.8, 258.3],
[-137.8, 258.3],
[-136.8, 258.3],
[-135.8, 258.3],
[-134.8, 258.3],
[-133.8, 258.3],
[-132.8, 258.3],
[-131.8, 258.3],
[-130.8, 258.3],
[-129.8, 258.3],
[-128.8, 258.3],
[-127.8, 258.3],
[-126.8, 258.3],
[-125.8, 258.3],
[-124.8, 258.3],
[-123.8, 258.3],
[-122.8, 258.3],
[-121.8, 258.3],
[-120.8, 258.3],
[-119.8, 258.3],
[-118.8, 258.3],
[-117.8, 258.3],
[-116.8, 258.3],
[-115.8, 258.3],
[-114.8, 258.3],
[-113.8, 258.3],
[-112.8, 258.3],
[-111.8, 258.3],
[-110.8, 258.3],
[-109.8, 258.3],
[-108.8, 258.3],
[-107.8, 258.3],
[-106.8, 258.3],
[-105.8, 258.3],
[-104.8, 258.3],
[-103.8, 258.3],
[-102.8, 258.3],
[-101.8, 258.3],
[-100.8, 258.3],
[-99.8, 258.3],
[-98.8, 258.3],
[-97.8, 258.3],
[-96.8, 258.3],
[-95.8, 258.3],
[-94.8, 258.3],
[-93.8, 258.3],
[-92.8, 258.3],
[-91.8, 258.3],
[-90.8, 258.3],
[-89.8, 258.3],
[-88.8, 258.3],
[-87.8, 258.3],
[-86.8, 258.3],
[-85.8, 258.3],
[-84.8, 258.3],
[-83.8, 258.3],
[-82.8, 258.3],
[-81.8, 258.3],
[-80.8, 258.3],
[-79.8, 258.3],
[-78.8, 258.3],
[-77.8, 258.3],
[-76.8, 258.3],
[-150.8, 259.3],
[-149.8, 259.3],
[-148.8, 259.3],
[-147.8, 259.3],
[-146.8, 259.3],
[-145.8, 259.3],
[-144.8, 259.3],
[-143.8, 259.3],
[-142.8, 259.3],
[-141.8, 259.3],
[-140.8, 259.3],
[-139.8, 259.3],
[-138.8, 259.3],
[-137.8, 259.3],
[-136.8, 259.3],
[-135.8, 259.3],
[-134.8, 259.3],
[-133.8, 259.3],
[-132.8, 259.3],
[-131.8, 259.3],
[-130.8, 259.3],
[-129.8, 259.3],
[-128.8, 259.3],
[-127.8, 259.3],
[-126.8, 259.3],
[-125.8, 259.3],
[-124.8, 259.3],
[-123.8, 259.3],
[-122.8, 259.3],
[-121.8, 259.3],
[-120.8, 259.3],
[-119.8, 259.3],
[-118.8, 259.3],
[-117.8, 259.3],
[-116.8, 259.3],
[-115.8, 259.3],
[-114.8, 259.3],
[-113.8, 259.3],
[-112.8, 259.3],
[-111.8, 259.3],
[-110.8, 259.3],
[-109.8, 259.3],
[-108.8, 259.3],
[-107.8, 259.3],
[-106.8, 259.3],
[-105.8, 259.3],
[-104.8, 259.3],
[-103.8, 259.3],
[-102.8, 259.3],
[-101.8, 259.3],
[-100.8, 259.3],
[-99.8, 259.3],
[-98.8, 259.3],
[-97.8, 259.3],
[-96.8, 259.3],
[-95.8, 259.3],
[-94.8, 259.3],
[-93.8, 259.3],
[-92.8, 259.3],
[-91.8, 259.3],
[-90.8, 259.3],
[-89.8, 259.3],
[-88.8, 259.3],
[-87.8, 259.3],
[-86.8, 259.3],
[-85.8, 259.3],
[-84.8, 259.3],
[-83.8, 259.3],
[-82.8, 259.3],
[-81.8, 259.3],
[-80.8, 259.3],
[-79.8, 259.3],
[-78.8, 259.3],
[-77.8, 259.3],
[-76.8, 259.3],
[-151.8, 260.3],
[-150.8, 260.3],
[-149.8, 260.3],
[-148.8, 260.3],
[-147.8, 260.3],
[-146.8, 260.3],
[-145.8, 260.3],
[-144.8, 260.3],
[-143.8, 260.3],
[-142.8, 260.3],
[-141.8, 260.3],
[-140.8, 260.3],
[-139.8, 260.3],
[-138.8, 260.3],
[-137.8, 260.3],
[-136.8, 260.3],
[-135.8, 260.3],
[-134.8, 260.3],
[-133.8, 260.3],
[-132.8, 260.3],
[-131.8, 260.3],
[-130.8, 260.3],
[-129.8, 260.3],
[-128.8, 260.3],
[-127.8, 260.3],
[-126.8, 260.3],
[-125.8, 260.3],
[-124.8, 260.3],
[-123.8, 260.3],
[-122.8, 260.3],
[-121.8, 260.3],
[-120.8, 260.3],
[-119.8, 260.3],
[-118.8, 260.3],
[-117.8, 260.3],
[-116.8, 260.3],
[-115.8, 260.3],
[-114.8, 260.3],
[-113.8, 260.3],
[-112.8, 260.3],
[-111.8, 260.3],
[-110.8, 260.3],
[-109.8, 260.3],
[-108.8, 260.3],
[-107.8, 260.3],
[-106.8, 260.3],
[-105.8, 260.3],
[-104.8, 260.3],
[-103.8, 260.3],
[-102.8, 260.3],
[-101.8, 260.3],
[-100.8, 260.3],
[-99.8, 260.3],
[-98.8, 260.3],
[-97.8, 260.3],
[-96.8, 260.3],
[-95.8, 260.3],
[-94.8, 260.3],
[-93.8, 260.3],
[-92.8, 260.3],
[-91.8, 260.3],
[-90.8, 260.3],
[-89.8, 260.3],
[-88.8, 260.3],
[-87.8, 260.3],
[-86.8, 260.3],
[-85.8, 260.3],
[-84.8, 260.3],
[-83.8, 260.3],
[-82.8, 260.3],
[-81.8, 260.3],
[-80.8, 260.3],
[-79.8, 260.3],
[-78.8, 260.3],
[-77.8, 260.3],
[-76.8, 260.3],
[-75.8, 260.3],
[-151.8, 261.3],
[-150.8, 261.3],
[-149.8, 261.3],
[-148.8, 261.3],
[-147.8, 261.3],
[-146.8, 261.3],
[-145.8, 261.3],
[-144.8, 261.3],
[-143.8, 261.3],
[-142.8, 261.3],
[-141.8, 261.3],
[-140.8, 261.3],
[-139.8, 261.3],
[-138.8, 261.3],
[-137.8, 261.3],
[-136.8, 261.3],
[-135.8, 261.3],
[-134.8, 261.3],
[-133.8, 261.3],
[-132.8, 261.3],
[-131.8, 261.3],
[-130.8, 261.3],
[-129.8, 261.3],
[-128.8, 261.3],
[-127.8, 261.3],
[-126.8, 261.3],
[-125.8, 261.3],
[-124.8, 261.3],
[-123.8, 261.3],
[-122.8, 261.3],
[-121.8, 261.3],
[-120.8, 261.3],
[-119.8, 261.3],
[-118.8, 261.3],
[-117.8, 261.3],
[-116.8, 261.3],
[-115.8, 261.3],
[-114.8, 261.3],
[-113.8, 261.3],
[-112.8, 261.3],
[-111.8, 261.3],
[-110.8, 261.3],
[-109.8, 261.3],
[-108.8, 261.3],
[-107.8, 261.3],
[-106.8, 261.3],
[-105.8, 261.3],
[-104.8, 261.3],
[-103.8, 261.3],
[-102.8, 261.3],
[-101.8, 261.3],
[-100.8, 261.3],
[-99.8, 261.3],
[-98.8, 261.3],
[-97.8, 261.3],
[-96.8, 261.3],
[-95.8, 261.3],
[-94.8, 261.3],
[-93.8, 261.3],
[-92.8, 261.3],
[-91.8, 261.3],
[-90.8, 261.3],
[-89.8, 261.3],
[-88.8, 261.3],
[-87.8, 261.3],
[-86.8, 261.3],
[-85.8, 261.3],
[-84.8, 261.3],
[-83.8, 261.3],
[-82.8, 261.3],
[-81.8, 261.3],
[-80.8, 261.3],
[-79.8, 261.3],
[-78.8, 261.3],
[-77.8, 261.3],
[-76.8, 261.3],
[-75.8, 261.3],
[-151.8, 262.3],
[-150.8, 262.3],
[-149.8, 262.3],
[-148.8, 262.3],
[-147.8, 262.3],
[-146.8, 262.3],
[-145.8, 262.3],
[-144.8, 262.3],
[-143.8, 262.3],
[-142.8, 262.3],
[-141.8, 262.3],
[-140.8, 262.3],
[-139.8, 262.3],
[-138.8, 262.3],
[-137.8, 262.3],
[-136.8, 262.3],
[-135.8, 262.3],
[-134.8, 262.3],
[-133.8, 262.3],
[-132.8, 262.3],
[-131.8, 262.3],
[-130.8, 262.3],
[-129.8, 262.3],
[-128.8, 262.3],
[-127.8, 262.3],
[-126.8, 262.3],
[-125.8, 262.3],
[-124.8, 262.3],
[-123.8, 262.3],
[-122.8, 262.3],
[-121.8, 262.3],
[-120.8, 262.3],
[-119.8, 262.3],
[-118.8, 262.3],
[-117.8, 262.3],
[-116.8, 262.3],
[-115.8, 262.3],
[-114.8, 262.3],
[-113.8, 262.3],
[-112.8, 262.3],
[-111.8, 262.3],
[-110.8, 262.3],
[-109.8, 262.3],
[-108.8, 262.3],
[-107.8, 262.3],
[-106.8, 262.3],
[-105.8, 262.3],
[-104.8, 262.3],
[-103.8, 262.3],
[-102.8, 262.3],
[-101.8, 262.3],
[-100.8, 262.3],
[-99.8, 262.3],
[-98.8, 262.3],
[-97.8, 262.3],
[-96.8, 262.3],
[-95.8, 262.3],
[-94.8, 262.3],
[-93.8, 262.3],
[-92.8, 262.3],
[-91.8, 262.3],
[-90.8, 262.3],
[-89.8, 262.3],
[-88.8, 262.3],
[-87.8, 262.3],
[-86.8, 262.3],
[-85.8, 262.3],
[-84.8, 262.3],
[-83.8, 262.3],
[-82.8, 262.3],
[-81.8, 262.3],
[-80.8, 262.3],
[-79.8, 262.3],
[-78.8, 262.3],
[-77.8, 262.3],
[-76.8, 262.3],
[-75.8, 262.3],
[-151.8, 263.3],
[-150.8, 263.3],
[-149.8, 263.3],
[-148.8, 263.3],
[-147.8, 263.3],
[-146.8, 263.3],
[-145.8, 263.3],
[-144.8, 263.3],
[-143.8, 263.3],
[-142.8, 263.3],
[-141.8, 263.3],
[-140.8, 263.3],
[-139.8, 263.3],
[-138.8, 263.3],
[-137.8, 263.3],
[-136.8, 263.3],
[-135.8, 263.3],
[-134.8, 263.3],
[-133.8, 263.3],
[-132.8, 263.3],
[-131.8, 263.3],
[-130.8, 263.3],
[-129.8, 263.3],
[-128.8, 263.3],
[-127.8, 263.3],
[-126.8, 263.3],
[-125.8, 263.3],
[-124.8, 263.3],
[-123.8, 263.3],
[-122.8, 263.3],
[-121.8, 263.3],
[-120.8, 263.3],
[-119.8, 263.3],
[-118.8, 263.3],
[-117.8, 263.3],
[-116.8, 263.3],
[-115.8, 263.3],
[-114.8, 263.3],
[-113.8, 263.3],
[-112.8, 263.3],
[-111.8, 263.3],
[-110.8, 263.3],
[-109.8, 263.3],
[-108.8, 263.3],
[-107.8, 263.3],
[-106.8, 263.3],
[-105.8, 263.3],
[-104.8, 263.3],
[-103.8, 263.3],
[-102.8, 263.3],
[-101.8, 263.3],
[-100.8, 263.3],
[-99.8, 263.3],
[-98.8, 263.3],
[-97.8, 263.3],
[-96.8, 263.3],
[-95.8, 263.3],
[-94.8, 263.3],
[-93.8, 263.3],
[-92.8, 263.3],
[-91.8, 263.3],
[-90.8, 263.3],
[-89.8, 263.3],
[-88.8, 263.3],
[-87.8, 263.3],
[-86.8, 263.3],
[-85.8, 263.3],
[-84.8, 263.3],
[-83.8, 263.3],
[-82.8, 263.3],
[-81.8, 263.3],
[-80.8, 263.3],
[-79.8, 263.3],
[-78.8, 263.3],
[-77.8, 263.3],
[-76.8, 263.3],
[-75.8, 263.3],
[-152.8, 264.3],
[-151.8, 264.3],
[-150.8, 264.3],
[-149.8, 264.3],
[-148.8, 264.3],
[-147.8, 264.3],
[-146.8, 264.3],
[-145.8, 264.3],
[-144.8, 264.3],
[-143.8, 264.3],
[-142.8, 264.3],
[-141.8, 264.3],
[-140.8, 264.3],
[-139.8, 264.3],
[-138.8, 264.3],
[-137.8, 264.3],
[-136.8, 264.3],
[-135.8, 264.3],
[-134.8, 264.3],
[-133.8, 264.3],
[-132.8, 264.3],
[-131.8, 264.3],
[-130.8, 264.3],
[-129.8, 264.3],
[-128.8, 264.3],
[-127.8, 264.3],
[-126.8, 264.3],
[-125.8, 264.3],
[-124.8, 264.3],
[-123.8, 264.3],
[-122.8, 264.3],
[-121.8, 264.3],
[-120.8, 264.3],
[-119.8, 264.3],
[-118.8, 264.3],
[-117.8, 264.3],
[-116.8, 264.3],
[-115.8, 264.3],
[-114.8, 264.3],
[-113.8, 264.3],
[-112.8, 264.3],
[-111.8, 264.3],
[-110.8, 264.3],
[-109.8, 264.3],
[-108.8, 264.3],
[-107.8, 264.3],
[-106.8, 264.3],
[-105.8, 264.3],
[-104.8, 264.3],
[-103.8, 264.3],
[-102.8, 264.3],
[-101.8, 264.3],
[-100.8, 264.3],
[-99.8, 264.3],
[-98.8, 264.3],
[-97.8, 264.3],
[-96.8, 264.3],
[-95.8, 264.3],
[-94.8, 264.3],
[-93.8, 264.3],
[-92.8, 264.3],
[-91.8, 264.3],
[-90.8, 264.3],
[-89.8, 264.3],
[-88.8, 264.3],
[-87.8, 264.3],
[-86.8, 264.3],
[-85.8, 264.3],
[-84.8, 264.3],
[-83.8, 264.3],
[-82.8, 264.3],
[-81.8, 264.3],
[-80.8, 264.3],
[-79.8, 264.3],
[-78.8, 264.3],
[-77.8, 264.3],
[-76.8, 264.3],
[-75.8, 264.3],
[-74.8, 264.3],
[-152.8, 265.3],
[-151.8, 265.3],
[-150.8, 265.3],
[-149.8, 265.3],
[-148.8, 265.3],
[-147.8, 265.3],
[-146.8, 265.3],
[-145.8, 265.3],
[-144.8, 265.3],
[-143.8, 265.3],
[-142.8, 265.3],
[-141.8, 265.3],
[-140.8, 265.3],
[-139.8, 265.3],
[-138.8, 265.3],
[-137.8, 265.3],
[-136.8, 265.3],
[-135.8, 265.3],
[-134.8, 265.3],
[-133.8, 265.3],
[-132.8, 265.3],
[-131.8, 265.3],
[-130.8, 265.3],
[-129.8, 265.3],
[-128.8, 265.3],
[-127.8, 265.3],
[-126.8, 265.3],
[-125.8, 265.3],
[-124.8, 265.3],
[-123.8, 265.3],
[-122.8, 265.3],
[-121.8, 265.3],
[-120.8, 265.3],
[-119.8, 265.3],
[-118.8, 265.3],
[-117.8, 265.3],
[-116.8, 265.3],
[-115.8, 265.3],
[-114.8, 265.3],
[-113.8, 265.3],
[-112.8, 265.3],
[-111.8, 265.3],
[-110.8, 265.3],
[-109.8, 265.3],
[-108.8, 265.3],
[-107.8, 265.3],
[-106.8, 265.3],
[-105.8, 265.3],
[-104.8, 265.3],
[-103.8, 265.3],
[-102.8, 265.3],
[-101.8, 265.3],
[-100.8, 265.3],
[-99.8, 265.3],
[-98.8, 265.3],
[-97.8, 265.3],
[-96.8, 265.3],
[-95.8, 265.3],
[-94.8, 265.3],
[-93.8, 265.3],
[-92.8, 265.3],
[-91.8, 265.3],
[-90.8, 265.3],
[-89.8, 265.3],
[-88.8, 265.3],
[-87.8, 265.3],
[-86.8, 265.3],
[-85.8, 265.3],
[-84.8, 265.3],
[-83.8, 265.3],
[-82.8, 265.3],
[-81.8, 265.3],
[-80.8, 265.3],
[-79.8, 265.3],
[-78.8, 265.3],
[-77.8, 265.3],
[-76.8, 265.3],
[-75.8, 265.3],
[-74.8, 265.3],
[-152.8, 266.3],
[-151.8, 266.3],
[-150.8, 266.3],
[-149.8, 266.3],
[-148.8, 266.3],
[-147.8, 266.3],
[-146.8, 266.3],
[-145.8, 266.3],
[-144.8, 266.3],
[-143.8, 266.3],
[-142.8, 266.3],
[-141.8, 266.3],
[-140.8, 266.3],
[-139.8, 266.3],
[-138.8, 266.3],
[-137.8, 266.3],
[-136.8, 266.3],
[-135.8, 266.3],
[-134.8, 266.3],
[-133.8, 266.3],
[-132.8, 266.3],
[-131.8, 266.3],
[-130.8, 266.3],
[-129.8, 266.3],
[-128.8, 266.3],
[-127.8, 266.3],
[-126.8, 266.3],
[-125.8, 266.3],
[-124.8, 266.3],
[-123.8, 266.3],
[-122.8, 266.3],
[-121.8, 266.3],
[-120.8, 266.3],
[-119.8, 266.3],
[-118.8, 266.3],
[-117.8, 266.3],
[-116.8, 266.3],
[-115.8, 266.3],
[-114.8, 266.3],
[-113.8, 266.3],
[-112.8, 266.3],
[-111.8, 266.3],
[-110.8, 266.3],
[-109.8, 266.3],
[-108.8, 266.3],
[-107.8, 266.3],
[-106.8, 266.3],
[-105.8, 266.3],
[-104.8, 266.3],
[-103.8, 266.3],
[-102.8, 266.3],
[-101.8, 266.3],
[-100.8, 266.3],
[-99.8, 266.3],
[-98.8, 266.3],
[-97.8, 266.3],
[-96.8, 266.3],
[-95.8, 266.3],
[-94.8, 266.3],
[-93.8, 266.3],
[-92.8, 266.3],
[-91.8, 266.3],
[-90.8, 266.3],
[-89.8, 266.3],
[-88.8, 266.3],
[-87.8, 266.3],
[-86.8, 266.3],
[-85.8, 266.3],
[-84.8, 266.3],
[-83.8, 266.3],
[-82.8, 266.3],
[-81.8, 266.3],
[-80.8, 266.3],
[-79.8, 266.3],
[-78.8, 266.3],
[-77.8, 266.3],
[-76.8, 266.3],
[-75.8, 266.3],
[-74.8, 266.3],
[-152.8, 267.3],
[-151.8, 267.3],
[-150.8, 267.3],
[-149.8, 267.3],
[-148.8, 267.3],
[-147.8, 267.3],
[-146.8, 267.3],
[-145.8, 267.3],
[-144.8, 267.3],
[-143.8, 267.3],
[-142.8, 267.3],
[-141.8, 267.3],
[-140.8, 267.3],
[-139.8, 267.3],
[-138.8, 267.3],
[-137.8, 267.3],
[-136.8, 267.3],
[-135.8, 267.3],
[-134.8, 267.3],
[-133.8, 267.3],
[-132.8, 267.3],
[-131.8, 267.3],
[-130.8, 267.3],
[-129.8, 267.3],
[-128.8, 267.3],
[-127.8, 267.3],
[-126.8, 267.3],
[-125.8, 267.3],
[-124.8, 267.3],
[-123.8, 267.3],
[-122.8, 267.3],
[-121.8, 267.3],
[-120.8, 267.3],
[-119.8, 267.3],
[-118.8, 267.3],
[-117.8, 267.3],
[-116.8, 267.3],
[-115.8, 267.3],
[-114.8, 267.3],
[-113.8, 267.3],
[-112.8, 267.3],
[-111.8, 267.3],
[-110.8, 267.3],
[-109.8, 267.3],
[-108.8, 267.3],
[-107.8, 267.3],
[-106.8, 267.3],
[-105.8, 267.3],
[-104.8, 267.3],
[-103.8, 267.3],
[-102.8, 267.3],
[-101.8, 267.3],
[-100.8, 267.3],
[-99.8, 267.3],
[-98.8, 267.3],
[-97.8, 267.3],
[-96.8, 267.3],
[-95.8, 267.3],
[-94.8, 267.3],
[-93.8, 267.3],
[-92.8, 267.3],
[-91.8, 267.3],
[-90.8, 267.3],
[-89.8, 267.3],
[-88.8, 267.3],
[-87.8, 267.3],
[-86.8, 267.3],
[-85.8, 267.3],
[-84.8, 267.3],
[-83.8, 267.3],
[-82.8, 267.3],
[-81.8, 267.3],
[-80.8, 267.3],
[-79.8, 267.3],
[-78.8, 267.3],
[-77.8, 267.3],
[-76.8, 267.3],
[-75.8, 267.3],
[-74.8, 267.3],
[-153.8, 268.3],
[-152.8, 268.3],
[-151.8, 268.3],
[-150.8, 268.3],
[-149.8, 268.3],
[-148.8, 268.3],
[-147.8, 268.3],
[-146.8, 268.3],
[-145.8, 268.3],
[-144.8, 268.3],
[-143.8, 268.3],
[-142.8, 268.3],
[-141.8, 268.3],
[-140.8, 268.3],
[-139.8, 268.3],
[-138.8, 268.3],
[-137.8, 268.3],
[-136.8, 268.3],
[-135.8, 268.3],
[-134.8, 268.3],
[-133.8, 268.3],
[-132.8, 268.3],
[-131.8, 268.3],
[-130.8, 268.3],
[-129.8, 268.3],
[-128.8, 268.3],
[-127.8, 268.3],
[-126.8, 268.3],
[-125.8, 268.3],
[-124.8, 268.3],
[-123.8, 268.3],
[-122.8, 268.3],
[-121.8, 268.3],
[-120.8, 268.3],
[-119.8, 268.3],
[-118.8, 268.3],
[-117.8, 268.3],
[-116.8, 268.3],
[-115.8, 268.3],
[-114.8, 268.3],
[-113.8, 268.3],
[-112.8, 268.3],
[-111.8, 268.3],
[-110.8, 268.3],
[-109.8, 268.3],
[-108.8, 268.3],
[-107.8, 268.3],
[-106.8, 268.3],
[-105.8, 268.3],
[-104.8, 268.3],
[-103.8, 268.3],
[-102.8, 268.3],
[-101.8, 268.3],
[-100.8, 268.3],
[-99.8, 268.3],
[-98.8, 268.3],
[-97.8, 268.3],
[-96.8, 268.3],
[-95.8, 268.3],
[-94.8, 268.3],
[-93.8, 268.3],
[-92.8, 268.3],
[-91.8, 268.3],
[-90.8, 268.3],
[-89.8, 268.3],
[-88.8, 268.3],
[-87.8, 268.3],
[-86.8, 268.3],
[-85.8, 268.3],
[-84.8, 268.3],
[-83.8, 268.3],
[-82.8, 268.3],
[-81.8, 268.3],
[-80.8, 268.3],
[-79.8, 268.3],
[-78.8, 268.3],
[-77.8, 268.3],
[-76.8, 268.3],
[-75.8, 268.3],
[-74.8, 268.3],
[-73.8, 268.3],
[-153.8, 269.3],
[-152.8, 269.3],
[-151.8, 269.3],
[-150.8, 269.3],
[-149.8, 269.3],
[-148.8, 269.3],
[-147.8, 269.3],
[-146.8, 269.3],
[-145.8, 269.3],
[-144.8, 269.3],
[-143.8, 269.3],
[-142.8, 269.3],
[-141.8, 269.3],
[-140.8, 269.3],
[-139.8, 269.3],
[-138.8, 269.3],
[-137.8, 269.3],
[-136.8, 269.3],
[-135.8, 269.3],
[-134.8, 269.3],
[-133.8, 269.3],
[-132.8, 269.3],
[-131.8, 269.3],
[-130.8, 269.3],
[-129.8, 269.3],
[-128.8, 269.3],
[-127.8, 269.3],
[-126.8, 269.3],
[-125.8, 269.3],
[-124.8, 269.3],
[-123.8, 269.3],
[-122.8, 269.3],
[-121.8, 269.3],
[-120.8, 269.3],
[-119.8, 269.3],
[-118.8, 269.3],
[-117.8, 269.3],
[-116.8, 269.3],
[-115.8, 269.3],
[-114.8, 269.3],
[-113.8, 269.3],
[-112.8, 269.3],
[-111.8, 269.3],
[-110.8, 269.3],
[-109.8, 269.3],
[-108.8, 269.3],
[-107.8, 269.3],
[-106.8, 269.3],
[-105.8, 269.3],
[-104.8, 269.3],
[-103.8, 269.3],
[-102.8, 269.3],
[-101.8, 269.3],
[-100.8, 269.3],
[-99.8, 269.3],
[-98.8, 269.3],
[-97.8, 269.3],
[-96.8, 269.3],
[-95.8, 269.3],
[-94.8, 269.3],
[-93.8, 269.3],
[-92.8, 269.3],
[-91.8, 269.3],
[-90.8, 269.3],
[-89.8, 269.3],
[-88.8, 269.3],
[-87.8, 269.3],
[-86.8, 269.3],
[-85.8, 269.3],
[-84.8, 269.3],
[-83.8, 269.3],
[-82.8, 269.3],
[-81.8, 269.3],
[-80.8, 269.3],
[-79.8, 269.3],
[-78.8, 269.3],
[-77.8, 269.3],
[-76.8, 269.3],
[-75.8, 269.3],
[-74.8, 269.3],
[-73.8, 269.3],
[-153.8, 270.3],
[-152.8, 270.3],
[-151.8, 270.3],
[-150.8, 270.3],
[-149.8, 270.3],
[-148.8, 270.3],
[-147.8, 270.3],
[-146.8, 270.3],
[-145.8, 270.3],
[-144.8, 270.3],
[-143.8, 270.3],
[-142.8, 270.3],
[-141.8, 270.3],
[-140.8, 270.3],
[-139.8, 270.3],
[-138.8, 270.3],
[-137.8, 270.3],
[-136.8, 270.3],
[-135.8, 270.3],
[-134.8, 270.3],
[-133.8, 270.3],
[-132.8, 270.3],
[-131.8, 270.3],
[-130.8, 270.3],
[-129.8, 270.3],
[-128.8, 270.3],
[-127.8, 270.3],
[-126.8, 270.3],
[-125.8, 270.3],
[-124.8, 270.3],
[-123.8, 270.3],
[-122.8, 270.3],
[-121.8, 270.3],
[-120.8, 270.3],
[-119.8, 270.3],
[-118.8, 270.3],
[-117.8, 270.3],
[-116.8, 270.3],
[-115.8, 270.3],
[-114.8, 270.3],
[-113.8, 270.3],
[-112.8, 270.3],
[-111.8, 270.3],
[-110.8, 270.3],
[-109.8, 270.3],
[-108.8, 270.3],
[-107.8, 270.3],
[-106.8, 270.3],
[-105.8, 270.3],
[-104.8, 270.3],
[-103.8, 270.3],
[-102.8, 270.3],
[-101.8, 270.3],
[-100.8, 270.3],
[-99.8, 270.3],
[-98.8, 270.3],
[-97.8, 270.3],
[-96.8, 270.3],
[-95.8, 270.3],
[-94.8, 270.3],
[-93.8, 270.3],
[-92.8, 270.3],
[-91.8, 270.3],
[-90.8, 270.3],
[-89.8, 270.3],
[-88.8, 270.3],
[-87.8, 270.3],
[-86.8, 270.3],
[-85.8, 270.3],
[-84.8, 270.3],
[-83.8, 270.3],
[-82.8, 270.3],
[-81.8, 270.3],
[-80.8, 270.3],
[-79.8, 270.3],
[-78.8, 270.3],
[-77.8, 270.3],
[-76.8, 270.3],
[-75.8, 270.3],
[-74.8, 270.3],
[-73.8, 270.3],
[-154.8, 271.3],
[-153.8, 271.3],
[-152.8, 271.3],
[-151.8, 271.3],
[-150.8, 271.3],
[-149.8, 271.3],
[-148.8, 271.3],
[-147.8, 271.3],
[-146.8, 271.3],
[-145.8, 271.3],
[-144.8, 271.3],
[-143.8, 271.3],
[-142.8, 271.3],
[-141.8, 271.3],
[-140.8, 271.3],
[-139.8, 271.3],
[-138.8, 271.3],
[-137.8, 271.3],
[-136.8, 271.3],
[-135.8, 271.3],
[-134.8, 271.3],
[-133.8, 271.3],
[-132.8, 271.3],
[-131.8, 271.3],
[-130.8, 271.3],
[-129.8, 271.3],
[-128.8, 271.3],
[-127.8, 271.3],
[-126.8, 271.3],
[-125.8, 271.3],
[-124.8, 271.3],
[-123.8, 271.3],
[-122.8, 271.3],
[-121.8, 271.3],
[-120.8, 271.3],
[-119.8, 271.3],
[-118.8, 271.3],
[-117.8, 271.3],
[-116.8, 271.3],
[-115.8, 271.3],
[-114.8, 271.3],
[-113.8, 271.3],
[-112.8, 271.3],
[-111.8, 271.3],
[-110.8, 271.3],
[-109.8, 271.3],
[-108.8, 271.3],
[-107.8, 271.3],
[-106.8, 271.3],
[-105.8, 271.3],
[-104.8, 271.3],
[-103.8, 271.3],
[-102.8, 271.3],
[-101.8, 271.3],
[-100.8, 271.3],
[-99.8, 271.3],
[-98.8, 271.3],
[-97.8, 271.3],
[-96.8, 271.3],
[-95.8, 271.3],
[-94.8, 271.3],
[-93.8, 271.3],
[-92.8, 271.3],
[-91.8, 271.3],
[-90.8, 271.3],
[-89.8, 271.3],
[-88.8, 271.3],
[-87.8, 271.3],
[-86.8, 271.3],
[-85.8, 271.3],
[-84.8, 271.3],
[-83.8, 271.3],
[-82.8, 271.3],
[-81.8, 271.3],
[-80.8, 271.3],
[-79.8, 271.3],
[-78.8, 271.3],
[-77.8, 271.3],
[-76.8, 271.3],
[-75.8, 271.3],
[-74.8, 271.3],
[-73.8, 271.3],
[-72.8, 271.3],
[-154.8, 272.3],
[-153.8, 272.3],
[-152.8, 272.3],
[-151.8, 272.3],
[-150.8, 272.3],
[-149.8, 272.3],
[-148.8, 272.3],
[-147.8, 272.3],
[-146.8, 272.3],
[-145.8, 272.3],
[-144.8, 272.3],
[-143.8, 272.3],
[-142.8, 272.3],
[-141.8, 272.3],
[-140.8, 272.3],
[-139.8, 272.3],
[-138.8, 272.3],
[-137.8, 272.3],
[-136.8, 272.3],
[-135.8, 272.3],
[-134.8, 272.3],
[-133.8, 272.3],
[-132.8, 272.3],
[-131.8, 272.3],
[-130.8, 272.3],
[-129.8, 272.3],
[-128.8, 272.3],
[-127.8, 272.3],
[-126.8, 272.3],
[-125.8, 272.3],
[-124.8, 272.3],
[-123.8, 272.3],
[-122.8, 272.3],
[-121.8, 272.3],
[-120.8, 272.3],
[-119.8, 272.3],
[-118.8, 272.3],
[-117.8, 272.3],
[-116.8, 272.3],
[-115.8, 272.3],
[-114.8, 272.3],
[-113.8, 272.3],
[-112.8, 272.3],
[-111.8, 272.3],
[-110.8, 272.3],
[-109.8, 272.3],
[-108.8, 272.3],
[-107.8, 272.3],
[-106.8, 272.3],
[-105.8, 272.3],
[-104.8, 272.3],
[-103.8, 272.3],
[-102.8, 272.3],
[-101.8, 272.3],
[-100.8, 272.3],
[-99.8, 272.3],
[-98.8, 272.3],
[-97.8, 272.3],
[-96.8, 272.3],
[-95.8, 272.3],
[-94.8, 272.3],
[-93.8, 272.3],
[-92.8, 272.3],
[-91.8, 272.3],
[-90.8, 272.3],
[-89.8, 272.3],
[-88.8, 272.3],
[-87.8, 272.3],
[-86.8, 272.3],
[-85.8, 272.3],
[-84.8, 272.3],
[-83.8, 272.3],
[-82.8, 272.3],
[-81.8, 272.3],
[-80.8, 272.3],
[-79.8, 272.3],
[-78.8, 272.3],
[-77.8, 272.3],
[-76.8, 272.3],
[-75.8, 272.3],
[-74.8, 272.3],
[-73.8, 272.3],
[-72.8, 272.3],
[-154.8, 273.3],
[-153.8, 273.3],
[-152.8, 273.3],
[-151.8, 273.3],
[-150.8, 273.3],
[-149.8, 273.3],
[-148.8, 273.3],
[-147.8, 273.3],
[-146.8, 273.3],
[-145.8, 273.3],
[-144.8, 273.3],
[-143.8, 273.3],
[-142.8, 273.3],
[-141.8, 273.3],
[-140.8, 273.3],
[-139.8, 273.3],
[-138.8, 273.3],
[-137.8, 273.3],
[-136.8, 273.3],
[-135.8, 273.3],
[-134.8, 273.3],
[-133.8, 273.3],
[-132.8, 273.3],
[-131.8, 273.3],
[-130.8, 273.3],
[-129.8, 273.3],
[-128.8, 273.3],
[-127.8, 273.3],
[-126.8, 273.3],
[-125.8, 273.3],
[-124.8, 273.3],
[-123.8, 273.3],
[-122.8, 273.3],
[-121.8, 273.3],
[-120.8, 273.3],
[-119.8, 273.3],
[-118.8, 273.3],
[-117.8, 273.3],
[-116.8, 273.3],
[-115.8, 273.3],
[-114.8, 273.3],
[-113.8, 273.3],
[-112.8, 273.3],
[-111.8, 273.3],
[-110.8, 273.3],
[-109.8, 273.3],
[-108.8, 273.3],
[-107.8, 273.3],
[-106.8, 273.3],
[-105.8, 273.3],
[-104.8, 273.3],
[-103.8, 273.3],
[-102.8, 273.3],
[-101.8, 273.3],
[-100.8, 273.3],
[-99.8, 273.3],
[-98.8, 273.3],
[-97.8, 273.3],
[-96.8, 273.3],
[-95.8, 273.3],
[-94.8, 273.3],
[-93.8, 273.3],
[-92.8, 273.3],
[-91.8, 273.3],
[-90.8, 273.3],
[-89.8, 273.3],
[-88.8, 273.3],
[-87.8, 273.3],
[-86.8, 273.3],
[-85.8, 273.3],
[-84.8, 273.3],
[-83.8, 273.3],
[-82.8, 273.3],
[-81.8, 273.3],
[-80.8, 273.3],
[-79.8, 273.3],
[-78.8, 273.3],
[-77.8, 273.3],
[-76.8, 273.3],
[-75.8, 273.3],
[-74.8, 273.3],
[-73.8, 273.3],
[-72.8, 273.3],
[-154.8, 274.3],
[-153.8, 274.3],
[-152.8, 274.3],
[-151.8, 274.3],
[-150.8, 274.3],
[-149.8, 274.3],
[-148.8, 274.3],
[-147.8, 274.3],
[-146.8, 274.3],
[-145.8, 274.3],
[-144.8, 274.3],
[-143.8, 274.3],
[-142.8, 274.3],
[-141.8, 274.3],
[-140.8, 274.3],
[-139.8, 274.3],
[-138.8, 274.3],
[-137.8, 274.3],
[-136.8, 274.3],
[-135.8, 274.3],
[-134.8, 274.3],
[-133.8, 274.3],
[-132.8, 274.3],
[-131.8, 274.3],
[-130.8, 274.3],
[-129.8, 274.3],
[-128.8, 274.3],
[-127.8, 274.3],
[-126.8, 274.3],
[-125.8, 274.3],
[-124.8, 274.3],
[-123.8, 274.3],
[-122.8, 274.3],
[-121.8, 274.3],
[-120.8, 274.3],
[-119.8, 274.3],
[-118.8, 274.3],
[-117.8, 274.3],
[-116.8, 274.3],
[-115.8, 274.3],
[-114.8, 274.3],
[-113.8, 274.3],
[-112.8, 274.3],
[-111.8, 274.3],
[-110.8, 274.3],
[-109.8, 274.3],
[-108.8, 274.3],
[-107.8, 274.3],
[-106.8, 274.3],
[-105.8, 274.3],
[-104.8, 274.3],
[-103.8, 274.3],
[-102.8, 274.3],
[-101.8, 274.3],
[-100.8, 274.3],
[-99.8, 274.3],
[-98.8, 274.3],
[-97.8, 274.3],
[-96.8, 274.3],
[-95.8, 274.3],
[-94.8, 274.3],
[-93.8, 274.3],
[-92.8, 274.3],
[-91.8, 274.3],
[-90.8, 274.3],
[-89.8, 274.3],
[-88.8, 274.3],
[-87.8, 274.3],
[-86.8, 274.3],
[-85.8, 274.3],
[-84.8, 274.3],
[-83.8, 274.3],
[-82.8, 274.3],
[-81.8, 274.3],
[-80.8, 274.3],
[-79.8, 274.3],
[-78.8, 274.3],
[-77.8, 274.3],
[-76.8, 274.3],
[-75.8, 274.3],
[-74.8, 274.3],
[-73.8, 274.3],
[-72.8, 274.3],
[-155.8, 275.3],
[-154.8, 275.3],
[-153.8, 275.3],
[-152.8, 275.3],
[-151.8, 275.3],
[-150.8, 275.3],
[-149.8, 275.3],
[-148.8, 275.3],
[-147.8, 275.3],
[-146.8, 275.3],
[-145.8, 275.3],
[-144.8, 275.3],
[-143.8, 275.3],
[-142.8, 275.3],
[-141.8, 275.3],
[-140.8, 275.3],
[-139.8, 275.3],
[-138.8, 275.3],
[-137.8, 275.3],
[-136.8, 275.3],
[-135.8, 275.3],
[-134.8, 275.3],
[-133.8, 275.3],
[-132.8, 275.3],
[-131.8, 275.3],
[-130.8, 275.3],
[-129.8, 275.3],
[-128.8, 275.3],
[-127.8, 275.3],
[-126.8, 275.3],
[-125.8, 275.3],
[-124.8, 275.3],
[-123.8, 275.3],
[-122.8, 275.3],
[-121.8, 275.3],
[-120.8, 275.3],
[-119.8, 275.3],
[-118.8, 275.3],
[-117.8, 275.3],
[-116.8, 275.3],
[-115.8, 275.3],
[-114.8, 275.3],
[-113.8, 275.3],
[-112.8, 275.3],
[-111.8, 275.3],
[-110.8, 275.3],
[-109.8, 275.3],
[-108.8, 275.3],
[-107.8, 275.3],
[-106.8, 275.3],
[-105.8, 275.3],
[-104.8, 275.3],
[-103.8, 275.3],
[-102.8, 275.3],
[-101.8, 275.3],
[-100.8, 275.3],
[-99.8, 275.3],
[-98.8, 275.3],
[-97.8, 275.3],
[-96.8, 275.3],
[-95.8, 275.3],
[-94.8, 275.3],
[-93.8, 275.3],
[-92.8, 275.3],
[-91.8, 275.3],
[-90.8, 275.3],
[-89.8, 275.3],
[-88.8, 275.3],
[-87.8, 275.3],
[-86.8, 275.3],
[-85.8, 275.3],
[-84.8, 275.3],
[-83.8, 275.3],
[-82.8, 275.3],
[-81.8, 275.3],
[-80.8, 275.3],
[-79.8, 275.3],
[-78.8, 275.3],
[-77.8, 275.3],
[-76.8, 275.3],
[-75.8, 275.3],
[-74.8, 275.3],
[-73.8, 275.3],
[-72.8, 275.3],
[-71.8, 275.3],
[-155.8, 276.3],
[-154.8, 276.3],
[-153.8, 276.3],
[-152.8, 276.3],
[-151.8, 276.3],
[-150.8, 276.3],
[-149.8, 276.3],
[-148.8, 276.3],
[-147.8, 276.3],
[-146.8, 276.3],
[-145.8, 276.3],
[-144.8, 276.3],
[-143.8, 276.3],
[-142.8, 276.3],
[-141.8, 276.3],
[-140.8, 276.3],
[-139.8, 276.3],
[-138.8, 276.3],
[-137.8, 276.3],
[-136.8, 276.3],
[-135.8, 276.3],
[-134.8, 276.3],
[-133.8, 276.3],
[-132.8, 276.3],
[-131.8, 276.3],
[-130.8, 276.3],
[-129.8, 276.3],
[-128.8, 276.3],
[-127.8, 276.3],
[-126.8, 276.3],
[-125.8, 276.3],
[-124.8, 276.3],
[-123.8, 276.3],
[-122.8, 276.3],
[-121.8, 276.3],
[-120.8, 276.3],
[-119.8, 276.3],
[-118.8, 276.3],
[-117.8, 276.3],
[-116.8, 276.3],
[-115.8, 276.3],
[-114.8, 276.3],
[-113.8, 276.3],
[-112.8, 276.3],
[-111.8, 276.3],
[-110.8, 276.3],
[-109.8, 276.3],
[-108.8, 276.3],
[-107.8, 276.3],
[-106.8, 276.3],
[-105.8, 276.3],
[-104.8, 276.3],
[-103.8, 276.3],
[-102.8, 276.3],
[-101.8, 276.3],
[-100.8, 276.3],
[-99.8, 276.3],
[-98.8, 276.3],
[-97.8, 276.3],
[-96.8, 276.3],
[-95.8, 276.3],
[-94.8, 276.3],
[-93.8, 276.3],
[-92.8, 276.3],
[-91.8, 276.3],
[-90.8, 276.3],
[-89.8, 276.3],
[-88.8, 276.3],
[-87.8, 276.3],
[-86.8, 276.3],
[-85.8, 276.3],
[-84.8, 276.3],
[-83.8, 276.3],
[-82.8, 276.3],
[-81.8, 276.3],
[-80.8, 276.3],
[-79.8, 276.3],
[-78.8, 276.3],
[-77.8, 276.3],
[-76.8, 276.3],
[-75.8, 276.3],
[-74.8, 276.3],
[-73.8, 276.3],
[-72.8, 276.3],
[-71.8, 276.3],
[-155.8, 277.3],
[-154.8, 277.3],
[-153.8, 277.3],
[-152.8, 277.3],
[-151.8, 277.3],
[-150.8, 277.3],
[-149.8, 277.3],
[-148.8, 277.3],
[-147.8, 277.3],
[-146.8, 277.3],
[-145.8, 277.3],
[-144.8, 277.3],
[-143.8, 277.3],
[-142.8, 277.3],
[-141.8, 277.3],
[-140.8, 277.3],
[-139.8, 277.3],
[-138.8, 277.3],
[-137.8, 277.3],
[-136.8, 277.3],
[-135.8, 277.3],
[-134.8, 277.3],
[-133.8, 277.3],
[-132.8, 277.3],
[-131.8, 277.3],
[-130.8, 277.3],
[-129.8, 277.3],
[-128.8, 277.3],
[-127.8, 277.3],
[-126.8, 277.3],
[-125.8, 277.3],
[-124.8, 277.3],
[-123.8, 277.3],
[-122.8, 277.3],
[-121.8, 277.3],
[-120.8, 277.3],
[-119.8, 277.3],
[-118.8, 277.3],
[-117.8, 277.3],
[-116.8, 277.3],
[-115.8, 277.3],
[-114.8, 277.3],
[-113.8, 277.3],
[-112.8, 277.3],
[-111.8, 277.3],
[-110.8, 277.3],
[-109.8, 277.3],
[-108.8, 277.3],
[-107.8, 277.3],
[-106.8, 277.3],
[-105.8, 277.3],
[-104.8, 277.3],
[-103.8, 277.3],
[-102.8, 277.3],
[-101.8, 277.3],
[-100.8, 277.3],
[-99.8, 277.3],
[-98.8, 277.3],
[-97.8, 277.3],
[-96.8, 277.3],
[-95.8, 277.3],
[-94.8, 277.3],
[-93.8, 277.3],
[-92.8, 277.3],
[-91.8, 277.3],
[-90.8, 277.3],
[-89.8, 277.3],
[-88.8, 277.3],
[-87.8, 277.3],
[-86.8, 277.3],
[-85.8, 277.3],
[-84.8, 277.3],
[-83.8, 277.3],
[-82.8, 277.3],
[-81.8, 277.3],
[-80.8, 277.3],
[-79.8, 277.3],
[-78.8, 277.3],
[-77.8, 277.3],
[-76.8, 277.3],
[-75.8, 277.3],
[-74.8, 277.3],
[-73.8, 277.3],
[-72.8, 277.3],
[-71.8, 277.3],
[-155.8, 278.3],
[-154.8, 278.3],
[-153.8, 278.3],
[-152.8, 278.3],
[-151.8, 278.3],
[-150.8, 278.3],
[-149.8, 278.3],
[-148.8, 278.3],
[-147.8, 278.3],
[-146.8, 278.3],
[-145.8, 278.3],
[-144.8, 278.3],
[-143.8, 278.3],
[-142.8, 278.3],
[-141.8, 278.3],
[-140.8, 278.3],
[-139.8, 278.3],
[-138.8, 278.3],
[-137.8, 278.3],
[-136.8, 278.3],
[-135.8, 278.3],
[-134.8, 278.3],
[-133.8, 278.3],
[-132.8, 278.3],
[-131.8, 278.3],
[-130.8, 278.3],
[-129.8, 278.3],
[-128.8, 278.3],
[-127.8, 278.3],
[-126.8, 278.3],
[-125.8, 278.3],
[-124.8, 278.3],
[-123.8, 278.3],
[-122.8, 278.3],
[-121.8, 278.3],
[-120.8, 278.3],
[-119.8, 278.3],
[-118.8, 278.3],
[-117.8, 278.3],
[-116.8, 278.3],
[-115.8, 278.3],
[-114.8, 278.3],
[-113.8, 278.3],
[-112.8, 278.3],
[-111.8, 278.3],
[-110.8, 278.3],
[-109.8, 278.3],
[-108.8, 278.3],
[-107.8, 278.3],
[-106.8, 278.3],
[-105.8, 278.3],
[-104.8, 278.3],
[-103.8, 278.3],
[-102.8, 278.3],
[-101.8, 278.3],
[-100.8, 278.3],
[-99.8, 278.3],
[-98.8, 278.3],
[-97.8, 278.3],
[-96.8, 278.3],
[-95.8, 278.3],
[-94.8, 278.3],
[-93.8, 278.3],
[-92.8, 278.3],
[-91.8, 278.3],
[-90.8, 278.3],
[-89.8, 278.3],
[-88.8, 278.3],
[-87.8, 278.3],
[-86.8, 278.3],
[-85.8, 278.3],
[-84.8, 278.3],
[-83.8, 278.3],
[-82.8, 278.3],
[-81.8, 278.3],
[-80.8, 278.3],
[-79.8, 278.3],
[-78.8, 278.3],
[-77.8, 278.3],
[-76.8, 278.3],
[-75.8, 278.3],
[-74.8, 278.3],
[-73.8, 278.3],
[-72.8, 278.3],
[-71.8, 278.3],
[-156.8, 279.3],
[-155.8, 279.3],
[-154.8, 279.3],
[-153.8, 279.3],
[-152.8, 279.3],
[-151.8, 279.3],
[-150.8, 279.3],
[-149.8, 279.3],
[-148.8, 279.3],
[-147.8, 279.3],
[-146.8, 279.3],
[-145.8, 279.3],
[-144.8, 279.3],
[-143.8, 279.3],
[-142.8, 279.3],
[-141.8, 279.3],
[-140.8, 279.3],
[-139.8, 279.3],
[-138.8, 279.3],
[-137.8, 279.3],
[-136.8, 279.3],
[-135.8, 279.3],
[-134.8, 279.3],
[-133.8, 279.3],
[-132.8, 279.3],
[-131.8, 279.3],
[-130.8, 279.3],
[-129.8, 279.3],
[-128.8, 279.3],
[-127.8, 279.3],
[-126.8, 279.3],
[-125.8, 279.3],
[-124.8, 279.3],
[-123.8, 279.3],
[-122.8, 279.3],
[-121.8, 279.3],
[-120.8, 279.3],
[-119.8, 279.3],
[-118.8, 279.3],
[-117.8, 279.3],
[-116.8, 279.3],
[-115.8, 279.3],
[-114.8, 279.3],
[-113.8, 279.3],
[-112.8, 279.3],
[-111.8, 279.3],
[-110.8, 279.3],
[-109.8, 279.3],
[-108.8, 279.3],
[-107.8, 279.3],
[-106.8, 279.3],
[-105.8, 279.3],
[-104.8, 279.3],
[-103.8, 279.3],
[-102.8, 279.3],
[-101.8, 279.3],
[-100.8, 279.3],
[-99.8, 279.3],
[-98.8, 279.3],
[-97.8, 279.3],
[-96.8, 279.3],
[-95.8, 279.3],
[-94.8, 279.3],
[-93.8, 279.3],
[-92.8, 279.3],
[-91.8, 279.3],
[-90.8, 279.3],
[-89.8, 279.3],
[-88.8, 279.3],
[-87.8, 279.3],
[-86.8, 279.3],
[-85.8, 279.3],
[-84.8, 279.3],
[-83.8, 279.3],
[-82.8, 279.3],
[-81.8, 279.3],
[-80.8, 279.3],
[-79.8, 279.3],
[-78.8, 279.3],
[-77.8, 279.3],
[-76.8, 279.3],
[-75.8, 279.3],
[-74.8, 279.3],
[-73.8, 279.3],
[-72.8, 279.3],
[-71.8, 279.3],
[-70.8, 279.3],
[-156.8, 280.3],
[-155.8, 280.3],
[-154.8, 280.3],
[-153.8, 280.3],
[-152.8, 280.3],
[-151.8, 280.3],
[-150.8, 280.3],
[-149.8, 280.3],
[-148.8, 280.3],
[-147.8, 280.3],
[-146.8, 280.3],
[-145.8, 280.3],
[-144.8, 280.3],
[-143.8, 280.3],
[-142.8, 280.3],
[-141.8, 280.3],
[-140.8, 280.3],
[-139.8, 280.3],
[-138.8, 280.3],
[-137.8, 280.3],
[-136.8, 280.3],
[-135.8, 280.3],
[-134.8, 280.3],
[-133.8, 280.3],
[-132.8, 280.3],
[-131.8, 280.3],
[-130.8, 280.3],
[-129.8, 280.3],
[-128.8, 280.3],
[-127.8, 280.3],
[-126.8, 280.3],
[-125.8, 280.3],
[-124.8, 280.3],
[-123.8, 280.3],
[-122.8, 280.3],
[-121.8, 280.3],
[-120.8, 280.3],
[-119.8, 280.3],
[-118.8, 280.3],
[-117.8, 280.3],
[-116.8, 280.3],
[-115.8, 280.3],
[-114.8, 280.3],
[-113.8, 280.3],
[-112.8, 280.3],
[-111.8, 280.3],
[-110.8, 280.3],
[-109.8, 280.3],
[-108.8, 280.3],
[-107.8, 280.3],
[-106.8, 280.3],
[-105.8, 280.3],
[-104.8, 280.3],
[-103.8, 280.3],
[-102.8, 280.3],
[-101.8, 280.3],
[-100.8, 280.3],
[-99.8, 280.3],
[-98.8, 280.3],
[-97.8, 280.3],
[-96.8, 280.3],
[-95.8, 280.3],
[-94.8, 280.3],
[-93.8, 280.3],
[-92.8, 280.3],
[-91.8, 280.3],
[-90.8, 280.3],
[-89.8, 280.3],
[-88.8, 280.3],
[-87.8, 280.3],
[-86.8, 280.3],
[-85.8, 280.3],
[-84.8, 280.3],
[-83.8, 280.3],
[-82.8, 280.3],
[-81.8, 280.3],
[-80.8, 280.3],
[-79.8, 280.3],
[-78.8, 280.3],
[-77.8, 280.3],
[-76.8, 280.3],
[-75.8, 280.3],
[-74.8, 280.3],
[-73.8, 280.3],
[-72.8, 280.3],
[-71.8, 280.3],
[-70.8, 280.3],
[-156.8, 281.3],
[-155.8, 281.3],
[-154.8, 281.3],
[-153.8, 281.3],
[-152.8, 281.3],
[-151.8, 281.3],
[-150.8, 281.3],
[-149.8, 281.3],
[-148.8, 281.3],
[-147.8, 281.3],
[-146.8, 281.3],
[-145.8, 281.3],
[-144.8, 281.3],
[-143.8, 281.3],
[-142.8, 281.3],
[-141.8, 281.3],
[-140.8, 281.3],
[-139.8, 281.3],
[-138.8, 281.3],
[-137.8, 281.3],
[-136.8, 281.3],
[-135.8, 281.3],
[-134.8, 281.3],
[-133.8, 281.3],
[-132.8, 281.3],
[-131.8, 281.3],
[-130.8, 281.3],
[-129.8, 281.3],
[-128.8, 281.3],
[-127.8, 281.3],
[-126.8, 281.3],
[-125.8, 281.3],
[-124.8, 281.3],
[-123.8, 281.3],
[-122.8, 281.3],
[-121.8, 281.3],
[-120.8, 281.3],
[-119.8, 281.3],
[-118.8, 281.3],
[-117.8, 281.3],
[-116.8, 281.3],
[-115.8, 281.3],
[-114.8, 281.3],
[-113.8, 281.3],
[-112.8, 281.3],
[-111.8, 281.3],
[-110.8, 281.3],
[-109.8, 281.3],
[-108.8, 281.3],
[-107.8, 281.3],
[-106.8, 281.3],
[-105.8, 281.3],
[-104.8, 281.3],
[-103.8, 281.3],
[-102.8, 281.3],
[-101.8, 281.3],
[-100.8, 281.3],
[-99.8, 281.3],
[-98.8, 281.3],
[-97.8, 281.3],
[-96.8, 281.3],
[-95.8, 281.3],
[-94.8, 281.3],
[-93.8, 281.3],
[-92.8, 281.3],
[-91.8, 281.3],
[-90.8, 281.3],
[-89.8, 281.3],
[-88.8, 281.3],
[-87.8, 281.3],
[-86.8, 281.3],
[-85.8, 281.3],
[-84.8, 281.3],
[-83.8, 281.3],
[-82.8, 281.3],
[-81.8, 281.3],
[-80.8, 281.3],
[-79.8, 281.3],
[-78.8, 281.3],
[-77.8, 281.3],
[-76.8, 281.3],
[-75.8, 281.3],
[-74.8, 281.3],
[-73.8, 281.3],
[-72.8, 281.3],
[-71.8, 281.3],
[-70.8, 281.3],
[-156.8, 282.3],
[-155.8, 282.3],
[-154.8, 282.3],
[-153.8, 282.3],
[-152.8, 282.3],
[-151.8, 282.3],
[-150.8, 282.3],
[-149.8, 282.3],
[-148.8, 282.3],
[-147.8, 282.3],
[-146.8, 282.3],
[-145.8, 282.3],
[-144.8, 282.3],
[-143.8, 282.3],
[-142.8, 282.3],
[-141.8, 282.3],
[-140.8, 282.3],
[-139.8, 282.3],
[-138.8, 282.3],
[-137.8, 282.3],
[-136.8, 282.3],
[-135.8, 282.3],
[-134.8, 282.3],
[-133.8, 282.3],
[-132.8, 282.3],
[-131.8, 282.3],
[-130.8, 282.3],
[-129.8, 282.3],
[-128.8, 282.3],
[-127.8, 282.3],
[-126.8, 282.3],
[-125.8, 282.3],
[-124.8, 282.3],
[-123.8, 282.3],
[-122.8, 282.3],
[-121.8, 282.3],
[-120.8, 282.3],
[-119.8, 282.3],
[-118.8, 282.3],
[-117.8, 282.3],
[-116.8, 282.3],
[-115.8, 282.3],
[-114.8, 282.3],
[-113.8, 282.3],
[-112.8, 282.3],
[-111.8, 282.3],
[-110.8, 282.3],
[-109.8, 282.3],
[-108.8, 282.3],
[-107.8, 282.3],
[-106.8, 282.3],
[-105.8, 282.3],
[-104.8, 282.3],
[-103.8, 282.3],
[-102.8, 282.3],
[-101.8, 282.3],
[-100.8, 282.3],
[-99.8, 282.3],
[-98.8, 282.3],
[-97.8, 282.3],
[-96.8, 282.3],
[-95.8, 282.3],
[-94.8, 282.3],
[-93.8, 282.3],
[-92.8, 282.3],
[-91.8, 282.3],
[-90.8, 282.3],
[-89.8, 282.3],
[-88.8, 282.3],
[-87.8, 282.3],
[-86.8, 282.3],
[-85.8, 282.3],
[-84.8, 282.3],
[-83.8, 282.3],
[-82.8, 282.3],
[-81.8, 282.3],
[-80.8, 282.3],
[-79.8, 282.3],
[-78.8, 282.3],
[-77.8, 282.3],
[-76.8, 282.3],
[-75.8, 282.3],
[-74.8, 282.3],
[-73.8, 282.3],
[-72.8, 282.3],
[-71.8, 282.3],
[-70.8, 282.3],
[-157.8, 283.3],
[-156.8, 283.3],
[-155.8, 283.3],
[-154.8, 283.3],
[-153.8, 283.3],
[-152.8, 283.3],
[-151.8, 283.3],
[-150.8, 283.3],
[-149.8, 283.3],
[-148.8, 283.3],
[-147.8, 283.3],
[-146.8, 283.3],
[-145.8, 283.3],
[-144.8, 283.3],
[-143.8, 283.3],
[-142.8, 283.3],
[-141.8, 283.3],
[-140.8, 283.3],
[-139.8, 283.3],
[-138.8, 283.3],
[-137.8, 283.3],
[-136.8, 283.3],
[-135.8, 283.3],
[-134.8, 283.3],
[-133.8, 283.3],
[-132.8, 283.3],
[-131.8, 283.3],
[-130.8, 283.3],
[-129.8, 283.3],
[-128.8, 283.3],
[-127.8, 283.3],
[-126.8, 283.3],
[-125.8, 283.3],
[-124.8, 283.3],
[-123.8, 283.3],
[-122.8, 283.3],
[-121.8, 283.3],
[-120.8, 283.3],
[-119.8, 283.3],
[-118.8, 283.3],
[-117.8, 283.3],
[-116.8, 283.3],
[-115.8, 283.3],
[-114.8, 283.3],
[-113.8, 283.3],
[-112.8, 283.3],
[-111.8, 283.3],
[-110.8, 283.3],
[-109.8, 283.3],
[-108.8, 283.3],
[-107.8, 283.3],
[-106.8, 283.3],
[-105.8, 283.3],
[-104.8, 283.3],
[-103.8, 283.3],
[-102.8, 283.3],
[-101.8, 283.3],
[-100.8, 283.3],
[-99.8, 283.3],
[-98.8, 283.3],
[-97.8, 283.3],
[-96.8, 283.3],
[-95.8, 283.3],
[-94.8, 283.3],
[-93.8, 283.3],
[-92.8, 283.3],
[-91.8, 283.3],
[-90.8, 283.3],
[-89.8, 283.3],
[-88.8, 283.3],
[-87.8, 283.3],
[-86.8, 283.3],
[-85.8, 283.3],
[-84.8, 283.3],
[-83.8, 283.3],
[-82.8, 283.3],
[-81.8, 283.3],
[-80.8, 283.3],
[-79.8, 283.3],
[-78.8, 283.3],
[-77.8, 283.3],
[-76.8, 283.3],
[-75.8, 283.3],
[-74.8, 283.3],
[-73.8, 283.3],
[-72.8, 283.3],
[-71.8, 283.3],
[-70.8, 283.3],
[-69.8, 283.3],
[-157.8, 284.3],
[-156.8, 284.3],
[-155.8, 284.3],
[-154.8, 284.3],
[-153.8, 284.3],
[-152.8, 284.3],
[-151.8, 284.3],
[-150.8, 284.3],
[-149.8, 284.3],
[-148.8, 284.3],
[-147.8, 284.3],
[-146.8, 284.3],
[-145.8, 284.3],
[-144.8, 284.3],
[-143.8, 284.3],
[-142.8, 284.3],
[-141.8, 284.3],
[-140.8, 284.3],
[-139.8, 284.3],
[-138.8, 284.3],
[-137.8, 284.3],
[-136.8, 284.3],
[-135.8, 284.3],
[-134.8, 284.3],
[-133.8, 284.3],
[-132.8, 284.3],
[-131.8, 284.3],
[-130.8, 284.3],
[-129.8, 284.3],
[-128.8, 284.3],
[-127.8, 284.3],
[-126.8, 284.3],
[-125.8, 284.3],
[-124.8, 284.3],
[-123.8, 284.3],
[-122.8, 284.3],
[-121.8, 284.3],
[-120.8, 284.3],
[-119.8, 284.3],
[-118.8, 284.3],
[-117.8, 284.3],
[-116.8, 284.3],
[-115.8, 284.3],
[-114.8, 284.3],
[-113.8, 284.3],
[-112.8, 284.3],
[-111.8, 284.3],
[-110.8, 284.3],
[-109.8, 284.3],
[-108.8, 284.3],
[-107.8, 284.3],
[-106.8, 284.3],
[-105.8, 284.3],
[-104.8, 284.3],
[-103.8, 284.3],
[-102.8, 284.3],
[-101.8, 284.3],
[-100.8, 284.3],
[-99.8, 284.3],
[-98.8, 284.3],
[-97.8, 284.3],
[-96.8, 284.3],
[-95.8, 284.3],
[-94.8, 284.3],
[-93.8, 284.3],
[-92.8, 284.3],
[-91.8, 284.3],
[-90.8, 284.3],
[-89.8, 284.3],
[-88.8, 284.3],
[-87.8, 284.3],
[-86.8, 284.3],
[-85.8, 284.3],
[-84.8, 284.3],
[-83.8, 284.3],
[-82.8, 284.3],
[-81.8, 284.3],
[-80.8, 284.3],
[-79.8, 284.3],
[-78.8, 284.3],
[-77.8, 284.3],
[-76.8, 284.3],
[-75.8, 284.3],
[-74.8, 284.3],
[-73.8, 284.3],
[-72.8, 284.3],
[-71.8, 284.3],
[-70.8, 284.3],
[-69.8, 284.3],
[-157.8, 285.3],
[-156.8, 285.3],
[-155.8, 285.3],
[-154.8, 285.3],
[-153.8, 285.3],
[-152.8, 285.3],
[-151.8, 285.3],
[-150.8, 285.3],
[-149.8, 285.3],
[-148.8, 285.3],
[-147.8, 285.3],
[-146.8, 285.3],
[-145.8, 285.3],
[-144.8, 285.3],
[-143.8, 285.3],
[-142.8, 285.3],
[-141.8, 285.3],
[-140.8, 285.3],
[-139.8, 285.3],
[-138.8, 285.3],
[-137.8, 285.3],
[-136.8, 285.3],
[-135.8, 285.3],
[-134.8, 285.3],
[-133.8, 285.3],
[-132.8, 285.3],
[-131.8, 285.3],
[-130.8, 285.3],
[-129.8, 285.3],
[-128.8, 285.3],
[-127.8, 285.3],
[-126.8, 285.3],
[-125.8, 285.3],
[-124.8, 285.3],
[-123.8, 285.3],
[-122.8, 285.3],
[-121.8, 285.3],
[-120.8, 285.3],
[-119.8, 285.3],
[-118.8, 285.3],
[-117.8, 285.3],
[-116.8, 285.3],
[-115.8, 285.3],
[-114.8, 285.3],
[-113.8, 285.3],
[-112.8, 285.3],
[-111.8, 285.3],
[-110.8, 285.3],
[-109.8, 285.3],
[-108.8, 285.3],
[-107.8, 285.3],
[-106.8, 285.3],
[-105.8, 285.3],
[-104.8, 285.3],
[-103.8, 285.3],
[-102.8, 285.3],
[-101.8, 285.3],
[-100.8, 285.3],
[-99.8, 285.3],
[-98.8, 285.3],
[-97.8, 285.3],
[-96.8, 285.3],
[-95.8, 285.3],
[-94.8, 285.3],
[-93.8, 285.3],
[-92.8, 285.3],
[-91.8, 285.3],
[-90.8, 285.3],
[-89.8, 285.3],
[-88.8, 285.3],
[-87.8, 285.3],
[-86.8, 285.3],
[-85.8, 285.3],
[-84.8, 285.3],
[-83.8, 285.3],
[-82.8, 285.3],
[-81.8, 285.3],
[-80.8, 285.3],
[-79.8, 285.3],
[-78.8, 285.3],
[-77.8, 285.3],
[-76.8, 285.3],
[-75.8, 285.3],
[-74.8, 285.3],
[-73.8, 285.3],
[-72.8, 285.3],
[-71.8, 285.3],
[-70.8, 285.3],
[-69.8, 285.3],
[-157.8, 286.3],
[-156.8, 286.3],
[-155.8, 286.3],
[-154.8, 286.3],
[-153.8, 286.3],
[-152.8, 286.3],
[-151.8, 286.3],
[-150.8, 286.3],
[-149.8, 286.3],
[-148.8, 286.3],
[-147.8, 286.3],
[-146.8, 286.3],
[-145.8, 286.3],
[-144.8, 286.3],
[-143.8, 286.3],
[-142.8, 286.3],
[-141.8, 286.3],
[-140.8, 286.3],
[-139.8, 286.3],
[-138.8, 286.3],
[-137.8, 286.3],
[-136.8, 286.3],
[-135.8, 286.3],
[-134.8, 286.3],
[-133.8, 286.3],
[-132.8, 286.3],
[-131.8, 286.3],
[-130.8, 286.3],
[-129.8, 286.3],
[-128.8, 286.3],
[-127.8, 286.3],
[-126.8, 286.3],
[-125.8, 286.3],
[-124.8, 286.3],
[-123.8, 286.3],
[-122.8, 286.3],
[-121.8, 286.3],
[-120.8, 286.3],
[-119.8, 286.3],
[-118.8, 286.3],
[-117.8, 286.3],
[-116.8, 286.3],
[-115.8, 286.3],
[-114.8, 286.3],
[-113.8, 286.3],
[-112.8, 286.3],
[-111.8, 286.3],
[-110.8, 286.3],
[-109.8, 286.3],
[-108.8, 286.3],
[-107.8, 286.3],
[-106.8, 286.3],
[-105.8, 286.3],
[-104.8, 286.3],
[-103.8, 286.3],
[-102.8, 286.3],
[-101.8, 286.3],
[-100.8, 286.3],
[-99.8, 286.3],
[-98.8, 286.3],
[-97.8, 286.3],
[-96.8, 286.3],
[-95.8, 286.3],
[-94.8, 286.3],
[-93.8, 286.3],
[-92.8, 286.3],
[-91.8, 286.3],
[-90.8, 286.3],
[-89.8, 286.3],
[-88.8, 286.3],
[-87.8, 286.3],
[-86.8, 286.3],
[-85.8, 286.3],
[-84.8, 286.3],
[-83.8, 286.3],
[-82.8, 286.3],
[-81.8, 286.3],
[-80.8, 286.3],
[-79.8, 286.3],
[-78.8, 286.3],
[-77.8, 286.3],
[-76.8, 286.3],
[-75.8, 286.3],
[-74.8, 286.3],
[-73.8, 286.3],
[-72.8, 286.3],
[-71.8, 286.3],
[-70.8, 286.3],
[-69.8, 286.3],
[-158.8, 287.3],
[-157.8, 287.3],
[-156.8, 287.3],
[-155.8, 287.3],
[-154.8, 287.3],
[-153.8, 287.3],
[-152.8, 287.3],
[-151.8, 287.3],
[-150.8, 287.3],
[-149.8, 287.3],
[-148.8, 287.3],
[-147.8, 287.3],
[-146.8, 287.3],
[-145.8, 287.3],
[-144.8, 287.3],
[-143.8, 287.3],
[-142.8, 287.3],
[-141.8, 287.3],
[-140.8, 287.3],
[-139.8, 287.3],
[-138.8, 287.3],
[-137.8, 287.3],
[-136.8, 287.3],
[-135.8, 287.3],
[-134.8, 287.3],
[-133.8, 287.3],
[-132.8, 287.3],
[-131.8, 287.3],
[-130.8, 287.3],
[-129.8, 287.3],
[-128.8, 287.3],
[-127.8, 287.3],
[-126.8, 287.3],
[-125.8, 287.3],
[-124.8, 287.3],
[-123.8, 287.3],
[-122.8, 287.3],
[-121.8, 287.3],
[-120.8, 287.3],
[-119.8, 287.3],
[-118.8, 287.3],
[-117.8, 287.3],
[-116.8, 287.3],
[-115.8, 287.3],
[-114.8, 287.3],
[-113.8, 287.3],
[-112.8, 287.3],
[-111.8, 287.3],
[-110.8, 287.3],
[-109.8, 287.3],
[-108.8, 287.3],
[-107.8, 287.3],
[-106.8, 287.3],
[-105.8, 287.3],
[-104.8, 287.3],
[-103.8, 287.3],
[-102.8, 287.3],
[-101.8, 287.3],
[-100.8, 287.3],
[-99.8, 287.3],
[-98.8, 287.3],
[-97.8, 287.3],
[-96.8, 287.3],
[-95.8, 287.3],
[-94.8, 287.3],
[-93.8, 287.3],
[-92.8, 287.3],
[-91.8, 287.3],
[-90.8, 287.3],
[-89.8, 287.3],
[-88.8, 287.3],
[-87.8, 287.3],
[-86.8, 287.3],
[-85.8, 287.3],
[-84.8, 287.3],
[-83.8, 287.3],
[-82.8, 287.3],
[-81.8, 287.3],
[-80.8, 287.3],
[-79.8, 287.3],
[-78.8, 287.3],
[-77.8, 287.3],
[-76.8, 287.3],
[-75.8, 287.3],
[-74.8, 287.3],
[-73.8, 287.3],
[-72.8, 287.3],
[-71.8, 287.3],
[-70.8, 287.3],
[-69.8, 287.3],
[-68.8, 287.3],
[-158.8, 288.3],
[-157.8, 288.3],
[-156.8, 288.3],
[-155.8, 288.3],
[-154.8, 288.3],
[-153.8, 288.3],
[-152.8, 288.3],
[-151.8, 288.3],
[-150.8, 288.3],
[-149.8, 288.3],
[-148.8, 288.3],
[-147.8, 288.3],
[-146.8, 288.3],
[-145.8, 288.3],
[-144.8, 288.3],
[-143.8, 288.3],
[-142.8, 288.3],
[-141.8, 288.3],
[-140.8, 288.3],
[-139.8, 288.3],
[-138.8, 288.3],
[-137.8, 288.3],
[-136.8, 288.3],
[-135.8, 288.3],
[-134.8, 288.3],
[-133.8, 288.3],
[-132.8, 288.3],
[-131.8, 288.3],
[-130.8, 288.3],
[-129.8, 288.3],
[-128.8, 288.3],
[-127.8, 288.3],
[-126.8, 288.3],
[-125.8, 288.3],
[-124.8, 288.3],
[-123.8, 288.3],
[-122.8, 288.3],
[-121.8, 288.3],
[-120.8, 288.3],
[-119.8, 288.3],
[-118.8, 288.3],
[-117.8, 288.3],
[-116.8, 288.3],
[-115.8, 288.3],
[-114.8, 288.3],
[-113.8, 288.3],
[-112.8, 288.3],
[-111.8, 288.3],
[-110.8, 288.3],
[-109.8, 288.3],
[-108.8, 288.3],
[-107.8, 288.3],
[-106.8, 288.3],
[-105.8, 288.3],
[-104.8, 288.3],
[-103.8, 288.3],
[-102.8, 288.3],
[-101.8, 288.3],
[-100.8, 288.3],
[-99.8, 288.3],
[-98.8, 288.3],
[-97.8, 288.3],
[-96.8, 288.3],
[-95.8, 288.3],
[-94.8, 288.3],
[-93.8, 288.3],
[-92.8, 288.3],
[-91.8, 288.3],
[-90.8, 288.3],
[-89.8, 288.3],
[-88.8, 288.3],
[-87.8, 288.3],
[-86.8, 288.3],
[-85.8, 288.3],
[-84.8, 288.3],
[-83.8, 288.3],
[-82.8, 288.3],
[-81.8, 288.3],
[-80.8, 288.3],
[-79.8, 288.3],
[-78.8, 288.3],
[-77.8, 288.3],
[-76.8, 288.3],
[-75.8, 288.3],
[-74.8, 288.3],
[-73.8, 288.3],
[-72.8, 288.3],
[-71.8, 288.3],
[-70.8, 288.3],
[-69.8, 288.3],
[-68.8, 288.3],
[-158.8, 289.3],
[-157.8, 289.3],
[-156.8, 289.3],
[-155.8, 289.3],
[-154.8, 289.3],
[-153.8, 289.3],
[-152.8, 289.3],
[-151.8, 289.3],
[-150.8, 289.3],
[-149.8, 289.3],
[-148.8, 289.3],
[-147.8, 289.3],
[-146.8, 289.3],
[-145.8, 289.3],
[-144.8, 289.3],
[-143.8, 289.3],
[-142.8, 289.3],
[-141.8, 289.3],
[-140.8, 289.3],
[-139.8, 289.3],
[-138.8, 289.3],
[-137.8, 289.3],
[-136.8, 289.3],
[-135.8, 289.3],
[-134.8, 289.3],
[-133.8, 289.3],
[-132.8, 289.3],
[-131.8, 289.3],
[-130.8, 289.3],
[-129.8, 289.3],
[-128.8, 289.3],
[-127.8, 289.3],
[-126.8, 289.3],
[-125.8, 289.3],
[-124.8, 289.3],
[-123.8, 289.3],
[-122.8, 289.3],
[-121.8, 289.3],
[-120.8, 289.3],
[-119.8, 289.3],
[-118.8, 289.3],
[-117.8, 289.3],
[-116.8, 289.3],
[-115.8, 289.3],
[-114.8, 289.3],
[-113.8, 289.3],
[-112.8, 289.3],
[-111.8, 289.3],
[-110.8, 289.3],
[-109.8, 289.3],
[-108.8, 289.3],
[-107.8, 289.3],
[-106.8, 289.3],
[-105.8, 289.3],
[-104.8, 289.3],
[-103.8, 289.3],
[-102.8, 289.3],
[-101.8, 289.3],
[-100.8, 289.3],
[-99.8, 289.3],
[-98.8, 289.3],
[-97.8, 289.3],
[-96.8, 289.3],
[-95.8, 289.3],
[-94.8, 289.3],
[-93.8, 289.3],
[-92.8, 289.3],
[-91.8, 289.3],
[-90.8, 289.3],
[-89.8, 289.3],
[-88.8, 289.3],
[-87.8, 289.3],
[-86.8, 289.3],
[-85.8, 289.3],
[-84.8, 289.3],
[-83.8, 289.3],
[-82.8, 289.3],
[-81.8, 289.3],
[-80.8, 289.3],
[-79.8, 289.3],
[-78.8, 289.3],
[-77.8, 289.3],
[-76.8, 289.3],
[-75.8, 289.3],
[-74.8, 289.3],
[-73.8, 289.3],
[-72.8, 289.3],
[-71.8, 289.3],
[-70.8, 289.3],
[-69.8, 289.3],
[-68.8, 289.3],
[-159.8, 290.3],
[-158.8, 290.3],
[-157.8, 290.3],
[-156.8, 290.3],
[-155.8, 290.3],
[-154.8, 290.3],
[-153.8, 290.3],
[-152.8, 290.3],
[-151.8, 290.3],
[-150.8, 290.3],
[-149.8, 290.3],
[-148.8, 290.3],
[-147.8, 290.3],
[-146.8, 290.3],
[-145.8, 290.3],
[-144.8, 290.3],
[-143.8, 290.3],
[-142.8, 290.3],
[-141.8, 290.3],
[-140.8, 290.3],
[-139.8, 290.3],
[-138.8, 290.3],
[-137.8, 290.3],
[-136.8, 290.3],
[-135.8, 290.3],
[-134.8, 290.3],
[-133.8, 290.3],
[-132.8, 290.3],
[-131.8, 290.3],
[-130.8, 290.3],
[-129.8, 290.3],
[-128.8, 290.3],
[-127.8, 290.3],
[-126.8, 290.3],
[-125.8, 290.3],
[-124.8, 290.3],
[-123.8, 290.3],
[-122.8, 290.3],
[-121.8, 290.3],
[-120.8, 290.3],
[-119.8, 290.3],
[-118.8, 290.3],
[-117.8, 290.3],
[-116.8, 290.3],
[-115.8, 290.3],
[-114.8, 290.3],
[-113.8, 290.3],
[-112.8, 290.3],
[-111.8, 290.3],
[-110.8, 290.3],
[-109.8, 290.3],
[-108.8, 290.3],
[-107.8, 290.3],
[-106.8, 290.3],
[-105.8, 290.3],
[-104.8, 290.3],
[-103.8, 290.3],
[-102.8, 290.3],
[-101.8, 290.3],
[-100.8, 290.3],
[-99.8, 290.3],
[-98.8, 290.3],
[-97.8, 290.3],
[-96.8, 290.3],
[-95.8, 290.3],
[-94.8, 290.3],
[-93.8, 290.3],
[-92.8, 290.3],
[-91.8, 290.3],
[-90.8, 290.3],
[-89.8, 290.3],
[-88.8, 290.3],
[-87.8, 290.3],
[-86.8, 290.3],
[-85.8, 290.3],
[-84.8, 290.3],
[-83.8, 290.3],
[-82.8, 290.3],
[-81.8, 290.3],
[-80.8, 290.3],
[-79.8, 290.3],
[-78.8, 290.3],
[-77.8, 290.3],
[-76.8, 290.3],
[-75.8, 290.3],
[-74.8, 290.3],
[-73.8, 290.3],
[-72.8, 290.3],
[-71.8, 290.3],
[-70.8, 290.3],
[-69.8, 290.3],
[-68.8, 290.3],
[-67.8, 290.3],
[-159.8, 291.3],
[-158.8, 291.3],
[-157.8, 291.3],
[-156.8, 291.3],
[-155.8, 291.3],
[-154.8, 291.3],
[-153.8, 291.3],
[-152.8, 291.3],
[-151.8, 291.3],
[-150.8, 291.3],
[-149.8, 291.3],
[-148.8, 291.3],
[-147.8, 291.3],
[-146.8, 291.3],
[-145.8, 291.3],
[-144.8, 291.3],
[-143.8, 291.3],
[-142.8, 291.3],
[-141.8, 291.3],
[-140.8, 291.3],
[-139.8, 291.3],
[-138.8, 291.3],
[-137.8, 291.3],
[-136.8, 291.3],
[-135.8, 291.3],
[-134.8, 291.3],
[-133.8, 291.3],
[-132.8, 291.3],
[-131.8, 291.3],
[-130.8, 291.3],
[-129.8, 291.3],
[-128.8, 291.3],
[-127.8, 291.3],
[-126.8, 291.3],
[-125.8, 291.3],
[-124.8, 291.3],
[-123.8, 291.3],
[-122.8, 291.3],
[-121.8, 291.3],
[-120.8, 291.3],
[-119.8, 291.3],
[-118.8, 291.3],
[-117.8, 291.3],
[-116.8, 291.3],
[-115.8, 291.3],
[-114.8, 291.3],
[-113.8, 291.3],
[-112.8, 291.3],
[-111.8, 291.3],
[-110.8, 291.3],
[-109.8, 291.3],
[-108.8, 291.3],
[-107.8, 291.3],
[-106.8, 291.3],
[-105.8, 291.3],
[-104.8, 291.3],
[-103.8, 291.3],
[-102.8, 291.3],
[-101.8, 291.3],
[-100.8, 291.3],
[-99.8, 291.3],
[-98.8, 291.3],
[-97.8, 291.3],
[-96.8, 291.3],
[-95.8, 291.3],
[-94.8, 291.3],
[-93.8, 291.3],
[-92.8, 291.3],
[-91.8, 291.3],
[-90.8, 291.3],
[-89.8, 291.3],
[-88.8, 291.3],
[-87.8, 291.3],
[-86.8, 291.3],
[-85.8, 291.3],
[-84.8, 291.3],
[-83.8, 291.3],
[-82.8, 291.3],
[-81.8, 291.3],
[-80.8, 291.3],
[-79.8, 291.3],
[-78.8, 291.3],
[-77.8, 291.3],
[-76.8, 291.3],
[-75.8, 291.3],
[-74.8, 291.3],
[-73.8, 291.3],
[-72.8, 291.3],
[-71.8, 291.3],
[-70.8, 291.3],
[-69.8, 291.3],
[-68.8, 291.3],
[-67.8, 291.3],
[-159.8, 292.3],
[-158.8, 292.3],
[-157.8, 292.3],
[-156.8, 292.3],
[-155.8, 292.3],
[-154.8, 292.3],
[-153.8, 292.3],
[-152.8, 292.3],
[-151.8, 292.3],
[-150.8, 292.3],
[-149.8, 292.3],
[-148.8, 292.3],
[-147.8, 292.3],
[-146.8, 292.3],
[-145.8, 292.3],
[-144.8, 292.3],
[-143.8, 292.3],
[-142.8, 292.3],
[-141.8, 292.3],
[-140.8, 292.3],
[-139.8, 292.3],
[-138.8, 292.3],
[-137.8, 292.3],
[-136.8, 292.3],
[-135.8, 292.3],
[-134.8, 292.3],
[-133.8, 292.3],
[-132.8, 292.3],
[-131.8, 292.3],
[-130.8, 292.3],
[-129.8, 292.3],
[-128.8, 292.3],
[-127.8, 292.3],
[-126.8, 292.3],
[-125.8, 292.3],
[-124.8, 292.3],
[-123.8, 292.3],
[-122.8, 292.3],
[-121.8, 292.3],
[-120.8, 292.3],
[-119.8, 292.3],
[-118.8, 292.3],
[-117.8, 292.3],
[-116.8, 292.3],
[-115.8, 292.3],
[-114.8, 292.3],
[-113.8, 292.3],
[-112.8, 292.3],
[-111.8, 292.3],
[-110.8, 292.3],
[-109.8, 292.3],
[-108.8, 292.3],
[-107.8, 292.3],
[-106.8, 292.3],
[-105.8, 292.3],
[-104.8, 292.3],
[-103.8, 292.3],
[-102.8, 292.3],
[-101.8, 292.3],
[-100.8, 292.3],
[-99.8, 292.3],
[-98.8, 292.3],
[-97.8, 292.3],
[-96.8, 292.3],
[-95.8, 292.3],
[-94.8, 292.3],
[-93.8, 292.3],
[-92.8, 292.3],
[-91.8, 292.3],
[-90.8, 292.3],
[-89.8, 292.3],
[-88.8, 292.3],
[-87.8, 292.3],
[-86.8, 292.3],
[-85.8, 292.3],
[-84.8, 292.3],
[-83.8, 292.3],
[-82.8, 292.3],
[-81.8, 292.3],
[-80.8, 292.3],
[-79.8, 292.3],
[-78.8, 292.3],
[-77.8, 292.3],
[-76.8, 292.3],
[-75.8, 292.3],
[-74.8, 292.3],
[-73.8, 292.3],
[-72.8, 292.3],
[-71.8, 292.3],
[-70.8, 292.3],
[-69.8, 292.3],
[-68.8, 292.3],
[-67.8, 292.3],
[-159.8, 293.3],
[-158.8, 293.3],
[-157.8, 293.3],
[-156.8, 293.3],
[-155.8, 293.3],
[-154.8, 293.3],
[-153.8, 293.3],
[-152.8, 293.3],
[-151.8, 293.3],
[-150.8, 293.3],
[-149.8, 293.3],
[-148.8, 293.3],
[-147.8, 293.3],
[-146.8, 293.3],
[-145.8, 293.3],
[-144.8, 293.3],
[-143.8, 293.3],
[-142.8, 293.3],
[-141.8, 293.3],
[-140.8, 293.3],
[-139.8, 293.3],
[-138.8, 293.3],
[-137.8, 293.3],
[-136.8, 293.3],
[-135.8, 293.3],
[-134.8, 293.3],
[-133.8, 293.3],
[-132.8, 293.3],
[-131.8, 293.3],
[-130.8, 293.3],
[-129.8, 293.3],
[-128.8, 293.3],
[-127.8, 293.3],
[-126.8, 293.3],
[-125.8, 293.3],
[-124.8, 293.3],
[-123.8, 293.3],
[-122.8, 293.3],
[-121.8, 293.3],
[-120.8, 293.3],
[-119.8, 293.3],
[-118.8, 293.3],
[-117.8, 293.3],
[-116.8, 293.3],
[-115.8, 293.3],
[-114.8, 293.3],
[-113.8, 293.3],
[-112.8, 293.3],
[-111.8, 293.3],
[-110.8, 293.3],
[-109.8, 293.3],
[-108.8, 293.3],
[-107.8, 293.3],
[-106.8, 293.3],
[-105.8, 293.3],
[-104.8, 293.3],
[-103.8, 293.3],
[-102.8, 293.3],
[-101.8, 293.3],
[-100.8, 293.3],
[-99.8, 293.3],
[-98.8, 293.3],
[-97.8, 293.3],
[-96.8, 293.3],
[-95.8, 293.3],
[-94.8, 293.3],
[-93.8, 293.3],
[-92.8, 293.3],
[-91.8, 293.3],
[-90.8, 293.3],
[-89.8, 293.3],
[-88.8, 293.3],
[-87.8, 293.3],
[-86.8, 293.3],
[-85.8, 293.3],
[-84.8, 293.3],
[-83.8, 293.3],
[-82.8, 293.3],
[-81.8, 293.3],
[-80.8, 293.3],
[-79.8, 293.3],
[-78.8, 293.3],
[-77.8, 293.3],
[-76.8, 293.3],
[-75.8, 293.3],
[-74.8, 293.3],
[-73.8, 293.3],
[-72.8, 293.3],
[-71.8, 293.3],
[-70.8, 293.3],
[-69.8, 293.3],
[-68.8, 293.3],
[-67.8, 293.3],
[-160.8, 294.3],
[-159.8, 294.3],
[-158.8, 294.3],
[-157.8, 294.3],
[-156.8, 294.3],
[-155.8, 294.3],
[-154.8, 294.3],
[-153.8, 294.3],
[-152.8, 294.3],
[-151.8, 294.3],
[-150.8, 294.3],
[-149.8, 294.3],
[-148.8, 294.3],
[-147.8, 294.3],
[-146.8, 294.3],
[-145.8, 294.3],
[-144.8, 294.3],
[-143.8, 294.3],
[-142.8, 294.3],
[-141.8, 294.3],
[-140.8, 294.3],
[-139.8, 294.3],
[-138.8, 294.3],
[-137.8, 294.3],
[-136.8, 294.3],
[-135.8, 294.3],
[-134.8, 294.3],
[-133.8, 294.3],
[-132.8, 294.3],
[-131.8, 294.3],
[-130.8, 294.3],
[-129.8, 294.3],
[-128.8, 294.3],
[-127.8, 294.3],
[-126.8, 294.3],
[-125.8, 294.3],
[-124.8, 294.3],
[-123.8, 294.3],
[-122.8, 294.3],
[-121.8, 294.3],
[-120.8, 294.3],
[-119.8, 294.3],
[-118.8, 294.3],
[-117.8, 294.3],
[-116.8, 294.3],
[-115.8, 294.3],
[-114.8, 294.3],
[-113.8, 294.3],
[-112.8, 294.3],
[-111.8, 294.3],
[-110.8, 294.3],
[-109.8, 294.3],
[-108.8, 294.3],
[-107.8, 294.3],
[-106.8, 294.3],
[-105.8, 294.3],
[-104.8, 294.3],
[-103.8, 294.3],
[-102.8, 294.3],
[-101.8, 294.3],
[-100.8, 294.3],
[-99.8, 294.3],
[-98.8, 294.3],
[-97.8, 294.3],
[-96.8, 294.3],
[-95.8, 294.3],
[-94.8, 294.3],
[-93.8, 294.3],
[-92.8, 294.3],
[-91.8, 294.3],
[-90.8, 294.3],
[-89.8, 294.3],
[-88.8, 294.3],
[-87.8, 294.3],
[-86.8, 294.3],
[-85.8, 294.3],
[-84.8, 294.3],
[-83.8, 294.3],
[-82.8, 294.3],
[-81.8, 294.3],
[-80.8, 294.3],
[-79.8, 294.3],
[-78.8, 294.3],
[-77.8, 294.3],
[-76.8, 294.3],
[-75.8, 294.3],
[-74.8, 294.3],
[-73.8, 294.3],
[-72.8, 294.3],
[-71.8, 294.3],
[-70.8, 294.3],
[-69.8, 294.3],
[-68.8, 294.3],
[-67.8, 294.3],
[-66.8, 294.3],
[-160.8, 295.3],
[-159.8, 295.3],
[-158.8, 295.3],
[-157.8, 295.3],
[-156.8, 295.3],
[-155.8, 295.3],
[-154.8, 295.3],
[-153.8, 295.3],
[-152.8, 295.3],
[-151.8, 295.3],
[-150.8, 295.3],
[-149.8, 295.3],
[-148.8, 295.3],
[-147.8, 295.3],
[-146.8, 295.3],
[-145.8, 295.3],
[-144.8, 295.3],
[-143.8, 295.3],
[-142.8, 295.3],
[-141.8, 295.3],
[-140.8, 295.3],
[-139.8, 295.3],
[-138.8, 295.3],
[-137.8, 295.3],
[-136.8, 295.3],
[-135.8, 295.3],
[-134.8, 295.3],
[-133.8, 295.3],
[-132.8, 295.3],
[-131.8, 295.3],
[-130.8, 295.3],
[-129.8, 295.3],
[-128.8, 295.3],
[-127.8, 295.3],
[-126.8, 295.3],
[-125.8, 295.3],
[-124.8, 295.3],
[-123.8, 295.3],
[-122.8, 295.3],
[-121.8, 295.3],
[-120.8, 295.3],
[-119.8, 295.3],
[-118.8, 295.3],
[-117.8, 295.3],
[-116.8, 295.3],
[-115.8, 295.3],
[-114.8, 295.3],
[-113.8, 295.3],
[-112.8, 295.3],
[-111.8, 295.3],
[-110.8, 295.3],
[-109.8, 295.3],
[-108.8, 295.3],
[-107.8, 295.3],
[-106.8, 295.3],
[-105.8, 295.3],
[-104.8, 295.3],
[-103.8, 295.3],
[-102.8, 295.3],
[-101.8, 295.3],
[-100.8, 295.3],
[-99.8, 295.3],
[-98.8, 295.3],
[-97.8, 295.3],
[-96.8, 295.3],
[-95.8, 295.3],
[-94.8, 295.3],
[-93.8, 295.3],
[-92.8, 295.3],
[-91.8, 295.3],
[-90.8, 295.3],
[-89.8, 295.3],
[-88.8, 295.3],
[-87.8, 295.3],
[-86.8, 295.3],
[-85.8, 295.3],
[-84.8, 295.3],
[-83.8, 295.3],
[-82.8, 295.3],
[-81.8, 295.3],
[-80.8, 295.3],
[-79.8, 295.3],
[-78.8, 295.3],
[-77.8, 295.3],
[-76.8, 295.3],
[-75.8, 295.3],
[-74.8, 295.3],
[-73.8, 295.3],
[-72.8, 295.3],
[-71.8, 295.3],
[-70.8, 295.3],
[-69.8, 295.3],
[-68.8, 295.3],
[-67.8, 295.3],
[-66.8, 295.3],
[-160.8, 296.3],
[-159.8, 296.3],
[-158.8, 296.3],
[-157.8, 296.3],
[-156.8, 296.3],
[-155.8, 296.3],
[-154.8, 296.3],
[-153.8, 296.3],
[-152.8, 296.3],
[-151.8, 296.3],
[-150.8, 296.3],
[-149.8, 296.3],
[-148.8, 296.3],
[-147.8, 296.3],
[-146.8, 296.3],
[-145.8, 296.3],
[-144.8, 296.3],
[-143.8, 296.3],
[-142.8, 296.3],
[-141.8, 296.3],
[-140.8, 296.3],
[-139.8, 296.3],
[-138.8, 296.3],
[-137.8, 296.3],
[-136.8, 296.3],
[-135.8, 296.3],
[-134.8, 296.3],
[-133.8, 296.3],
[-132.8, 296.3],
[-131.8, 296.3],
[-130.8, 296.3],
[-129.8, 296.3],
[-128.8, 296.3],
[-127.8, 296.3],
[-126.8, 296.3],
[-125.8, 296.3],
[-124.8, 296.3],
[-123.8, 296.3],
[-122.8, 296.3],
[-121.8, 296.3],
[-120.8, 296.3],
[-119.8, 296.3],
[-118.8, 296.3],
[-117.8, 296.3],
[-116.8, 296.3],
[-115.8, 296.3],
[-114.8, 296.3],
[-113.8, 296.3],
[-112.8, 296.3],
[-111.8, 296.3],
[-110.8, 296.3],
[-109.8, 296.3],
[-108.8, 296.3],
[-107.8, 296.3],
[-106.8, 296.3],
[-105.8, 296.3],
[-104.8, 296.3],
[-103.8, 296.3],
[-102.8, 296.3],
[-101.8, 296.3],
[-100.8, 296.3],
[-99.8, 296.3],
[-98.8, 296.3],
[-97.8, 296.3],
[-96.8, 296.3],
[-95.8, 296.3],
[-94.8, 296.3],
[-93.8, 296.3],
[-92.8, 296.3],
[-91.8, 296.3],
[-90.8, 296.3],
[-89.8, 296.3],
[-88.8, 296.3],
[-87.8, 296.3],
[-86.8, 296.3],
[-85.8, 296.3],
[-84.8, 296.3],
[-83.8, 296.3],
[-82.8, 296.3],
[-81.8, 296.3],
[-80.8, 296.3],
[-79.8, 296.3],
[-78.8, 296.3],
[-77.8, 296.3],
[-76.8, 296.3],
[-75.8, 296.3],
[-74.8, 296.3],
[-73.8, 296.3],
[-72.8, 296.3],
[-71.8, 296.3],
[-70.8, 296.3],
[-69.8, 296.3],
[-68.8, 296.3],
[-67.8, 296.3],
[-66.8, 296.3],
[-160.8, 297.3],
[-159.8, 297.3],
[-158.8, 297.3],
[-157.8, 297.3],
[-156.8, 297.3],
[-155.8, 297.3],
[-154.8, 297.3],
[-153.8, 297.3],
[-152.8, 297.3],
[-151.8, 297.3],
[-150.8, 297.3],
[-149.8, 297.3],
[-148.8, 297.3],
[-147.8, 297.3],
[-146.8, 297.3],
[-145.8, 297.3],
[-144.8, 297.3],
[-143.8, 297.3],
[-142.8, 297.3],
[-141.8, 297.3],
[-140.8, 297.3],
[-139.8, 297.3],
[-138.8, 297.3],
[-137.8, 297.3],
[-136.8, 297.3],
[-135.8, 297.3],
[-134.8, 297.3],
[-133.8, 297.3],
[-132.8, 297.3],
[-131.8, 297.3],
[-130.8, 297.3],
[-129.8, 297.3],
[-128.8, 297.3],
[-127.8, 297.3],
[-126.8, 297.3],
[-125.8, 297.3],
[-124.8, 297.3],
[-123.8, 297.3],
[-122.8, 297.3],
[-121.8, 297.3],
[-120.8, 297.3],
[-119.8, 297.3],
[-118.8, 297.3],
[-117.8, 297.3],
[-116.8, 297.3],
[-115.8, 297.3],
[-114.8, 297.3],
[-113.8, 297.3],
[-112.8, 297.3],
[-111.8, 297.3],
[-110.8, 297.3],
[-109.8, 297.3],
[-108.8, 297.3],
[-107.8, 297.3],
[-106.8, 297.3],
[-105.8, 297.3],
[-104.8, 297.3],
[-103.8, 297.3],
[-102.8, 297.3],
[-101.8, 297.3],
[-100.8, 297.3],
[-99.8, 297.3],
[-98.8, 297.3],
[-97.8, 297.3],
[-96.8, 297.3],
[-95.8, 297.3],
[-94.8, 297.3],
[-93.8, 297.3],
[-92.8, 297.3],
[-91.8, 297.3],
[-90.8, 297.3],
[-89.8, 297.3],
[-88.8, 297.3],
[-87.8, 297.3],
[-86.8, 297.3],
[-85.8, 297.3],
[-84.8, 297.3],
[-83.8, 297.3],
[-82.8, 297.3],
[-81.8, 297.3],
[-80.8, 297.3],
[-79.8, 297.3],
[-78.8, 297.3],
[-77.8, 297.3],
[-76.8, 297.3],
[-75.8, 297.3],
[-74.8, 297.3],
[-73.8, 297.3],
[-72.8, 297.3],
[-71.8, 297.3],
[-70.8, 297.3],
[-69.8, 297.3],
[-68.8, 297.3],
[-67.8, 297.3],
[-66.8, 297.3],
[-161.8, 298.3],
[-160.8, 298.3],
[-159.8, 298.3],
[-158.8, 298.3],
[-157.8, 298.3],
[-156.8, 298.3],
[-155.8, 298.3],
[-154.8, 298.3],
[-153.8, 298.3],
[-152.8, 298.3],
[-151.8, 298.3],
[-150.8, 298.3],
[-149.8, 298.3],
[-148.8, 298.3],
[-147.8, 298.3],
[-146.8, 298.3],
[-145.8, 298.3],
[-144.8, 298.3],
[-143.8, 298.3],
[-142.8, 298.3],
[-141.8, 298.3],
[-140.8, 298.3],
[-139.8, 298.3],
[-138.8, 298.3],
[-137.8, 298.3],
[-136.8, 298.3],
[-135.8, 298.3],
[-134.8, 298.3],
[-133.8, 298.3],
[-132.8, 298.3],
[-131.8, 298.3],
[-130.8, 298.3],
[-129.8, 298.3],
[-128.8, 298.3],
[-127.8, 298.3],
[-126.8, 298.3],
[-125.8, 298.3],
[-124.8, 298.3],
[-123.8, 298.3],
[-122.8, 298.3],
[-121.8, 298.3],
[-120.8, 298.3],
[-119.8, 298.3],
[-118.8, 298.3],
[-117.8, 298.3],
[-116.8, 298.3],
[-115.8, 298.3],
[-114.8, 298.3],
[-113.8, 298.3],
[-112.8, 298.3],
[-111.8, 298.3],
[-110.8, 298.3],
[-109.8, 298.3],
[-108.8, 298.3],
[-107.8, 298.3],
[-106.8, 298.3],
[-105.8, 298.3],
[-104.8, 298.3],
[-103.8, 298.3],
[-102.8, 298.3],
[-101.8, 298.3],
[-100.8, 298.3],
[-99.8, 298.3],
[-98.8, 298.3],
[-97.8, 298.3],
[-96.8, 298.3],
[-95.8, 298.3],
[-94.8, 298.3],
[-93.8, 298.3],
[-92.8, 298.3],
[-91.8, 298.3],
[-90.8, 298.3],
[-89.8, 298.3],
[-88.8, 298.3],
[-87.8, 298.3],
[-86.8, 298.3],
[-85.8, 298.3],
[-84.8, 298.3],
[-83.8, 298.3],
[-82.8, 298.3],
[-81.8, 298.3],
[-80.8, 298.3],
[-79.8, 298.3],
[-78.8, 298.3],
[-77.8, 298.3],
[-76.8, 298.3],
[-75.8, 298.3],
[-74.8, 298.3],
[-73.8, 298.3],
[-72.8, 298.3],
[-71.8, 298.3],
[-70.8, 298.3],
[-69.8, 298.3],
[-68.8, 298.3],
[-67.8, 298.3],
[-66.8, 298.3],
[-65.8, 298.3],
[-161.8, 299.3],
[-160.8, 299.3],
[-159.8, 299.3],
[-158.8, 299.3],
[-157.8, 299.3],
[-156.8, 299.3],
[-155.8, 299.3],
[-154.8, 299.3],
[-153.8, 299.3],
[-152.8, 299.3],
[-151.8, 299.3],
[-150.8, 299.3],
[-149.8, 299.3],
[-148.8, 299.3],
[-147.8, 299.3],
[-146.8, 299.3],
[-145.8, 299.3],
[-144.8, 299.3],
[-143.8, 299.3],
[-142.8, 299.3],
[-141.8, 299.3],
[-140.8, 299.3],
[-139.8, 299.3],
[-138.8, 299.3],
[-137.8, 299.3],
[-136.8, 299.3],
[-135.8, 299.3],
[-134.8, 299.3],
[-133.8, 299.3],
[-132.8, 299.3],
[-131.8, 299.3],
[-130.8, 299.3],
[-129.8, 299.3],
[-128.8, 299.3],
[-127.8, 299.3],
[-126.8, 299.3],
[-125.8, 299.3],
[-124.8, 299.3],
[-123.8, 299.3],
[-122.8, 299.3],
[-121.8, 299.3],
[-120.8, 299.3],
[-119.8, 299.3],
[-118.8, 299.3],
[-117.8, 299.3],
[-116.8, 299.3],
[-115.8, 299.3],
[-114.8, 299.3],
[-113.8, 299.3],
[-112.8, 299.3],
[-111.8, 299.3],
[-110.8, 299.3],
[-109.8, 299.3],
[-108.8, 299.3],
[-107.8, 299.3],
[-106.8, 299.3],
[-105.8, 299.3],
[-104.8, 299.3],
[-103.8, 299.3],
[-102.8, 299.3],
[-101.8, 299.3],
[-100.8, 299.3],
[-99.8, 299.3],
[-98.8, 299.3],
[-97.8, 299.3],
[-96.8, 299.3],
[-95.8, 299.3],
[-94.8, 299.3],
[-93.8, 299.3],
[-92.8, 299.3],
[-91.8, 299.3],
[-90.8, 299.3],
[-89.8, 299.3],
[-88.8, 299.3],
[-87.8, 299.3],
[-86.8, 299.3],
[-85.8, 299.3],
[-84.8, 299.3],
[-83.8, 299.3],
[-82.8, 299.3],
[-81.8, 299.3],
[-80.8, 299.3],
[-79.8, 299.3],
[-78.8, 299.3],
[-77.8, 299.3],
[-76.8, 299.3],
[-75.8, 299.3],
[-74.8, 299.3],
[-73.8, 299.3],
[-72.8, 299.3],
[-71.8, 299.3],
[-70.8, 299.3],
[-69.8, 299.3],
[-68.8, 299.3],
[-67.8, 299.3],
[-66.8, 299.3],
[-65.8, 299.3],
[-161.8, 300.3],
[-160.8, 300.3],
[-159.8, 300.3],
[-158.8, 300.3],
[-157.8, 300.3],
[-156.8, 300.3],
[-155.8, 300.3],
[-154.8, 300.3],
[-153.8, 300.3],
[-152.8, 300.3],
[-151.8, 300.3],
[-150.8, 300.3],
[-149.8, 300.3],
[-148.8, 300.3],
[-147.8, 300.3],
[-146.8, 300.3],
[-145.8, 300.3],
[-144.8, 300.3],
[-143.8, 300.3],
[-142.8, 300.3],
[-141.8, 300.3],
[-140.8, 300.3],
[-139.8, 300.3],
[-138.8, 300.3],
[-137.8, 300.3],
[-136.8, 300.3],
[-135.8, 300.3],
[-134.8, 300.3],
[-133.8, 300.3],
[-132.8, 300.3],
[-131.8, 300.3],
[-130.8, 300.3],
[-129.8, 300.3],
[-128.8, 300.3],
[-127.8, 300.3],
[-126.8, 300.3],
[-125.8, 300.3],
[-124.8, 300.3],
[-123.8, 300.3],
[-122.8, 300.3],
[-121.8, 300.3],
[-120.8, 300.3],
[-119.8, 300.3],
[-118.8, 300.3],
[-117.8, 300.3],
[-116.8, 300.3],
[-115.8, 300.3],
[-114.8, 300.3],
[-113.8, 300.3],
[-112.8, 300.3],
[-111.8, 300.3],
[-110.8, 300.3],
[-109.8, 300.3],
[-108.8, 300.3],
[-107.8, 300.3],
[-106.8, 300.3],
[-105.8, 300.3],
[-104.8, 300.3],
[-103.8, 300.3],
[-102.8, 300.3],
[-101.8, 300.3],
[-100.8, 300.3],
[-99.8, 300.3],
[-98.8, 300.3],
[-97.8, 300.3],
[-96.8, 300.3],
[-95.8, 300.3],
[-94.8, 300.3],
[-93.8, 300.3],
[-92.8, 300.3],
[-91.8, 300.3],
[-90.8, 300.3],
[-89.8, 300.3],
[-88.8, 300.3],
[-87.8, 300.3],
[-86.8, 300.3],
[-85.8, 300.3],
[-84.8, 300.3],
[-83.8, 300.3],
[-82.8, 300.3],
[-81.8, 300.3],
[-80.8, 300.3],
[-79.8, 300.3],
[-78.8, 300.3],
[-77.8, 300.3],
[-76.8, 300.3],
[-75.8, 300.3],
[-74.8, 300.3],
[-73.8, 300.3],
[-72.8, 300.3],
[-71.8, 300.3],
[-70.8, 300.3],
[-69.8, 300.3],
[-68.8, 300.3],
[-67.8, 300.3],
[-66.8, 300.3],
[-65.8, 300.3],
[-161.8, 301.3],
[-160.8, 301.3],
[-159.8, 301.3],
[-158.8, 301.3],
[-157.8, 301.3],
[-156.8, 301.3],
[-155.8, 301.3],
[-154.8, 301.3],
[-153.8, 301.3],
[-152.8, 301.3],
[-151.8, 301.3],
[-150.8, 301.3],
[-149.8, 301.3],
[-148.8, 301.3],
[-147.8, 301.3],
[-146.8, 301.3],
[-145.8, 301.3],
[-144.8, 301.3],
[-143.8, 301.3],
[-142.8, 301.3],
[-141.8, 301.3],
[-140.8, 301.3],
[-139.8, 301.3],
[-138.8, 301.3],
[-137.8, 301.3],
[-136.8, 301.3],
[-135.8, 301.3],
[-134.8, 301.3],
[-133.8, 301.3],
[-132.8, 301.3],
[-131.8, 301.3],
[-130.8, 301.3],
[-129.8, 301.3],
[-128.8, 301.3],
[-127.8, 301.3],
[-126.8, 301.3],
[-125.8, 301.3],
[-124.8, 301.3],
[-123.8, 301.3],
[-122.8, 301.3],
[-121.8, 301.3],
[-120.8, 301.3],
[-119.8, 301.3],
[-118.8, 301.3],
[-117.8, 301.3],
[-116.8, 301.3],
[-115.8, 301.3],
[-114.8, 301.3],
[-113.8, 301.3],
[-112.8, 301.3],
[-111.8, 301.3],
[-110.8, 301.3],
[-109.8, 301.3],
[-108.8, 301.3],
[-107.8, 301.3],
[-106.8, 301.3],
[-105.8, 301.3],
[-104.8, 301.3],
[-103.8, 301.3],
[-102.8, 301.3],
[-101.8, 301.3],
[-100.8, 301.3],
[-99.8, 301.3],
[-98.8, 301.3],
[-97.8, 301.3],
[-96.8, 301.3],
[-95.8, 301.3],
[-94.8, 301.3],
[-93.8, 301.3],
[-92.8, 301.3],
[-91.8, 301.3],
[-90.8, 301.3],
[-89.8, 301.3],
[-88.8, 301.3],
[-87.8, 301.3],
[-86.8, 301.3],
[-85.8, 301.3],
[-84.8, 301.3],
[-83.8, 301.3],
[-82.8, 301.3],
[-81.8, 301.3],
[-80.8, 301.3],
[-79.8, 301.3],
[-78.8, 301.3],
[-77.8, 301.3],
[-76.8, 301.3],
[-75.8, 301.3],
[-74.8, 301.3],
[-73.8, 301.3],
[-72.8, 301.3],
[-71.8, 301.3],
[-70.8, 301.3],
[-69.8, 301.3],
[-68.8, 301.3],
[-67.8, 301.3],
[-66.8, 301.3],
[-65.8, 301.3]
]

	Return 1
}
SaveFullIni()
{
	for ctrl in MainGui
	{
    	if ctrl.Type ~= "DropDownList|Edit|Hotkey"
			if (ctrl.Name != "HotbarTimers" && ctrl.Name != "HotBarHotkey")
				IniWrite((IsInteger(val) ? ctrl.Value : ctrl.text), "config.ini", "settings", ctrl.Name)
	}
}
ShowHotBar(ctrl, info)
{
	global

	if RegExReplace(ctrl.name, "\D") = CurrentSelectedHotbar
	{
		loop 6
			MainGui["HotBar" A_Index+1].SetColor(0xF8F8F8, 0x000000, 1, 0x000000)
		CurrentSelectedHotbar := 0
		SetBuffsMode(0)
		Return
	}
	
	CurrentSelectedHotbar := RegExReplace(ctrl.name, "\D")
	SetBuffsMode(1)
	HotBar := "HotBar" CurrentSelectedHotbar
	loop 6
		MainGui["HotBar" A_Index+1].SetColor(0xF8F8F8, 0x000000, 1, 0x000000)

	MainGui[HotBar].SetColor(0x10B981, 0xFFFFFF, 1, 0x059669)
	HotBarValue := IniRead("config.ini", "settings", HotBar)
	MainGui["Item"].choose((HotBarValue = "" ? "None" : HotBarValue))
	MainGui["HotBarTimer"].enabled := ((HotBarValue = "None" || HotBarValue = "") ? 0 : 1), MainGui["HotBarHotkey"].enabled := ((HotBarValue = "None" || HotBarValue = "") ? 0 : 1)
	HotBarOnStar := IniRead("config.ini", "settings", "HotBarOnStar" CurrentSelectedHotbar)
	MainGui["HotBarOnStar"].value := HotBarOnStar
	HotBarTimer := IniRead("config.ini", "settings", "HotBarTimer" CurrentSelectedHotbar)
	MainGui["HotBarTimer"].text := (HotBarTimer = "" || HotBarTimer = 0) ? "0" : HotBarTimer
	MainGui["HotBarOnStar"].enabled := (MainGui["Item"].Text = "None" ? 0 : 1)

	;HotBarHotkey := IniRead("config.ini", "settings", "HotBarHotkey" CurrentSelectedHotbar)
	;MainGui["HotBarHotkey"].value := (HotBarHotkey = "" || HotBarHotkey = 0) ? "None" : HotBarHotkey
}
SaveHotbarTimers(ctrl, info)
{
	global

	name := ctrl.name CurrentSelectedHotbar
	if ctrl.name = "HotBarOnStar"
		HotBarOnStar%CurrentSelectedHotbar% := ctrl.value

	%name% := ((InStr(name, "HotKey") || InStr(name, "OnStar")) ? ctrl.value : ctrl.text)
	IniWrite(((InStr(name, "HotKey") || InStr(name, "OnStar")) ? ctrl.value : ctrl.text), "config.ini", "settings", name)
}
SaveHotbar(ctrl, info)
{
	global

	if ctrl.text != "None"
	{
		MainGui["HotBarTimer"].enabled := 1
		MainGui["HotBarHotkey"].enabled := 1
		MainGui["HotBarOnStar"].enabled := 1
	}

	else
	{
		MainGui["HotBarTimer"].enabled := 0
		MainGui["HotBarHotkey"].enabled := 0
		MainGui["HotBarOnStar"].enabled := 0
	}

	HotBar := "HotBar" CurrentSelectedHotbar
	%HotBar% := ctrl.text
	IniWrite(ctrl.text, "config.ini", "settings", HotBar)
}
SetBuffsMode(Mode)
{
	if !Mode
	{
		loop 6
			MainGui["HotBar" A_Index+1].SetColor(0xF8F8F8, 0x000000, 1, 0x000000)
		MainGui["Item"].visible := 0
		MainGui["InventoryItemText"].visible := 0
		MainGui["SetTimerText"].visible := 0
		MainGui["SetHotkeyText"].visible := 0
		MainGui["HotBarTimer"].visible := 0
		MainGui["HotBarHotkey"].visible := 0
		MainGui["HotbarSettingsText"].visible := 0
		MainGui["HotbarTimersText"].visible := 0
		MainGui["HotbarSelectText"].visible := 1
		MainGui["HotBarOnStar"].visible := 0
	}

	else
	{
		MainGui["Item"].visible := 1
		MainGui["InventoryItemText"].visible := 1
		MainGui["SetTimerText"].visible := 1
		MainGui["SetHotkeyText"].visible := 1
		MainGui["HotBarTimer"].visible := 1
		MainGui["HotBarHotkey"].visible := 1
		MainGui["HotbarSettingsText"].visible := 1
		MainGui["HotbarTimersText"].visible := 1
		MainGui["HotbarSelectText"].visible := 0
		MainGui["HotBarOnStar"].visible := 1
	}
}

;//todo: add hotkeys
/*
SaveHotkey(ctrl, info)
{
	global

	name := ctrl.name CurrentSelectedHotbar, hk := StrUpper(ctrl.Value)
	if !hk
		Return

	; Initialize the array if it doesn't exist
	if !KeysBoundToHk.Has(hk)
		KeysBoundToHk[hk] := []

	KeysBoundToHk[hk].Push(CurrentSelectedHotbar)
	Hotkey("~" hk, PressHotbars.Bind(hk), "On")
}

PressHotbars(hk, *)
{
	for v in KeysBoundToHk[hk]
	{
		MsgBox(v)
	}
}
*/
CheckWarnings()
{
	global
	local w := 0
	
	if ((A_ScreenWidth < 1920 || A_ScreenHeight < 1080) && Combo = "Enabled" && Pattern != "CocoCombo") {
		MsgBox("Please use a res of at least 1920x1080`nDetected Res " A_ScreenWidth "x" A_ScreenHeight)
		Reload()
		Return
	}

	controlVars := ["MoveSpeedNum", "Vip", "Gumdrops", "AlignDrops", "CommunicationType", "HiveSlot", "Field", "AltRole", "Pattern", "MovementType", "SatAlignType", "Hotbar2", "Hotbar3", "Hotbar4", "Hotbar5", "Hotbar6", "Hotbar7", "Item", "HotBarTimer", "HotBarOnStar", "Combo"]
	for k, v in controlVars
		MainGui[v].enabled := 0

	loop 6
	{
		i := A_Index+1
		HotBarOnStar%i% := IniRead("config.ini", "settings", "HotBarOnStar" i)
	}

	if (MoveSpeedNum < 18 || MoveSpeedNum > 50)
		w := 1, MsgBox("Inalid MoveSpeed!`n`nMake Sure You Set The Correct Move Speed From In Game BSS Without Any Speed Buffs",, "48 T5")

	if (Vip != "None" && Vip != "" && !InStr(Vip, "https://www.roblox.com/games/1537690962/Bee-Swarm-Simulator?privateServerLinkCode=") && !InStr(Vip, "https://www.roblox.com/games/1537690962?privateServerLinkCode="))
		w := 1, MsgBox("Invalid Vip Link!`n`nIt must start with:`nhttps://www.roblox.com/games/1537690962/Bee-Swarm-Simulator?privateServerLinkCode=",, "48 T5")

	Return w
}
GetPaths()
{
	global
	
	/*
	for k, v in ["pepper", "rose", "spider"]
	{
		Loop Files A_ScriptDir "\Imported\Paths\" v "\*.ahk"
		{
			fileName := A_LoopFileName
			fileContent := FileRead(A_LoopFileFullPath)
			Fields[fileName] := fileContent
		}
	}
	*/
}
GetPatterns()
{
	global
	PatternList := []

	text := FileRead(A_ScriptDir "\Imported\Patterns.ahk"), fileLines := StrSplit(text, "`n")
	for i, line in fileLines
	{
		cleanLine := StrReplace(Trim(line), "`r")
		if (RegExMatch(cleanLine, '^\s*([A-Za-z_]\w*)\s*\(\s*[^)]*\s*\)\s*$', &m) && InStr(cleanLine, "()"))
		{
			nextLine := StrReplace(Trim(fileLines[i+1]), "`r")
			if nextLine = "{"
				PatternList.Push(StrReplace(StrReplace(Trim(line), "`r"), "()"))
		}
	}

	PatternList.Push("Catcher")
	Return PatternList
}

SetSpeedVars()
{
	global

	movespeed := MoveSpeedNum
	both            := (Mod(movespeed*1000, 1265) = 0) || (Mod(Round((movespeed+0.005)*1000), 1265) = 0)
	hasty_guard     := (both || Mod(movespeed*1000, 1100) < 0.00001)
	gifted_hasty    := (both || Mod(movespeed*1000, 1150) < 0.00001)
	base_movespeed  := round(movespeed / (both ? 1.265 : (hasty_guard ? 1.1 : (gifted_hasty ? 1.15 : 1))), 0)
}

SaveSettings(ctrl, info)
{
	global

	if ctrl.Name = "Field"
	{
		options := ["Fuzzy 1", "Fuzzy 2", "Guiding 1", "Guiding 2"]
		if Ctrl.Text = "Spider"
			options.Push("Dropper 1", "Dropper 2", "Dropper 3", "Dropper 4")

		MainGui["AltRole"].Delete()
		MainGui["AltRole"].Add(options)
		if !options.Has(AltRole)
        	AltRole := options[1]
    	MainGui["AltRole"].Text := AltRole
		IniWrite(AltRole, "config.ini", "settings", "AltRole")
	}

	if InStr(ctrl.Name, "Vip") && Ctrl.Value != ""
	{
		if !InStr(Ctrl.Value, "https://www.roblox.com/games/1537690962/Bee-Swarm-Simulator?privateServerLinkCode=") && !InStr(Ctrl.value, "https://www.roblox.com/games/1537690962?privateServerLinkCode=")
		{
			ToolTip("Invalid link! It must start with:`nhttps://www.roblox.com/games/1537690962/Bee-Swarm-Simulator?privateServerLinkCode=")
			SetTimer(() => ToolTip(), -2500)

			MainGui[ctrl.Name "Text"].Opt("cRed")
		}

		else
			ToolTip(), MainGui[ctrl.Name "Text"].Opt("cGreen")
	}

	if ctrl.Name = "MoveSpeedNum"
		t := ctrl.Text, new := RegExReplace(t, "[^\d.]"), (new != t) && ctrl.Text := new

	%ctrl.Name% := ctrl.text

	IniWrite(ctrl.text, "config.ini", "settings", ctrl.Name)
}

GetOut(*)
{
	global
	if Reloading
		Return

	CloseMiscScripts()
	GetGUIPos()
	try Gdip_Shutdown(pToken)
	LoadingGui.Destroy()
	UpdateClientStatus("Disconnected")
	UpdateMacroStatus("Macro UI: Closed")
	SaveFullIni()
	ExitApp
}

;roblox
GetRobloxClientPos(hwnd?)
{
	global windowX, windowY, windowWidth, windowHeight
	if !IsSet(hwnd)
		hwnd := GetRobloxHWND()

	try
		WinGetClientPos &windowX, &windowY, &windowWidth, &windowHeight, "ahk_id " hwnd
	catch TargetError
		return windowX := windowY := windowWidth := windowHeight := 0
	else
		return 1
}

; Returns: hWnd = successful; 0 = window not found
GetRobloxHWND()
{
	if (hwnd := WinExist("Roblox ahk_exe RobloxPlayerBeta.exe"))
		return hwnd
	else if (WinExist("Roblox ahk_exe ApplicationFrameHost.exe"))
	{
		try
			hwnd := ControlGetHwnd("ApplicationFrameInputSinkWindow1")
		catch TargetError
			hwnd := 0
		return hwnd
	}

	else
		return 0
}

OpenRoblox(GetOffset:=0)
{
	try WinActivate GetRobloxHWND(), GetRobloxClientPos()
	(GetOffset) && YChange := GetYChange()
	Return 1
}

CloseRoblox()
{
	; if roblox exists, activate it and send Esc+L+Enter
	if (hwnd := GetRobloxHWND())
	{
		GetRobloxClientPos(hwnd)
		if (windowHeight >= 500) ; requirement for L to activate "Leave"
		{
			WinActivate "Roblox"
			SetKeyDelay 250
			send "{Esc}{L}{Enter}"
		}
		SetKeyDelay 20
		try WinClose "Roblox"
		Sleep 500
		try WinClose "Roblox"
		Sleep 4500 ;Delay to prevent Roblox Error Code 264
		try WinClose "Roblox"
	}
}
WaitForRobloxToClose()
{
	loop 10
	{
		if !GetRobloxClientPos()
			Return 1

		Sleep(100)
	}

	Return 0
}
OpenRobloxChat() => (Send("{/}"), Sleep(50), Send("{Enter}"), Sleep(100))

GetYChange()
{
	GetRobloxClientPos()
	Y := 0

	loop 3
	{
		pBMRegion := Gdip_BitmapFromScreen(windowX+windowWidth//2 "|" windowY "|100|100")
		if (Gdip_ImageSearch(pBMRegion, bmp["Pollen"],&out,,,,,2) = 1)
		{
			Y := (StrSplit(out, ",")[2]+4)-15
			Gdip_DisposeImage(pBMRegion)
			Break
		}
		Gdip_DisposeImage(pBMRegion)
	}
	Return (Y <= 0 ? 21 : Y)
}

DetectPollenPerSecond()
{
	global
	
	if !YChange
		YChange := GetYChange()

	pBMRegion := Gdip_BitmapFromScreen(windowX+windowWidth//2+195 "|" windowY+YChange+4 "|85|28")
	pEffect := Gdip_CreateEffect(5,-30,75), Gdip_BitmapApplyEffect(pBMRegion, pEffect), Gdip_BitmapConvertGray(pBMRegion)
	Result := Gdip_ImageSearch(pBMRegion, bmp["PollenWhiteFill"],,,,,,4)
	Gdip_DisposeImage(pBMRegion), Gdip_DisposeEffect(pEffect)
	
	Return !Result
}

CheckPollen()
{
	start := A_TickCount
	PollenCounter := 0
	loop 6
	{
		if DetectPollenPerSecond()
			PollenCounter++

		sleep(60)
	}

	Return (PollenCounter > 4 ? 1 : 0)
}

;movement related
/*
BackGroundScriptWalk(WalkCode, LoopSearch:=0, Image:="", variation:=0, aim := "fullscreen", CheckEnd:=1)
{
	global Walkpid, MoveUp, MoveLeft, MoveDown, MoveRight
	DetectHiddenWindows 1

	if WinExist("ahk_pid " Walkpid " ahk_class AutoHotkey")
		endWalk()

	;create the code format
	code :=
	(
	'
    	#SingleInstance Off
		#NoTrayIcon
		#Include "%A_ScriptDir%\library"
    	#Include "Gdip_all.ahk"
		#Include "Gdip_ImageSearch.ahk"
    	#Include "mscorrection.ahk"
		ProcessSetPriority("AboveNormal")
		KeyHistory 0
		ListLines 0
		OnExit(MsGetOut)

    	pToken := Gdip_Startup()
   		movespeed := ' movespeednum '
		MoveSpeedNum := ' movespeed '
    	both := (Mod(movespeed*1000, 1265) = 0) || (Mod(Round((movespeed+0.005)*1000), 1265) = 0)
    	hasty_guard := (both || Mod(movespeed*1000, 1100) < 0.00001)
    	gifted_hasty := (both || Mod(movespeed*1000, 1150) < 0.00001)
    	base_movespeed := round(movespeed / (both ? 1.265 : (hasty_guard ? 1.1 : (gifted_hasty ? 1.15 : 1))), 0)
		MoveUp := "SC011"
		MoveLeft := "SC01E"
		MoveDown := "SC01F"
		MoveRight := "SC020"
		TurnLeft := "SC033"
		TurnRight := "SC034"
		Space := "SC039"
		e := "SC012"
		YChange := ' GetYChange() '

		move()
		Return

		move()
		{
			send "{l down}"
			' WalkCode '
			send "{l up}"
		}

    	f8::
    	{
			global
			static key_states := Map(MoveUp, 0, MoveRight, 0, MoveLeft, 0, MoveDown, 0, e, 0, Space, 0)
			if A_IsPaused
			{
				for k,v in key_states
					if (v = 1)
						Send "{" k " down}"
			}

			else
			{
				for k,v in key_states
				{
					key_states[k] := GetKeyState(k)
					Send "{" k " up}"
				}
			}

			Pause -1
    	}

		MsGetOut(*)
		{
			send "{w up}{a up}{s up}{d up}{l up}"
			try Gdip_Shutdown(pToken)
		}

		GetYChange()
		{
			global
			GetRobloxClientPos()
			if WindowWidth = 0
				Return
			Y := 0

			loop 3
			{
				pBMRegion := Gdip_BitmapFromScreen(windowX+windowWidth//2 "|" windowY "|100|100")
				if (Gdip_ImageSearch(pBMRegion, MoveSpeedbitmaps["Pollen"],&out,,,,,2) = 1)
				{
					SplitArray := StrSplit(out, ",")
					if SplitArray.Length > 0
					{
						Y := ((SplitArray[2]+4)-15)
						Gdip_DisposeImage(pBMRegion)
						Break
					}
				}
				Gdip_DisposeImage(pBMRegion)
			}
			Return (Y <= 0 ? 0 : Y)
		}

		SetShiftLockState(State)
		{
			global
			GetRobloxClientPos()
			if WindowWidth = 0
				Return
			pBMRegion := Gdip_BitmapFromScreen(windowX+5 "|" windowY+windowHeight-54 "|50|50")
			ShiftLockState := Gdip_ImageSearch(pBMRegion, MoveSpeedbitmaps["ShiftLockOn"],,,,,,2)
			Gdip_DisposeImage(pBMRegion)

			if ((State && !ShiftLockState) || (!State && ShiftLockState))
				Send "{Shift}"
		}

		HyperSleep(ms)
		{
			static freq := (DllCall("QueryPerformanceFrequency", "Int64*", &f := 0), f)
			DllCall("QueryPerformanceCounter", "Int64*", &begin := 0)
			current := 0, finish := begin + ms * freq / 1000
			while (current < finish)
			{
				if ((finish - current) > 30000)
				{
					DllCall("Winmm.dll\timeBeginPeriod", "UInt", 1)
					DllCall("Sleep", "UInt", 1)
					DllCall("Winmm.dll\timeEndPeriod", "UInt", 1)
				}
				DllCall("QueryPerformanceCounter", "Int64*", &current)
			}
		}

		GetRobloxClientPos(hwnd?)
		{
			global windowX, windowY, windowWidth, windowHeight
			if !IsSet(hwnd)
				hwnd := GetRobloxHWND()

			try
				WinGetClientPos &windowX, &windowY, &windowWidth, &windowHeight, "ahk_id " hwnd
			catch TargetError
				return windowX := windowY := windowWidth := windowHeight := 0
			else
				return 1
		}

		; Returns: hWnd = successful; 0 = window not found
		GetRobloxHWND()
		{
			if (hwnd := WinExist("Roblox ahk_exe RobloxPlayerBeta.exe"))
				return hwnd
			else if (WinExist("Roblox ahk_exe ApplicationFrameHost.exe"))
			{
				try
					hwnd := ControlGetHwnd("ApplicationFrameInputSinkWindow1")
				catch TargetError
					hwnd := 0
				return hwnd
			}
			else
				return 0
		}
		Jump()
		{
			send "{space down}"
			HyperSleep(100)
			send "{space up}"
		}

		Glide(Key:=0)
		{
			if Key
				Send "{" Key " down}"

			loop 2
			{
				Jump()
				sleep(250)
			}

			if Key
			{
				Sleep(500)
				Send "{" Key " up}"
			}
		}

		nowUnix() => DateDiff(A_NowUTC, "19700101000000", "Seconds")
    '
	)

	;run it
	script := RunDynamicScript(code), Walkpid := script.ProcessID
	DetectHiddenWindows 0
	if !CheckEnd
		Return [1, 0, 0]

	KeyWait "l", "D T5 L"
	KeyWait "l", "T300 L"
	endwalk()

	Return 1 ;Return [Found, ImageSearch[2], ImageSearch[3]]
}

RunDynamicScript(script)
{
	exec := ComObject("WScript.Shell").Exec('"' A_AhkPath '" /script /force *')
	exec.StdIn.Write(script)
	exec.StdIn.Close()
	return exec
}

endwalk()
{
	global Walkpid
	DetectHiddenWindows 1
	try WinClose "ahk_class AutoHotkey ahk_pid " Walkpid
	DetectHiddenWindows 0
	Walkpid := ""
}
*/
EndTask(Pid)
{
	global

	try
	{
		DetectHiddenWindows 1
		WinClose "ahk_class AutoHotkey ahk_pid " Pid
		DetectHiddenWindows 0
		%Pid% := ""
	}
}
ReleaseKeys(excluded := "")
{
	global
	
	Click("Left", "Up")
	keys := [MoveUp, MoveDown, MoveLeft, MoveRight, "e", "l", "space", "shift"]

	for k, v in keys
	{
		if (v = excluded)
			Continue

		(v = "Shift") ? SetShiftLockState(0) : Send("{" v " up}")
	}
}
Jump()
{
	Send("{" Space " down}")
	HyperSleep(100)
	Send("{" Space " up}")
}

Glide(Key:=0)
{
	if Key
		Send "{" Key " down}"

	loop 2
	{
		Jump()
		sleep(250)
	}

	if Key
	{
		Sleep(500)
		Send "{" Key " up}"
	}
}
GlideKey(Key:=0)
{
	if Key
		Send "{" Key " down}"

	loop 2
		Jump(), Sleep(250)

	if Key
		Sleep(500), Send("{" Key " up}")
}

HyperSleep(ms)
{
	static freq := (DllCall("QueryPerformanceFrequency", "Int64*", &f := 0), f)
	DllCall("QueryPerformanceCounter", "Int64*", &begin := 0)
	current := 0, finish := begin + ms * freq / 1000
	while (current < finish)
	{
		if ((finish - current) > 30000)
		{
			DllCall("Winmm.dll\timeBeginPeriod", "UInt", 1)
			DllCall("Sleep", "UInt", 1)
			DllCall("Winmm.dll\timeEndPeriod", "UInt", 1)
		}
		DllCall("QueryPerformanceCounter", "Int64*", &current)
	}
}

;general functions
;//todo: add inv search
/*
InventorySearch(Item)
{
	pBMRegion := Gdip_BitmapFromScreen(windowX+125 "|" windowY+YChange+165 "|" 185 "|" windowHeight-YChange-165)
	hBM := Gdip_CreateHBITMAPFromBitmap(pBMRegion)
	Gdip_DisposeImage(pBMRegion)
	pIRandomAccessStream := HBitmapToRandomAccessStream(hBM)
	DllCall("DeleteObject", "Ptr", hBM)
	MsgBox(ocr(pIRandomAccessStream, "en-US"))
	Gdip_DisposeImage(pBMRegion)
	DllCall("psapi.dll\EmptyWorkingSet", "UInt", -1)
}
*/

;reset
CloseShops()
{
	pBMRegion := Gdip_BitmapFromScreen(windowX+windowWidth//2-100 "|" windowY+40 "|" 65 "|" 90)
	if (Gdip_ImageSearch(pBMRegion, bmp["LeaveShop"],,,,,,,,2) = 1)
		sendinput "{e}"
	Gdip_DisposeImage(pBMRegion)
}
CloseBeeMenu()
{
	pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" WindowHeight//2)
	if (Gdip_ImageSearch(pBMRegion, bmp["RedX"],&list,,,,,,,2) = 1)
		x := SubStr(list, 1, InStr(list, ",")-1), y := SubStr(list, InStr(list, ",")+1), MouseMove(windowX+x+5, windowY+y+5), Click("Left")
	Gdip_DisposeImage(pBMRegion)
}
CloseDialogue()
{
	pBMRegion := Gdip_BitmapFromScreen(windowX+windowWidth//2+100 "|" windowY+2*windowHeight//3 "|100|" WindowHeight//4+20)
	while (Gdip_ImageSearch(pBMRegion, bmp["ClickToContinue"],&list,,,,,,,2) && A_Index < 9)
		x := SubStr(list, 1, InStr(list, ",")-1), y := SubStr(list, InStr(list, ",")+1), MouseMove(windowX+windowWidth//2+100+x, windowY+2*windowHeight//3+y), Click("Left"), Sleep(250)
	Gdip_DisposeImage(pBMRegion)
}
CloseNoButtons()
{
	pBMRegion := Gdip_BitmapFromScreen(windowX+WindowWidth//2-200 "|" windowY+WindowHeight//2-50 "|" WindowWidth//2+200 "|" 200)
	While ((Gdip_ImageSearch(pBMRegion, bmp["No"],&list,,,,,,,2) || Gdip_ImageSearch(pBMRegion, bmp["Cancel"],&list,,,,,,,2)) && A_Index < 3)
		x := SubStr(list, 1, InStr(list, ",")-1), y := SubStr(list, InStr(list, ",")+1), MouseMove(windowX+WindowWidth//2-200+x, windowY+WindowHeight//2-50+y), Click("Left")
	Gdip_DisposeImage(pBMRegion)
}
ClosePerformanceStats()
{
	pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY+65 "|" windowWidth "|" 13)
	If ((Gdip_ImageSearch(pBMRegion, bmp["WhiteFill"],,,,,,,,6) = 0 && (Gdip_ImageSearch(pBMRegion, bmp["CPU"],,,,,,,,6) = 1 && Gdip_ImageSearch(pBMRegion, bmp["Mem"],,,,,,,,6) = 1 && Gdip_ImageSearch(pBMRegion, bmp["GPU"],,,,,,,,2) = 1 && Gdip_ImageSearch(pBMRegion, bmp["Sent"],,,,,,,,6) = 1)))
		sendinput "^{F7}"
	Gdip_DisposeImage(pBMRegion)
}
ClosePopups()
{
	/*
	Static Regions := Map(
		"CloseShops", [windowX+windowWidth//2-100 "|" windowY+40 "|" 65 "|" 90],
		"BeeMenu", [windowX "|" windowY "|" windowWidth "|" WindowHeight//2],
		"Dialogue", [windowX+windowWidth//2+100 "|" windowY+2*windowHeight//3 "|100|" WindowHeight//4+20],
		"NoButtons", [windowX+WindowWidth//2-200 "|" windowY+WindowHeight//2-50 "|" WindowWidth//2+200 "|" 200],
		"PerfStats", [windowX "|" windowY+65 "|" windowWidth "|" 13]
	)
	*/
	Click("Up"), SetShiftLockState(0), CheckJoinedFriendMessage()

	CloseShops()
	CloseBeeMenu()
	CloseDialogue()
	CloseNoButtons()
	ClosePerformanceStats()
	MenuLog("", 1)
	SetMouse()
}
DetectRespawn()
{
	YChange := GetYChange()
	loop 50
	{
		pBMRegion := Gdip_BitmapFromScreen(windowX+windowWidth//2-175 "|" windowY+YChange+40 "|" 350 "|" 60)
		if (Gdip_ImageSearch(pBMRegion, bmp["Make"],,,,,,,,2) || Gdip_ImageSearch(pBMRegion, bmp["E"],,,,,,,,2) || Gdip_ImageSearch(pBMRegion, bmp["MakeHoney"],,,,,,,,2))
		{
			Sleep(300)
			(A_Index < 15) && Sleep(5000)
			Gdip_DisposeImage(pBMRegion)
			Return 1
		}

		Gdip_DisposeImage(pBMRegion)
		Sleep(100)
	}

	Return 0
}
Reset(ConvertCheck := 1, Reset := 1)
{
	global bmp, YChange, HiveConfirmed, Ramp, SprinklerNotSet
	GetRobloxClientPos(), SprinklerNotSet := 0

	While !HiveConfirmed
	{
		OpenRoblox(), ClosePopups(), YChange := GetYChange()

		if Reset
			UpdateClientStatus("Resetting"), UpdateMacroStatus("Resetting: Attempt - " A_Index), Send("{Esc}"), Sleep(250), Send("r"), Sleep(250), Send("{Enter}"), Ramp := 0, SetYaw(0)
			
		if (!DetectRespawn())
		{
			if InStr(AltRole, "Dropper")
				Break
			else
				Continue
		}

		if InStr(AltRole, "Dropper")
			Break

		if CheckDisconnect()
		{
			HiveConfirmed := 1
			Break ;go straight to conv
		}

		(A_Index = 10) && CheckDisconnect(1)

		;check if nothing indicates that ur at hive
		pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY+40 "|" windowWidth "|" 90)
		if (Gdip_ImageSearch(pBMRegion, bmp["Make"],,,,,,,,2) != 1 && Gdip_ImageSearch(pBMRegion, bmp["E"],,,,,,,,2) != 1 && Gdip_ImageSearch(pBMRegion, bmp["MakeHoney"],,,,,,,,2) != 1)
		{
			Gdip_DisposeImage(pBMRegion)
			WalkToRamp()
			HiveConfirmed := 0, Ramp := 1
			Return
		}
		Gdip_DisposeImage(pBMRegion)

		region := windowX "|" windowY+3*windowHeight//4 "|" windowWidth "|" windowHeight//4
		sconf := windowWidth**2//3200

		loop 4 {
			sleep 270
			pBMScreen := Gdip_BitmapFromScreen(region), s := 0
			for i, k in ["hiveday", "hivenight", "hiveday-altUI", "hivenight-altUI", "hiveday-gifted", "hivenight-gifted", "hivenoshadow-day", "hivenoshadow-night", "hivenoshadow-gifted", "hivewing"] {
				s := Max(s, Gdip_ImageSearch(pBMScreen, bmp[k], , , , , , 4, , , sconf))
				if (s >= sconf) {
					Gdip_DisposeImage(pBMRegion)
					HiveConfirmed := 1
					Send("{. 4}{o 15}")
					(hivedown) && Sendinput("{PgUp}")
					Sleep(250)
					Break 2
				}
			}
			Gdip_DisposeImage(pBMScreen)
			Sendinput("{. 4}")
			if A_Index = 2
				hivedown := 1, send("{PgDn}")
		}
	}

	;conv: returns 1 if completed, 0 if not done
	Return 1
}
WalkToRamp()
{
	UpdateMacroStatus("Walking To: Ramp")
	SetShiftLockState(0)
	send("{o 10}{PgUp}"), SetYaw(7), sleep(100), Glide("w")
	walk(13, MoveUp)
	SetYaw(0)
	walk(3, MoveRight)
	Ramp := 1
}
SetMouse() => (GetRobloxClientPos(), Mousemove(windowX+WindowWidth//2, WindowY+WindowHeight//2))

GotoRamp()
{
	global
	HiveConfirmed := 0
	
	if !Ramp
	{
		UpdateMacroStatus("Walking To: Ramp")
		(Hiveslot = 2) && walk(9.25, MoveRight)
			
		if HiveSlot > 2
		{
			walk(0.25, MoveRight)
			(HiveSlot < 5 ? GlideKey("d") : (GlideKey("d"), Sleep(250), GlideKey("d")))
			walk(Mod(HiveSlot, 2) = 0 ? 8+(HiveSlot=6 ? 5.2 : 3) : HiveSlot-1.5, MoveRight)
		}

		walk(5.5, MoveUp)
		walk(7, MoveRight)
		Ramp := 1
	}
}
GotoCannon()
{
	global bmp
	GetRobloxClientPos()

	UpdateMacroStatus("Attempting: Cannon")

	loop 4
	{
		Jump()
		walk(1.5, MoveRight), walk(1.75, MoveUp)

		Start := nowUnix(), Repeat := 0

		While(nowUnix() - Start < 8)
		{
			Send "{" MoveRight " down}"
			if ((nowUnix() - Start > 4) && !Repeat) ;half way
				Jump(), Send("{" MoveRight " up}"), walk(2, MoveRight), walk(1.25, MoveUp), Repeat := 1

			pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY+40 "|" windowWidth "|" 90)
			if (Gdip_ImageSearch(pBMRegion, bmp["E"],,,,,,,,2) = 1)
			{
				Gdip_DisposeImage(pBMRegion)
				Send "{" MoveRight " up}"
				sleep(500)

				loop 6
				{
					pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY+40 "|" windowWidth "|" 90)
					if (Gdip_ImageSearch(pBMRegion, bmp["E"],,,,,,,,2) = 1)
					{
						Gdip_DisposeImage(pBMRegion)
						Return 1
					}
					Gdip_DisposeImage(pBMRegion)
					walk((A_Index > 3 ? 2 : 1.5), (A_Index > 3 ? MoveRight : MoveLeft))
					Sleep(250)
				}

				Break
			}

			Gdip_DisposeImage(pBMRegion)
			Sleep(20)
		}

		Send "{" MoveRight " up}"

		(A_Index = 3 && HiveSlot := 6)
		
		if (A_Index = 4)
		{
			CheckDisconnect(1)
			Return 0
		}

		;UpdateMacroStatus("Error: Attempting Cannon Again")
		reset(0)
		GotoRamp()
	}

	Return 0
}
CloseStickerIndex()
{
	pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY+175 "|" 300 "|" WindowHeight//2)
	if (Gdip_ImageSearch(pBMRegion, bmp["StickerX"],&out,,,,,2) = 1)
		x := SubStr(out, 1, InStr(out, ",")-1), y := SubStr(out, InStr(out, ",")+1), MouseMove(WindowX+x, WindowY+y+175), Click(), Sleep(250)

	Gdip_DisposeImage(pBMRegion)
	Return
}
MenuLog(tab:="", close:=1)
{
	global bitmaps
	OpenRoblox(1), CloseStickerIndex()
	static x := Map("itemmenu", 30, "questlog", 85, "beemenu", 140, "badgelist", 195, "settingsmenu", 250, "shopmenu", 305), open:=""
	MenuList := ["itemmenu", "questlog", "beemenu", "badgelist", "settingsmenu", "shopmenu"]

	if ((tab = "") || (close = 1))
	{
		if open
		{
			loop 5
			{
				for k, v in MenuList
				{
					pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY+YChange+72 "|350|80")
					if (Gdip_ImageSearch(pBMScreen, bmp[v], , , , , , 2) != 1) {
						Gdip_DisposeImage(pBMScreen)
						open := ""
						break
					}

					Gdip_DisposeImage(pBMScreen)
					MouseMove(windowX+x[k], windowY+YChange+120)
					Click(), SetMouse(), Sleep(300)
				}
			}
		}

		else
		{
			for k, v in x
			{
				loop 5
				{
					pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY+YChange+72 "|350|80")
					if (Gdip_ImageSearch(pBMScreen, bmp[k], , , , , , 2) != 1) {
						Gdip_DisposeImage(pBMScreen)
						break
					}

					Gdip_DisposeImage(pBMScreen)
					MouseMove(windowX+v, windowY+YChange+120)
					Click(), SetMouse(), Sleep(300)
				}
			}

			open := ""
		}
	}

	;//todo: add opening logic 
	else
	{

	}
}
;back pack
GetBagPercent()
{
	BagFilter := []

	if ((Bag := DetectBagPercent()) = 100)
	{
		loop 5
			BagFilter.Push(DetectBagPercent()), Sleep(200)

		for v in BagFilter
   	 		BagTotal += v

		Bag := (BagTotal-1)/BagFilter.length
	}

	Return Bag
}
DetectBagPercent()
{
	BackPack := 0, BackPackFilter := 0
	pBMRegion := Gdip_BitmapFromScreen(windowX+windowWidth//2+59 "|" windowY+YChange+6 "|" 220 "|" 1)
	pEffect := Gdip_CreateEffect(5,-30,75), Gdip_BitmapApplyEffect(pBMRegion, pEffect), Gdip_BitmapConvertGray(pBMRegion)
	StartPixel := Gdip_GetPixel(pBMRegion, 0, 0)

	loop 220
	{
		pixel := Gdip_GetPixel(pBMRegion, 0+A_Index-1, 0)
		if ((pixel != 4278190080 && (pixel = StartPixel)))
			BackPackFilter++

		else
			break
	}

	Gdip_DisposeImage(pBMRegion)
	Gdip_DisposeEffect(pEffect)
	BackPack := Round((BackPackFilter/220)*100)
	BackPack := (BackPack < 5) ? 0 : BackPack
	Return BackPack
}
SearchForImage(NameOfFile, v:=0, aim := "fullscreen")
{
	GetRobloxClientPos()

	PosX1 := (aim = "lowright" ? windowWidth//2 : aim = "right" ? windowWidth//2 : aim = "topright" ? windowWidth//2 : aim = "hive" ? windowWidth//4 : aim = "center" ? windowWidth//4 : windowX)
	PosY1 := (aim = "low" ? windowHeight//2 : aim = "lowright" ? windowHeight//2 : aim = "lowleft" ? windowHeight//2 : aim = "hive" ? (windowHeight//4)*3 : aim = "center" ? windowHeight//4 : windowY)
	PosX2 := (aim = "lowleft" ? windowWidth//2 : aim = "left" ? windowWidth//2 : aim = "highleft" ? windowWidth//2 : aim = "inventory" ? 300 : aim = "hive" ? PosX1*3 : aim = "center" ? PosX1*3 : windowWidth)
	PosY2 := (aim = "high" ? windowHeight//2 : aim = "highleft" ? windowWidth//2 : aim = "highleft" ? windowHeight//2 : aim = "topright" ? windowHeight//2 : aim = "buff" ? 150 : aim = "abovebuff" ? 30 : aim = "center" ? PosY1*3 : windowHeight)

	if (FileExist(A_ScriptDir "\images\" NameOfFile))
	{
		result := ImageSearch(&FoundX, &FoundY, windowX + PosX1, windowY + PosY1, windowX + PosX2, windowY + PosY2, "*" v " " A_ScriptDir "\images\" NameOfFile)
		Return [result, result = 1 ? FoundX : 0, result = 1 ? FoundY : 0]
	}
}
FindE()
{
	pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY+40 "|" windowWidth "|" 90)
	E := Gdip_ImageSearch(pBMRegion, bmp["E"],,,,,,,,2)
	Gdip_DisposeImage(pBMRegion)
	Return E
}
SetShiftLockState(State)
{
	pBMRegion := Gdip_BitmapFromScreen(windowX+5 "|" windowY+windowHeight-54 "|50|50")
	ShiftLockState := Gdip_ImageSearch(pBMRegion, bmp["ShiftLockOn"],,,,,,2)
	Gdip_DisposeImage(pBMRegion)

	if ((State && !ShiftLockState) || (!State && ShiftLockState))
		Send "{Shift}"
}
CheckDisconnectMessage()
{
	if windowWidth = 0
		Return 0

	pBMRegion := Gdip_BitmapFromScreen(windowX+windowWidth//2-100 "|" windowY+windowHeight//2-120 "|" 200 "|" 40)
	Disconnect := Gdip_ImageSearch(pBMRegion, bmp["Disconnected"],,,,,,2)
	Gdip_DisposeImage(pBMRegion)

	Return Disconnect
}
CheckDisconnect(ForceClose:=0, ClaimHive:=1)
{
	global
	GetPaths()
	OpenRoblox()

	if ForceClose
		CloseRoblox(), WaitForRobloxToClose()

	OpenRoblox()
	GetRobloxClientPos()

	if ((windowWidth = 0 || WinExist("Roblox Crash")) || CheckDisconnectMessage()) ;no roblox window open or dc message has shown
	{
		HiveConfirmed := 0, Ramp := 0, SprinklerNotSet := 0
		SetTimer(UseHotbar, 0), Gumdrop(0)
		UpdateMacroStatus("Detected: Disconnect - Rejoining"), UpdateClientStatus("Game: DC")

		loop 4 ;max 4 attempts
		{
			CloseRoblox(), WaitForRobloxToClose()
			try Run(linkcode := (RegexMatch(Vip, "i)linkcode=\d{32}", &join) ? "roblox://placeID=1537690962&" join[0] : Vip))
			if LoadIntoGame()
				Break

			(A_Index = 4) && CheckDisconnect(1)
		}

		OpenRoblox(1)
		if (!InStr(AltRole, "Dropper"))
		{
			(!ClaimHiveSlot()) && CheckDisconnect(1)
			HiveConfirmed := 1
		}

		ClosePopups()
		UpdateMacroStatus("Succesfully Reconnected and Claimed Hive"), UpdateClientStatus("Succesfully: Reconnected")
		SetYaw(0)
		Return 1
	}

	Return 0
}
ClaimHiveSlot(skip:=0)
{
	global bmp, YChange, HiveSlot
	GetRobloxClientPos()

	loop 2
	{
		send "{o 10}"
		MouseMove(WindowX+WindowWidth//2, WindowY+WindowHeight//2)
		
		walk(3.5, MoveRight)
		walk(20, MoveUp, MoveRight)

		loop 6
		{
			i := A_Index
			if (A_Index != skip)
			{
				if CheckJoinedFriendMessage()
					Sleep(500)
					
				pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY+40 "|" windowWidth "|" 90)
				if (FindE() && Gdip_ImageSearch(pBMRegion, bmp["ClaimHive"],,,,,,,,2) = 1)
				{
					Gdip_DisposeImage(pBMRegion)
					loop 12
					{
						pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY+40 "|" windowWidth "|" 90)
						if (Gdip_ImageSearch(pBMRegion, bmp["ClaimHive"],,,,,,,,2) = 0 && A_Index > 1)
						{
							HiveSlot := i
							IniWrite(HiveSlot, "config.ini", "settings", "HiveSlot")
							MainGui["HiveSlot"].value := HiveSlot
							Gdip_DisposeImage(pBMRegion)
							UpdateClientStatus("Claim Slot: " HiveSlot)
							Return HiveSlot
						}

						Send("{" e " down}"), Sleep(50), Send("{" e " up}")
						Gdip_DisposeImage(pBMRegion), Sleep(250)
					}
				}
			}

			Gdip_DisposeImage(pBMRegion)
			walk(8.5+(0.25*A_Index), MoveLeft)
		}

		Send("{Esc}"), Sleep(150), Send("r"), Sleep(150), Send("{Enter}"), sleep(8000)
	}

	Return 0
}
CheckJoinedFriendMessage()
{
	global

	FoundFriend := 0
	GetRobloxClientPos()	

	loop 5
	{
		pBMRegion := Gdip_BitmapFromScreen(windowX+windowWidth//2-200 "|" windowY+30 "|" 400 "|" 60)
		if (Gdip_ImageSearch(pBMRegion, bmp["JoinedFriend1"],&out,,,,,,,2) || Gdip_ImageSearch(pBMRegion, bmp["JoinedFriend2"],&out,,,,,,,2))
		{
			FoundFriend := 1
			SplitArray := StrSplit(out, ",")
			if (SplitArray.Length > 0)
				X := SplitArray[1], Y := SplitArray[2]

			MouseMove(windowX+windowWidth//2-200+X, windowY+30+Y)
			Click("Left")
			Sleep(100)
			MouseMove(WindowX+WindowWidth//2, WindowY+WindowHeight//2)
		}
		Gdip_DisposeImage(pBMRegion)
		Sleep(100)
	}

	Gdip_DisposeImage(pBMRegion)
	Return FoundFriend
}

LoadIntoGame()
{
	/*********************************************************************************************************
	stage 1 - wait for roblox to load up, if not, return 0 after a set time
	*********************************************************************************************************/

	;30 seconds max
	loop 30
	{
		if GetRobloxHWND()
		{
			OpenRoblox(), UpdateMacroStatus("Roblox: Opened")
			Break
		}

		If (A_Index = 30) {
			UpdateMacroStatus("Failed To: Load Roblox")
			Return 0
		}

		Sleep(1000)
	}

	/*********************************************************************************************************
	stage 2 - wait for potential loading screen or game laoded
	*********************************************************************************************************/

	;40 seconds max
	loop 40
	{
		OpenRoblox()
		if !GetRobloxClientPos()
		{
			UpdateMacroStatus("Disconnected While: Rejoining")
			Return 0
		}

		pBMRegion := Gdip_BitmapFromScreen(windowX+windowWidth//2-160 "|" windowY+WindowHeight//2 "|200|60")
		GameLoading := Gdip_ImageSearch(pBMRegion, bmp["Load"],,,,,,2), Gdip_DisposeImage(pBMRegion)
		if GameLoading
		{
			UpdateMacroStatus("Detected: Game Currently Loading")
			Break
		}

		pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY+51 "|" windowWidth "|50")
		ScienceBuff := Gdip_ImageSearch(pBMRegion, bmp["ScienceBuff"], , , , , , , , 2), Gdip_DisposeImage(pBMRegion)
		if (GetYChange() > 0 && ScienceBuff)
			Break

		Sleep(1000)
		Gdip_DisposeImage(pBMRegion)
	}

	/*********************************************************************************************************
	stage 3 - wait for game to finish loading
	*********************************************************************************************************/
	loop 30
	{
		OpenRoblox()
		if !GetRobloxClientPos()
		{
			UpdateMacroStatus("Disconnected While: Rejoining")
			Return 0
		}

		pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY+51 "|" windowWidth "|50")
		if (GetYChange() > 0 && Gdip_ImageSearch(pBMRegion, bmp["ScienceBuff"], , , , , , , , 2) = 1)
		{
			UpdateMacroStatus("Detected: Game Finished Loading")
			Gdip_DisposeImage(pBMRegion)
			Return 1
		}

		Gdip_DisposeImage(pBMRegion)
		sleep(1000)
	}

	Return 0
}
;gumdrops
Gumdrop(Mode)
{
	Global

	if (!Mode || (Gumdropping && Mode) || !Gumdrops)
	{
		SetTimer(SendGumdrops, 0), Gumdropping := 0
		Return
	}

	;set timer for gumdrops
	Timer := 200
	loop 6
		if (HotBar%A_Index% = "Gumdrops" && HotBarTimer%A_Index% > 0)
			Timer := HotBarTimer%A_Index%*1000

	;align drops
	AlignGumdrops()
	SetTimer(SendGumdrops, Timer), Gumdropping := 1
}

SendGumdrops() => Send(Gumdrops)

AlignGumdrops()
{
	if (!AlignDrops || GumdropsAligned || !Gumdrops)
		Return

	CurrentGummyMorph := GetGummyMorph()
	
	if AlignDrops = CurrentGummyMorph
		GumdropsNeeded := 0
	else
		GumdropsNeeded := (AlignDrops > CurrentGummyMorph ? (30-CurrentGummyMorph+AlignDrops)-30 : 30-CurrentGummyMorph+AlignDrops)

	if (GumdropsNeeded > 0 && GumdropsNeeded < 30)
	{
		loop GumdropsNeeded
			send("{" Gumdrops "}"), sleep(2100)

		GumdropsAligned := 1
	}
}

GetGummyMorph()
{
    GetRobloxClientPos()
    
    loop 30
    {
        if (ImageSearch(&FoundX, &FoundY, WindowX, WindowY+windowHeight-150, windowX+windowWidth, WindowY+windowHeight-50, "*30 " A_ScriptDir "\images\gummy" A_Index-1 ".png") = 1)
			Return A_Index-1
    }

	Return 0
}

/* old
StartGumdrops()
{
	Global

	if !Gumdrops
		Return

	OpenRoblox()

	;check if a timer is set
	Timer := 200
	loop 6
		if (HotBar%A_Index% = "Gumdrops" && HotBarTimer%A_Index% > 0)
			Timer := HotBarTimer%A_Index%*1000

	code :=
	(
	'
		#SingleInstance Off
		#NoTrayIcon	
		OnExit(GDGetOut)
		Gumdrops := ' Gumdrops '
		AlignDrops := ' AlignDrops '
		Timer := ' Timer '
		Start := A_TickCount

		' AlignGumdrops() '

		loop
		{
			send "{" Gumdrops "}"
			sleep(Timer)

			if (A_TickCount - Start > 3600000) ;safety - close after 1 hr
				ExitApp
		}

		GDGetOut(*)
		{
			ExitApp
		}
	'
	)

	script := RunDynamicScript(code), GumdropsPid := script.ProcessID
	StartedDrops := 1
}
*/
GotoLocation(Path) => (%Path%())

CheckRotation()
{
	pBMRegion := Gdip_BitmapFromScreen(windowX+WindowWidth*0.3 "|" windowY+WindowHeight*0.24 "|" 200 "|" 30)
	Egg := Gdip_ImageSearch(pBMRegion, bmp["EggShop"],,,,,,2), Gdip_DisposeImage(pBMRegion)

	if !Egg
		SetYaw(4)

	send "{PgUp 8}{PgDn 3}{o 10}"
}
GotoField(dc)
{
	(!dc && Reset()) ;reset
	UpdateClientStatus("Going: " Field), UpdateMacroStatus("Going: " Field)
	(!InStr(AltRole, "Dropper")) && GotoRamp() ;ramp if needed
	(InStr(AltRole, "Dropper") && (MovementType = "Cannon")) && WalkToRamp() ;ramp if movement=cannon for dropper
	((MovementType = "Cannon") && (Field != "Pepper")) && GotoCannon() ;cannon if needed
	(InStr(AltRole, "Dropper") && (MovementType = "Walk")) && CheckRotation() ;fix camera angle for droppers if needed

	GotoLocation("To" Field ((Field = "Spider" ? (InStr(AltRole, "Dropper") ? "Droppers" : "Fuzzy") : "")) MovementType) ;move to desired field
}
SetFieldPosition()
{
	global
	local cornerPattern := Pattern = "Corners" || Pattern = "CocoCombo"
	OpenRoblox()
	UpdateClientStatus("Setting: Pos")

	if Field = "Spider"
	{
		if (InStr(AltRole, "Dropper"))
			GotoLocation(StrReplace(AltRole, " "))

		else
		{
			;polinate pattern
			if cornerPattern
			{
				if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
					send("{. 3}"), walk(2, MoveUp), walk(1, MoveLeft)

				else
					walk(32.5, MoveDown, MoveRight), walk(1, MoveDown), walk(1.5, MoveRight), send("{,}")
			}

			if Pattern = "Center"
			{
				if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
					walk(10, MoveDown), walk(8.5, MoveRight), sleep(500), SetYaw(2), SetShiftLockState(1)

				else
					walk(10, MoveDown), walk(19, MoveRight), sleep(500), SetYaw(6), SetShiftLockState(1)
			}

			if Pattern = "Catcher"
				walk(12.5, MoveDown), walk(14, MoveRight)

			if ((Pattern != "Center") && !cornerPattern && (Pattern != "Catcher"))
				walk(8, MoveDown), walk(14, MoveRight)
		}
	}

	if Field = "Pepper"
	{
		if Pattern = "CocoCombo"
            Send "{PgUp 10}{o 10}"
        if cornerPattern
		{
			if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
				GotoLocation("PepperPollinateFuzzy1")

			else
				GotoLocation("PepperPollinateFuzzy2")
		}
	}

	if Field = "Rose"
	{
		if cornerPattern
		{
			if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
				GotoLocation("RosePollinateFuzzy1")

			else
				GotoLocation("RosePollinateFuzzy2")
		}

		else
			walk(14, MoveRight), walk(4, MoveUp)
	}

	Gumdrop(1)
	DodgeMobs()

	;sprinkler check here
	SprinklerNotSet := (cornerPattern ? 0 : CheckSprinkler())
	InField := !SprinklerNotSet
	if InField
		UpdateMacroStatus("Position Set")
	Return SprinklerNotSet
}

DodgeMobs()
{
	global bmp
	GetRobloxClientPos(), send("{PgUp 10}{o 10}")
	if (!InStr(AltRole, "Dropper") || Mobs = "Ignore")
		Return
		
	UpdateMacroStatus("Dodging Mobs")
	loop 7
	{
		pBMRegion := Gdip_BitmapFromScreen(WindowX "|" WindowY "|" WindowWidth "|" WindowHeight)
		
		if (Gdip_ImageSearch(pBMRegion, bmp["MobHealthBar"], &out, , , , , 2) = 1)
			Jump(), Sleep(1400)

		Gdip_DisposeImage(pBMRegion)
	}

	Return
}
Health_Detection(ScreenShot := 0)
{
    global bmp
    Health := 0, FoundHealth := 0, Pixels := 0, Damage := 0

    GetRobloxClientPos()
    pBMRegion := Gdip_BitmapFromScreen(WindowX "|" WindowY "|" WindowWidth "|" WindowHeight)

    if (Gdip_ImageSearch(pBMRegion, bmp["MobHealthBar"], &out, , , , , 2) = 1)
	{
        SplitArray := StrSplit(out, ",")
        if (SplitArray.Length > 0)
		{
            HealthX := SplitArray[1]
            HealthY := SplitArray[2]
            OriginalX := HealthX
            OriginalY := HealthY
        }

        loop WindowWidth // 2
		{
            f := Gdip_GetPixel(pBMRegion, HealthX, HealthY)
            if (f = 4280280900 || f = 4281104185 || f = 4282151590 || f = 4282400832 || f = 4290849827 || f = 4287850319) ; ARGB colors for green health bar
			{
                FoundHealth := 1
                Pixels++
                HealthX++
            }

            if (f = 4285207322) ; damage starts here because no more health left
			{
                Damage := HealthX
                loop WindowWidth // 2
				{
                    f := Gdip_GetPixel(pBMRegion, Damage, HealthY)
                    if (f = 4285207322)
                        Damage++
					
					else
                        break 2
                }
            }

            ;/**************************************************************************************
            ; Next part attempts to find the healthbar again in case mob moves, jumps
            ; At the moment, not sure if this is needed but keeping it because it just adds a few milliseconds
            ; Won't add comments for this part of the code
            /*
            if (FoundHealth = 0) {
                NoHealth := 1
                loop 2 {
                    CurrentIndex := A_Index
                    NewY := HealthY
                    NewX := HealthX
                    Dir := (CurrentIndex = 1) ? WindowHeight // 2 : WindowWidth // 2
                    loop Dir {
                        Y := (CurrentIndex = 1) ? NewY + 1 : NewY - 1
                        X := (CurrentIndex = 1) ? NewX + 1 : NewX - 1
                        NewY := Y
                        NewX := X
                        f := Gdip_GetPixel(pBMRegion, NewX, NewY)
                        if (f = 4280280900 || f = 4281104185 || f = 4282151590 || f = 4282400832 || f = 4290849827) {
                            NoHealth := 0
                            HealthY := NewY
                            HealthX := NewX
                            break 2
                        }
                    }
                }
                if (NoHealth = 1) {
                    break
                }
            }
            */
            ;\**************************************************************************************
        }
    }

    DamageDealth := ((Damage - HealthX) > 0) ? Damage - HealthX : 0 ; only add damage to the healthbar if there is actually any damage dealt
    HealthbarLength := (HealthX - OriginalX) + DamageDealth ; total healthbar length of mob
    Health := Round((HealthX - OriginalX) / HealthbarLength * 100) ; calculate the health

    if (Health > 0 && ScreenShot)
	{
        Save := Gdip_SaveBitmapToFile(Gdip_BitmapFromScreen(WindowX + OriginalX "|" WindowY + OriginalY "|" HealthbarLength "|" 22), "SS.jpg")
        ;SetStatus("Health Image (" Health "%)", "Not Always Accurate", 0, 1, , "Save")
        FileDelete("SS.jpg")
    }

	Gdip_DisposeImage(pBMRegion)
    Return Health
}
MoveToPlanter()
{
    GetRobloxClientPos()

    MoveH()
	MoveV()

	send "{a up}{d up}{w up}{s up}"
}
MoveH()
{
	while (A_Index < 200)
	{
		if FindE()
			Break
			
		pBMRegion := Gdip_BitmapFromScreen(WindowX "|" WindowY "|" WindowWidth "|" WindowHeight)
		if (Gdip_ImageSearch(pBMRegion, bmp["PlanterBar"], &list, , , , , 2) = 1)
		{
			x := WindowX+SubStr(list, 1, InStr(list, ",")-1), y := WindowY+SubStr(list, InStr(list, ",")+1)
			px := Abs(x-(windowWidth//2)+75)
			if (px >= 50 && px <= 100)
				Break
		}

		if x < Floor(windowWidth / 2.14)
			send "{a down}"
		else if x > Floor(windowWidth / 1.88)
			send "{d down}"
		
		Walk_(0.1)
		if (Mod(A_Index, 10) = 0)
			send "{a up}{d up}"

		Sleep(20)
		Gdip_DisposeImage(pBMRegion)
	}

	send "{a up}{d up}"
	Gdip_DisposeImage(pBMRegion)
}
MoveV()
{
	while (A_Index < 200)
	{
		if FindE()
			Break

		pBMRegion := Gdip_BitmapFromScreen(WindowX "|" WindowY "|" WindowWidth "|" WindowHeight)
		if (Gdip_ImageSearch(pBMRegion, bmp["PlanterBar"], &list, , , , , 2) = 1)
		{
			x := WindowX+SubStr(list, 1, InStr(list, ",")-1), y := WindowY+SubStr(list, InStr(list, ",")+1)
			px := Abs(y-(WindowHeight//2))
			if (px >= 0 && px <= 100)
				Break
		}

		if y < Floor(WindowHeight / 2.14)
			send "{w down}"
		else if y > Floor(WindowHeight / 1.88)
			send "{s down}"
		
		Walk_(0.1)
		if (	(A_Index, 10) = 0)
			send "{w up}{s up}"

		Sleep(20)
		Gdip_DisposeImage(pBMRegion)
	}

	send "{w up}{s up}"
	Gdip_DisposeImage(pBMRegion)
}
CheckSprinkler()
{
	send "{1}"
	Sprinkler := 0
	loop 5
	{
		pBMRegion := Gdip_BitmapFromScreen(windowX+windowWidth-300 "|" windowY "|" 300 "|" windowHeight)
		Sprinkler := Gdip_ImageSearch(pBMRegion, bmp["Standing"],,,,,,2)
		Gdip_DisposeImage(pBMRegion)
		if Sprinkler
			Break

		Sleep(100)
	}

	Gdip_DisposeImage(pBMRegion)
	Return Sprinkler
}
ExecuteRole()
{
	global

	OpenRoblox(), Click("Left", "Down")

	if InStr(AltRole, "Dropper")
		MouseMove(windowX+windowWidth//2, WindowY+windowHeight//2), UseHotbar(), Sleep(2000) ;prevent dc

	else
	{
		;BUFF USAGE
		SetTimer(UseHotbar, 500)
		try %Pattern%()
		finally SetTimer(UseHotbar, 0)
		if SprinklerNotSet
			return 1
		if Pattern = "CocoCombo"
			Click("Left", "Up")
		else
			MoveToSat()

		if (GetBagPercent() >= 95)
			UseHotbar("Micro-Converter"), Sleep(250)

		if Pattern != "CocoCombo" && CheckPollen()
		{
			SprinklerNotSet := 1
			Return 1
		}
	}
}

MoveToSat()
{
	Click("Left", "Up")
	if SatAlignType = "Off"
		Return

	Return PerformSaturatorMovement()
}
FindSaturator(&x, &y, wx:=0, wy:=0, ww:=windowWidth, wh:=windowHeight)
{
	for k, v in ["SaturatorEmpty", "SaturatorFuzzy", "SaturatorNight", "SaturatorSnowStorm"]
	{
		pBMRegion := Gdip_BitmapFromScreen(wx "|" wy "|" ww "|" wh)
		if (Gdip_ImageSearch(pBMRegion, bmp[v], &out,,,,, 5) = 1)
		{
			Gdip_DisposeImage(pBMRegion)
			x := wx+(SubStr(out, 1, InStr(out, ",")-1)), y := wy+(SubStr(out, InStr(out, ",")+1))
			Return 1
		}

		Gdip_DisposeImage(pBMRegion)
	}

	Return 0
}
PerformSaturatorMovement()
{
	local Turned := 0
	GetRobloxClientPos()

	if SatAlignType = "Closest"
	{
		if FindSaturator(&x, &y)
		{
			loop Round(windowWidth//200)
			{
				if FindSaturator(&ClosestSatX, &ClosestSatY, WindowX+(windowWidth//2)-(100*A_Index), WindowY+((windowHeight//2)-((windowHeight//((windowWidth//2)//100))*A_Index)//2), WindowX+(windowWidth//2)+(100*A_Index), WindowY+((windowHeight//2)+((windowHeight//((windowWidth//2)//100))*A_Index)//2))
				{
					if FindSaturator(&OutputVarX, &OutputVarY, WindowX+ClosestSatX-50, WindowY+ClosestSatY-40, WindowX+ClosestSatX+100, WindowY+ClosestSatY+50)
					{
						MoveTowardsSat(OutputVarX, OutputVarY), Sleep(100), send("{a up}{d up}{w up}{s up}")

						if FindSaturator(&x, &y, WindowX+windowWidth//2-50, WindowY+windowHeight//2-40, 150, 150)
							Return 1

						(Turned && Send("{PgUp 10}"))

						continue
					}
				}

				else
				{
					if (Mod(A_Index, Round(windowWidth//600)) = 0)
						Turned := 1, Send("{PgDn" (A_Index = 50 ? 2 : A_Index = 100 ? 3 : 4) "}")
				}
			}
		}
	}

	else
	{
		while(FindSaturator(&OutputVarX, &OutputVarY) && A_Index < 200)
		{
			if (FindSaturator(&outx, &outy, WindowX+windowWidth//2-50, WindowY+windowHeight//2-40, 150, 150))
			{
				send "{w up}{a up}{s up}{d up}"
				Return 1
			}

			MoveTowardsSat(OutputVarX, OutputVarY)

			if ((Mod(A_Index, 5) = 0) && SatAlignType = "Fast")
				Send "{a up}{d up}{w up}{s up}"	

			if (SatAlignType = "Slow")
				Sleep(75), Send("{a up}{d up}{w up}{s up}")
		}

		Send "{a up}{d up}{w up}{s up}"
		Return 0
	}

	send "{w up}{a up}{s up}{d up}"
	Return 0
}

MoveTowardsSat(OutputVarX, OutputVarY)
{
	Send (OutputVarX < WindowX + windowWidth / 2.14) ? "{a down}"
		: (OutputVarX > WindowX + windowWidth / 1.88) ? "{d down}" : ""

	Send (OutputVarY < WindowY + windowHeight / 2.14) ? "{w down}"
		: (OutputVarY > WindowY + windowHeight / 1.88) ? "{s down}" : ""
}

HandleBuff(obj)
{
	global

	if (!IsObject(obj) || !obj.has("action") || !InField || (nowUnix() - LastStarHotbar < 45))
		Return 0

	item := obj["data"]["item"]

	UseHotbar((item = "All" ? 0 : item), 1)
	LastStarHotbar := nowUnix()
	Return 1
}

/*
UseHotbar(Item:=0, Star:=0)
{
	global

	loop 6
	{
		i := A_Index+1
		if ((Star && UseOnStar) || ((HotBar%i% != "None") && !Star && !UseOnStar && (HotBarTimer%i% > 0 && HotBarTimer%i% != "") && ((nowUnix()-LastHotBarTimer%i% > HotBarTimer%i%))))
		{
			if (Gumdrops && (item = "Gumdrops"))
				Continue
			
			if (HotBar%i% = Item || !Item || (Star && UseOnStar))
			{
				Send("{" A_Index+1 "}"), LastHotBarTimer%i% := nowUnix(), Sleep(50)
				Return 1
			}
		}
	}

	Return 0
}
*/

UseHotbar(Item:=0, Star:=0)
{
	global
	
	loop 6
	{
		i := A_Index+1
		if (CheckStarBuffs(Star, i, HotBar%i%)
		|| CheckHotBarTime(HotBarTimer%i%, LastHotBarTimer%i%, HotBar%i%)
		|| CheckSpecificHotbarItem(HotBar%i%, Item))
		{
			if (Gumdrops && (item = "Gumdrops")) ;ignore gumdrops in hotbar if they are already set to auto
				Continue

			Send("{" A_Index+1 "}"), LastHotBarTimer%i% := nowUnix(), Sleep(50)
		}
	}
}

CheckSpecificHotbarItem(HotBar, Item) => (Item && (HotBar = Item))
CheckStarBuffs(Star, Hotbar, HotBarItem) => (Star && HotBarOnStar%Hotbar% && HotBarItem != "None")
CheckHotBarTime(HotBarTimer, LastHotBarTimer, HotBar) => ((HotBar != "None") && (HotBarTimer > 0 && HotBarTimer != "") && (nowUnix()-LastHotBarTimer > HotBarTimer))

nowUnix() => DateDiff(A_NowUTC, "19700101000000", "Seconds")

/*************************************************************
* @description: OCR with UWP API
* @author malcev, teadrinker
* @url https://www.autohotkey.com/boards/viewtopic.php?t=72674
*************************************************************/
HBitmapToRandomAccessStream(hBitmap) {
	static IID_IRandomAccessStream := "{905A0FE1-BC53-11DF-8C49-001E4FC686DA}"
			, IID_IPicture            := "{7BF80980-BF32-101A-8BBB-00AA00300CAB}"
			, PICTYPE_BITMAP := 1
			, BSOS_DEFAULT   := 0
			, sz := 8 + A_PtrSize * 2

	DllCall("Ole32\CreateStreamOnHGlobal", "Ptr", 0, "UInt", true, "PtrP", &pIStream:=0, "UInt")

	PICTDESC := Buffer(sz, 0)
	NumPut("uint", sz
		, "uint", PICTYPE_BITMAP
		, "ptr", hBitmap, PICTDESC)

	riid := CLSIDFromString(IID_IPicture)
	DllCall("OleAut32\OleCreatePictureIndirect", "Ptr", PICTDESC, "Ptr", riid, "UInt", false, "PtrP", &pIPicture:=0, "UInt")
	; IPicture::SaveAsFile
	ComCall(15, pIPicture, "Ptr", pIStream, "UInt", true, "UIntP", &size:=0, "UInt")
	riid := CLSIDFromString(IID_IRandomAccessStream)
	DllCall("ShCore\CreateRandomAccessStreamOverStream", "Ptr", pIStream, "UInt", BSOS_DEFAULT, "Ptr", riid, "PtrP", &pIRandomAccessStream:=0, "UInt")
	ObjRelease(pIPicture)
	ObjRelease(pIStream)
	Return pIRandomAccessStream
}

CLSIDFromString(IID, &CLSID?) {
	CLSID := Buffer(16)
	if res := DllCall("ole32\CLSIDFromString", "WStr", IID, "Ptr", CLSID, "UInt")
	throw Error("CLSIDFromString failed. Error: " . Format("{:#x}", res))
	Return CLSID
}

ocr(file, lang := "FirstFromAvailableLanguages")
{
	static OcrEngineStatics, OcrEngine, MaxDimension, LanguageFactory, Language, CurrentLanguage:="", BitmapDecoderStatics, GlobalizationPreferencesStatics
	if !IsSet(OcrEngineStatics)
	{
		CreateClass("Windows.Globalization.Language", ILanguageFactory := "{9B0252AC-0C27-44F8-B792-9793FB66C63E}", &LanguageFactory)
		CreateClass("Windows.Graphics.Imaging.BitmapDecoder", IBitmapDecoderStatics := "{438CCB26-BCEF-4E95-BAD6-23A822E58D01}", &BitmapDecoderStatics)
		CreateClass("Windows.Media.Ocr.OcrEngine", IOcrEngineStatics := "{5BFFA85A-3384-3540-9940-699120D428A8}", &OcrEngineStatics)
		ComCall(6, OcrEngineStatics, "uint*", &MaxDimension:=0)
	}
	text := ""
	if (file = "ShowAvailableLanguages")
	{
		if !IsSet(GlobalizationPreferencesStatics)
			CreateClass("Windows.System.UserProfile.GlobalizationPreferences", IGlobalizationPreferencesStatics := "{01BF4326-ED37-4E96-B0E9-C1340D1EA158}", &GlobalizationPreferencesStatics)
		ComCall(9, GlobalizationPreferencesStatics, "ptr*", &LanguageList:=0)   ; get_Languages
		ComCall(7, LanguageList, "int*", &count:=0)   ; count
		loop count
		{
			ComCall(6, LanguageList, "int", A_Index-1, "ptr*", &hString:=0)   ; get_Item
			ComCall(6, LanguageFactory, "ptr", hString, "ptr*", &LanguageTest:=0)   ; CreateLanguage
			ComCall(8, OcrEngineStatics, "ptr", LanguageTest, "int*", &bool:=0)   ; IsLanguageSupported
			if (bool = 1)
			{
				ComCall(6, LanguageTest, "ptr*", &hText:=0)
				b := DllCall("Combase.dll\WindowsGetStringRawBuffer", "ptr", hText, "uint*", &length:=0, "ptr")
				text .= StrGet(b, "UTF-16") "`n"
			}
			ObjRelease(LanguageTest)
		}
		ObjRelease(LanguageList)
		return text
	}
	if (lang != CurrentLanguage) or (lang = "FirstFromAvailableLanguages")
	{
		if IsSet(OcrEngine)
		{
			ObjRelease(OcrEngine)
			if (CurrentLanguage != "FirstFromAvailableLanguages")
				ObjRelease(Language)
		}
		if (lang = "FirstFromAvailableLanguages")
			ComCall(10, OcrEngineStatics, "ptr*", OcrEngine)   ; TryCreateFromUserProfileLanguages
		else
		{
			CreateHString(lang, &hString)
			ComCall(6, LanguageFactory, "ptr", hString, "ptr*", &Language:=0)   ; CreateLanguage
			DeleteHString(hString)
			ComCall(9, OcrEngineStatics, "ptr", Language, "ptr*", &OcrEngine:=0)   ; TryCreateFromLanguage
		}
		if (OcrEngine = 0)
		{
			msgbox 'Can not use language "' lang '" for OCR, please install language pack.'
			ExitApp
		}
		CurrentLanguage := lang
	}
	IRandomAccessStream := file
	ComCall(14, BitmapDecoderStatics, "ptr", IRandomAccessStream, "ptr*", &BitmapDecoder:=0)   ; CreateAsync
	WaitForAsync(&BitmapDecoder)
	BitmapFrame := ComObjQuery(BitmapDecoder, IBitmapFrame := "{72A49A1C-8081-438D-91BC-94ECFC8185C6}")
	ComCall(12, BitmapFrame, "uint*", &width:=0)   ; get_PixelWidth
	ComCall(13, BitmapFrame, "uint*", &height:=0)   ; get_PixelHeight
	if (width > MaxDimension) or (height > MaxDimension)
	{
		msgbox 'Image is to big - ' width 'x' height '.`nIt should be maximum - ' MaxDimension ' pixels'
		ExitApp
	}
	BitmapFrameWithSoftwareBitmap := ComObjQuery(BitmapDecoder, IBitmapFrameWithSoftwareBitmap := "{FE287C9A-420C-4963-87AD-691436E08383}")
	ComCall(6, BitmapFrameWithSoftwareBitmap, "ptr*", &SoftwareBitmap:=0)   ; GetSoftwareBitmapAsync
	WaitForAsync(&SoftwareBitmap)
	ComCall(6, OcrEngine, "ptr", SoftwareBitmap, "ptr*", &OcrResult:=0)   ; RecognizeAsync
	WaitForAsync(&OcrResult)
	ComCall(6, OcrResult, "ptr*", &LinesList:=0)   ; get_Lines
	ComCall(7, LinesList, "int*", &count:=0)   ; count
	loop count
	{
		ComCall(6, LinesList, "int", A_Index-1, "ptr*", &OcrLine:=0)
		ComCall(7, OcrLine, "ptr*", &hText:=0)
		buf := DllCall("Combase.dll\WindowsGetStringRawBuffer", "ptr", hText, "uint*", &length:=0, "ptr")
		text .= StrGet(buf, "UTF-16") "`n"
		ObjRelease(OcrLine)
	}
	Close := ComObjQuery(IRandomAccessStream, IClosable := "{30D5A829-7FA4-4026-83BB-D75BAE4EA99E}")
	ComCall(6, Close)   ; Close
	Close := ComObjQuery(SoftwareBitmap, IClosable := "{30D5A829-7FA4-4026-83BB-D75BAE4EA99E}")
	ComCall(6, Close)   ; Close
	ObjRelease(IRandomAccessStream)
	ObjRelease(BitmapDecoder)
	ObjRelease(SoftwareBitmap)
	ObjRelease(OcrResult)
	ObjRelease(LinesList)
	return text
}

CreateClass(str, interface, &Class)
{
	CreateHString(str, &hString)
	GUID := CLSIDFromString(interface)
	result := DllCall("Combase.dll\RoGetActivationFactory", "ptr", hString, "ptr", GUID, "ptr*", &Class:=0)
	if (result != 0)
	{
		if (result = 0x80004002)
			msgbox "No such interface supported"
		else if (result = 0x80040154)
			msgbox "Class not registered"
		else
			msgbox "error: " result
	}
	DeleteHString(hString)
}

CreateHString(str, &hString)
{
	DllCall("Combase.dll\WindowsCreateString", "wstr", str, "uint", StrLen(str), "ptr*", &hString:=0)
}

DeleteHString(hString)
{
	DllCall("Combase.dll\WindowsDeleteString", "ptr", hString)
}

WaitForAsync(&Object)
{
	AsyncInfo := ComObjQuery(Object, IAsyncInfo := "{00000036-0000-0000-C000-000000000046}")
	loop
	{
		ComCall(7, AsyncInfo, "uint*", &status:=0)   ; IAsyncInfo.Status
		if (status != 0)
		{
			if (status != 1)
			{
				ComCall(8, AsyncInfo, "uint*", &ErrorCode:=0)   ; IAsyncInfo.ErrorCode
				msgbox "AsyncInfo status error: " ErrorCode
				ExitApp
			}
			break
		}
		sleep 10
	}
	ComCall(8, Object, "ptr*", &ObjectResult:=0)   ; GetResults
	ObjRelease(Object)
	Object := ObjectResult
}
Send_WM_COPYDATA(StringToSend, TargetScriptTitle)
; This function sends the specified string to the specified window and returns the reply.
; The reply is 1 if the target window processed the message, or 0 if it ignored it.
{
    CopyDataStruct := Buffer(3*A_PtrSize)  ; Set up the structure's memory area.
    ; First set the structure's cbData member to the size of the string, including its zero terminator:
    SizeInBytes := (StrLen(StringToSend) + 1) * 2
    NumPut( "Ptr", SizeInBytes  ; OS requires that this be done.
          , "Ptr", StrPtr(StringToSend)  ; Set lpData to point to the string itself.
          , CopyDataStruct, A_PtrSize)
    Prev_DetectHiddenWindows := A_DetectHiddenWindows
    Prev_TitleMatchMode := A_TitleMatchMode
    DetectHiddenWindows True
    SetTitleMatchMode 2
    TimeOutTime := 4000  ; Optional. Milliseconds to wait for response from receiver.ahk. Default is 5000
    ; Must use SendMessage not PostMessage.
    RetValue := SendMessage(0x004A, 0, CopyDataStruct,, TargetScriptTitle,,,, TimeOutTime) ; 0x004A is WM_COPYDATA.
    DetectHiddenWindows Prev_DetectHiddenWindows  ; Restore original setting for the caller.
    SetTitleMatchMode Prev_TitleMatchMode         ; Same.
    return RetValue  ; Return SendMessage's reply back to our caller.
}

;Discord
ConnectToBot(*) => (MainGui["ConnectBtn"].text := "Connecting...", (SendMessageToDiscord("Connected To: Discord") = 200 ? MsgBox("Succesfully Connected",, "T5") MainGui["ConnectBtn"].text := "Connected✅" : MsgBox("Failed To Connect",, "T5") MainGui["ConnectBtn"].text := "Connect"), StartRemoteControl())

StartRemoteControl()
{
	global

	if (!BotToken || !StrLen(ChannelID) = 19)
		Return

	Run('"' A_ScriptDir '\library\RemoteControl.ahk" "' ChannelID '" "' BotToken '')
}
SendMessageToDiscord(Message)
{
	if (!BotToken || !StrLen(ChannelID) = 19)
		Return

	Message := StrSplit(Message, ":"), (Message.Length > 0 ? Message := "**" Message[1] ":**" Message[2] : Message)
	payload_json := ('{"embeds": [{"description": "' Message ' ","color": "000000"}]}'), contentType := "application/json"

	try
	{
		HttpRequest := ComObject("WinHttp.WinHttpRequest.5.1")
		HttpRequest.Option[9] := 2720
		HttpRequest.Open("POST", "https://discord.com/api/v10//channels/" ChannelID "/messages", 1)
		HttpRequest.SetRequestHeader("User-Agent", "DiscordBot (AHK, " A_AhkVersion ")")
		HttpRequest.SetRequestHeader("Authorization", "Bot " BotToken)
		HttpRequest.SetRequestHeader("Content-Type", contentType)
		HttpRequest.SetTimeouts(0, 60000, 120000, 30000)
		HttpRequest.Send(payload_json)
		HttpRequest.WaitForResponse()
		response := HttpRequest.ResponseText, status := HttpRequest.Status
	}

	Return status
}

GetNewDiscordMessages(AfterId)
{
    global
    DiscordApiEndpoint := "https://discord.com/api/v10/channels/" ChannelID "/messages?limit=1"

    if (AfterId != "")
        DiscordApiEndpoint .= "&after=" AfterId

    try
    {
        HttpRequest := ComObject("WinHttp.WinHttpRequest.5.1")
        HttpRequest.Open("GET", DiscordApiEndpoint, false)
        HttpRequest.SetRequestHeader("User-Agent", "DiscordBot (AHK, " . A_AhkVersion . ")")
        HttpRequest.SetRequestHeader("Authorization", "Bot " . BotToken)
        HttpRequest.SetRequestHeader("Content-Type", "application/json")
        HttpRequest.Send()
        Status := HttpRequest.Status
        Response := HttpRequest.ResponseText

        if (Status = 200)
        {
            Messages := Jxon_Load(&Response)
            return Messages
        }
    }
}

GetNewMessages()
{
    global
    RecentMessages := GetNewDiscordMessages(AfterId)
    if IsObject(RecentMessages)
    {
        for _, Message in RecentMessages
        {
            AfterId := Message["id"]
            Message := Message["content"]

            Return Message
        }
    }
}

SendMessageToChannel(Message, color := 255, Id:="")
{
    if (!BotToken || !StrLen(ChannelID) = 19)
        Return

    Message := StrSplit(Message, ":"), (Message.Length > 0 && Message := "**" Message[1] ":**" Message[2])
    payload_json := "{" (Id != "" ? Chr(34) "message_reference" Chr(34) ": {" Chr(34) "message_id" Chr(34) ": " Chr(34) Id Chr(34) "}," : "") Chr(34) "embeds" Chr(34) ": [{" Chr(34) "description" Chr(34) ": " Chr(34) Message Chr(34) "," Chr(34) "color" Chr(34) ": " Chr(34) color Chr(34) "}]}", contentType := "application/json"
    try
    {
        HttpRequest := ComObject("WinHttp.WinHttpRequest.5.1")
        HttpRequest.Option[9] := 2720
        HttpRequest.Open("POST", "https://discord.com/api/v10//channels/" ChannelID "/messages", 1)
        HttpRequest.SetRequestHeader("User-Agent", "DiscordBot (AHK, " A_AhkVersion ")")
        HttpRequest.SetRequestHeader("Authorization", "Bot " BotToken)
        HttpRequest.SetRequestHeader("Content-Type", contentType)
        HttpRequest.SetTimeouts(0, 60000, 120000, 30000)
        HttpRequest.Send(payload_json)
        HttpRequest.WaitForResponse()
        response := HttpRequest.ResponseText, status := HttpRequest.Status
    }

    Return status
}
SetVar(wParam, lParam, msg, hwnd)
{
	global
	critical

	StringAddress := NumGet(lParam, 2*A_PtrSize, "Ptr")
    Message := StrSplit(StrGet(StringAddress), ",")
	if Message.Length = 2
	{
		var := Message[1], val := Message[2]
		for ctrl in MainGui
		{
			if ctrl.Name = var
			{
				if (IsInteger(val) && var != "HiveSlot" && var != "Gumdrops")
					MainGui[var].value := val

				else
					MainGui[var].text := val

				if (!IsInteger(val) && MainGui[var].text != val)
				{
					try MainGui[var].value := val
					if (MainGui[var].value != val)
					{
						PossibleValues := ControlGetItems(MainGui[var])
						for k, v in PossibleValues
							values .= v "\n"

						UpdateMacroStatus("Error: Cannot changed " var " to " val "\n\n**__Possible Values For " var " Include__**\n" values)
						Return 1
					}
				}

				%var% := val
				IniWrite(val, "config.ini", "settings", Message[1])
				UpdateMacroStatus("Succesfully: changed " var " to " val)
				Return 1
			}
		}

		UpdateMacroStatus("Failed To: Changed " Message[1] " To " val)
	}
	
	else
		UpdateMacroStatus("Failed To: Changed " Message[1] " To " val)

	Return 1
}

ShowBotSettings(*)
{
	for k, v in AltDiscordBotSettings
		loop 2
			MainGui[v (A_Index = 2 ? "Text" : "")].visible := 1

	for k, v in AltDiscordWebhookSettings
		MainGui[v].visible := 0
}

ShowWebhookSettings(*)
{
	for k, v in AltDiscordBotSettings
		loop 2
			MainGui[v (A_Index = 2 ? "Text" : "")].visible := 0


	for k, v in AltDiscordWebhookSettings
		MainGui[v].visible := 1
}

;combo
SetYaw(dir)
{
    static rotation := 0
    if (rotation = dir)
        return

    diff := Mod(dir - rotation + 8, 8)  ; clockwise distance 0-7

    if (diff <= 4 && diff > 0)
        Send "{, " diff "}"
    else if (diff > 4)
        Send "{. " 8 - diff "}"

    rotation := dir
}

StartComboDetection()
{
	global
	DllCall("QueryPerformanceFrequency", "int64*", &freq := 0)

	winW := 1920
	winH := 1080

	combo_session := OpenCv(A_ScriptDir "\algorithms\runtime\opencv_algos.dll", winW, winH, EnvGet("BSS_LEGACY_OPENCV_KEY"))
	combo_session.SetHomography(REF_POINTS_STUDS, REF_POINTS_PIXELS)

	combo_session.SetUndistortParams(-0.095829999999999999, 1.5,,, true)
	hwnd := GetRobloxHWND()
	GetRobloxClientPos(hwnd)
	WinMove(A_ScreenWidth / 2 - winW / 2, 0, winW, winH, "ahk_id " hwnd)
	WinActivate("ahk_id " hwnd)
	send "{o 10}{PgUp 11}"
	Sleep(50)
	send "{PgDn}"
	targetFPS := 30
	frameTime := 1000 / targetFPS

	missFrames := 0
	maxMissFrames := targetFPS * 2.5

	SetTimer(DeetctCombo, frameTime)
}

DeetctCombo()
{
	global

	DllCall("QueryPerformanceCounter", "int64*", &tFrameStart := 0)
	combo_session.ComboMain(frameTime, maxMissFrames)
	DllCall("QueryPerformanceCounter", "int64*", &tFrameEnd := 0)
	elapsed := (tFrameEnd - tFrameStart) * 1000 / freq
}