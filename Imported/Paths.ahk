;pepper
PepperPollinateFuzzy1()
{
    PepperEntryWalk(3, "s")
    Sleep(250)
    send 1
    if Pattern = "CocoCombo"
        ApproachPepperCorner("s")
    else {
        PepperEntryWalk(19, "s")
        PepperEntryWalk(20, "d")
    }
    if Pattern != "CocoCombo"
        PepperEntryWalk(2, "w")
    PepperEntryWalk(Pattern = "CocoCombo" ? 2.5 : 8.5, "w", "a")
    send "{,}"
    sleep(100)
    SetShiftLockState(1)
}

PepperPollinateFuzzy2()
{
    PepperEntryWalk(3, "w")
    Sleep(250)
    send 1
    if Pattern = "CocoCombo"
        ApproachPepperCorner("w")
    else {
        PepperEntryWalk(19, "w")
        PepperEntryWalk(20, "d")
    }
    if Pattern != "CocoCombo"
        PepperEntryWalk(2.5, "s")
    PepperEntryWalk(Pattern = "CocoCombo" ? 2.5 : 8.5, "s", "a")
    send "{, 3}"
    sleep(100)
    SetShiftLockState(1)
}

ToPepperCannon()
{
    send "{d down}"
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(2)
    send "{w down}"
    walk_(2)
    send "{w up}"
    walk_(20)
    send "{d down}"
    walk_(10)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(9)
    send "{d up}"
    send "{w down}"
    walk_(5)
    send "{w up}"
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    send "{w down}"
    walk_(5)
    send "{a down}"
    walk_(1)
    send "{a up}"
    walk_(10)
    send "{d down}"
    walk_(3)
    send "{d up}"
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    HyperSleep(750)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(5)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(10)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(3)
    send "{w up}"
    HyperSleep(250)
    Glide(MoveRight)
    send "{d down}"
    walk_(15)
    send "{d up}"
    send "{w down}"
    walk_(5)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(12)
    send "{w up}"
    send "{d down}"
    walk_(2)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(14.5)
    send "{d up}"
}

ToPepperWalk()
{
    send "{d down}"
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(2)
    send "{w down}"
    walk_(2)
    send "{w up}"
    walk_(20)
    send "{d down}"
    walk_(10)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(9)
    send "{d up}"
    send "{w down}"
    walk_(5)
    send "{w up}"
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    send "{w down}"
    walk_(5)
    send "{a down}"
    walk_(1)
    send "{a up}"
    walk_(10)
    send "{d down}"
    walk_(3)
    send "{d up}"
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    HyperSleep(750)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(5)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(10)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(3)
    send "{w up}"
    HyperSleep(250)
    Glide(MoveRight)
    send "{d down}"
    walk_(15)
    send "{d up}"
    send "{w down}"
    walk_(5)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(12)
    send "{w up}"
    send "{d down}"
    walk_(2)
    send "{space down}"
    HyperSleep(100)
    send "{space up}"
    walk_(14.5)
    send "{d up}"
}

;rose
RosePollinateFuzzy1()
{
    send "{1}"
    walk(20, "s")
    walk(7, "a")
    walk(2, "w")
    walk(0.25, "d")
    send "{.}"
    sleep(100)
    SetShiftLockState(1)
}

RosePollinateFuzzy2()
{
    walk(40, "d")
    walk(2.5, "a")
    send "{1}"
    walk(22, "w")
    walk(5, "d")
    walk(1.5, "a")
    walk(4.5, "s")
    send "{, 3}"
    sleep(100)
    SetShiftLockState(1)
}

ToRoseCannon()
{
    send "{e}"
    Send "{d down}"
    sleep(75)
    Send "{Space}"
    sleep(600)
    Send "{Space}"
    sleep(2500)
    Send "{Space}"
    Send "{d up}"
    sleep(2000)
}

ToRoseWalk()
{
    walk(13, "s")
    walk(30, "s", "d")
    walk(12, "w")
    walk(12, "s")
    jump()
    walk(7, "d")
    walk(20, "s")
}

;spider
Dropper1()
{
    walk(11, "s")
    walk(12, "d")
    SetShiftLockState(1)
    SetYaw(1)
}

Dropper2()
{
    walk(16, "s")
    walk(12, "d")
    SetShiftLockState(1)
    SetYaw(3)
}

Dropper3()
{
    walk(11, "s")
    walk(18, "d")
    SetShiftLockState(1)
    SetYaw(7)
}

Dropper4()
{
    walk(16, "s")
    walk(18, "d")
    SetShiftLockState(1)
    SetYaw(5)
}

SpiderFuzzyPos()
{
    walk(8, "s")
    walk(14, "d")
    send "{1}"
    send "{PgUp 10}"
}

SpiderFuzzy2Pos()
{
    walk(32.5, "s", "d")
    walk(1, "s")
    walk(1.5, "d")
    send "{,}"
}

ToSpiderDroppersCannon()
{
    send "{e}"
    SetYaw(4)
    hypersleep(1000)
    send "{w down}{space 2}"
    hypersleep(300)
    send "{w up}{space}"
    hypersleep(1500)
    walk(20, "w")
    walk(18, "a")
}

ToSpiderDroppersWalk()
{
    HyperSleep(500)
    walk(2, "w")
    Glide(MoveUp)
    walk(5, "w")
    walk(2, "d")
    Glide(MoveRight)
    walk(10, "d")
    walk(23, "w")
    glide(MoveUp)
    HyperSleep(150)
    Send "{w down}{a down}"
    loop 2
    {
        Jump()
        sleep(250)
    }
    HyperSleep(500)
    Send "{w up}{a up}"
    walk(15, "w")
    walk(20, "a")
}

ToSpiderFuzzyCannon()
{
    send "{e}"
    SetYaw(4)
    hypersleep(1000)
    send "{w down}{space 2}"
    hypersleep(300)
    send "{w up}{space}"
    hypersleep(1500)
    walk(15, "w")
    walk(18, "a")
}

ToSpiderFuzzyWalk()
{
    walk(60, "s", "a")
    SetYaw(4)
    walk(8, "d")
    walk(40, "w")
    walk(20, "a")
    walk(25, "w")
    walk(10, "a")
}