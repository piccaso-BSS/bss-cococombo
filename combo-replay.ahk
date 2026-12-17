#Requires AutoHotkey v2.0
try {
    Field := "Spider"
    token := Gdip_Startup()
    bitmaps := bmpInit(A_ScriptDir "\images")
    msg := Gdip_CreateBitmapFromFile(A_ScriptDir "\replay-frames\kick-message.png")
    ring := Gdip_CreateBitmapFromFile(A_ScriptDir "\replay-frames\ring.png")
    for y in [52,158] {
        line := Gdip_CloneBitmapArea(msg, 0,y,486,30)
        if !HasCoconutComboToast(line)
            throw Error("Missed message at " y)
    }
    scene := Gdip_CreateBitmap(1495,1048)
    g := Gdip_GraphicsFromImage(scene)
    Gdip_DrawImage(g,ring,300,200,270,181)
    for source in [ring,scene] {
        target := FindCoconutLanding(source)
        if !target
            throw Error("Missed ring")
        Gdip_GetImageDimensions(source,&w,&h)
        x := Round(w*target.x), y := Round(h*target.y)
        FileAppend("Detected " x "," y "`n","*")
        if Abs(x-(w=270?135:435))>35 || Abs(y-(w=270?98:298))>30
            throw Error("Off center")
    }
    for size in [135, 80] {
        frame := Gdip_CreateBitmap(1495,1048)
        graphics := Gdip_GraphicsFromImage(frame)
        Gdip_DrawImage(graphics,ring,940,305,size,Round(size*181/270))
        target := FindCoconutLanding(frame)
        if !target || Abs(target.x*1495-940-size/2)>size/4 || Abs(target.y*1048-305-size/3)>size/4
            throw Error("Missed smaller target, crop width " size " at " (target ? Round(target.x*1495) "," Round(target.y*1048) : "none"))
        Gdip_DeleteGraphics(graphics), Gdip_DisposeImage(frame)
    }
    Field := "Pepper"
    alt := Gdip_CreateBitmapFromFile(A_ScriptDir "\replay-frames\alt-85.jpg")
    target := FindCoconutLanding(alt)
    if !target || Abs(target.x*1280-405)>18 || Abs(target.y*688-420)>18
        throw Error("Wrong target on alt x5 frame: " (target ? Round(target.x*1280) "," Round(target.y*688) : "miss"))
    step := CoconutSteeringStep(target,1280,688)
    if !step || step.first != "a"
        throw Error("Expected leftward steering toward x5")
    empty := Gdip_CreateBitmapFromFile(A_ScriptDir "\replay-frames\alt-10.jpg")
    if stray := FindCoconutLanding(empty)
        throw Error("False ring (shell " (!!FindCoconutShell(empty,1280,688)) ") on blocked view: " Round(stray.x*1280) "," Round(stray.y*688))
    FileAppend("Alt x5 target: " Round(target.x*1280) "," Round(target.y*688) "`n","*")
    latest := Gdip_CreateBitmapFromFile(A_ScriptDir "\replay-frames\alt-new-35.jpg")
    point := FindCoconutLanding(latest)
    if !point || Abs(point.x*1280-648)>35 || Abs(point.y*688-250)>35 || CoconutSteeringStep(point,1280,688).first != "w"
        throw Error("Missed forward movement on new x6 frame")
    motion := {keys:"",since:A_TickCount,x:0,y:0}, commands := []
    for direction in ["w","w","w","wa","a",""]
        SetCoconutKeys(motion,direction,(cmd) => commands.Push(cmd))
    if commands.Length != 4 || commands[1] != "{w down}" || commands[2] != "{a down}" || commands[3] != "{w up}" || commands[4] != "{a up}"
        throw Error("Held-key transition regression")
    FileAppend("New x6 frame: forward`n","*")
    watch := {since:0}
    if CoconutCollectionStalled(watch,true,1000) || CoconutCollectionStalled(watch,true,8999) || !CoconutCollectionStalled(watch,true,9000) || CoconutCollectionStalled(watch,false,9001)
        throw Error("Field recovery grace period regression")
    again := FindCoconutLanding(latest,point)
    if !again || Abs(again.x-point.x)>0.025 || Abs(again.y-point.y)>0.025
        throw Error("Tracking window coordinate regression")
    newest := Gdip_CreateBitmapFromFile(A_ScriptDir "\replay-frames\pepper-x9.jpg")
    windowWidth := 1280, windowHeight := 688
    target := FindCoconutLanding(newest)
    if !target || Abs(target.x*1280-470)>25 || Abs(target.y*688-317)>25
        throw Error("Missed x9 label in Pepper")
    anchors := CaptureCoconutCorner(newest)
    shifted := Gdip_CreateBitmap(1280,688)
    graphics := Gdip_GraphicsFromImage(shifted)
    Gdip_DrawImage(graphics,newest,24,-16,1280,688)
    offset := CoconutCornerOffset(shifted,anchors)
    if !offset || offset.x != 24 || offset.y != -16
        throw Error("Incorrect lap realignment")
    FileAppend("Detected x9 and recovered +24,-16 scenery displacement.`n","*")
    edge := Gdip_CreateBitmapFromFile(A_ScriptDir "\replay-frames\pepper-edge.jpg")
    inward := PepperInwardKeys(edge,894,480)
    if inward != "aw" || PepperInwardKeys(newest,1280,688) != ""
        throw Error("Pepper edge regression: " inward)
    FileAppend("Pepper ledge: left and forward; clear field: no intervention.`n","*")
    hidden := Gdip_CloneBitmapArea(newest,0,0,1280,688)
    graphics := Gdip_GraphicsFromImage(hidden)
    brush := Gdip_BrushCreateSolid(0xff557f39)
    Gdip_FillRectangle(graphics,brush,441,294,66,34)
    point := FindCoconutLanding(hidden)
    if !point || Abs(point.x*1280-470)>32 || Abs(point.y*688-317)>34
        throw Error("Missing ground ring with shell and count covered")
    FileAppend("Ring recognized with entire coconut counter covered.`n","*")
    layout := Gdip_CreateBitmap(1280,688)
    canvas := Gdip_GraphicsFromImage(layout)
    fieldBrush := Gdip_BrushCreateSolid(0xffbd2530), turfBrush := Gdip_BrushCreateSolid(0xff207617)
    Gdip_FillRectangle(canvas,fieldBrush,0,0,1280,688)
    Gdip_FillRectangle(canvas,turfBrush,0,0,1280,340)
    if PepperSideReached(layout,1280,688)
        throw Error("Top edge incorrectly accepted as side corner")
    Gdip_FillRectangle(canvas,turfBrush,656,0,624,688)
    if !PepperSideReached(layout,1280,688)
        throw Error("Visible side boundary missed")
    FileAppend("Top-middle rejected; second boundary accepted.`n","*")
    loop 3 {
        fixture := Gdip_CreateBitmapFromFile(A_ScriptDir "\replay-frames\marker-" (A_Index-1) ".png")
        result := FindCoconutLanding(fixture)
        if (A_Index<3 && result) || (A_Index=3 && (!result || Abs(result.x-0.5)>0.15 || Abs(result.y-0.4)>0.15))
            throw Error("Dark-center fixture " A_Index " failed " (result ? result.x "," result.y : "miss"))
    }
    finish := Gdip_CreateBitmapFromFile(A_ScriptDir "\replay-frames\marker-3.png")
    if !CoconutComboEnded(finish,369,70) || CoconutComboEnded(newest,1280,688)
        throw Error("End notice recognition failed")
    pointsOnly := Gdip_CloneBitmapArea(finish,0,38,369,30)
    if !CoconutComboEnded(pointsOnly,369,30)
        throw Error("Missed standalone points notice")
    FileAppend("Dark center and Missed notice checks passed.`n","*")
    for fixture in [newest, hidden, empty] {
        DllCall("QueryPerformanceFrequency","Int64*",&hz := 0)
        DllCall("QueryPerformanceCounter","Int64*",&begin := 0)
        loop 5
            FindCoconutLanding(fixture)
        DllCall("QueryPerformanceCounter","Int64*",&end := 0)
        FileAppend("Detector mean ms: " Round((end-begin)*200/hz,1) "`n","*")
    }
    ExitApp 0
} catch as e {
    FileAppend(e.Message "`n","*")
    ExitApp 1
}
#Include Alt.ahk