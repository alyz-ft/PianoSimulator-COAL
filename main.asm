; ============================================================================
; main.asm - Entry point, true press/release detection, and control router
; ============================================================================
INCLUDE piano.inc

.data
    ; --- Global State Variables ---
    currentOctave   BYTE 4
    isRecording     BYTE 0
    recCount        DWORD 0
    activeKeyIdx    SDWORD -1
    statusMsgPtr    DWORD OFFSET msgReady
    hMidiOut        DWORD 0
    lastNoteTime    DWORD 0
    lastHeldVK      DWORD 0
    cursorInfo      CONSOLE_CURSOR_INFO <1, 0>

    ; --- Main Status Messages ---
    msgReady        BYTE "Ready! Press any piano key...  ", 0
    msgOctUp        BYTE "Octave increased!              ", 0
    msgOctDown      BYTE "Octave decreased!              ", 0
    msgOctMax       BYTE "Maximum Octave (7) reached!    ", 0
    msgOctMin       BYTE "Minimum Octave (1) reached!    ", 0
    msgRecStart     BYTE "Recording ON (rhythm captured) ", 0
    msgRecStop      BYTE "Recording OFF. Press P to play ", 0
    msgBye          BYTE "Exiting Piano Simulator. Bye!  ", 0

.code
main PROC
    call Clrscr

    ; Hide blinking console cursor
    INVOKE GetStdHandle, STD_OUTPUT_HANDLE
    INVOKE SetConsoleCursorInfo, eax, OFFSET cursorInfo

    call InitAudio
    call DrawPiano

main_loop:
    ; 1. Check if the currently held key was physically released
    cmp lastHeldVK, 0
    je poll_new_key

    INVOKE GetAsyncKeyState, lastHeldVK
    test ax, 8000h                  ; High bit = 1 while physically pressed
    jnz poll_new_key                ; Still holding -> keep sustaining note!

    ; Finger lifted! Reset held state and stop sustaining note
    mov lastHeldVK, 0
    call StopActiveNote

poll_new_key:
    ; 2. Non-blocking check for new key events in console buffer
    call ReadKey                    ; Returns ZF=1 if no key waiting, or AL=ASCII
    jz idle_sleep

    ; Ignore extended special keys (arrow keys, etc. where AL = 0)
    cmp al, 0
    je main_loop

    ; Map ASCII key to Windows Virtual-Key code in EBX for release tracking
    movzx ebx, al
    cmp bl, 'a'
    jb check_vk_upper
    cmp bl, 'z'
    ja check_vk_upper
    sub bl, 20h                     ; 'a'..'z' -> 'A'..'Z'
    jmp check_same_held

check_vk_upper:
    cmp bl, 'A'
    jb non_alpha_vk
    cmp bl, 'Z'
    jbe check_same_held

non_alpha_vk:
    mov ebx, 0                      ; Symbols (+, -, =) don't sustain MIDI notes

check_same_held:
    ; If this is just a Windows auto-repeat of the still-held key, discard it!
    cmp ebx, 0
    je process_key
    cmp ebx, lastHeldVK
    je main_loop

process_key:
    mov lastHeldVK, ebx             ; Lock onto newly pressed key until released

    ; Convert uppercase ('A'..'Z') to lowercase ('a'..'z')
    cmp al, 'A'
    jb check_controls
    cmp al, 'Z'
    ja check_controls
    or al, 20h

check_controls:
    cmp al, 'q'
    je quit_program

    cmp al, '+'
    je octave_up
    cmp al, '='
    je octave_up

    cmp al, '-'
    je octave_down
    cmp al, '_'
    je octave_down

    cmp al, 'r'
    je toggle_record

    cmp al, 'p'
    je call_play_rec

    cmp al, 'm'
    je call_play_demo

    cmp al, 'v'
    je call_save_file

    ; Play piano note (DrawPiano is called inside FindAndPlayKey)
    call FindAndPlayKey
    cmp eax, 0
    jne main_loop
    call DrawPiano                  ; Redraw only if invalid key message updated
    jmp main_loop

idle_sleep:
    INVOKE Sleep, 10                ; 10 ms poll interval (~0% CPU usage)
    jmp main_loop

; --- Control Handlers ---
octave_up:
    cmp currentOctave, MAX_OCTAVE
    jge at_max_octave
    inc currentOctave
    mov statusMsgPtr, OFFSET msgOctUp
    call DrawPiano
    jmp main_loop
at_max_octave:
    mov statusMsgPtr, OFFSET msgOctMax
    call DrawPiano
    jmp main_loop

octave_down:
    cmp currentOctave, MIN_OCTAVE
    jle at_min_octave
    dec currentOctave
    mov statusMsgPtr, OFFSET msgOctDown
    call DrawPiano
    jmp main_loop
at_min_octave:
    mov statusMsgPtr, OFFSET msgOctMin
    call DrawPiano
    jmp main_loop

toggle_record:
    xor isRecording, 1
    cmp isRecording, 1
    jne stopped_rec
    mov recCount, 0
    mov statusMsgPtr, OFFSET msgRecStart
    call DrawPiano
    jmp main_loop
stopped_rec:
    mov statusMsgPtr, OFFSET msgRecStop
    call DrawPiano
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
    call CloseAudio
    mov statusMsgPtr, OFFSET msgBye
    call DrawPiano
    call Crlf
    invoke ExitProcess, 0
main ENDP

END main