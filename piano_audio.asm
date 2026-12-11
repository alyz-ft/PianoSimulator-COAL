; ============================================================================
; piano_ui.asm - Console ASCII piano renderer, status bar, and key highlights
; ============================================================================
INCLUDE piano.inc

.data
    ; Color constants (Irvine32: foreground + background * 16)
    COLOR_DEFAULT   EQU lightGray + (black * 16)
    COLOR_TITLE     EQU lightCyan + (black * 16)
    COLOR_ACTIVE    EQU yellow + (blue * 16)
    COLOR_REC_ON    EQU lightRed + (black * 16)
    COLOR_REC_OFF   EQU green + (black * 16)

    ; Header & Status Strings
    bannerLine1     BYTE "==========================================================", 0
    bannerTitle     BYTE "        8086 / MASM INTERACTIVE PIANO SIMULATOR           ", 0
    lblOctave       BYTE "  Octave: [", 0
    lblOctClose     BYTE "]   |   Status: ", 0
    txtRecOn        BYTE "[REC] ", 0
    txtRecOff       BYTE "[IDLE]", 0
    lblCount        BYTE "   |   Notes: ", 0
    lblCountMax     BYTE "/100   ", 0

    ; Piano Key Labels (indexed 0..11 in chromatic order)
    ; 0=C(a), 1=C#(w), 2=D(s), 3=D#(e), 4=E(d), 5=F(f),
    ; 6=F#(t), 7=G(g), 8=G#(y), 9=A(h), 10=A#(u), 11=B(j)
    keyStr0         BYTE " [A:C ] ", 0
    keyStr1         BYTE "[W:C#]", 0
    keyStr2         BYTE " [S:D ] ", 0
    keyStr3         BYTE "[E:D#]", 0
    keyStr4         BYTE " [D:E ] ", 0
    keyStr5         BYTE " [F:F ] ", 0
    keyStr6         BYTE "[T:F#]", 0
    keyStr7         BYTE " [G:G ] ", 0
    keyStr8         BYTE "[Y:G#]", 0
    keyStr9         BYTE " [H:A ] ", 0
    keyStr10        BYTE "[U:A#]", 0
    keyStr11        BYTE " [J:B ] ", 0

    ; Spacing & Control Legend
    indentBlack     BYTE "     ", 0
    gapBlack        BYTE "  ", 0
    gapMidBlack     BYTE "          ", 0
    controlsLine1   BYTE "  Controls: [+] Octave Up   [-] Octave Down   [R] Record", 0
    controlsLine2   BYTE "            [P] Play Rec    [M] Demo Song     [V] Save File  [Q] Quit", 0
    lblFeedback     BYTE "  Message : ", 0

.code
; ----------------------------------------------------------------------------
; PrintKeyHelper (Internal helper)
; Prints string in EDX, highlighting it if EBX == activeKeyIdx
; ----------------------------------------------------------------------------
PrintKeyHelper PROC
    cmp ebx, activeKeyIdx
    jne normal_color
    mov eax, COLOR_ACTIVE
    call SetTextColor
    jmp print_now

normal_color:
    mov eax, COLOR_DEFAULT
    call SetTextColor

print_now:
    call WriteString
    mov eax, COLOR_DEFAULT
    call SetTextColor
    ret
PrintKeyHelper ENDP

; ----------------------------------------------------------------------------
; DrawPiano
; Renders the header, status bar, 12-key visual piano, and controls legend.
; ----------------------------------------------------------------------------
DrawPiano PROC
    pushad

    ; Reset cursor to top-left (0, 0) for flicker-free redraw
    mov dx, 0
    call Gotoxy

    ; 1. Title Banner
    mov eax, COLOR_TITLE
    call SetTextColor
    mov edx, OFFSET bannerLine1
    call WriteString
    call Crlf
    mov edx, OFFSET bannerTitle
    call WriteString
    call Crlf
    mov edx, OFFSET bannerLine1
    call WriteString
    call Crlf

    ; 2. Status Bar (Octave | Recording State | Note Counter)
    mov eax, COLOR_DEFAULT
    call SetTextColor
    mov edx, OFFSET lblOctave
    call WriteString

    movzx eax, currentOctave
    call WriteDec

    mov edx, OFFSET lblOctClose
    call WriteString

    cmp isRecording, 1
    jne show_idle
    mov eax, COLOR_REC_ON
    call SetTextColor
    mov edx, OFFSET txtRecOn
    call WriteString
    jmp show_count

show_idle:
    mov eax, COLOR_REC_OFF
    call SetTextColor
    mov edx, OFFSET txtRecOff
    call WriteString

show_count:
    mov eax, COLOR_DEFAULT
    call SetTextColor
    mov edx, OFFSET lblCount
    call WriteString
    mov eax, recCount
    call WriteDec
    mov edx, OFFSET lblCountMax
    call WriteString
    call Crlf

    mov edx, OFFSET bannerLine1
    call WriteString
    call Crlf
    call Crlf

    ; 3. Top Row: Black / Sharp Keys (Indices 1, 3, 6, 8, 10)
    mov edx, OFFSET indentBlack
    call WriteString

    mov ebx, 1
    mov edx, OFFSET keyStr1         ; [W:C#]
    call PrintKeyHelper

    mov edx, OFFSET gapBlack
    call WriteString

    mov ebx, 3
    mov edx, OFFSET keyStr3         ; [E:D#]
    call PrintKeyHelper

    mov edx, OFFSET gapMidBlack
    call WriteString

    mov ebx, 6
    mov edx, OFFSET keyStr6         ; [T:F#]
    call PrintKeyHelper

    mov edx, OFFSET gapBlack
    call WriteString

    mov ebx, 8
    mov edx, OFFSET keyStr8         ; [Y:G#]
    call PrintKeyHelper

    mov edx, OFFSET gapBlack
    call WriteString

    mov ebx, 10
    mov edx, OFFSET keyStr10        ; [U:A#]
    call PrintKeyHelper
    call Crlf
    call Crlf

    ; 4. Bottom Row: White Keys (Indices 0, 2, 4, 5, 7, 9, 11)
    mov ebx, 0
    mov edx, OFFSET keyStr0         ; [A:C ]
    call PrintKeyHelper

    mov ebx, 2
    mov edx, OFFSET keyStr2         ; [S:D ]
    call PrintKeyHelper

    mov ebx, 4
    mov edx, OFFSET keyStr4         ; [D:E ]
    call PrintKeyHelper

    mov ebx, 5
    mov edx, OFFSET keyStr5         ; [F:F ]
    call PrintKeyHelper

    mov ebx, 7
    mov edx, OFFSET keyStr7         ; [G:G ]
    call PrintKeyHelper

    mov ebx, 9
    mov edx, OFFSET keyStr9         ; [H:A ]
    call PrintKeyHelper

    mov ebx, 11
    mov edx, OFFSET keyStr11        ; [J:B ]
    call PrintKeyHelper
    call Crlf
    call Crlf

    ; 5. Controls Legend & Status Feedback Line
    mov edx, OFFSET bannerLine1
    call WriteString
    call Crlf
    mov edx, OFFSET controlsLine1
    call WriteString
    call Crlf
    mov edx, OFFSET controlsLine2
    call WriteString
    call Crlf
    mov edx, OFFSET bannerLine1
    call WriteString
    call Crlf

    mov edx, OFFSET lblFeedback
    call WriteString
    mov edx, statusMsgPtr
    call WriteString
    call Crlf

    popad
    ret
DrawPiano ENDP

END