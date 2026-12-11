; ============================================================================
; recorder.asm - Melody recording buffer, playback engine, and built-in demo
; ============================================================================
INCLUDE piano.inc

.data
    ; --- Parallel Recording Arrays (allocated here, shared via piano.inc) ---
    recFreq         DWORD MAX_RECORD_LEN DUP(0)
    recDur          DWORD MAX_RECORD_LEN DUP(0)

    ; --- Built-in Demo Song: "Twinkle, Twinkle, Little Star" (Octave 4) ---
    ; Notes: C4, C4, G4, G4, A4, A4, G4 | F4, F4, E4, E4, D4, D4, C4
    demoFreq        DWORD 262, 262, 392, 392, 440, 440, 392
                    DWORD 349, 349, 330, 330, 294, 294, 262
    demoDur         DWORD 300, 300, 300, 300, 300, 300, 600
                    DWORD 300, 300, 300, 300, 300, 300, 600
    DEMO_LEN        EQU 14

    ; --- Feedback Strings ---
    msgBufFull      BYTE "Buffer Full (100/100)! Stop rec", 0
    msgEmptyRec     BYTE "Nothing recorded yet! Press R  ", 0
    msgPlayingRec   BYTE "Playing recorded melody...     ", 0
    msgPlayingDemo  BYTE "Playing demo: Twinkle Twinkle  ", 0
    msgPlayDone     BYTE "Playback complete!             ", 0

.code
; ----------------------------------------------------------------------------
; RecordNote
; Appends a played note's frequency and duration to the recording arrays.
; Receives: EAX = frequency (Hz), EBX = duration (ms)
; ----------------------------------------------------------------------------
RecordNote PROC
    push ecx
    push edi

    mov edi, recCount
    cmp edi, MAX_RECORD_LEN
    jge buffer_full

    mov recFreq[edi * 4], eax       ; Store frequency
    mov recDur[edi * 4], ebx        ; Store duration
    inc recCount
    jmp record_done

buffer_full:
    mov isRecording, 0              ; Automatically stop recording at limit
    mov statusMsgPtr, OFFSET msgBufFull

record_done:
    pop edi
    pop ecx
    ret
RecordNote ENDP

; ----------------------------------------------------------------------------
; PlayRecorded
; Plays back all notes currently stored in recFreq / recDur.
; ----------------------------------------------------------------------------
PlayRecorded PROC
    pushad

    cmp recCount, 0
    je no_notes

    mov statusMsgPtr, OFFSET msgPlayingRec
    call DrawPiano

    mov esi, 0                      ; Loop index
play_rec_loop:
    cmp esi, recCount
    jge play_rec_done

    mov eax, recFreq[esi * 4]
    mov ebx, recDur[esi * 4]
    INVOKE Beep, eax, ebx
    INVOKE Sleep, 40                ; Brief gap between consecutive notes

    inc esi
    jmp play_rec_loop

play_rec_done:
    mov statusMsgPtr, OFFSET msgPlayDone
    call DrawPiano
    jmp exit_play_rec

no_notes:
    mov statusMsgPtr, OFFSET msgEmptyRec
    call DrawPiano

exit_play_rec:
    popad
    ret
PlayRecorded ENDP

; ----------------------------------------------------------------------------
; PlayDemoSong
; Auto-plays the pre-stored demo melody array.
; ----------------------------------------------------------------------------
PlayDemoSong PROC
    pushad

    mov statusMsgPtr, OFFSET msgPlayingDemo
    call DrawPiano

    mov esi, 0
demo_loop:
    cmp esi, DEMO_LEN
    jge demo_done

    mov eax, demoFreq[esi * 4]
    mov ebx, demoDur[esi * 4]
    INVOKE Beep, eax, ebx
    INVOKE Sleep, 50

    inc esi
    jmp demo_loop

demo_done:
    mov statusMsgPtr, OFFSET msgPlayDone
    call DrawPiano

    popad
    ret
PlayDemoSong ENDP

END