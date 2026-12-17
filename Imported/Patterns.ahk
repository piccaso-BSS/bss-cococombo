Center()
{
    if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
    {
        if CheckPollen()
            Return 1

        SetShiftLockState(1)
        walk(7, "d")
        loop 10
        {
            send "{w down}"
            walk_(2.5)
            send "{w up}"
            send "{a down}"
            walk_(10)
            send "{a up}"
            send "{s down}"
            walk_(2.5)
            send "{s up}"
            send "{d down}"
            walk_(10)
            send "{d up}"
        }

        Sleep(150)
        send "{, 2}"
        SetShiftLockState(0)
        Sleep(150)
        send "{w down}"
        walk_(25)
        send "{w up}"
        send "{a down}"
        walk_(15)
        send "{a up}"
        send "{s down}"
        walk_(10)
        send "{s up}"
        send "{d down}"
        walk_(8.5)
        send "{d up}"
        sleep(500)
        send "{. 2}"
        SetShiftLockState(1)
    }

    else
    {
        if CheckPollen()
            Return 1

        SetShiftLockState(1)
        walk(7, "a")
        loop 10
        {
            send "{w down}"
            walk_(2.5)
            send "{w up}"
            send "{d down}"
            walk_(10)
            send "{d up}"
            send "{s down}"
            walk_(2.5)
            send "{s up}"
            send "{a down}"
            walk_(10)
            send "{a up}"
        }

        Sleep(150)
        send "{. 2}"
        SetShiftLockState(0)
        Sleep(150)
        send "{w down}"
        walk_(25)
        send "{w up}"
        send "{d down}"
        walk_(15)
        send "{d up}"
        send "{a down}"
        walk_(12.5)
        send "{a up}"
        send "{s down}"
        walk_(10)
        send "{s up}"
        sleep(500)
        send "{, 2}"
        SetShiftLockState(1)
    }

    return CheckPollen()
}

DiagonalSquare()
{
    Walk(6.5, "s", "d")
    Walk(10, "w")
    Walk(6.5, "s", "a")
    Walk(6.5, "w", "a")
    Walk(10, "s")
    Walk(6.5, "w", "d")

    return CheckPollen()
}

Diamond()
{
    Walk(5, "w", "d")
    Walk(5, "w", "a")
    Walk(5, "s", "a")
    Walk(5, "s", "d")

    return CheckPollen()
}

E_lol()
{
    loop 2 {
        Walk(1.5, "d")
        Walk(5.5, "w")
        Walk(1.5, "d")
        Walk(5.5, "s")
    }
    Walk(5.5, "a")
    loop 2 {
        Walk(5.5, "w")
        Walk(1.5, "d")
        Walk(5.5, "s")
        Walk(1.5, "d")
    }
    Walk(5.5, "w")
    Walk(5.5, "a")
    Walk(5.5, "s")

    return CheckPollen()
}

Lines()
{
    loop 2 {
        Walk(4, "w")
        Walk(1, "a")
        Walk(4, "s")
        Walk(1, "a")
    }
    loop 2 {
        Walk(4, "w")
        Walk(1, "d")
        Walk(4, "s")
        Walk(1, "d")
    }

    return CheckPollen()
}

ModDiamond()
{
    walk(5 * 0.5 + 1, "w", "a")
    walk(10 * 0.5 + 1, "d")
    walk(5 * 0.5 + 1, "w", "a")
    walk(10 * 0.5 + 1, "s")
    walk(5 * 0.5 + 1, "w", "d")
    walk(10 * 0.5 + 1, "a")
    walk(5 * 0.5 + 1, "w", "d")
    walk(5 * 0.5 + 1, "s", "d")
    walk(10 * 0.5 + 1, "a")
    walk(5 * 0.5 + 1, "s", "d")
    walk(10 * 0.5 + 1, "w")
    walk(5 * 0.5 + 1, "s", "a")
    walk(10 * 0.5 + 1, "d")
    walk(5 * 0.5 + 1, "s", "a")

    return CheckPollen()
}

Corners()
{
    return RunCorners()
}

CocoCombo()
{
    return RunCoconutCombo()
}

