;============================================================================
; GROUP MEMBERS: Fajar, Hafsa, Ayesha, Maha, Zainab
; PROJECT:       Cute Pink Hangman Game Start Screen (Real-Mode .COM)
; ASSEMBLER:     NASM (16-bit .COM format, org 0x100)
; ENVIRONMENT:   DOS / DOSBox 0.74
; SYLLABUS USED: COAL Lectures 7-10 (Subroutines, Stack Frames, 0xB800 Video
;                Memory, String Instructions STOSW/LODSB, Software Interrupts)
;============================================================================

[org 0x100]

jmp start

;----------------------------------------------------------------------------
; DATA DECLARATIONS
;----------------------------------------------------------------------------
selectedMenu:   dw 0            ; 0 = Start Game, 1 = Instructions, 2 = Options, 3 = Exit
soundEnabled:   dw 1            ; 1 = Sound ON, 0 = Sound OFF
themeMode:      dw 0            ; 0 = Bubblegum Pink (Default), 1 = Pastel Sky Blue
animTick:       dw 0            ; Counter for cute twinkling hearts/stars

; Cute ASCII Art Banner ("HANGMAN")
logoLine1:      db ' _   _    _    _   _  ____ __  __    _    _   _ '
logoLine2:      db '| | | |  / \  | \ | |/ ___|  \/  |  / \  | \ | |'
logoLine3:      db '| |_| | / _ \ |  \| | |  _| |\/| | / _ \ |  \| |'
logoLine4:      db '|  _  |/ ___ \| |\  | |_| | |  | |/ ___ \| |\  |'
logoLine5:      db '|_| |_/_/   \_\_| \_|\____|_|  |_/_/   \_\_| \_|'
logoWidth:      dw 48

subtitleStr:    db '<3  CUTE WORD GUESSING EDITION  <3'
subtitleLen:    dw 34

teamCredit:     db 'By: Fajar, Hafsa, Ayesha, Maha & Zainab'
teamLen:        dw 39

; Cute Mini Gallows & Smiling Mascot Art (Left side of screen)
gallows1:       db '  +-----+  '
gallows2:       db '  |     |  '
gallows3:       db '  |   (^_^)'
gallows4:       db '  |   /| |\ '
gallows5:       db '  |    / \ '
gallows6:       db '==========='
gallowsWidth:   dw 11

; Menu Options
opt0Text:       db ' Start Game   '
opt1Text:       db ' Instructions '
opt2Text:       db ' Options      '
opt3Text:       db ' Exit         '
optLen:         dw 14

menuHint:       db '[UP/DOWN] Move   [ENTER] Select   [ESC] Quit'
menuHintLen:    dw 44

; Instructions Screen Strings
instHdr:        db '*** HOW TO PLAY HANGMAN ***'
instHdrLen:     dw 27
instLine1:      db '<3 Guess the secret word one letter (A-Z) at a time.'
instLine1Len:   dw 52
instLine2:      db '<3 Correct letters appear in the word slots!'
instLine2Len:   dw 44
instLine3:      db '<3 4 wrong guesses complete the little stick friend.'
instLine3Len:   dw 52
instBack:       db 'Press ANY KEY to return to the Start Screen...'
instBackLen:    dw 46

; Options Screen Strings
optHdr:         db '*** CUTE SETTINGS & OPTIONS ***'
optHdrLen:      dw 31
optSoundOn:     db '1. Sound Effects :  [ ON  ]  (Press S to toggle)'
optSoundOff:    db '1. Sound Effects :  [ OFF ]  (Press S to toggle)'
optSoundLen:    dw 48
optTheme0:      db '2. Screen Theme  :  [ BUBBLEGUM PINK ] (Press T to toggle)'
optTheme1:      db '2. Screen Theme  :  [ PASTEL SKY     ] (Press T to toggle)'
optThemeLen:    dw 58
optBack:        db 'Press ENTER or ESC to save and return...'
optBackLen:     dw 40

