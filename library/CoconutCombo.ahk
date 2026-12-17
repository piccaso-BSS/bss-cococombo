class CoconutFieldRecovery extends Error {
}

RunCoconutCombo() {
    global SprinklerNotSet
    watch := {next:0, probeUntil:0, honey:{since:0,sample:0}, pollen:{since:0,sample:0}}
    try return RunCorners(PollCoconutComboToast.Bind(watch))
    catch CoconutFieldRecovery {
        SprinklerNotSet := 1
        return 1
    } finally {
        Send "{w up}{a up}{s up}{d up}"
        for counter in [watch.honey,watch.pollen] {
            if counter.sample
                Gdip_DisposeImage(counter.sample)
        }
    }
}

CheckCoconutCollection(watch) {
    global windowX, windowY, windowWidth, windowHeight, bitmaps, YChange
    now := A_TickCount
    if now < watch.next
        return
    if now <= watch.probeUntil {
        watch.next := now+120
        w := Min(windowWidth,450), h := Min(windowHeight,435)
        feed := Gdip_BitmapFromScreen((windowX+windowWidth-w) "|" (windowY+windowHeight-h) "|" w "|" h)
        if feed {
            try outside := Gdip_ImageSearch(feed,bitmaps["OutOfField"],,,,,,18) = 1
            finally Gdip_DisposeImage(feed)
            if outside
                throw CoconutFieldRecovery()
        }
        return
    }
    watch.next := now+500
    ; Compare the number text in the two HUD panels independently.
    stalled := false
    for entry in [[watch.honey,-243],[watch.pollen,55]] {
        counter := entry[1]
        image := Gdip_BitmapFromScreen((windowX+windowWidth//2+entry[2]) "|" (windowY+YChange+9) "|115|15")
        if !image {
            counter.since := 0
            continue
        }
        same := counter.sample && Gdip_ImageSearch(image,counter.sample,,,,,,18) = 1
        if counter.sample
            Gdip_DisposeImage(counter.sample)
        counter.sample := image
        if CoconutCollectionStalled(counter,same,now)
            stalled := true
    }
    if stalled {
        Send "{1}"
        watch.probeUntil := now+2200
        watch.next := now+100
        watch.honey.since := watch.pollen.since := now
    }
}

CoconutCollectionStalled(watch, same, now) {
    if !same || !watch.since
        watch.since := now
    return now - watch.since >= 8000
}

PollCoconutComboToast(watch, betweenLegs := false) {
    global windowX, windowY, windowWidth, windowHeight
    static lastCheck := 0, wasVisible := false
    if A_TickCount-lastCheck < 30
        return
    lastCheck := A_TickCount
    hwnd := GetRobloxHWND()
    if !hwnd || !WinActive("ahk_id " hwnd) || !GetRobloxClientPos(hwnd)
        return
    frame := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight)
    if !frame
        return
    try {
        if Field = "Pepper" && !betweenLegs && CheckPepperEdge(frame) = -1
            return -1
        fresh := betweenLegs ? FindCoconutLanding(frame) : FindCoconutShell(frame,windowWidth,windowHeight)
        if !fresh {
            width := Min(windowWidth,450), height := Min(windowHeight,435)
            toast := Gdip_CloneBitmapArea(frame,windowWidth-width,windowHeight-height,width,height)
            try visible := toast && HasCoconutComboToast(toast)
            finally {
                if toast
                    Gdip_DisposeImage(toast)
            }
            fresh := visible && !wasVisible
            wasVisible := visible

        }
        if fresh && CoconutComboEnded(frame,windowWidth,windowHeight) {
            wasVisible := true
            return 0
        }
        if fresh
            anchor := CaptureCoconutCorner(frame)
    } finally Gdip_DisposeImage(frame)
    if !fresh {
        CheckCoconutCollection(watch)
        return 0
    }

    held := []
    for key in ["w","a","s","d"] {
        if GetKeyState(key)
            held.Push(key)
    }
    DllCall("QueryPerformanceCounter", "Int64*", &pausedAt := 0)
    Send "{w up}{a up}{s up}{d up}"
    motion := {keys: "", travelled: false, x:0.0, y:0.0, tick:A_TickCount, speed:MoveSpeedNum}
    try {
        ended := TrackCoconutLanding(watch,motion, IsObject(fresh) ? fresh : false)
        if ended && motion.travelled && WinActive("ahk_id " hwnd)
            RealignCoconutCorner(motion, anchor, hwnd)
    } finally {
        for patch in anchor
            Gdip_DisposeImage(patch.bitmap)
        if WinActive("ahk_id " hwnd) {
            for key in held
                Send "{" key " down}"
        }
    }
    return pausedAt
}

HasCoconutComboToast(image) {
    global bitmaps
    ; The fixed suffix and trailing icon exclude the player's variable name.
    if bitmaps.Has("coconutComboKick") && Gdip_ImageSearch(image, bitmaps["coconutComboKick"],,,,,, 28) = 1
        return true
    return bitmaps.Has("coconutComboToast")
        && Gdip_ImageSearch(image, bitmaps["coconutComboToast"],,,,,, 20) = 1
}

TrackCoconutLanding(watch,motion, initialTarget := false) {
    global windowX, windowY, windowWidth, windowHeight
    hwnd := GetRobloxHWND()
    if !hwnd
        return false

    nextEndCheck := 0
    lastSeen := 0
    edgeSince := 0
    lastTarget := false
    try loop {
        if !WinExist("ahk_id " hwnd)
            return false
        if !WinActive("ahk_id " hwnd) || !GetRobloxClientPos(hwnd) {
            SetCoconutKeys(motion,"")
            Sleep(100)
            continue
        }

        if !initialTarget
            AccumulateCoconutTravel(motion)
        if initialTarget {
            target := initialTarget
            initialTarget := false
        } else {
            image := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight)
            if !image {
                SetCoconutKeys(motion,"")
                Sleep(25)
                continue
            }
            try {
                if A_TickCount >= nextEndCheck {
                    nextEndCheck := A_TickCount + 75
                    if CoconutComboEnded(image,windowWidth,windowHeight)
                        return true
                }
                CheckCoconutCollection(watch)
                inward := Field = "Pepper" ? PepperInwardKeys(image,windowWidth,windowHeight) : ""
                if inward {
                    if !edgeSince
                        edgeSince := A_TickCount
                    SetCoconutKeys(motion,A_TickCount-edgeSince <= 700 ? inward : "")
                    Sleep(12)
                    continue
                }
                edgeSince := 0
                target := FindCoconutLanding(image, lastTarget)
            }
            finally Gdip_DisposeImage(image)
        }

        if !target {
            if lastSeen && A_TickCount - lastSeen >= 100
                SetCoconutKeys(motion, "")
            ; A hidden ring does not end the combo. Wait for the feed.
            Sleep(12)
            continue
        }

        lastSeen := A_TickCount
        lastTarget := target
        ; Corners keeps the camera zoomed out and overhead. WASD is relative
        ; to the camera at each corner yaw.
        step := CoconutSteeringStep(target, windowWidth, windowHeight)
        SetCoconutKeys(motion, step ? step.first (step.second ? step.second : "") : "")
        Sleep(12)
    } finally SetCoconutKeys(motion, "")
}

