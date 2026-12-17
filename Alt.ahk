#MaxThreads 255
#Requires AutoHotkey v2.0
#SingleInstance Force

;libs
#Include "%A_ScriptDir%\library"
#Include "Gdip_All.ahk"
#Include "Gdip_ImageSearch.ahk"
#Include "Functions.ahk"
#Include "%A_ScriptDir%\library\mscorrection.ahk"
#Include "%A_ScriptDir%\library\_JXON.ahk"
#Include "%A_ScriptDir%\library\bitmaps.ahk"
#Include "%A_ScriptDir%\library\Class_CNG.ahk"
#Include "%A_ScriptDir%\library\ColorButton.ahk"
#Include "%A_ScriptDir%\library\OpenCV.ahk"
#Include "%A_ScriptDir%\library\CoconutCombo.ahk"
#Include "%A_ScriptDir%\library\Sockets.ahk"
;#Include "%A_ScriptDir%\library\BuffMonitor.ahk"
#Include "%A_ScriptDir%\Imported\Patterns.ahk"
#Include "%A_ScriptDir%\Imported\Paths.ahk"
;#Include "%A_ScriptDir%\images\BuffBitmaps.ahk"

#Warn VarUnset, Off
OnError (e, mode) => (mode = "Return") ? -1 : 0

SetWorkingDir A_ScriptDir
CoordMode "Mouse", "Screen"
CoordMode "Pixel", "Screen"
CoordMode "ToolTip", "Screen"
SendMode "Event"

Token := BotToken := "", LastMessageID := "", Messages := "", ids := "", PremiumVer := 0, debugging := 0, version := "v1.0", Verified := 0
CloseMiscScripts()
if !debugging ;testing
	Verified := 1

;remote control
OnMessage(0x5558, f1)
OnMessage(0x5559, f2)
OnMessage(0x5560, f3)
OnMessage(0x5561, f4)
OnMessage(0x004A, SetVar)

SocketClient := "", Connected := 0
Connect(ip, port) {
    global SocketClient, Connected
    try
		SocketClient := Client(ip, port)
	catch as e {
        SetNetworkStatus("Client", e.Message)
		return
	}
	SocketClient.isConnected := 1, Connected := 1
    SetNetworkStatus("Client", "Connected")
}

NetworkAddress := IniRead("config.ini", "Networking", "Address", "127.0.0.1:12345")
addr := StrSplit(NetworkAddress, ":")
SetTimer(Connect.Bind(addr[1], addr[2]), -1)
    
if A_ScreenDPI != 96
{
    MsgBox(
        "Your display scaling is not set to 100% (96 DPI)." 
        . "`n`nThis script is designed to run at 100% scaling and may not work correctly."
        . "`n`nPlease set Windows display scaling to 100% and restart the script.",
        "Display Scaling Warning",
        "Icon! T5",
    )
}

/*
CheckMacroUpdate()
{
	global version
	try {
		http := ComObject("WinHttp.WinHttpRequest.5.1")
		http.Open("GET", "https://api.github.com/repos/ayaan929/Boost-Macro-Updates/releases/latest")
		http.Send()

		if (http.Status != 200)
			return

		json := http.ResponseText
		data := Jxon_Load(&json)

		latest := data["tag_name"]
		latest := "frgoujh"

		if (latest != version)
		{
			for asset in data["assets"]
			{
				if asset.Has("browser_download_url")
				{
					downloadURL := asset["browser_download_url"]
					break
				}
			}
			MsgBox(downloadURL)
		}
	}
}
*/

;CheckMacroUpdate()

Init()
ReleaseKeys()
bitmaps := bmpInit(A_ScriptDir "\images")
bitmaps.CaseSense := 0
SetTrayMenu()
MacroHotkeys("Off")
MainGui := Gui("+Border +OwnDialogs +border +minsize50x30 +lastfound", "Alt Macro")
MainGui.OnEvent("Close", GetOut)
MainGui.SetFont("s9 cDefault norm")
MainGui.Add("Button", "x5 y175 w60 h20 -Wrap vStartButton", "Start (F1)").OnEvent("Click", f1).SetRounded()
MainGui.Add("Button", "x70 y175 w60 h20 -Wrap vPauseButton", "Pause (F2)").OnEvent("Click", f2).SetRounded()
MainGui.Add("Button", "x135 y175 w60 h20 -Wrap vStopButton", "Stop (F3)").OnEvent("Click", f3).SetRounded()
MainGui.Add("Button", "x200 y175 w60 h20 -Wrap vDropButton", "Drop (F4)").OnEvent("Click", f4).SetRounded()
MainGui.Add("Button", "x265 y175 w50 h20 -Wrap vDiscordButton", "Discord").OnEvent("Click", (*) => Run("https://discord.gg/WjGjSywC")).SetRounded()
MainGui["UpdateButton"].SetColor(0xF59E0B, 0xffffff), MainGui["UpdateButton"].visible := 0