; Start Game Action (Loading + Dummy Preview Screen)
loadTitle:      db 'Preparing cute word puzzle...'
loadTitleLen:   dw 29
dummyTitle:     db '=== HANGMAN GAME PREVIEW SCREEN ==='
dummyTitleLen:  dw 35
dummyWord:      db 'Secret Word:   _   _   _   _   _ '
dummyWordLen:   dw 33
dummyLives:     db 'Hearts Left:  <3  <3  <3  <3'
dummyLivesLen:  dw 28
dummyBack:      db '(Start Screen Demo Complete - Press ANY KEY for Menu)'
dummyBackLen:   dw 53

;============================================================================
; SUBROUTINE: hideCursor / showCursor (BIOS Video Interrupt INT 10h)
;============================================================================
hideCursor:
    push ax
    push cx
    mov ah, 01h             ; INT 10h Function 01h: Set cursor shape
    mov cx, 0x2607          ; Bit 5 set (20h) hides blinking cursor
    int 10h
    pop cx
    pop ax
    ret

showCursor:
    push ax
    push cx
    mov ah, 01h             ; Restore normal underline cursor before DOS exit
    mov cx, 0x0607
    int 10h
    pop cx
    pop ax
    ret

;============================================================================
; SUBROUTINE: getBgAttr
; Helper that returns the active background attribute in AH:
;   themeMode 0 -> 0x5F (Bright White on Pink/Magenta)
;   themeMode 1 -> 0x1F (Bright White on Pastel Blue)
;============================================================================
getBgAttr:
    mov ah, 0x5F            ; Default: Bright White (F) on Pink/Magenta (5)
    cmp word [themeMode], 0
    je bgReady
    mov ah, 0x1F            ; Alternate: Bright White (F) on Blue (1)
bgReady:
    ret

;============================================================================
; SUBROUTINE: clearScreenAttr (Lecture 7 Stack Frame + Lecture 9 REP STOSW)
; Stack Parameter: [bp+4] = Attribute byte (low byte of pushed word)
;============================================================================
clearScreenAttr:
    push bp
    mov bp, sp
    push es
    push ax
    push cx
    push di

    mov ax, 0xB800          ; Direct VGA text-mode video segment (Lecture 8)
    mov es, ax
    xor di, di              ; Start at offset 0 (top-left of screen)
    mov cx, 2000            ; 80 columns x 25 rows = 2000 words
    mov ah, [bp+4]          ; Load color attribute from stack parameter
    mov al, ' '             ; Space character (0x20)

    cld                     ; Clear Direction Flag (forward fill, Lecture 9)
    rep stosw               ; Repeat CX times: [ES:DI] = AX, DI += 2

    pop di
    pop cx
    pop ax
    pop es
    pop bp
    ret 2                   ; Clean up 2-byte parameter from stack (Lecture 7)

;============================================================================
; SUBROUTINE: printstrAttr (Lecture 7 Stack Frame + Lecture 9 LODSB/STOSW)
; Stack Parameters:
;   [bp+10] = Screen byte offset = (row * 80 + col) * 2
;   [bp+8]  = String memory offset in DS
;   [bp+6]  = String length (CX)
;   [bp+4]  = Color attribute byte
;============================================================================
printstrAttr:
    push bp
    mov bp, sp
    push es
    push ax
    push cx
    push si
    push di

    mov ax, 0xB800
    mov es, ax
    mov di, [bp+10]         ; Destination video offset
    mov si, [bp+8]          ; Source string offset
    mov cx, [bp+6]          ; Number of characters
    mov ah, [bp+4]          ; Color attribute byte

    cld
nextCharLoop:
    lodsb                   ; Load byte from [DS:SI] into AL, increment SI
    stosw                   ; Store AX (attr + char) to [ES:DI], DI += 2
    loop nextCharLoop

    pop di
    pop si
    pop cx
    pop ax
    pop es
    pop bp
    ret 8                   ; Discard 4 word parameters (8 bytes)