SetCoconutKeys(motion, next, emit := Send) {
    old := motion.keys
    if motion.HasOwnProp("speed")
        AccumulateCoconutTravel(motion)
    if old = next
        return
    if next != ""
        motion.travelled := true
    command := ""
    for key in ["w","a","s","d"] {
        if !!InStr(old,key) != !!InStr(next,key)
            command .= "{" key (InStr(next,key) ? " down}" : " up}")
    }
    motion.keys := next
    if command
        emit.Call(command)
}

FindCoconutLanding(image, previous := false) {
    Gdip_GetImageDimensions(image, &width, &height)
    if width < 160 || height < 160
        return false

    shell := FindCoconutShell(image,width,height,previous)
    if shell
        return shell

    ; Work at a fixed sampling height so the geometry scales with the viewport.
    sampleHeight := Min(160, height)
    sampleWidth := Round(width * sampleHeight / height)
    sample := Gdip_ResizeBitmap(image, sampleWidth, sampleHeight)
    if !sample
        return false
    try {
        if Gdip_LockBits(sample, 0, 0, sampleWidth, sampleHeight, &stride, &pixels, &data, 1)
            return false
        try return ScanCoconutRing(sampleWidth, sampleHeight, stride, pixels, previous)
        finally Gdip_UnlockBits(sample, &data)
    } finally Gdip_DisposeImage(sample)
}

