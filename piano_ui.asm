; ============================================================================
; piano_ui.asm - Realistic multi-row ASCII piano keyboard & dashboard UI
; ============================================================================
INCLUDE piano.inc

.data
    ; --- Color Palette (Foreground + Background * 16) ---
    COLOR_DEFAULT     EQU lightGray + (black * 16)
    COLOR_BORDER      EQU cyan + (black * 16)
    COLOR_TITLE       EQU white + (blue * 16)
    COLOR_WHITE_KEY   EQU black + (white * 16)
    COLOR_WHITE_ACT   EQU white + (lightBlue * 16)
    COLOR_BLACK_KEY   EQU white + (black * 16)
    COLOR_BLACK_ACT   EQU black + (yellow * 16)
    COLOR_REC_ON      EQU white + (red * 16)
    COLOR_REC_OFF     EQU lightGray + (black * 16)
    COLOR_KEYCAP      EQU yellow + (black * 16)
    COLOR_STATUS_TXT  EQU lightGreen + (black * 16)

    ; --- Header & Dashboard Frame (64 chars wide) ---
    strTopFrame       BYTE "+--------------------------------------------------------------+", 0dh, 0ah, 0
    strTitleLine      BYTE "|            x86 ASSEMBLY INTERACTIVE PIANO STUDIO             |", 0dh, 0ah, 0
    strMidFrame       BYTE "+--------------------------------------------------------------+", 0dh, 0ah, 0

    strStatLeft       BYTE "|  Octave: ", 0
    strStatMid1       BYTE "    |    Status: ", 0
    strRecOn          BYTE " REC ", 0
    strRecOff         BYTE " IDLE", 0
    strStatMid2       BYTE "    |    Notes: ", 0
    strStatRight      BYTE "/100   |", 0dh, 0ah, 0

    strPianoPadTop    BYTE "|                                                              |", 0dh, 0ah, 0
    strKeyTopRule     BYTE "|   +-------+-------+-------+-------+-------+-------+-------+  |", 0dh, 0ah, 0
    strLeftMargin     BYTE "|   |", 0
    strRightMargin    BYTE "|  |", 0dh, 0ah, 0

    ; --- Upper Keyboard Row Labels (Exact 55-char span matching 7 white keys) ---
    ; Outer white key tops = 5 chars; inner white key tops between sharps = 3 chars
    wTop5             BYTE "     ", 0
    wTop3             BYTE "   ", 0

    b1Row1            BYTE "[ W ]", 0
    b1Row2            BYTE " C#  ", 0
    b3Row1            BYTE "[ E ]", 0
    b3Row2            BYTE " D#  ", 0
    b6Row1            BYTE "[ T ]", 0
    b6Row2            BYTE " F#  ", 0
    b8Row1            BYTE "[ Y ]", 0
    b8Row2            BYTE " G#  ", 0
    b10Row1           BYTE "[ U ]", 0
    b10Row2           BYTE " A#  ", 0
    bBottomCap        BYTE "+---+", 0

    ; --- Lower Keyboard Row Labels (7-Char Wide White Keys) ---
    wBlank7           BYTE "       ", 0
    w0Note            BYTE "   C   ", 0
    w2Note            BYTE "   D   ", 0
    w4Note            BYTE "   E   ", 0
    w5Note            BYTE "   F   ", 0
    w7Note            BYTE "   G   ", 0
    w9Note            BYTE "   A   ", 0
    w11Note           BYTE "   B   ", 0

    w0Key             BYTE "  [A]  ", 0
    w2Key             BYTE "  [S]  ", 0
    w4Key             BYTE "  [D]  ", 0
    w5Key             BYTE "  [F]  ", 0
    w7Key             BYTE "  [G]  ", 0
    w9Key             BYTE "  [H]  ", 0
    w11Key            BYTE "  [J]  ", 0

    ; --- Controls Panel & Status Footer ---
    strCtrlHeader     BYTE "|  CONTROLS                                                    |", 0dh, 0ah, 0
    strCtrlRow1       BYTE "|   [+] / [-]  Octave Up / Down      [R]  Record / Stop        |", 0dh, 0ah, 0
    strCtrlRow2       BYTE "|   [P]        Play Recording        [M]  Play Demo Song       |", 0dh, 0ah, 0
    strCtrlRow3       BYTE "|   [V]        Export melody.txt     [Q]  Quit Simulator       |", 0dh, 0ah, 0
    strStatusLeft     BYTE "|  > ", 0
    strStatusRight    BYTE "                          |", 0dh, 0ah, 0

.code
PrintWhitePart PROC
    push eax
    cmp ebx, activeKeyIdx
    jne white_normal
    mov eax, COLOR_WHITE_ACT
    jmp white_draw
white_normal:
    mov eax, COLOR_WHITE_KEY
white_draw:
    call SetTextColor
    call WriteString
    mov eax, COLOR_BORDER
    call SetTextColor
    pop eax
    ret
PrintWhitePart ENDP

PrintBlackPart PROC
    push eax
    cmp ebx, activeKeyIdx
    jne black_normal
    mov eax, COLOR_BLACK_ACT
    jmp black_draw