;============================================================================
; SUBROUTINE: delay (Software timing loop for animations)
;============================================================================
delay:
    push cx
    push dx
    mov dx, 6
outerDelay:
    mov cx, 55000
innerDelay:
    loop innerDelay
    dec dx
    jnz outerDelay
    pop dx
    pop cx
    ret

;============================================================================
; SUBROUTINE: playBeep (Audio feedback via DOS INT 21h if Sound is ON)
;============================================================================
playBeep:
    push ax
    push dx
    cmp word [soundEnabled], 1
    jne skipBeep
    mov ah, 02h             ; DOS INT 21h Function 02h: Display character
    mov dl, 07h             ; ASCII 07h = BEL (system beep)
    int 21h
skipBeep:
    pop dx
    pop ax
    ret

;============================================================================
; SUBROUTINE: drawCuteBorder
; Draws an Extended ASCII double-line box around the 80x25 screen (Lecture 8)
;============================================================================
drawCuteBorder:
    push es
    push ax
    push cx
    push di

    mov ax, 0xB800
    mov es, ax

    ; Pick border color based on themeMode
    mov ah, 0x5E            ; Bright Yellow on Pink/Magenta (Default)
    cmp word [themeMode], 0
    je borderColorReady
    mov ah, 0x1D            ; Light Magenta on Pastel Blue
borderColorReady:

    ; Top-left corner (201 = 0xC9) & Top-right corner (187 = 0xBB)
    mov al, 201
    mov [es:0], ax
    mov al, 187
    mov [es:158], ax

    ; Top & Bottom horizontal bars (205 = 0xCD)
    mov al, 205
    mov di, 2
    mov cx, 78
horizLoop:
    mov [es:di], ax         ; Row 0
    mov [es:di+3840], ax    ; Row 24 (24 * 160 = 3840)
    add di, 2
    loop horizLoop

    ; Bottom-left corner (200 = 0xC8) & Bottom-right corner (188 = 0xBC)
    mov al, 200
    mov [es:3840], ax
    mov al, 188
    mov [es:3998], ax

    ; Left & Right vertical bars (186 = 0xBA)
    mov al, 186
    mov di, 160
    mov cx, 23
vertLoop:
    mov [es:di], ax         ; Col 0
    mov [es:di+158], ax     ; Col 79
    add di, 160
    loop vertLoop

    pop di
    pop cx
    pop ax
    pop es
    ret

;============================================================================
; SUBROUTINE: drawLogoAndMascot
; Draws the cute HANGMAN title banner, team credit, and smiling mascot
;============================================================================
drawLogoAndMascot:
    push ax
    push bx

    ; Determine banner & text colors based on active theme
    mov bl, 0x5F            ; Bright White on Pink (Default)
    mov bh, 0x5E            ; Bright Yellow on Pink (Default)
    cmp word [themeMode], 0
    je drawTitleLines
    mov bl, 0x1E            ; Yellow on Blue
    mov bh, 0x1B            ; Light Cyan on Blue

drawTitleLines:
    ; Row 2, Col 24 -> (2*80 + 24)*2 = 368
    push word 368
    push word logoLine1
    push word [logoWidth]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    ; Row 3, Col 24 -> 528
    push word 528
    push word logoLine2
    push word [logoWidth]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    ; Row 4, Col 24 -> 688
    push word 688
    push word logoLine3
    push word [logoWidth]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    ; Row 5, Col 24 -> 848
    push word 848
    push word logoLine4
    push word [logoWidth]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    ; Row 6, Col 24 -> 1008
    push word 1008
    push word logoLine5
    push word [logoWidth]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    ; Cute Subtitle at Row 8, Col 30 -> (8*80 + 30)*2 = 1340
    push word 1340
    push word subtitleStr
    push word [subtitleLen]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Cute Gallows & Smiling Mascot on Left (Rows 10..15, Col 8)
    push word 1616
    push word gallows1
    push word [gallowsWidth]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    push word 1776
    push word gallows2
    push word [gallowsWidth]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    push word 1936
    push word gallows3
    push word [gallowsWidth]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    push word 2096
    push word gallows4
    push word [gallowsWidth]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    push word 2256
    push word gallows5
    push word [gallowsWidth]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    push word 2416
    push word gallows6
    push word [gallowsWidth]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Team Credit at Row 20, Col 20 -> (20*80 + 20)*2 = 3240
    push word 3240
    push word teamCredit
    push word [teamLen]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Navigation Hint at Row 22, Col 18 -> (22*80 + 18)*2 = 3556
    push word 3556
    push word menuHint
    push word [menuHintLen]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    pop bx
    pop ax
    ret