hTab := (TabCtrl := MainGui.Add("Tab", "x0 y-1 w490 h240 -Wrap", ["Main", "HotBars", "Status"])).Hwnd
SendMessage(0x1331, 0, 107, , hTab)

TabCtrl.UseTab("Main")
MainGui.SetFont("s9 norm")
MainGui.Add("GroupBox", "x7 y23 w149 h147 vHostConnectBox", "Alt Settings")
MainGui.Add("GroupBox", "x160 y23 w152 h147 vHostConnectBox", "Field Settings")
MainGui.Add("Button", "x110 y21 w17 h17 vSettingsPrevPage", "<").OnEvent("Click", SettingsPrevPage)
MainGui.Add("Button", "x130 y21 w17 h17 vSettingsNextPage", ">").OnEvent("Click", SettingsNextPage)
MainGui.Add("Button", "x265 y21 w17 h17 vPrevPage", "<").OnEvent("Click", PrevPage)
MainGui.Add("Button", "x285 y21 w17 h17 vNextPage", ">").OnEvent("Click", NextPage)
MainGui["PrevPage"].enabled := 0, MainGui["SettingsPrevPage"].enabled := 0

;set 1
MainGui.Add("Text", "x14 y42 vMoveSpeedNumText", "MoveSpeed:").Focus()
MainGui.Add("Edit", "x13 y60 w63 h22 vMoveSpeedNum").OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x89 y42 vVipText", "Vip Link:")
MainGui.Add("Edit", "x88 y60 w61 h22 vVip").OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x14 y85 vGumdropsText", "Gumdrops:")
MainGui.Add("DropDownList", "x13 y100 w60 vGumdrops", ["0", "1", "2", "3", "4", "5", "6", "7"]).OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x89 y85 vAlignDropsText", "Align Drops:")
MainGui.Add("DropDownList", "x88 y100 w60 vAlignDrops", ["0", "8", "16", "24", "29"]).OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x14 y125 vCommunicationTypeText", "I/O Method:")
MainGui.Add("DropDownList", "x14 y140 w63 vCommunicationType Disabled", ["Sockets", "Files"]).OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x89 y125 vHiveSlotText", "HiveSlot:")
MainGui.Add("DropDownList", "x88 y140 w60 vHiveSlot", ["1", "2", "3", "4", "5", "6"]).OnEvent("Change", SaveSettings)

;set 2
(MainGui.Add("Button", "x18 y43 w65 h20 vBotBtn Hidden", "Bot").OnEvent("Click", ShowBotSettings)), MainGui["BotBtn"].SetRounded()
(MainGui.Add("Button", "x85 y43 w65 h20 vWebhookBtn Hidden", "Webhook").OnEvent("Click", ShowWebhookSettings)), MainGui["WebhookBtn"].SetRounded()

MainGui.Add("Text", "x17 y67 vBotTokenText Hidden", "Bot Token").OnEvent("Change", SaveSettings)
MainGui.Add("Edit", "x17 y82 w130 h18 vBotToken Password Hidden").OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x17 y106 vChannelIDText Hidden", "Channel ID").OnEvent("Change", SaveSettings)
MainGui.Add("Edit", "x17 y121 w130 h18 vChannelID Hidden").OnEvent("Change", SaveSettings)
(MainGui.Add("Button", "x40 y144 w90 h20 vConnectBtn Hidden", "Connect").OnEvent("Click", ConnectToBot)), MainGui["ConnectBtn"].SetRounded()

;set 3
MainGui.SetFont("s11 norm w700 underline bold")
MainGui.Add("Text", "x25 y100 vWebhookText Hidden", "Not Implemented")
MainGui.SetFont("s9 norm")