black_normal:
    mov eax, COLOR_BLACK_KEY
black_draw:
    call SetTextColor
    call WriteString
    mov eax, COLOR_BORDER
    call SetTextColor
    pop eax
    ret
PrintBlackPart ENDP

DrawUpperSharpRow PROC
    push ebx
    push edx
    push esi
    mov esi, eax

    mov edx, OFFSET strLeftMargin
    call WriteString

    ; Left Section: C (5) + C# (5) + D (3) + D# (5) + E (5) = 23 chars
    mov edx, OFFSET wTop5
    mov ebx, 0
    call PrintWhitePart

    mov ebx, 1
    cmp esi, 1
    je row1_b1
    cmp esi, 2
    je row2_b1
    mov edx, OFFSET bBottomCap
    jmp draw_b1
row1_b1:
    mov edx, OFFSET b1Row1
    jmp draw_b1
row2_b1:
    mov edx, OFFSET b1Row2
draw_b1:
    call PrintBlackPart

    mov edx, OFFSET wTop3
    mov ebx, 2
    call PrintWhitePart

    mov ebx, 3
    cmp esi, 1
    je row1_b3
    cmp esi, 2
    je row2_b3
    mov edx, OFFSET bBottomCap
    jmp draw_b3
row1_b3:
    mov edx, OFFSET b3Row1
    jmp draw_b3
row2_b3:
    mov edx, OFFSET b3Row2
draw_b3:
    call PrintBlackPart

    mov edx, OFFSET wTop5
    mov ebx, 4
    call PrintWhitePart

    mov al, '|'
    call WriteChar                  ; Seam between E and F (col 24)

    ; Right Section: F (5) + F# (5) + G (3) + G# (5) + A (3) + A# (5) + B (5) = 31 chars
    mov edx, OFFSET wTop5
    mov ebx, 5
    call PrintWhitePart

    mov ebx, 6
    cmp esi, 1
    je row1_b6
    cmp esi, 2
    je row2_b6
    mov edx, OFFSET bBottomCap
    jmp draw_b6
row1_b6:
    mov edx, OFFSET b6Row1
    jmp draw_b6
row2_b6:
    mov edx, OFFSET b6Row2
draw_b6:
    call PrintBlackPart

    mov edx, OFFSET wTop3
    mov ebx, 7
    call PrintWhitePart

    mov ebx, 8
    cmp esi, 1
    je row1_b8
    cmp esi, 2
    je row2_b8
    mov edx, OFFSET bBottomCap
    jmp draw_b8
row1_b8:
    mov edx, OFFSET b8Row1
    jmp draw_b8
row2_b8:
    mov edx, OFFSET b8Row2
draw_b8:
    call PrintBlackPart

    mov edx, OFFSET wTop3
    mov ebx, 9
    call PrintWhitePart

    mov ebx, 10
    cmp esi, 1
    je row1_b10
    cmp esi, 2
    je row2_b10
    mov edx, OFFSET bBottomCap
    jmp draw_b10
row1_b10:
    mov edx, OFFSET b10Row1
    jmp draw_b10
row2_b10:
    mov edx, OFFSET b10Row2
draw_b10:
    call PrintBlackPart

    mov edx, OFFSET wTop5
    mov ebx, 11
    call PrintWhitePart

    mov edx, OFFSET strRightMargin
    call WriteString

    pop esi
    pop edx
    pop ebx
    ret
DrawUpperSharpRow ENDP

DrawLowerWhiteRow PROC
    push ebx
    push edx
    push esi
    mov esi, eax

    mov edx, OFFSET strLeftMargin
    call WriteString

    ; Key C (0)
    mov ebx, 0
    mov edx, OFFSET wBlank7
    cmp esi, 2
    jne chk_w0_r3
    mov edx, OFFSET w0Note
chk_w0_r3:
    cmp esi, 3
    jne prt_w0
    mov edx, OFFSET w0Key
prt_w0:
    call PrintWhitePart
    mov al, '|'
    call WriteChar

    ; Key D (2)
    mov ebx, 2
    mov edx, OFFSET wBlank7
    cmp esi, 2
    jne chk_w2_r3
    mov edx, OFFSET w2Note
chk_w2_r3:
    cmp esi, 3
    jne prt_w2
    mov edx, OFFSET w2Key
prt_w2:
    call PrintWhitePart
    mov al, '|'
    call WriteChar

    ; Key E (4)
    mov ebx, 4
    mov edx, OFFSET wBlank7
    cmp esi, 2
    jne chk_w4_r3
    mov edx, OFFSET w4Note
chk_w4_r3:
    cmp esi, 3
    jne prt_w4
    mov edx, OFFSET w4Key
prt_w4:
    call PrintWhitePart
    mov al, '|'
    call WriteChar

    ; Key F (5)
    mov ebx, 5
    mov edx, OFFSET wBlank7
    cmp esi, 2
    jne chk_w5_r3
    mov edx, OFFSET w5Note
chk_w5_r3:
    cmp esi, 3
    jne prt_w5
    mov edx, OFFSET w5Key