;============================================================================
; SUBROUTINE: drawSparkleAnimation
; Animates cute twinkling hearts (ASCII 3) & sparkles (*) on the start screen
;============================================================================
drawSparkleAnimation:
    push es
    push ax

    mov ax, 0xB800
    mov es, ax

    xor word [animTick], 1  ; Toggle animation frame between 0 and 1
    cmp word [animTick], 0
    jne frameTwo

frameOne:
    ; Frame 1: Heart (ASCII 3) & Star '*'
    mov ah, 0x5E            ; Bright Yellow on Pink (Default)
    cmp word [themeMode], 0
    je f1Show
    mov ah, 0x1C            ; Light Red on Blue
f1Show:
    mov al, 3               ; Extended ASCII 3 = Heart symbol
    mov [es:1452], ax       ; Above mascot
    mov [es:2588], ax       ; Below mascot

    mov al, '*'
    mov [es:1476], ax
    mov [es:2568], ax
    jmp animDone

frameTwo:
    ; Frame 2: Swap Heart and Star positions for a cute twinkle effect
    mov ah, 0x5F            ; Bright White on Pink (Default)
    cmp word [themeMode], 0
    je f2Show
    mov ah, 0x1E            ; Yellow on Blue
f2Show:
    mov al, '*'
    mov [es:1452], ax
    mov [es:2588], ax

    mov al, 3               ; Heart symbol
    mov [es:1476], ax
    mov [es:2568], ax

animDone:
    pop ax
    pop es
    ret

;============================================================================
; SUBROUTINE: drawMenuOptions
; Draws the 4 menu options with reverse-video highlight + cute heart selector
;============================================================================
drawMenuOptions:
    push es
    push ax
    push bx
    push di

    mov ax, 0xB800
    mov es, ax

    ; Normal attribute vs Selected highlight attribute
    mov bl, 0x5F            ; Normal: Bright White on Pink (Default)
    mov bh, 0x75            ; Selected: Pink/Magenta on Light Gray
    cmp word [themeMode], 0
    je drawItem0
    mov bl, 0x1F            ; Normal: Bright White on Blue
    mov bh, 0x7D            ; Selected: Light Magenta on Light Gray

drawItem0:
    ; Option 0: Start Game -> Row 11, Col 38 -> (11*80 + 38)*2 = 1836
    push word 1836
    push word opt0Text
    push word [optLen]
    xor ax, ax
    mov al, bl
    cmp word [selectedMenu], 0
    jne callItem0
    mov al, bh
callItem0:
    push ax
    call printstrAttr

drawItem1:
    ; Option 1: Instructions -> Row 13, Col 38 -> (13*80 + 38)*2 = 2156
    push word 2156
    push word opt1Text
    push word [optLen]
    xor ax, ax
    mov al, bl
    cmp word [selectedMenu], 1
    jne callItem1
    mov al, bh
callItem1:
    push ax
    call printstrAttr

drawItem2:
    ; Option 2: Options -> Row 15, Col 38 -> (15*80 + 38)*2 = 2476
    push word 2476
    push word opt2Text
    push word [optLen]
    xor ax, ax
    mov al, bl
    cmp word [selectedMenu], 2
    jne callItem2
    mov al, bh
