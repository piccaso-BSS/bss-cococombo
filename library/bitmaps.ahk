bmpInit(path) {
    bmpMap := Map()
    loop files path "\*.png", "R" {
        pBitmap := Gdip_CreateBitmapFromFile(A_LoopFilePath)
        bmpMap[StrReplace(A_LoopFileName, ".png", "")] := pBitmap
    }
    return bmpMap
}
