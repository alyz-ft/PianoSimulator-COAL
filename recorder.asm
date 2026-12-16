; ============================================================================
; recorder.asm - Melody recording buffer with real-time rhythm/pause capture
; ============================================================================
INCLUDE piano.inc

.data
    ; --- Parallel Recording Arrays (allocated here, shared via piano.inc) ---
    recFreq         DWORD MAX_RECORD_LEN DUP(0)
    recDur          DWORD MAX_RECORD_LEN DUP(0)

    ; --- Built-in Demo Song: "Twinkle, Twinkle, Little Star" (Octave 4) ---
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
; Appends a played note's frequency and measures real elapsed time (including
; pauses) from the previous note using GetTickCount.
; Receives: EAX = frequency (Hz), EBX = default duration (ms)
; ----------------------------------------------------------------------------
RecordNote PROC
    push ecx
    push edx
    push edi

    mov edi, recCount
    cmp edi, MAX_RECORD_LEN
    jge buffer_full

    ; Store new note's frequency and initial default duration
    mov recFreq[edi * 4], eax
    mov recDur[edi * 4], ebx

    ; Measure real elapsed ms since previous note (captures pauses & rhythm!)
    push edi
    call GetTickCount               ; EAX = current system uptime in ms
    pop edi

    cmp edi, 0
    je first_note_timestamp

    mov edx, eax
    sub edx, lastNoteTime           ; EDX = ms elapsed since previous note

    ; Clamp interval to [80 ms .. 3000 ms] so rhythm stays natural
    cmp edx, 80
    jge check_max_pause
    mov edx, 80
check_max_pause:
    cmp edx, 3000
    jle save_prev_duration
    mov edx, 3000

save_prev_duration:
    mov recDur[edi * 4 - 4], edx  ; Update previous note's total step time

first_note_timestamp:
    mov lastNoteTime, eax           ; Save timestamp for next note
    inc recCount
    jmp record_done

buffer_full:
    mov isRecording, 0
    mov statusMsgPtr, OFFSET msgBufFull

record_done:
    pop edi
    pop edx
    pop ecx
    ret
RecordNote ENDP

; ----------------------------------------------------------------------------
; PlayRecorded
; Replays recorded notes with their exact recorded timing and pauses.
; ----------------------------------------------------------------------------
PlayRecorded PROC
    pushad

    cmp recCount, 0
    je no_notes

    mov statusMsgPtr, OFFSET msgPlayingRec
    call DrawPiano

    mov esi, 0
play_rec_loop:
    cmp esi, recCount
    jge play_rec_done

    mov eax, recFreq[esi * 4]
    mov ebx, recDur[esi * 4]
    call PlayFreqMidi               ; Trigger Grand Piano MIDI note
    INVOKE Sleep, ebx               ; Wait exact recorded duration + pause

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
    call PlayFreqMidi
    INVOKE Sleep, ebx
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