callItem2:
    push ax
    call printstrAttr

drawItem3:
    ; Option 3: Exit -> Row 17, Col 38 -> (17*80 + 38)*2 = 2796
    push word 2796
    push word opt3Text
    push word [optLen]
    xor ax, ax
    mov al, bl
    cmp word [selectedMenu], 3
    jne callItem3
    mov al, bh
callItem3:
    push ax
    call printstrAttr

    ; Clear old selector spots at Col 34 & Col 53 for rows 11, 13, 15, 17
    mov ah, bl
    mov al, ' '
    mov [es:1828], ax
    mov [es:1830], ax
    mov [es:1866], ax
    mov [es:1868], ax

    mov [es:2148], ax
    mov [es:2150], ax
    mov [es:2186], ax
    mov [es:2188], ax

    mov [es:2468], ax
    mov [es:2470], ax
    mov [es:2506], ax
    mov [es:2508], ax

    mov [es:2788], ax
    mov [es:2790], ax
    mov [es:2826], ax
    mov [es:2828], ax

    ; Find row offset for active selector indicator
    cmp word [selectedMenu], 0
    jne chkSel1
    mov di, 1828
    jmp drawCuteArrows
chkSel1:
    cmp word [selectedMenu], 1
    jne chkSel2
    mov di, 2148
    jmp drawCuteArrows
chkSel2:
    cmp word [selectedMenu], 2
    jne chkSel3
    mov di, 2468
    jmp drawCuteArrows
chkSel3:
    mov di, 2788

drawCuteArrows:
    ; Draw heart + arrow on left: [heart]>
    mov ah, 0x5E            ; Bright Yellow on Pink (Default)
    cmp word [themeMode], 0
    je putLeftArrow
    mov ah, 0x1E            ; Bright Yellow on Blue
putLeftArrow:
    mov al, 3               ; Cute Heart symbol
    mov [es:di], ax
    mov al, '>'
    mov [es:di+2], ax

    ; Draw <[heart] on right side of highlighted option
    mov al, '<'
    mov [es:di+38], ax
    mov al, 3
    mov [es:di+40], ax

    pop di
    pop bx
    pop ax
    pop es
    ret

;============================================================================
; SUBROUTINE: renderFullStartScreen
; Clears screen and draws border, logo, mascot, and menu options
;============================================================================
renderFullStartScreen:
    push ax

    call getBgAttr
    xor al, al
    xchg al, ah             ; Put attribute byte into AL for stack push
    push ax
    call clearScreenAttr

    call drawCuteBorder
    call drawLogoAndMascot
    call drawMenuOptions
    call drawSparkleAnimation

    pop ax
    ret

;============================================================================
; ACTION SUBROUTINE 1: startGameAction (Rubric: Animation + Dummy Screen)
;============================================================================
startGameAction:
    push es
    push ax
    push bx
    push cx
    push di

    call playBeep

    ; Set colors based on active theme (Pink default)
    mov bl, 0x5F            ; White on Pink
    mov bh, 0x5E            ; Yellow on Pink
    cmp word [themeMode], 0
    je loadClear
    mov bl, 0x1F            ; White on Blue
    mov bh, 0x1E            ; Yellow on Blue

loadClear:
    xor ax, ax
    mov al, bl
    push ax
    call clearScreenAttr
    call drawCuteBorder

    ; Prompt at Row 10, Col 25 -> (10*80 + 25)*2 = 1650
    push word 1650
    push word loadTitle
    push word [loadTitleLen]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Animate 20 heart steps across Row 12, Col 30 -> (12*80 + 30)*2 = 1980
    mov ax, 0xB800
    mov es, ax
    mov di, 1980
    mov cx, 20
