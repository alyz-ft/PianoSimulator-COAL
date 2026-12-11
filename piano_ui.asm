; ============================================================================
; piano_ui.asm - Console ASCII piano graphic, status bar, and key highlighting
; ============================================================================
INCLUDE piano.inc

.data
    ; --- Color Constants (Foreground + Background * 16) ---
    COLOR_DEFAULT   EQU lightGray + (black * 16)
    COLOR_HEADER    EQU lightCyan + (black * 16)
    COLOR_WHITE_KEY EQU black + (white * 16)
    COLOR_BLACK_KEY EQU white + (black * 16)
    COLOR_ACTIVE    EQU yellow + (blue * 16)
    COLOR_REC_ON    EQU lightRed + (black * 16)
    COLOR_REC_OFF   EQU gray + (black * 16)

    ; --- UI Banner & Labels ---
    strTitle        BYTE "==========================================================", 0dh, 0ah
                    BYTE "         x86 ASSEMBLY INTERACTIVE PIANO SIMULATOR         ", 0dh, 0ah
                    BYTE "==========================================================", 0dh, 0ah, 0

    strOctaveLbl    BYTE "  Octave: ", 0
    strModeLbl      BYTE "   |   Mode: ", 0
    strRecOn        BYTE "[REC] ", 0
    strRecOff       BYTE "[IDLE]", 0
    strCountLbl     BYTE "   |   Recorded: ", 0
    strCountMax     BYTE "/100   ", 0
    strDivider      BYTE "----------------------------------------------------------", 0dh, 0ah, 0

    ; --- Piano Keyboard Rows ---
    strTopBorder    BYTE "  +-----+-----+-----+-----+-----+-----+-----+", 0dh, 0ah, 0
    strSharpMid     BYTE "  |   ", 0
    strWhiteRowTop  BYTE "  |     |     |     |     |     |     |     |", 0dh, 0ah, 0
    strWhiteRowSep  BYTE "  |", 0

    ; Individual Sharp Key Labels (Indices: 1=C#, 3=D#, 6=F#, 8=G#, 10=A#)
    lblSharp1       BYTE "[W]C#", 0
    lblSharp3       BYTE "[E]D#", 0
    lblSharp6       BYTE "[T]F#", 0
    lblSharp8       BYTE "[Y]G#", 0
    lblSharp10      BYTE "[U]A#", 0
    lblSharpGap     BYTE "     ", 0

    ; Individual White Key Labels (Indices: 0=C, 2=D, 4=E, 5=F, 7=G, 9=A, 11=B)
    lblWhite0       BYTE " [A]C", 0
    lblWhite2       BYTE " [S]D", 0
    lblWhite4       BYTE " [D]E", 0
    lblWhite5       BYTE " [F]F", 0
    lblWhite7       BYTE " [G]G", 0
    lblWhite9       BYTE " [H]A", 0
    lblWhite11      BYTE " [J]B", 0

    ; --- Controls & Status Footer ---
    strControls     BYTE 0dh, 0ah
                    BYTE "  CONTROLS:", 0dh, 0ah
                    BYTE "   [+ / -] Change Octave (1-7)    [R] Toggle Record", 0dh, 0ah
                    BYTE "   [P]     Play Recorded Melody   [M] Play Demo Song", 0dh, 0ah
                    BYTE "   [V]     Save Melody to File    [Q] Quit Program", 0dh, 0ah
                    BYTE "----------------------------------------------------------", 0dh, 0ah, 0
    strStatusLbl    BYTE "  Status: ", 0

.code
; ----------------------------------------------------------------------------
; PrintKeyBlock (Private Helper)
; Prints a key string highlighted if EBX == activeKeyIdx, otherwise uses EAX.
; Receives: EDX = OFFSET of key string, EBX = key index (0..11), EAX = normal color
; ----------------------------------------------------------------------------
PrintKeyBlock PROC
    push eax
    cmp ebx, activeKeyIdx
    jne use_normal_color
    mov eax, COLOR_ACTIVE
use_normal_color:
    call SetTextColor
    call WriteString
    mov eax, COLOR_DEFAULT
    call SetTextColor
    pop eax
    ret
PrintKeyBlock ENDP

; ----------------------------------------------------------------------------
; DrawPiano
; Renders the full ASCII piano interface and status bar at console (0,0).
; ----------------------------------------------------------------------------
DrawPiano PROC
    pushad

    ; Move cursor to top-left (0,0) for smooth, flicker-free updates
    mov dh, 0
    mov dl, 0
    call Gotoxy

    ; 1. Print Header Banner
    mov eax, COLOR_HEADER
    call SetTextColor
    mov edx, OFFSET strTitle
    call WriteString

    ; 2. Print Status Bar (Octave | Mode | Recorded Count)
    mov eax, COLOR_DEFAULT
    call SetTextColor
    mov edx, OFFSET strOctaveLbl
    call WriteString
    movzx eax, currentOctave
    call WriteDec

    mov edx, OFFSET strModeLbl
    call WriteString
    cmp isRecording, 1
    jne show_idle
    mov eax, COLOR_REC_ON
    call SetTextColor
    mov edx, OFFSET strRecOn
    call WriteString
    jmp show_count
show_idle:
    mov eax, COLOR_REC_OFF
    call SetTextColor
    mov edx, OFFSET strRecOff
    call WriteString

show_count:
    mov eax, COLOR_DEFAULT
    call SetTextColor
    mov edx, OFFSET strCountLbl
    call WriteString
    mov eax, recCount
    call WriteDec
    mov edx, OFFSET strCountMax
    call WriteString
    call Crlf

    mov edx, OFFSET strDivider
    call WriteString

    ; 3. Draw Piano Top Border & Sharp Keys Row (C#, D#, gap, F#, G#, A#)
    mov edx, OFFSET strTopBorder
    call WriteString

    mov edx, OFFSET strSharpMid
    call WriteString

    mov edx, OFFSET lblSharp1       ; Index 1 = C# (W)
    mov ebx, 1
    mov eax, COLOR_BLACK_KEY
    call PrintKeyBlock

    mov al, ' '
    call WriteChar

    mov edx, OFFSET lblSharp3       ; Index 3 = D# (E)
    mov ebx, 3
    mov eax, COLOR_BLACK_KEY
    call PrintKeyBlock

    mov edx, OFFSET lblSharpGap     ; Gap between E and F
    call WriteString

    mov edx, OFFSET lblSharp6       ; Index 6 = F# (T)
    mov ebx, 6
    mov eax, COLOR_BLACK_KEY
    call PrintKeyBlock

    mov al, ' '
    call WriteChar

    mov edx, OFFSET lblSharp8       ; Index 8 = G# (Y)
    mov ebx, 8
    mov eax, COLOR_BLACK_KEY
    call PrintKeyBlock

    mov al, ' '
    call WriteChar

    mov edx, OFFSET lblSharp10      ; Index 10 = A# (U)
    mov ebx, 10
    mov eax, COLOR_BLACK_KEY
    call PrintKeyBlock

    mov edx, OFFSET strSharpMid
    call WriteString
    call Crlf

    ; 4. Draw White Keys Row (C, D, E, F, G, A, B)
    mov edx, OFFSET strWhiteRowTop
    call WriteString

    mov edx, OFFSET strWhiteRowSep
    call WriteString

    ; Key C (Index 0)
    mov edx, OFFSET lblWhite0
    mov ebx, 0
    mov eax, COLOR_WHITE_KEY
    call PrintKeyBlock
    mov al, '|'
    call WriteChar

    ; Key D (Index 2)
    mov edx, OFFSET lblWhite2
    mov ebx, 2
    mov eax, COLOR_WHITE_KEY
    call PrintKeyBlock
    mov al, '|'
    call WriteChar

    ; Key E (Index 4)
    mov edx, OFFSET lblWhite4
    mov ebx, 4
    mov eax, COLOR_WHITE_KEY
    call PrintKeyBlock
    mov al, '|'
    call WriteChar

    ; Key F (Index 5)
    mov edx, OFFSET lblWhite5
    mov ebx, 5
    mov eax, COLOR_WHITE_KEY
    call PrintKeyBlock
    mov al, '|'
    call WriteChar

    ; Key G (Index 7)
    mov edx, OFFSET lblWhite7
    mov ebx, 7
    mov eax, COLOR_WHITE_KEY
    call PrintKeyBlock
    mov al, '|'
    call WriteChar

    ; Key A (Index 9)
    mov edx, OFFSET lblWhite9
    mov ebx, 9
    mov eax, COLOR_WHITE_KEY
    call PrintKeyBlock
    mov al, '|'
    call WriteChar

    ; Key B (Index 11)
    mov edx, OFFSET lblWhite11
    mov ebx, 11
    mov eax, COLOR_WHITE_KEY
    call PrintKeyBlock
    mov al, '|'
    call WriteChar
    call Crlf

    mov edx, OFFSET strTopBorder
    call WriteString

    ; 5. Print Controls Legend & Current Status Message
    mov edx, OFFSET strControls
    call WriteString

    mov edx, OFFSET strStatusLbl
    call WriteString
    mov edx, statusMsgPtr
    call WriteString
    call Crlf

    popad
    ret
DrawPiano ENDP

END