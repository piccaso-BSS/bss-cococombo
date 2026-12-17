class OpenCv {
    __New(dllPath, homoGraphyX, homoGraphyY, keyStr) {
        if !FileExist(dllPath)
            throw "DLL not found: " dllPath

        this.hModule := DllCall("LoadLibrary", "Str", dllPath, "Ptr")
        if !this.hModule
            throw "LoadLibrary failed: " dllPath

        this.pDetectCombo    := DllCall("GetProcAddress", "Ptr", this.hModule, "AStr", "DetectCombo", "Ptr")
        this.pDetectShower   := DllCall("GetProcAddress", "Ptr", this.hModule, "AStr", "Shower", "Ptr")
        this.pSetHomography  := DllCall("GetProcAddress", "Ptr", this.hModule, "AStr", "ComputeStudHomography", "Ptr")
        this.pComputeDxDy    := DllCall("GetProcAddress", "Ptr", this.hModule, "AStr", "ComputeDxDy", "Ptr")
        this.pMatFromHBitmap := DllCall("GetProcAddress", "Ptr", this.hModule, "AStr", "MatFromHbitmap_Create", "Ptr")
        this.pDestroyMat     := DllCall("GetProcAddress", "Ptr", this.hModule, "AStr", "MatFromHbitmap_Destroy", "Ptr")
        this.pKeyCreate      := DllCall("GetProcAddress", "Ptr", this.hModule, "AStr", "Key_Create", "Ptr")
        this.pKeyDestroy     := DllCall("GetProcAddress", "Ptr", this.hModule, "AStr", "Key_Destroy", "Ptr")
        this.pSetUndistort   := DllCall("GetProcAddress", "Ptr", this.hModule, "AStr", "SetUndistortParams", "Ptr")

        this.homoGraphyX := homoGraphyX
        this.homoGraphyY := homoGraphyY

        this.boxBuf := Buffer(128 * 16)
        this.dxBuf := Buffer(4)
        this.dyBuf := Buffer(4)

        this.CreateKey(keyStr)
        this.SetUndistortParams(0.7, 0.2, homoGraphyX/2, homoGraphyY/2, true)
    }

    CreateKey(keyStr) {
        if this.pKeyCreate
            this.key := DllCall(this.pKeyCreate, "WStr", keyStr, "Ptr")
    }

    DestroyKey(pKey) {
        if this.pKeyDestroy && pKey
            DllCall(this.pKeyDestroy, "Ptr", pKey)
    }

    SetUndistortParams(k1 := 0.0, k2 := 0.0, cx := "", cy := "", enabled := true) {
        if !this.pSetUndistort
            return false

        if (cx = "")
            cx := this.homoGraphyX / 2
        if (cy = "")
            cy := this.homoGraphyY / 2

        DllCall(this.pSetUndistort
            , "Float", k1
            , "Float", k2
            , "Float", cx
            , "Float", cy
            , "Int", enabled ? 1 : 0)

        return true
    }
    CheckCombo() {
        GetRobloxClientPos()
        pBMScreen := Gdip_BitmapFromScreen(windowX + windowWidth //2 - 300 "|" windowY + windowHeight-155 "|" 500 "|" 50)
        found := Gdip_ImageSearch(pBMScreen, bitmaps["combo"],,,,,, 5) ? 0 : 1
        Gdip_DisposeImage(pBMScreen)
        return Found
    }
    
    ComboMain(frameTime := 33, maxMissFrames := 60) {
        res := this.DetectCombo(), loopRotation := 0, missFrames := 0
        
        if res.result > 0 {
            WinActivate("ahk_id " hwnd)
            box := res.boxes[1]

            SetShiftLockState(0), f2()
            this.MoveToCombo(res.boxes, res.numBoxes)

            loop {
                DllCall("QueryPerformanceCounter", "int64*", &tSubStart := 0)
                res := this.DetectCombo()

                if res.result > 0 {
                    missFrames := 0
                    this.MoveToCombo(res.boxes, res.numBoxes)
                } else {
                    missFrames++

                    if Mod(A_Index, 2) && missFrames >= 10 {
                        loopRotation := Mod(loopRotation + 2, 8)
                        SetYaw(loopRotation)
                    }
                    
                    if missFrames >= maxMissFrames {
                        break
                    }
                }

                DllCall("QueryPerformanceCounter", "int64*", &tSubEnd := 0)
                elapsed := (tSubEnd - tSubStart) * 1000 / freq
                if elapsed < frameTime
                    Sleep(frameTime - elapsed)
            }
            
            Sleep(500)
            SetYaw(0)

            ;SetFieldPosition()
            f2()
            return true
        }
        return false
    }

    DetectCombo(HBitmap := 0, maxRects := 128) {
        local chdc := 0, hbm := 0, obm := 0

        if !this.pDetectCombo
            return { result:-1, boxes:[], numBoxes:0 }

        if !HBitmap {
            chdc := CreateCompatibleDC()
            hbm := CreateDIBSection(windowWidth, windowHeight, chdc)
            obm := SelectObject(chdc, hbm)

            hdcScreen := GetDC()
            BitBlt(chdc, 0, 0, windowWidth, windowHeight, hdcScreen, windowX, windowY)
            ReleaseDC(hdcScreen)

            HBitmap := hbm
        }

        count := DllCall(this.pDetectCombo
            , "Ptr", HBitmap
            , "Ptr", this.boxBuf.Ptr
            , "Int", maxRects
            , "Ptr", this.key
            , "Int")

        if chdc {
            SelectObject(chdc, obm)
            DeleteObject(hbm)
            DeleteDC(chdc)
        }

        if count <= 0
            return { result:count, boxes:[], numBoxes:0 }

        Rects := []
        Loop count {
            idx := (A_Index - 1) * 16
            x := NumGet(this.boxBuf, idx, "Int")
            y := NumGet(this.boxBuf, idx + 4, "Int")
            w := NumGet(this.boxBuf, idx + 8, "Int")
            h := NumGet(this.boxBuf, idx + 12, "Int")

            cx := x + w * 0.5
            cy := y + h * 0.5

            stud := this.ComputeDxDy(cx, cy)
            Rects.Push({
                x:x, y:y, w:w, h:h,
                stud_dx: stud.dx,
                stud_dy: stud.dy
            })
        }

        return { result:count, boxes:Rects, numBoxes:count }
    }

    MoveToCombo(boxes, numBoxes, skipWalk := false) {
        if numBoxes <= 0
            return { x:0, y:0 }

        largest := boxes[1]
        maxW := largest.w

        for box in boxes {
            if box.w > maxW {
                maxW := box.w
                largest := box
            }
        }

        dx := largest.stud_dx
        dy := largest.stud_dy

        return this.Move(dx, dy)
    }

    Move(stud_dx, stud_dy, skipWalk := false, earlyReturn := true) {
        dx := stud_dx
        dy := stud_dy

        if Abs(dx) <= 4 && Abs(dy) <= 4 && earlyReturn
            return { undoX: 0, undoY: 0 }

        movedX := 0
        movedY := 0

        diag := Min(Abs(dx), Abs(dy))
        if diag {
            if !skipWalk
                walk(diag / 4, dx > 0 ? "a" : "d", dy > 0 ? "w" : "s")
            movedX += dx > 0 ? diag : -diag
            movedY += dy > 0 ? diag : -diag
            dx -= dx > 0 ? diag : -diag
            dy -= dy > 0 ? diag : -diag
        }

        if !skipWalk {
            if dx {
                walk(Abs(dx) / 4, dx > 0 ? "a" : "d")
                movedX += dx
            }
            if dy {
                walk(Abs(dy) / 4, dy > 0 ? "w" : "s")
                movedY += dy
            }
        }
        return { undoX: -movedX, undoY: -movedY }
    }

    UnwindMovement(move) {
        if move.undoX {
            walk(Abs(move.undoX) / 4, move.undoX > 0 ? "d" : "a") 
        }
        if move.undoY {
            walk(Abs(move.undoY) / 4, move.undoY > 0 ? "s" : "w")  
        }
    }

    SetHomography(studPoints, pixelPoints) {
        if !this.pSetHomography
            return { result:false }

        count := studPoints.Length
        if count < 4 || count != pixelPoints.Length
            return { result:false }

        refStuds := Buffer(count * 8)
        refPixels := Buffer(count * 8)

        Loop count {
            NumPut("Float", studPoints[A_Index][1], refStuds, (A_Index-1)*8)
            NumPut("Float", studPoints[A_Index][2], refStuds, (A_Index-1)*8 + 4)
            NumPut("Float", pixelPoints[A_Index][1], refPixels, (A_Index-1)*8)
            NumPut("Float", pixelPoints[A_Index][2], refPixels, (A_Index-1)*8 + 4)
        }

        this.homography := Buffer(72)

        ok := DllCall(this.pSetHomography
            , "Ptr", refStuds.Ptr
            , "Ptr", refPixels.Ptr
            , "Int", count
            , "Ptr", this.homography.Ptr
            , "Ptr", this.key
            , "Int")

        return { result:ok, homography:this.homography }
    }

    ComputeDxDy(px, py) {
        MsgBox(this.homography ", " this.pComputeDxDy)
        if !this.pComputeDxDy || !this.homography
            return { dx:0, dy:0 }

        DllCall(this.pComputeDxDy
            , "Float", px
            , "Float", py
            , "Ptr", this.homography
            , "Ptr", this.dxBuf.Ptr
            , "Ptr", this.dyBuf.Ptr
            , "Float", this.homoGraphyX
            , "Float", this.homoGraphyY)

        return {
            dx: Round(NumGet(this.dxBuf, 0, "Float"), 2),
            dy: Round(NumGet(this.dyBuf, 0, "Float"), 2)
        }
    }

    MatFromHBitmap(HBitmap) {
        return DllCall(this.pMatFromHBitmap, "Ptr", HBitmap)
    }

    MatFromHbitmap_Destroy(matPtr) {
        DllCall(this.pDestroyMat, "Ptr", matPtr)
    }

    __Delete() {
        if this.chdc {
            SelectObject(this.chdc, this.obm)
            DeleteObject(this.hbm)
            DeleteDC(this.chdc)
        }
        if this.key
            this.DestroyKey(this.key)
        if this.hModule
            DllCall("FreeLibrary", "Ptr", this.hModule)
    }
}