;set 1
MainGui.Add("Text", "x171 y42 vFieldText", "Main Field:")
MainGui.Add("DropDownList", "x170 y60 w60 vField", ["Spider", "Pepper", "Rose"]).OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x246 y42 vAltRoleText", "Alt Role:")
MainGui.Add("DropDownList", "x245 y60 w60 vAltRole", AltRoleOptions).OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x171 y85 vPatternText", "Pattern:")
;["Center", "Diamond", "E_lol", "Lines", "ModDiamond", "Pollinate", "Snake", "Squares",  "DiagonalSquare", "SquaresV2", "Supercat"]
MainGui.Add("DropDownList", "x170 y100 w70 vPattern", GetPatterns()).OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x246 y85 vMovementTypeText", "Movement:")
MainGui.Add("DropDownList", "x245 y100 w60 vMovementType", ["Walk", "Cannon"]).OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x171 y125 vSatAlignTypeText", "Sat Align:")
MainGui.Add("DropDownList", "x170 y140 w60 vSatAlignType", ["Off", "Closest", "Fast", "Slow"]).OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x246 y125 vComboText", "Catch Combo")
MainGui.Add("DropDownList", "x245 y140 w60 vCombo", ["Enabled", "Disabled"]).OnEvent("Change", SaveSettings)
MainGui["Combo"].Text := Combo

;set 2
MainGui.Add("Text", "x171 y42 vSetPlanterText", "Set Planter:").visible := 0
MainGui.Add("DropDownList", "x170 y60 w60 vSetPlanter Disabled", ["Locked", "None", "Paper", "Ticket", "Sticker", "Festive", "Plastic", "Candy", "RedClay", "BlueClay", "Tacky", "Pesticide", "Petal", "HeatTreated", "Hydroponic", "PlanterOfPlenty"]).OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x246 y42 vMobsText", "When Mobs:").visible := 0
MainGui.Add("DropDownList", "x245 y60 w60 vMobs", ["Ignore", "Jump"]).OnEvent("Change", SaveSettings)
MainGui.Add("Text", "x171 y85 vGuidingText", "Guiding:").visible := 0
MainGui.Add("DropDownList", "x170 y100 w60 vGuiding Disabled", ["Rotate", "Announce", "Locked"]).OnEvent("Change", SaveSettings)

TabCtrl.UseTab("HotBars")
MainGui.Add("GroupBox", "x7 y25 w310 h50", "Hotbars")
MainGui.Add("GroupBox", "x7 y78 w310 h92 vHotbarSettingsText", "Settings")
MainGui.Add("GroupBox", "x162 y93 w150 h70 vHotbarTimersText", "Option")

loop 6
	MainGui.Add("Button", "x" (50*A_Index)-38 " y42 w50 h25 vHotbar" A_Index+1, "Slot " A_Index+1).OnEvent("Click", ShowHotBar), MainGui["Hotbar" A_Index+1].SetColor(0xF8F8F8, 0x000000, 1, 0x000000)

MainGui.Add("Text", "x30 y105 +BackgroundTrans vInventoryItemText", "Inventory Item:")
MainGui.Add("DropDownList", "x30 y125 w115 h100 vItem", ["None", "Gumdrops","Coconut","Stinger","Snowflake","Micro-Converter","Honeysuckle","Whirligig","Field Dice","Smooth Dice","Loaded Dice","Jelly Beans","Red Extract","Blue Extract","Glitter","Glue","Oil","Enzymes","Tropical Drink","Purple Potion","Super Smoothie","Box-O-Frogs","Cloud Vial","Pink Balloon","Red Balloon","White Balloon","Black Balloon"]).OnEvent("Change", SaveHotbar)
MainGui.Add("Text", "x175 y113 +BackgroundTrans vSetTimerText", "Set Timer (s):")
MainGui.Add("Edit", "x254 y111 w52 +Border vHotBarTimer", "0").OnEvent("Change", SaveHotbarTimers)
MainGui.Add("CheckBox", "x175 y139 +BackgroundTrans vHotBarOnStar", "Use Hotbar On Star").OnEvent("Click", SaveHotbarTimers)
MainGui.SetFont("s11 norm w700 underline bold")
MainGui.Add("Text", "x30 y110 +BackgroundTrans vHotbarSelectText", "Select a hotbar to configure its settings")
;MainGui.Add("Text", "x175 y137 +BackgroundTrans vSetHotkeyText", "Set Hotkey:")
;MainGui.Add("Hotkey", "x255 y135 w50 +BackgroundTrans vHotBarHotkey", "None")
MainGui.SetFont("s9 norm w700")
SetBuffsMode(0)