ScanCoconutRing(width, height, stride, pixels, previous) {
    ; Record lime-green runs and a summed-area table for checking the four ring arcs.
    top := Round(height*0.05), bottom := Round(height*0.94)
    pitch := (width + 1) * 4
    sums := Buffer((height + 1) * pitch, 0)
    bright := Buffer(sums.Size,0)
    rows := []
    loop bottom - top + 1 {
        y := top + A_Index - 1
        runs := [], runStart := -1, rowTotal := 0, brightTotal := 0
        loop width {
            x := A_Index - 1
            color := NumGet(pixels + y * stride, x * 4, "UInt")
            b := color & 255
            r := (color >> 16) & 255
            g := (color >> 8) & 255
            lime := g >= 204 && r >= 105 && r <= 255 && b >= 48 && b <= 199 && g-r >= -3 && g-b >= 44
            brightTotal += lime
            lime := lime || (r>=94 && r<=180 && g>=202 && b>=161 && g-r>=60 && Abs(g-b)<=42)
            rowTotal += lime
            offset := (y + 1) * pitch + (x + 1) * 4
            NumPut("UInt", rowTotal + NumGet(sums, offset - pitch, "UInt"), sums, offset)
            NumPut("UInt", brightTotal + NumGet(bright,offset-pitch,"UInt"),bright,offset)
            if lime {
                if runStart < 0
                    runStart := x
            } else if runStart >= 0 {
                if x - runStart >= 1
                    runs.Push({left: runStart, right: x - 1})
                runStart := -1
            }
        }
        rows.Push(runs)
    }

    best := false, bestScore := 0
    for row, runs in rows {
        y := row + top - 1
        loop Max(0, runs.Length - 1) {
            idx := A_Index
            left := runs[idx]
            loop Min(4,runs.Length-idx) {
                right := runs[idx+A_Index]
                span := right.right - left.left + 1
                gap := right.left - left.right - 1
                if span < Max(8,height*0.048) || span > Min(width * 0.86, 220) || gap < span * 0.26 || gap > span * 0.9
                    continue
                x := Round((left.left + right.right) / 2)
                if y/height < 0.17 && x/width < 0.6
                    continue
                arcX := Round(span * 0.31), arcY := Round(span * 0.27)
                radius := Max(1, Round(span * 0.11))
                if x - arcX - radius < 0 || x + arcX + radius >= width
                    continue
                if y - arcY - radius < top || y + arcY + radius > bottom
                    continue

                arcs := 0, coverage := 0, brightHits := 0
                for side in [-1, 1] {
                    for half in [-1, 1] {
                        count := CoconutLimeArea(sums, pitch, x + side * arcX, y + half * arcY, radius)
                        arcs += count >= radius * 2
                        coverage += count
                        brightHits += CoconutLimeArea(bright,pitch,x+side*arcX,y+half*arcY,radius)
                    }
                }
                if brightHits < radius*2 || arcs < 3 || CoconutLimeArea(sums, pitch, x, y, radius) > radius * radius
                    continue

                if (left.right-left.left+right.right-right.left+2) < span*0.12
                    continue
                capY := Round(span*0.33)
                if y-capY-radius < top || y+capY+radius > bottom
                    continue
                crown := CoconutLimeArea(sums,pitch,x,y-capY,radius)
                base := CoconutLimeArea(sums,pitch,x,y+capY,radius)
                if Min(crown,base) < radius || coverage < (2*radius+1)**2
                    continue
                anchorX := previous ? previous.x : 0.5
                anchorY := previous ? previous.y : 0.5
                distance := Sqrt((x / width - anchorX) ** 2 + (y / height - anchorY) ** 2)
                score := arcs + 8*coverage/(2*radius+1)**2 + Min(4,span/10) - distance * (previous ? 4 : 1)
                if score > bestScore && CoconutDarkCenter(0,pixels,stride,width,height,x,y,span*0.45) && (Field != "Pepper" || PepperPetalsNear(pixels,stride,width,height,x,y,span)) {
                    bestScore := score
                    best := {x: x / width, y: y / height}
                }
            }
        }
    }
    return best
}