loadBarLoop:
    mov ah, bh              ; Yellow hearts on Pink background
    mov al, 3               ; Cute heart character
    mov [es:di], ax
    add di, 2
    call delay
    loop loadBarLoop

    ; Step 2: Transition to Dummy Game Preview Screen
    xor ax, ax
    mov al, bl
    push ax
    call clearScreenAttr
    call drawCuteBorder

    ; Preview Header: Row 4, Col 22 -> 684
    push word 684
    push word dummyTitle
    push word [dummyTitleLen]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Draw Gallows Mascot on Preview Screen
    push word 1300
    push word gallows1
    push word [gallowsWidth]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    push word 1460
    push word gallows2
    push word [gallowsWidth]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    push word 1620
    push word gallows3
    push word [gallowsWidth]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    push word 1780
    push word gallows4
    push word [gallowsWidth]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    push word 1940
    push word gallows5
    push word [gallowsWidth]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    push word 2100
    push word gallows6
    push word [gallowsWidth]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Dummy Secret Word Slots: Row 10, Col 32 -> 1664
    push word 1664
    push word dummyWord
    push word [dummyWordLen]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    ; Dummy Hearts/Lives: Row 13, Col 32 -> 2144
    push word 2144
    push word dummyLives
    push word [dummyLivesLen]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Return Instruction: Row 20, Col 13 -> 3226
    push word 3226
    push word dummyBack
    push word [dummyBackLen]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Wait for any key via BIOS INT 16h AH=00h
    mov ah, 00h
    int 16h

    pop di
    pop cx
    pop bx
    pop ax
    pop es
    ret

;============================================================================
; ACTION SUBROUTINE 2: showInstructionsScreen (Rubric: Instructions + Return)
;============================================================================
showInstructionsScreen:
    push ax
    push bx

    call playBeep

    mov bl, 0x5F            ; White on Pink (Default)
    mov bh, 0x5E            ; Yellow on Pink (Default)
    cmp word [themeMode], 0
    je instClear
    mov bl, 0x1F
    mov bh, 0x1E

instClear:
    xor ax, ax
    mov al, bl
    push ax
    call clearScreenAttr
    call drawCuteBorder

    ; Header: Row 4, Col 26 -> 692
    push word 692
    push word instHdr
    push word [instHdrLen]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Rule 1: Row 8, Col 14 -> 1308
    push word 1308
    push word instLine1
    push word [instLine1Len]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    ; Rule 2: Row 11, Col 14 -> 1788
    push word 1788
    push word instLine2
    push word [instLine2Len]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Rule 3: Row 14, Col 14 -> 2268
    push word 2268
    push word instLine3
    push word [instLine3Len]
    xor ax, ax
    mov al, bl
    push ax
    call printstrAttr

    ; Return Prompt: Row 19, Col 17 -> 3074
    push word 3074
    push word instBack
    push word [instBackLen]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Wait for any keypress via BIOS INT 16h
    mov ah, 00h
    int 16h

    pop bx
    pop ax
    ret

;============================================================================
; ACTION SUBROUTINE 3: showOptionsScreen (Rubric: Toggle Settings)
;============================================================================
showOptionsScreen:
    push ax
    push bx

    call playBeep

optRedraw:
    mov bl, 0x5F            ; White on Pink (Default)
    mov bh, 0x5E            ; Yellow on Pink (Default)
    cmp word [themeMode], 0
    je optClear
    mov bl, 0x1F
    mov bh, 0x1E

optClear:
    xor ax, ax
    mov al, bl
    push ax
    call clearScreenAttr
    call drawCuteBorder

    ; Header: Row 4, Col 24 -> 688
    push word 688
    push word optHdr
    push word [optHdrLen]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Option 1: Sound ON/OFF -> Row 9, Col 16 -> 1472
    push word 1472
    cmp word [soundEnabled], 1
    jne pushSoundOff
    push word optSoundOn
    jmp pushSoundRest
pushSoundOff:
    push word optSoundOff