RunCorners(poll := 0) {
    waitMove := poll ? ((tiles) => Walk_(tiles, 0, poll)) : Walk_
    move := poll ? ((tiles, key1, key2 := 0) => (poll.Call(true), Walk(tiles, key1, key2, 0, poll))) : Walk
    if (Field = "Spider")
    {
        ;rot 0
        SetShiftLockState(1)
        send "{1}"
        loop 5
        {
            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
            }

            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
            }
        }

        SetShiftLockState(0)

        ;rot 1
        if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
        {
            send "{, 3}"
            send "{w down}"
            waitMove(7)
            send "{w up}"
            send "{a down}"
            waitMove(9)
            send "{a up}"
            send "{s down}"
            waitMove(19)
            send "{s up}"
            send "{.}"
            SetShiftLockState(1)
        }

        else
        {
            send "{.}"
            send "{w down}"
            waitMove(30)
            send "{w up}"
            send "{d down}"
            waitMove(15)
            send "{d up}"
            send "{a down}"
            waitMove(5)
            send "{a up}"
            send "{s down}"
            waitMove(2)
            send "{s up}"
            send "{, 3}"
            SetShiftLockState(1)
        }

        send "{1}"
        loop 5
        {
            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
            }

            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
            }
        }

        SetShiftLockState(0)

        ;rot 2
        if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
        {
            send "{,}"
            send "{d down}"
            waitMove(10)
            send "{d up}"
            send "{s down}"
            waitMove(12)
            send "{s up}"
            send "{d down}"
            waitMove(15)
            send "{d up}"
            send "{s down}"
            waitMove(5)
            send "{s up}"
            send "{w down}"
            waitMove(7)
            send "{w up}"
            send "{d down}"
            waitMove(7)
            send "{d up}"
            send "{,}"
            SetShiftLockState(1)
        }

        else
        {
            send "{. 3}"
            send "{w down}"
            waitMove(6)
            send "{w up}"
            send "{a down}"
            waitMove(35)
            send "{a up}"
            send "{. 3}"
            
            send "{w down}"
            waitMove(2)
            send "{w up}"
            send "{a down}"
            waitMove(1)
            send "{a up}"
            SetShiftLockState(1)
        }

        send "{1}"
        loop 5
        {
            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
            }

            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
            }
        }

        SetShiftLockState(0)

        ;rot 3
        if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
        {
            send "{.}"
            send "{w down}"
            waitMove(30)
            send "{w up}"
            send "{w down}"
            waitMove(30)
            send "{w up}"
            send "{d down}"
            waitMove(15)
            send "{d up}"
            send "{a down}"
            waitMove(5)
            send "{a up}"
            send "{s down}"
            waitMove(2)
            send "{s up}"
            send "{, 3}"
            SetShiftLockState(1)
        }

        else
        {
            send "{, 3}"
            send "{w down}"
            waitMove(8)
            send "{w up}"
            send "{a down}"
            waitMove(9)
            send "{a up}"
            send "{s down}"
            waitMove(19)
            send "{s up}"
            send "{.}"
            SetShiftLockState(1)
        }

        send "{1}"
        loop 5
        {
            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
            }

            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
            }
        }

        SetShiftLockState(0)

        ;rot 4
        if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
        {
            send "{. 3}"
            send "{w down}"
            waitMove(6)
            send "{w up}"
            send "{a down}"
            waitMove(35)
            send "{a up}"
            send "{. 3}"
            send "{w down}"
            waitMove(2)
            send "{w up}"
            send "{a down}"
            waitMove(1)
            send "{a up}"
            SetShiftLockState(1)
        }

        else
        {
            send "{,}"
            send "{d down}"
            waitMove(10)
            send "{d up}"
            send "{s down}"
            waitMove(12)
            send "{s up}"
            send "{d down}"
            waitMove(15)
            send "{d up}"
            send "{s down}"
            waitMove(5)
            send "{s up}"
            send "{w down}"
            waitMove(7)
            send "{w up}"
            send "{d down}"
            waitMove(7)
            send "{d up}"
            send "{,}"
            SetShiftLockState(1)
        }
    }

    if (Field = "Pepper")
    {
        if PepperCornerLaps(move, poll)
            return 1

        SetShiftLockState(0)

        ;rot 1
        if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
        {
            send "{.}"
            send "{s down}"
            waitMove(12)
            send "{s up}"
            send "{d down}"
            waitMove(10)
            send "{d up}"
            send "{w down}"
            waitMove(1)
            send "{w up}"
            send "{w down}{a down}"
            waitMove(10.5)
            send "{w up}{a up}"
            send "{a down}"
            waitMove(12)
            send "{a up}"
            send "{.}"
            SetShiftLockState(1)

            if !poll && CheckPollen()
                Return 1
        }

        else
        {
            send "{,}"
            send "{s down}"
            waitMove(12)
            send "{s up}"
            send "{a down}"
            waitMove(10)
            send "{a up}"
            send "{w down}"
            waitMove(1)
            send "{w up}"
            send "{w down}{d down}"
            waitMove(10.5)
            send "{w up}{d up}"
            send "{d down}"
            waitMove(12)
            send "{d up}"
            send "{,}"
            SetShiftLockState(1)

            if !poll && CheckPollen()
                Return 1
        }

        if PepperCornerLaps(move, poll)
            return 1

        SetShiftLockState(0)
        sleep(100)
        
        ;rot 2
        if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
        {
            send "{,}"
            send "{s down}"
            waitMove(12)
            send "{s up}"
            send "{d down}"
            waitMove(40)
            send "{d up}"
            move(2, "w")
            move(8.5, "w", "a")
            send "{,}"
            SetShiftLockState(1)

            if !poll && CheckPollen()
                Return 1
        }

        else
        {
            send "{.}"
            send "{s down}"
            waitMove(12)
            send "{s up}"
            send "{a down}"
            waitMove(40)
            send "{a up}"
            send "{w down}"
            waitMove(2)
            send "{w up}"
            move(8.5, "w", "d")
            send "{.}"
            SetShiftLockState(1)

            if !poll && CheckPollen()
                Return 1
        }
    }

    if (Field = "Rose")
    {
        loop 5
        {
            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
            }

            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
            }

            if !poll && CheckPollen()
                Return 1
        }

        SetShiftLockState(0)

        ;rot 2
        if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
        {
            send "{,}"
            send "{s down}"
            waitMove(8)
            send "{s up}"
            send "{a down}"
            waitMove(5)
            send "{a up}"
            send "{w down}"
            waitMove(12)
            send "{w up}"
            send "{1}"
            send "{w down}"
            waitMove(7)
            send "{w up}"
            send "{d down}"
            waitMove(4)
            send "{d up}"
            send "{. 3}"
            SetShiftLockState(1)

            if !poll && CheckPollen()
                Return 1
        }

        else
        {
            send "{,}"
            send "{s down}"
            waitMove(8)
            send "{s up}"
            send "{a down}"
            waitMove(5)
            send "{a up}"
            send "{w down}"
            waitMove(10)
            send "{w up}"
            send "{d down}"
            waitMove(2)
            send "{d up}"
            send "{1}"
            send "{w down}"
            waitMove(9)
            send "{w up}"
            send "{d down}"
            waitMove(2)
            send "{d up}"
            send "{. 3}"
            SetShiftLockState(1)

            if !poll && CheckPollen()
                Return 1
        }

        loop 5
        {
            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{d down}"
                waitMove(1)
                send "{d up}"
            }

            loop 2
            {
                send "{w down}"
                waitMove(4)
                send "{w up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
                send "{s down}"
                waitMove(4)
                send "{s up}"
                send "{a down}"
                waitMove(1)
                send "{a up}"
            }

            if !poll && CheckPollen()
                Return 1
        }

        SetShiftLockState(0)

        if (AltRole = "Fuzzy 1" || AltRole = "Guiding 1")
        {
            send "{.}"
            send "{w down}"
            waitMove(30)
            send "{w up}"
            send "{w down}"
            waitMove(30)
            send "{w up}"
            send "{d down}"
            waitMove(10)
            send "{d up}"
            send "{s down}"
            waitMove(2)
            send "{s up}"
            send "{a down}"
            waitMove(0.25)
            send "{a up}"
            send "{, 3}"
            SetShiftLockState(1)

            if !poll && CheckPollen()
                Return 1
        }

        else
        {
            send "{.}"
            send "{a down}"
            waitMove(3)
            send "{a up}"
            send "{w down}"
            waitMove(30)
            send "{w up}"
            send "{w down}"
            waitMove(30)
            send "{w up}"
            send "{d down}"
            waitMove(10)
            send "{d up}"
            send "{a down}"
            waitMove(1.25)
            send "{a up}"
            send "{s down}"
            waitMove(4)
            send "{s up}"
            send "{, 3}"
            SetShiftLockState(1)

            if !poll && CheckPollen()
                Return 1
        }
    }

    return poll ? 0 : CheckPollen()
}