CoconutLimeArea(sums, pitch, x, y, radius) {
    left := (x - radius) * 4, right := (x + radius + 1) * 4
    top := (y - radius) * pitch, bottom := (y + radius + 1) * pitch
    return NumGet(sums, bottom + right, "UInt") - NumGet(sums, top + right, "UInt")
        - NumGet(sums, bottom + left, "UInt") + NumGet(sums, top + left, "UInt")
}

FindCoconutShell(image, width, height, previous := false) {
    global bitmaps
    ; Match only the brown shell and pale coconut flesh. The count
    ; and the colors of the flowers, bubbles, and landing ring can vary.
    static lastScale := 100
    regions := []
    if previous {
        x := Round(previous.x*width), y := Round(previous.y*height)
        regions.Push([Max(0,x-120), Max(0,y-110), Min(width,x+120), Min(height,y+110)])
    }
    regions.Push([0,0,width,Round(height*0.83)])
    for area in regions {
        for idx, scale in [lastScale,100,78,125,155,190,58] {
            if idx > 1 && scale = lastScale
                continue
            key := "comboShell" scale
            if !bitmaps.Has(key)
                continue
            if Gdip_ImageSearch(image, bitmaps[key], &pos, area[1],area[2],area[3],area[4],34,,1,24) > 0 {
                for match in StrSplit(pos, Chr(10)) {
                    xy := StrSplit(match,",")
                    point := {x:(xy[1]+24*scale/100)/width,y:(xy[2]+18*scale/100)/height}
                    if !(point.y<0.17 && point.x<0.6) && CoconutRimAround(image,width,height,point) {
                        lastScale := scale
                        return point
                    }
                }
            }
        }
    }
    return false
}

CoconutSteeringStep(target, windowWidth, windowHeight) {
    dx := (target.x - 0.5) * windowWidth / windowHeight
    dy := target.y - 0.535
    largestError := Max(Abs(dx), Abs(dy))
    tolerance := Max(0.014, largestError * 0.45)
    horizontal := Abs(dx) > tolerance ? (dx > 0 ? "d" : "a") : ""
    vertical := Abs(dy) > tolerance ? (dy > 0 ? "s" : "w") : ""
    if horizontal || vertical {
        tiles := Min(0.8, Max(0.22, largestError * 4))
        first := horizontal ? horizontal : vertical
        second := horizontal ? vertical : 0
        return {tiles: tiles, first: first, second: second}
    }
    return false
}

AccumulateCoconutTravel(motion) {
    now := A_TickCount
    dt := now-motion.tick
    distance := dt*motion.speed/4000 / (StrLen(motion.keys)=2 ? Sqrt(2) : 1)
    motion.x += distance*(!!InStr(motion.keys,"d")-!!InStr(motion.keys,"a"))
    motion.y += distance*(!!InStr(motion.keys,"s")-!!InStr(motion.keys,"w"))
    motion.tick := now
    if !motion.HasOwnProp("sampleAt")
        motion.sampleAt := now
    if now-motion.sampleAt >= 250 {
        motion.sampleAt := now
        speed := DetectMovespeed(&start,&finish)
        if speed > 0 && speed < 250
            motion.speed := speed
    }
}