TabCtrl.UseTab("Status")
MainGui.SetFont("s9 norm")
MainGui.Add("GroupBox", "x7 y25 w150 h145", "Status")
MainGui.Add("Button", "x107 y23 h19", "Clear").OnEvent("Click", (*) => ClearStatus())
MainGui.Add("Text", "x13 y43 w140 r11 +BackgroundTrans -Wrap vStatus")
MainGui.Add("GroupBox", "x165 y25 w150 h145", "Networking")
MainGui.Add("Text", "x171 y43 w140 h150 r11 +BackgroundTrans vNetworkStatus")
MainGui.Add("Edit", "x190 y113 w100 r1 vNetworkAddress", IniRead("config.ini", "Networking", "Address", "127.0.0.1:12345")).OnEvent("Change", (ctrl, *) => IniWrite(ctrl.value, "config.ini", "Networking", "Address"))
MainGui.Add("Button", "x195 y140 w90 h20 vSocketConnectionButton", "Connect").OnEvent("Click", (*) => (MainGui["SocketConnectionButton"].text := "Connecting...", addr := StrSplit(MainGui["NetworkAddress"].value, ":"), Connect(addr[1], addr[2]), MainGui["SocketConnectionButton"].text := "Connect", MainGui["SocketConnectionButton"].Redraw()))

controlVars := ["MoveSpeedNum", "Vip", "Gumdrops", "AlignDrops", "CommunicationType", "HiveSlot", "Field", "AltRole", "Pattern", "MovementType", "SatAlignType", "SetPlanter", "Mobs", "Guiding", "BotToken", "ChannelID"]
for k, v in controlVars
{
    MainGui[v].Text := %v%

    if v ~= "SetPlanter|Mobs|Guiding"
        MainGui[v].visible := 0, MainGui[v].SetRounded()
}

MainGui.Show("x" MainGuiXValue " y" MainGuiYValue " w320 h200")
UpdateMacroStatus("Macro UI: Opened")
UpdateClientStatus("Macro UI: Opened"), UpdateMacroStatus((Connected ? "Connected To Host Server" : "Waiting For Host Server"))
SetNetworkStatus("Client", (Connected ? "Connected" : "Not Connected"))
MacroHotkeys("On")
Return

;hks
*~f1::f1()
*~f2::f2()
*~f3::f3()
*~f4::f4()

f1(*)
{
    global
	local tFrameStart := 0, tFrameEnd := 0
	if !Verified
		Return
	
	Started := 1, UpdateClientStatus("Starting"), UpdateMacroStatus("Macro: Starting")
    GetPaths(), GetPatterns(), CheckWarnings(), ReleaseKeys()
	;main loop
	loop
	{
		dc := CheckDisconnect()
    	if (dc || A_Index = 1 || SprinklerNotSet)
		{
            YChange := GetYChange()
			GotoField((dc ? 1 : (A_Index = 1) ? 0 : 0))
			if SetFieldPosition()
				Continue
		}

		UpdateClientStatus("Gathering")	
		((Combo = "Enabled") && (Pattern != "CocoCombo") && (A_Index = 1)) && StartComboDetection()
		ExecuteRole()
	}
}
f2(*)
{
	global
	if (!Started || !Verified) ;macro isnt stareted
		Return

	DetectHiddenWindows 1
	if (A_IsPaused)
   	{
		OpenRoblox()

        if StartedDrops
		    Gumdrop(1)

        for k, v in [MoveUp, MoveDown, MoveLeft, MoveRight]
            if GetKeyState(v)
                Send "{" v " down}"

		UpdateClientStatus("UnPaused"), UpdateMacroStatus("Macro: UnPaused")
	}

   	else
	{
        ReleaseKeys("shift")
		UpdateClientStatus("Paused"), UpdateMacroStatus("Macro: Paused")
		Gumdrop(0)
	}

	DetectHiddenWindows 0
   	Pause -1
}
f3(*)
{
    global
	if !Verified
		Return
	Reloading := 1
	CloseMiscScripts()
	GetGUIPos()
	LoadingGui.Destroy()
	UpdateClientStatus("Restarting"), UpdateMacroStatus("Macro UI: Closed")
    SaveFullIni()
	Reload()
}
f4(*)
{
	global ToggleGumdrops, InField, Verified
	if !Verified
		Return
	OpenRoblox(), InField := 1
	Gumdrop(ToggleGumdrops), SetTimer(UseHotbar, (ToggleGumdrops ? 1000 : 0)), UpdateMacroStatus((ToggleGumdrops ? "Macro: Gumdropping" : "Macro: Stopped Gumdropping")), ToggleGumdrops := !ToggleGumdrops
}

f5::
{
	
}