prt_w5:
    call PrintWhitePart
    mov al, '|'
    call WriteChar

    ; Key G (7)
    mov ebx, 7
    mov edx, OFFSET wBlank7
    cmp esi, 2
    jne chk_w7_r3
    mov edx, OFFSET w7Note
chk_w7_r3:
    cmp esi, 3
    jne prt_w7
    mov edx, OFFSET w7Key
prt_w7:
    call PrintWhitePart
    mov al, '|'
    call WriteChar

    ; Key A (9)
    mov ebx, 9
    mov edx, OFFSET wBlank7
    cmp esi, 2
    jne chk_w9_r3
    mov edx, OFFSET w9Note
chk_w9_r3:
    cmp esi, 3
    jne prt_w9
    mov edx, OFFSET w9Key
prt_w9:
    call PrintWhitePart
    mov al, '|'
    call WriteChar

    ; Key B (11)
    mov ebx, 11
    mov edx, OFFSET wBlank7
    cmp esi, 2
    jne chk_w11_r3
    mov edx, OFFSET w11Note
chk_w11_r3:
    cmp esi, 3
    jne prt_w11
    mov edx, OFFSET w11Key
prt_w11:
    call PrintWhitePart

    mov edx, OFFSET strRightMargin
    call WriteString

    pop esi
    pop edx
    pop ebx
    ret
DrawLowerWhiteRow ENDP

DrawPiano PROC
    pushad

    mov dh, 0
    mov dl, 0
    call Gotoxy

    ; 1. Title Banner
    mov eax, COLOR_BORDER
    call SetTextColor
    mov edx, OFFSET strTopFrame
    call WriteString

    mov eax, COLOR_TITLE
    call SetTextColor
    mov edx, OFFSET strTitleLine
    call WriteString

    mov eax, COLOR_BORDER
    call SetTextColor
    mov edx, OFFSET strMidFrame
    call WriteString

    ; 2. Telemetry Bar
    mov edx, OFFSET strStatLeft
    call WriteString

    mov eax, COLOR_KEYCAP
    call SetTextColor
    movzx eax, currentOctave
    call WriteDec

    mov eax, COLOR_BORDER
    call SetTextColor
    mov edx, OFFSET strStatMid1
    call WriteString

    cmp isRecording, 1
    jne show_idle_badge
    mov eax, COLOR_REC_ON
    call SetTextColor
    mov edx, OFFSET strRecOn
    call WriteString
    jmp show_rec_count
show_idle_badge:
    mov eax, COLOR_REC_OFF
    call SetTextColor
    mov edx, OFFSET strRecOff
    call WriteString

show_rec_count:
    mov eax, COLOR_BORDER
    call SetTextColor
    mov edx, OFFSET strStatMid2
    call WriteString

    mov eax, COLOR_KEYCAP
    call SetTextColor
    mov eax, recCount
    cmp eax, 100
    jge print_num_direct
    cmp eax, 10
    jge print_one_pad
    mov al, ' '
    call WriteChar
print_one_pad:
    mov al, ' '
    call WriteChar
print_num_direct:
    mov eax, recCount
    call WriteDec

    mov eax, COLOR_BORDER
    call SetTextColor
    mov edx, OFFSET strStatRight
    call WriteString

    mov edx, OFFSET strMidFrame
    call WriteString
    mov edx, OFFSET strPianoPadTop
    call WriteString

    ; 3. 6-Row Overlapping Piano Keyboard
    mov edx, OFFSET strKeyTopRule
    call WriteString

    mov eax, 1
    call DrawUpperSharpRow
    mov eax, 2
    call DrawUpperSharpRow
    mov eax, 3
    call DrawUpperSharpRow

    mov eax, 1
    call DrawLowerWhiteRow
    mov eax, 2
    call DrawLowerWhiteRow
    mov eax, 3
    call DrawLowerWhiteRow

    mov edx, OFFSET strKeyTopRule
    call WriteString
    mov edx, OFFSET strPianoPadTop
    call WriteString

    ; 4. Controls Legend & Status Footer
    mov edx, OFFSET strMidFrame
    call WriteString

    mov eax, COLOR_DEFAULT
    call SetTextColor
    mov edx, OFFSET strCtrlHeader
    call WriteString
    mov edx, OFFSET strCtrlRow1
    call WriteString
    mov edx, OFFSET strCtrlRow2
    call WriteString
    mov edx, OFFSET strCtrlRow3
    call WriteString

    mov eax, COLOR_BORDER
    call SetTextColor
    mov edx, OFFSET strMidFrame
    call WriteString

    mov edx, OFFSET strStatusLeft
    call WriteString
    mov eax, COLOR_STATUS_TXT
    call SetTextColor
    mov edx, statusMsgPtr
    call WriteString
    mov eax, COLOR_BORDER
    call SetTextColor
    mov edx, OFFSET strStatusRight
    call WriteString

    mov edx, OFFSET strTopFrame
    call WriteString

    mov eax, COLOR_DEFAULT
    call SetTextColor
    popad
    ret
DrawPiano ENDP

END