CaptureCoconutCorner(source := 0) {
    patches := []
    frame := source ? source : Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight)
    if !frame
        return patches
    try {
        for fx in [0.22,0.40,0.60,0.77] {
            for fy in [0.32,0.64] {
                x := Round(windowWidth*fx), y := Round(windowHeight*fy)
                patch := Gdip_CloneBitmapArea(frame,x,y,24,20)
                if patch
                    patches.Push({bitmap:patch,x:x,y:y})
            }
        }
    } finally {
        if !source
            Gdip_DisposeImage(frame)
    }
    return patches
}

RealignCoconutCorner(motion, patches, hwnd) {
    ; Travel diagonally first, keeping the return closer to the chase path.
    x := Abs(motion.x), y := Abs(motion.y), diagonal := Min(x,y)
    horizontal := motion.x>0 ? "a" : "d", vertical := motion.y>0 ? "w" : "s"
    for leg in [[diagonal*Sqrt(2),horizontal,vertical],[Abs(x-y),x>y ? horizontal : vertical,0]] {
        remaining := leg[1]
        while remaining > 0.12 && WinActive("ahk_id " hwnd) {
            segment := Min(remaining,3)
            Walk(segment,leg[2],leg[3],0, Field = "Pepper" ? CheckPepperEdge : 0)
            remaining -= segment
        }
    }
    AlignCornerPatches(patches, hwnd)
}

AlignCornerPatches(patches, hwnd) {
    ; Correct residual drift only when distinct scenery patches agree.
    loop 5 {
        if !WinActive("ahk_id " hwnd)
            return
        frame := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight)
        if !frame
            return
        try correction := CoconutCornerOffset(frame, patches)
        finally Gdip_DisposeImage(frame)

        if !correction || Max(Abs(correction.x),Abs(correction.y)) < 8
            return
        horizontal := Abs(correction.x)>Abs(correction.y)
        Walk(0.35,horizontal ? (correction.x>0 ? "d":"a") : (correction.y>0 ? "s":"w"),0,0, Field = "Pepper" ? CheckPepperEdge : 0)
    }
}

CoconutCornerOffset(frame, patches) {
        offsets := [], correction := false

            for p in patches {
                if Gdip_ImageSearch(frame,p.bitmap,&pos,Max(0,p.x-100),Max(0,p.y-100),Min(windowWidth,p.x+124),Min(windowHeight,p.y+120),8,,1,2) != 1
                    continue
                xy := StrSplit(pos,","), dx := xy[1]-p.x, dy := xy[2]-p.y
                for other in offsets {
                    if Abs(dx-other.x)<=6 && Abs(dy-other.y)<=6 {
                        correction := {x:dx,y:dy}
                        break
                    }
                }
                if correction
                    break
                offsets.Push({x:dx,y:dy})
            }
    return correction
}

PepperEntryWalk(tiles, first, second := 0) {
    Walk(tiles, first, second, 0, Pattern = "CocoCombo" ? CheckPepperEdge : 0)
}

CheckPepperEdge(frame := 0) {
    static last := 0
    if !frame && A_TickCount-last < 45
        return 0
    last := A_TickCount
    if !WinActive("ahk_id " GetRobloxHWND())
        return 0
    image := frame ? frame : Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight)
    if !image
        return 0
    try inward := PepperInwardKeys(image,windowWidth,windowHeight)
    finally {
        if !frame
            Gdip_DisposeImage(image)
    }
    if !inward
        return 0
    opposite := Map("w","s","a","d","s","w","d","a")
    for key in StrSplit(inward) {
        if GetKeyState(opposite[key]) {
            Send "{w up}{a up}{s up}{d up}"
            Walk(0.65, SubStr(inward,1,1), SubStr(inward,2,1))
            return -1
        }
    }
    return 0
}