pushSoundRest:
    push word [optSoundLen]
    push word 0x0075        ; Pink/Magenta text on Light Gray badge
    call printstrAttr

    ; Option 2: Theme PINK/BLUE -> Row 13, Col 11 -> 2102
    push word 2102
    cmp word [themeMode], 0
    jne pushTheme1
    push word optTheme0
    jmp pushThemeRest
pushTheme1:
    push word optTheme1
pushThemeRest:
    push word [optThemeLen]
    push word 0x0075
    call printstrAttr

    ; Return Prompt: Row 19, Col 20 -> 3080
    push word 3080
    push word optBack
    push word [optBackLen]
    xor ax, ax
    mov al, bh
    push ax
    call printstrAttr

    ; Read key via BIOS INT 16h AH=00h
    mov ah, 00h
    int 16h

    cmp al, 's'
    je toggleSound
    cmp al, 'S'
    je toggleSound

    cmp al, 't'
    je toggleTheme
    cmp al, 'T'
    je toggleTheme

    cmp al, 0x0D            ; ENTER returns to main menu
    je exitOptions
    cmp al, 0x1B            ; ESC returns to main menu
    je exitOptions
    jmp optRedraw

toggleSound:
    xor word [soundEnabled], 1
    call playBeep
    jmp optRedraw

toggleTheme:
    xor word [themeMode], 1
    call playBeep
    jmp optRedraw

exitOptions:
    call playBeep
    pop bx
    pop ax
    ret

;============================================================================
; MAIN PROGRAM ENTRY & INTERACTIVE MENU LOOP
;============================================================================
start:
    call hideCursor
    call renderFullStartScreen

mainMenuLoop:
    ; Non-blocking key check via BIOS INT 16h AH=01h
    mov ah, 01h
    int 16h
    jnz keyIsReady          ; ZF=0 means a key is waiting in keyboard buffer

    call delay
    call drawSparkleAnimation
    jmp mainMenuLoop

keyIsReady:
    ; Consume key from buffer via BIOS INT 16h AH=00h
    mov ah, 00h
    int 16h

    cmp ah, 0x48            ; UP arrow scan code
    je handleUpArrow

    cmp ah, 0x50            ; DOWN arrow scan code
    je handleDownArrow

    cmp al, 0x0D            ; ENTER key ASCII
    je handleEnterKey

    cmp al, 0x1B            ; ESC key ASCII -> Graceful Exit
    je terminate

    jmp mainMenuLoop

handleUpArrow:
    call playBeep
    cmp word [selectedMenu], 0
    jne decSelection
    mov word [selectedMenu], 3
    jmp refreshMenuOnly
decSelection:
    dec word [selectedMenu]
    jmp refreshMenuOnly

handleDownArrow:
    call playBeep
    cmp word [selectedMenu], 3
    jne incSelection
    mov word [selectedMenu], 0
    jmp refreshMenuOnly
incSelection:
    inc word [selectedMenu]

refreshMenuOnly:
    call drawMenuOptions
    jmp mainMenuLoop

handleEnterKey:
    cmp word [selectedMenu], 0
    jne checkOpt1
    call startGameAction
    call renderFullStartScreen
    jmp mainMenuLoop

checkOpt1:
    cmp word [selectedMenu], 1
    jne checkOpt2
    call showInstructionsScreen
    call renderFullStartScreen
    jmp mainMenuLoop

checkOpt2:
    cmp word [selectedMenu], 2
    jne checkOpt3
    call showOptionsScreen
    call renderFullStartScreen
    jmp mainMenuLoop

checkOpt3:
    ; Option 3 = Exit
    call playBeep

;============================================================================
; GRACEFUL EXIT TO DOS (Rubric: mov ax, 4C00h + int 21h)
;============================================================================
terminate:
    call showCursor
    push word 0x0007        ; Restore normal light gray on black DOS screen
    call clearScreenAttr

    mov ax, 0x4C00          ; DOS INT 21h Function 4Ch: Terminate program cleanly
    int 21h