Snake()
{
    loop 2 {
        Walk(5, "d")
        Walk(1, "w")
        Walk(5, "a")
        Walk(1, "w")
    }

    loop 2 {
        Walk(5, "d")
        Walk(1, "s")
        Walk(5, "a")
        Walk(1, "s")
    }

    return CheckPollen()
}

Squares()
{
    Walk(5, "d")
    Walk(5, "w")
    Walk(5, "a")
    Walk(5, "s")

    return CheckPollen()
}

SquaresV2()
{
    Walk(2.5, "d")
    Walk(2.5, "w")
    Walk(2.5, "a")
    Walk(2.5, "s")

    Walk(4, "d")
    Walk(4, "w")
    Walk(4, "a")
    Walk(4, "s")

    Walk(6, "d")
    Walk(6, "w")
    Walk(6, "a")
    Walk(6, "s")

    return CheckPollen()
}

SuperCat()
{
    Walk(1.25 * 0.5, "a")
    Walk(7 * 0.5, "w")
    Walk(1.25 * 0.5, "a")
    Walk(6.66 * 0.5, "s")
    Walk(1.25 * 0.5, "a")
    Walk(7 * 0.5, "w")
    Walk(2 * 0.5, "a")
    Walk(6.5 * 0.5, "s")

    Walk(1.25 * 0.5, "d")
    Walk(7 * 0.5, "w")
    Walk(1.25 * 0.5, "d")
    Walk(6.66 * 0.5, "s")
    Walk(1.25 * 0.5, "d")
    Walk(7 * 0.5, "w")
    Walk(2 * 0.5, "d")
    Walk(6.5 * 0.5, "s")

    return CheckPollen()
}
PepperCornerLaps(move, poll) {
    patches := poll ? CaptureCoconutCorner() : []
    try loop 6 {
            move(2.5, "w")
            move(2.5, "d")
            move(5, "s")
            move(5, "a")
            move(5, "w")
            move(2.5, "d")
            move(2.5, "s")

            if !poll && CheckPollen()
                Return 1
            if poll
                AlignCornerPatches(patches, GetRobloxHWND())
    } finally {
        for patch in patches
            Gdip_DisposeImage(patch.bitmap)
    }
    return 0
}