PepperInwardKeys(image,w,h) {
    ; Vote only for contiguous blue background near the feet. A scattered
    ; blue flower, bubble highlight or faraway horizon is insufficient.
    sx := 0, sy := 0, votes := 0
    for dir in [[-1,-1],[0,-1],[1,-1],[1,0],[1,1],[0,1],[-1,1],[-1,0]] {
        hits := 0
        for radius in [0.095,0.155,0.205] {
            x := Round(w*0.49 + h*radius*dir[1]), y := Round(h*(0.535+radius*dir[2]))
            rgb := Gdip_GetPixel(image,x,y)
            r := rgb>>16 & 255, g := rgb>>8 & 255, b := rgb & 255
            hits += Abs(r-63)<=10 && Abs(g-112)<=10 && Abs(b-156)<=12
        }
        if hits >= 2 {
            sx += dir[1], sy += dir[2], votes++
        }
    }
    if votes < 2 || votes > 6
        return ""
    return (sx>0 ? "a" : sx<0 ? "d" : "") (sy>0 ? "w" : sy<0 ? "s" : "")
}

ApproachPepperCorner(vertical) {
    hwnd := GetRobloxHWND()
    ; Establish each boundary separately so reaching the end of the first
    ; axis does not cancel travel parallel to it on the second axis.
    for key in [vertical,"d"] {
        if key = "d" {
            if !WinActive("ahk_id " hwnd)
                return
            ; Move onto flowers before travelling parallel to the first edge.
            Walk(1.5, vertical = "s" ? "w" : "s")
        }
        confirmations := 0
        moves := 0
        loop {
            if !WinActive("ahk_id " hwnd) || !GetRobloxClientPos(hwnd)
                return
            image := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight)
            if !image
                return
            try {
                inward := PepperInwardKeys(image,windowWidth,windowHeight)
                back := key="d" ? "a" : key="w" ? "s" : "w"
                reached := PepperBoundaryAhead(image,windowWidth,windowHeight,key) || InStr(inward,back)
                ; Along the top/bottom edge a diagonal ledge vote alone cannot
                ; establish the lateral corner. Check the side across the avatar.
                if key="d"
                    reached := PepperSideReached(image,windowWidth,windowHeight)
                flowersAhead := PepperFlowersAhead(image,windowWidth,windowHeight,key)
                if key="d" && !reached && InStr(inward, vertical="s" ? "w" : "s")
                    Walk(0.65,vertical="s" ? "w" : "s")
            }
            finally Gdip_DisposeImage(image)
            if reached {
                confirmations++
                if confirmations >= 2
                    break
                Sleep(45)
                continue
            }
            confirmations := 0
            if moves >= 32 && !flowersAhead {
                ; Effects may hide the boundary. Resume only with visible field
                ; ahead, or finish the leg when the side becomes identifiable.
                Sleep(100)
                continue
            }
            Walk(0.85,key)
            moves++
        }
    }
}

PepperBoundaryAhead(image,w,h,key) {
    dx := key="d" ? 1 : key="a" ? -1 : 0, dy := key="s" ? 1 : key="w" ? -1 : 0
    bands := 0
    for radius in [0.055,0.085,0.12] {
        hits := 0
        for side in [-0.035,-0.018,0,0.018,0.035] {
            x := Round(w*0.49 + h*(dx*radius+dy*side))
            y := Round(h*(0.535+dy*radius+dx*side))
            color := Gdip_GetPixel(image,x,y)
            r := color>>16 & 255, g := color>>8 & 255, b := color & 255
            blue := Abs(r-63)<15 && Abs(g-112)<15 && Abs(b-156)<15
            turf := g>55 && g>r*1.5 && b<g*0.45
            hits += blue || turf
        }
        bands += hits >= 4
    }
    return bands >= 2
}

