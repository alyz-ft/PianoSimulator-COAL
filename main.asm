; ============================================================================
; main.asm - Entry point, global state allocation, and main input polling loop
; ============================================================================
INCLUDE piano.inc

.data
    ; --- Global State Variables (shared across all modules via piano.inc) ---
    currentOctave   BYTE 4
    isRecording     BYTE 0
    recCount        DWORD 0
    activeKeyIdx    SDWORD -1
    statusMsgPtr    DWORD OFFSET msgReady
    hMidiOut        DWORD 0
    cursorInfo      CONSOLE_CURSOR_INFO <1, 0>

    ; --- Main Status Messages ---
    msgReady        BYTE "Ready! Press any piano key...   ", 0
    msgOctUp        BYTE "Octave increased!              ", 0
    msgOctDown      BYTE "Octave decreased!              ", 0
    msgOctMax       BYTE "Maximum Octave (7) reached!    ", 0
    msgOctMin       BYTE "Minimum Octave (1) reached!    ", 0
    msgRecStart     BYTE "Recording ON (buffer cleared)  ", 0
    msgRecStop      BYTE "Recording OFF. Press P to play ", 0
    msgBye          BYTE "Exiting Piano Simulator. Bye!  ", 0



.code
main PROC
    call Clrscr                     ; Clear console once at startup

    ; Hide blinking console cursor
    INVOKE GetStdHandle, STD_OUTPUT_HANDLE
    INVOKE SetConsoleCursorInfo, eax, OFFSET cursorInfo

    call InitAudio                  ; Initialize Windows MIDI Grand Piano
main_loop:
    call DrawPiano                  ; Render UI and current status
    call ReadChar                   ; Read key into AL (no echo)

    ; Convert uppercase letters ('A'..'Z') to lowercase ('a'..'z')
    cmp al, 'A'
    jb check_controls
    cmp al, 'Z'
    ja check_controls
    or al, 20h                      ; Bitwise OR converts ASCII uppercase to lowercase

check_controls:
    ; 1. Quit ('q')
    cmp al, 'q'
    je quit_program

    ; 2. Octave Up ('+' or '=')
    cmp al, '+'
    je octave_up
    cmp al, '='
    je octave_up

    ; 3. Octave Down ('-' or '_')
    cmp al, '-'
    je octave_down
    cmp al, '_'
    je octave_down

    ; 4. Toggle Recording ('r')
    cmp al, 'r'
    je toggle_record

    ; 5. Play Recorded Melody ('p')
    cmp al, 'p'
    je call_play_rec

    ; 6. Play Built-in Demo ('m')
    cmp al, 'm'
    je call_play_demo

    ; 7. Save Melody to File ('v')
    cmp al, 'v'
    je call_save_file

    ; 8. Otherwise, check if AL is one of the 12 piano keys
    call FindAndPlayKey
    jmp main_loop

; --- Control Handlers ---
octave_up:
    cmp currentOctave, MAX_OCTAVE
    jge at_max_octave
    inc currentOctave
    mov statusMsgPtr, OFFSET msgOctUp
    jmp main_loop
at_max_octave:
    mov statusMsgPtr, OFFSET msgOctMax
    jmp main_loop

octave_down:
    cmp currentOctave, MIN_OCTAVE
    jle at_min_octave
    dec currentOctave
    mov statusMsgPtr, OFFSET msgOctDown
    jmp main_loop
at_min_octave:
    mov statusMsgPtr, OFFSET msgOctMin
    jmp main_loop

toggle_record:
    xor isRecording, 1              ; Flip 0 <-> 1
    cmp isRecording, 1
    jne stopped_rec
    mov recCount, 0                 ; Clear previous recording buffer on new start
    mov statusMsgPtr, OFFSET msgRecStart
    jmp main_loop
stopped_rec:
    mov statusMsgPtr, OFFSET msgRecStop
    jmp main_loop

call_play_rec:
    call PlayRecorded
    jmp main_loop

call_play_demo:
    call PlayDemoSong
    jmp main_loop

call_save_file:
    call SaveRecording
    jmp main_loop

quit_program:
    call CloseAudio          ; Release MIDI synthesizer handle
    mov statusMsgPtr, OFFSET msgBye
    call DrawPiano
    call Crlf
    invoke ExitProcess, 0
main ENDP

END main