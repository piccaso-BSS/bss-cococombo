class BuffManager {
    Running := 0

    __New() {
        this.Active := Map()
        this.Running := 1
        this.ScanInterval := 3000
        this.Tick := 0
        this.NumPriority := [9,8,7,6,5,4,3,2,1]
        this.TimeStarted := ToUnix()
        (this.BuffValues := Map()).CaseSense := 0
        for v in ["haste","melody","Red_Boost","Blue_Boost","whiteboost","focus","bombcombo","balloonaura","clock","jbshare","babylove","pine_tree","bamboo_","blue_flower","snowflake_","inspire","bear","pollenmark","honeymark","festivemark","popstar","comforting","motivating","satisfying","refreshing","invigorating","blessing","bloat","guiding","mondo","reindeerfetch","tideblessing"]
            this.BuffValues[v] := Map()

        this._TimerFn := ObjBindMethod(this, "CheckBuffs")
    }

    CheckBuffs(*) {
        if !this.Running
            return

        GetRobloxClientPos(), YChange := GetYChange()
        if !windowWidth || !YChange
            Return
        
        ;boost buffs
        pBMRegion := Gdip_BitmapFromScreen(windowX "|" windowY+YChange+37 "|" windowWidth "|" 38)
        for k, v in BoostBitmaps
        {
            if (Gdip_ImageSearch(pBMRegion, BoostBitmaps[k],&list,,,,,,, 0) = 1)
            {
                x := windowX+SubStr(list, 1, InStr(list, ",")-1)
                BuffNumber := ((n:=this.GetBuffValue(pBMRegion, x)) = "" ? 1 : n)
                if (BuffNumber > 10)
                    BuffNumber := SubStr(BuffNumber, 1, 1)

                this.BuffValues[k][this.Tick] := BuffNumber
            }

            else
                this.BuffValues[k][this.Tick] := 0
        }

        Gdip_DisposeImage(pBMRegion)
        this.Tick++
    }

    StartDetection() {
        this.Running := 1, SetTimer(this._TimerFn, ((this.Running ? this.ScanInterval : 0)))
    }

    StopDetection() {
        if !this.Running
            return

        this.Running := 0
        SetTimer(this._TimerFn, 0)

        for k, v in BoostBitmaps
        {
            if this.BuffValues[v].Count > 0
            {
                total := 0
                for _, val in this.BuffValues[v]
                    total += val

                MsgBox(v "`n`navg uptime over " this.Tick*3 "s: " (total > 0 ? (((this.BuffValues[v].Count)//this.Tick)*100) : 0) "%`navg buff value: " total/this.Tick "x")
            }
        }
    }

    GetBuffValue(pBitmap, startX := 0) {
        result := ""
        x := startX
        searchW := 38
        searchEnd := startX + searchW

        digitSets := ["regular", "Reduced", "Enlarged"]

        while (x < searchEnd) {
            foundDigit := ""
            foundX := 1e9
            foundW := 0

            for _, setName in digitSets {
                digitMap := buff_characters[setName]

                for digit, pDigitBM in digitMap {
                    if Gdip_ImageSearch(pBitmap, pDigitBM, &pos, x, 0, searchEnd, , , , 6) {
                        fx := Integer(SubStr(pos, 1, InStr(pos, ",") - 1))

                        if (fx < foundX) {
                            foundX := fx
                            foundDigit := digit
                            foundW := Gdip_GetImageWidth(pDigitBM)
                        }
                    }
                }
            }

            if (foundDigit = "")
                break

            result .= foundDigit
            x := foundX + foundW
        }

        return result
    }
    
    
}

;bitmaps

;//todo: finish boost bitmaps
(BoostBitmaps := Map()).CaseSense := 0
BoostBitmaps["Red_Boost"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAgAAAABCAYAAADjAO9DAAAALUlEQVR4AQAhAN7/AnvUeP91nWb/l35p/7txZv+/cGX/pnll/32QZP95znX/AAAA///uqW8IAAAABklEQVQDAE/TFI+pc+GIAAAAAElFTkSuQmCC")
BoostBitmaps["Blue_Boost"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAgAAAABCAYAAADjAO9DAAAALUlEQVR4AQAhAN7/AnrVef9npHT/aZSX/2eZu/9lmr//ZZem/2WbfP93z3j/AAAA//+7nUutAAAABklEQVQDAFc5FStQC50+AAAAAElFTkSuQmCC")
BoostBitmaps["Balloon_Aura"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAA0AAAABCAYAAAAFKSQHAAAAHElEQVR4AZTDMQkAAAACQTCV/WMJohl+OKUedQAAAP//l+sI1AAAAAZJREFUAwBM4SlZmXFAxwAAAABJRU5ErkJggg==")
BoostBitmaps["Honey_Mark"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAkAAAAEBAMAAACuIQj9AAAAMFBMVEUcJhYXKxsXKxwZLx0xNRc0YDI1YTM4ZzZ3axp8cBs9cTueih2vlx7WtiDYtyHsxyJxibSYAAAAI0lEQVR4AQEYAOf/AKqqcwvwAKqqUZ7wAKqqUY3wAKqqYkzwjf0MCuMjsQoAAAAASUVORK5CYII=")
BoostBitmaps["Pollen_Mark"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAAoAAAAFCAMAAABLuo1aAAAAQlBMVEUPHBYRHRcUIhgUJRoaMB0pMiQcNSAuNyYfOSI5QCwnSChdYD81YzQ2ZDQ5ajg8bjo8cDo9cTuEglSknWS9tHLk1YZKij78AAAAQklEQVR4AQE3AMj/ABERERERDggCCxQAERERERERDAYABQAREREREREPCgMBABEREREREAoDBxIAERERERENBAkTFUoXAq+Dil5HAAAAAElFTkSuQmCC")
BoostBitmaps["Focus"] := Gdip_CreateBitmap(8, 1), G := Gdip_GraphicsFromImage(BoostBitmaps["Focus"]), Gdip_GraphicsClear(G, 0xff22ff06), Gdip_DeleteGraphics(G)
BoostBitmaps["Bombo_Combo"] := Gdip_CreateBitmap(8, 1), G := Gdip_GraphicsFromImage(BoostBitmaps["Bombo_Combo"]), Gdip_GraphicsClear(G, 0xff272727), Gdip_DeleteGraphics(G)
BoostBitmaps["Clock"] := Gdip_CreateBitmap(8, 1), G := Gdip_GraphicsFromImage(BoostBitmaps["Clock"]), Gdip_GraphicsClear(G, 0xffe2ac35), Gdip_DeleteGraphics(G)
BoostBitmaps["Inspire"] := Gdip_CreateBitmap(8, 1), G := Gdip_GraphicsFromImage(BoostBitmaps["Inspire"]), Gdip_GraphicsClear(G, 0xfff4ef14), Gdip_DeleteGraphics(G)