CoconutRimAround(image,w,h,shell) {
    ; Look around the shell for separated lime arcs; the text area is unused.
    for radius in [0.035,0.055,0.080,0.105] {
        hits := 0
        loop 12 {
            angle := A_Index * 0.523599
            x := Round(shell.x*w + h*radius*Cos(angle))
            y := Round(shell.y*h + h*radius*0.8*Sin(angle))
            if x < 0 || y < 0 || x>=w || y>=h
                continue
            rgb := Gdip_GetPixel(image,x,y)
            r := rgb>>16 & 255, g := rgb>>8 & 255, b := rgb & 255
            hits += g>=206 && r>=100 && g-r>=-3 && g-b>=40
        }
        if hits >= 3 && CoconutDarkCenter(image,0,0,w,h,shell.x*w,shell.y*h,radius*h)
            return true
    }
    return false
}

PepperPetalsNear(pixels,stride,w,h,cx,cy,span) {
    ; The bright strip above the lawn can have the same hue as the rim.
    ; Require scattered red flower pixels around a ring-only Pepper candidate.
    hits := 0, rows := 0
    loop 13 {
        y := cy + Round((A_Index-7)*span/10)
        if y<0 || y>=h
            continue
        rowHits := 0
        loop 13 {
            x := cx + Round((A_Index-7)*span/10)
            if x<0 || x>=w
                continue
            rgb := NumGet(pixels+y*stride,x*4,"UInt")
            r := rgb>>16 & 255, g := rgb>>8 & 255, b := rgb & 255
            rowHits += r>=100 && r>g*1.65 && r>b*1.35
        }
        rows += rowHits>0
        hits += rowHits
        if hits>=4 && rows>=2
            return true
    }
    return false
}

PepperSideReached(image,w,h) {
    return PepperBoundaryAhead(image,w,h,"d") && !PepperBoundaryAhead(image,w,h,"a")
        && PepperFlowersAhead(image,w,h,"a")
}

PepperFlowersAhead(image,w,h,key) {
    dx := key="d" ? 1 : key="a" ? -1 : 0
    dy := key="s" ? 1 : key="w" ? -1 : 0
    hits := 0
    for radius in [0.06,0.09,0.12,0.16] {
        for side in [-0.055,-0.035,-0.015,0.015,0.035,0.055] {
            x := Round(w*0.49 + h*(dx*radius+dy*side))
            y := Round(h*(0.535+dy*radius+dx*side))
            rgb := Gdip_GetPixel(image,x,y)
            r := rgb>>16 & 255, g := rgb>>8 & 255, b := rgb & 255
            hits += r>105 && r>1.55*g && r>1.25*b
        }
    }
    return hits>=2
}

CoconutComboEnded(frame,w,h) {
    global bitmaps
    left := Max(0,w-450), top := Max(0,h-435)
    if Gdip_ImageSearch(frame,bitmaps["coconutMissed"],,left,top,w,h,28) = 1
        return true
    if Gdip_ImageSearch(frame,bitmaps["comboFinished"],&pos,left,top,w,h,28) != 1
        return false
    xy := StrSplit(pos,","), x := Integer(xy[1]), y := Integer(xy[2])
    return Gdip_ImageSearch(frame,bitmaps["comboPoints"],,x+87,Max(0,y-1),Min(w,x+200),Min(h,y+17),28) = 1
}

CoconutDarkCenter(image,pixels,stride,w,h,cx,cy,radius) {
    ; Compare inner green intensity to the rim along independent spokes.
    dark := 0
    loop 12 {
        a := A_Index*0.523599
        dx := radius*Cos(a), dy := radius*0.8*Sin(a)
        x := Round(cx+dx), y := Round(cy+dy)
        ix := Round(cx+dx*0.35), iy := Round(cy+dy*0.35)
        if Min(x,ix)<0 || Max(x,ix)>=w || Min(y,iy)<0 || Max(y,iy)>=h
            continue
        rim := image ? Gdip_GetPixel(image,x,y) : NumGet(pixels+y*stride,x*4,"UInt")
        core := image ? Gdip_GetPixel(image,ix,iy) : NumGet(pixels+iy*stride,ix*4,"UInt")
        outerG := rim>>8 & 255, innerG := core>>8 & 255
        dark += outerG>=202 && outerG-innerG>=27 && innerG>=60 && innerG>(core>>16 & 255)
    }
    return dark >= 3
}
