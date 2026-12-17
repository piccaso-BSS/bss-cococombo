#SingleInstance Off
#NoTrayIcon
#Include "%A_ScriptDir%\Gdip_all.ahk"
#Include "%A_ScriptDir%\Gdip_ImageSearch.ahk"
#Include "%A_ScriptDir%\_JXON.ahk"

OnExit(RemoteGetOut)

ChannelID := A_Args[1]
BotToken := A_Args[2]
AfterId := "", Messages := ""

SendMessageToDiscord("Started: Remote Control")

;main loop
loop
{
    NewestMessage := GetNewMessages()
    (InStr(NewestMessage, "?") || InStr(NewestMessage, "!")) && CheckCommands(NewestMessage, AfterID)
    sleep(250)
}

;Commands
CheckCommands(NewestMessage, AfterID)
{
    global
    params := StrSplit(StrLower(StrReplace(StrReplace(NewestMessage, "?"), "!")), " ")
    switch params[1]
    {
        case "start", "f1":
            if WinExist("Alt Macro")
                SendMessageToDiscord("Starting: Macro", 255, AfterID), PostMessage(0x5558)
            
            else
                SendMessageToDiscord("Missing: Macro", 16711680, AfterID)

        case "pause", "unpause", "f2":
            if WinExist("Alt Macro")
                SendMessageToDiscord(params[1] "ing: Macro", 255, AfterID), PostMessage(0x5559)
            
            else
                SendMessageToDiscord("Missing: Macro", 16711680, AfterID)

        case "stop", "reload", "restart", "f3":
            if WinExist("Alt Macro")
                SendMessageToDiscord("Reloading: Macro", 255, AfterID), PostMessage(0x5560)

            else
                SendMessageToDiscord("Missing: Macro", 16711680, AfterID)

        case "gumdrop", "gumdrops", "startgumdrop", "startgumdrops", "f4":
            if WinExist("Alt Macro")
                PostMessage 0x5561

            else
                SendMessageToDiscord("Missing: Macro", 16711680, AfterID)

        case "set", "change":
            if WinExist("Alt Macro")
                if params.Length > 2
                    Send_WM_COPYDATA(params[2] "," params[3] (params.Length = 4 ? (params[4] ? " " params[4] : "") : ""), "Alt Macro")

                else
                    SendMessageToDiscord("Missing: Value", 16711680, AfterID)
            else
                SendMessageToDiscord("Missing: Macro", 16711680, AfterID)

        default:
            SendMessageToDiscord("Unrecognized: Command - " params[1], 16711680, AfterID)
    }
}

;Discord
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

SendMessageToDiscord(Message, color := 255, Id:="")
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

Send_WM_COPYDATA(StringToSend, TargetScriptTitle)
{
    CopyDataStruct := Buffer(3*A_PtrSize)
    SizeInBytes := (StrLen(StringToSend) + 1) * 2
    NumPut( "Ptr", SizeInBytes
        , "Ptr", StrPtr(StringToSend)
        , CopyDataStruct, A_PtrSize)
    Prev_DetectHiddenWindows := A_DetectHiddenWindows
    Prev_TitleMatchMode := A_TitleMatchMode
    DetectHiddenWindows True
    SetTitleMatchMode 2
    TimeOutTime := 4000
    RetValue := SendMessage(0x004A, 0, CopyDataStruct,, TargetScriptTitle,,,, TimeOutTime) ; 0x004A is WM_COPYDATA.
    DetectHiddenWindows Prev_DetectHiddenWindows
    SetTitleMatchMode Prev_TitleMatchMode
    return RetValue
}

RemoteGetOut(*)
{
    ExitApp
}