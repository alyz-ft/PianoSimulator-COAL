; ============================================================================
; piano_audio.asm - Chromatic key lookup, octave scaling, and MIDI playback
; ============================================================================
INCLUDE piano.inc

.data
    ; Chromatic key layout: White keys (a,s,d,f,g,h,j) + Black keys (w,e,t,y,u)
    keyMap      BYTE 'a', 'w', 's', 'e', 'd', 'f', 't', 'g', 'y', 'h', 'u', 'j'

    ; Base frequencies (Hz) for Octave 1 (C1 through B1) - kept for recording & file export
    baseFreq    DWORD 33, 35, 37, 39, 41, 44, 46, 49, 52, 55, 58, 62

    ; MIDI semitone offsets (0 = C, 1 = C#, ..., 11 = B)
    midiOffset  BYTE 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11

    msgPlayed   BYTE "Playing note!                  ", 0
    msgInvalid  BYTE "Invalid key! Use piano/controls", 0

.code
; ----------------------------------------------------------------------------
; InitAudio
; Opens the Windows General MIDI synthesizer and selects Acoustic Grand Piano (0).
; ----------------------------------------------------------------------------
InitAudio PROC
    pushad
    INVOKE midiOutOpen, OFFSET hMidiOut, MIDI_MAPPER, 0, 0, 0
    ; Program Change (0xC0) on Channel 0 -> Instrument 0 (Acoustic Grand Piano)
    INVOKE midiOutShortMsg, hMidiOut, 000000C0h
    popad
    ret
InitAudio ENDP

; ----------------------------------------------------------------------------
; CloseAudio
; Releases the Windows MIDI device handle before program termination.
; ----------------------------------------------------------------------------
CloseAudio PROC
    pushad
    cmp hMidiOut, 0
    je close_done
    INVOKE midiOutClose, hMidiOut
    mov hMidiOut, 0
close_done:
    popad
    ret
CloseAudio ENDP

; ----------------------------------------------------------------------------
; SendMidiNoteOn (Private Helper)
; Triggers a Grand Piano Note-On message for MIDI note number in AL (0..127).
; ----------------------------------------------------------------------------
SendMidiNoteOn PROC
    push eax
    push ebx

    and eax, 07Fh                   ; Clamp note number to valid MIDI range (0..127)
    shl eax, 8                      ; Shift note into bits 8..15
    or eax, 007F0090h               ; Status 0x90 (Note On Ch 0) + Velocity 0x7F (127)
    INVOKE midiOutShortMsg, hMidiOut, eax

    pop ebx
    pop eax
    ret
SendMidiNoteOn ENDP

; ----------------------------------------------------------------------------
; PlayFreqMidi
; Maps a frequency in EAX (Hz) to its closest MIDI note and triggers MIDI playback.
; Receives: EAX = frequency in Hz
; ----------------------------------------------------------------------------
PlayFreqMidi PROC
    pushad

    mov ebx, eax                    ; Target frequency in EBX
    mov ecx, 1                      ; Octave counter (1..7)

find_octave_loop:
    cmp ecx, 7
    jge octave_found
    mov eax, 62                     ; B1 base frequency
    push ecx
    dec cl
    shl eax, cl                     ; Max frequency in current octave
    pop ecx
    cmp ebx, eax
    jle octave_found
    inc ecx
    jmp find_octave_loop

octave_found:
    ; Find closest semitone index (0..11) in octave ECX
    mov esi, 0
    mov edi, 0                      ; Best matching index
    mov edx, 07FFFFFFFh             ; Smallest frequency difference found

find_note_loop:
    cmp esi, NUM_KEYS
    jge trigger_mapped_midi

    mov eax, baseFreq[esi * 4]
    push ecx
    dec cl
    shl eax, cl                     ; Candidate Hz
    pop ecx

    sub eax, ebx                    ; Difference = candidate - target
    jns abs_diff_ok
    neg eax                         ; Absolute value
abs_diff_ok:
    cmp eax, edx
    jge next_semitone
    mov edx, eax                    ; New closest match
    mov edi, esi
next_semitone:
    inc esi
    jmp find_note_loop

trigger_mapped_midi:
    ; MIDI Note = (octave + 1) * 12 + edi  (so C4 = 60)
    mov eax, ecx
    inc eax
    imul eax, 12
    add eax, edi
    call SendMidiNoteOn

    popad
    ret
PlayFreqMidi ENDP

; ----------------------------------------------------------------------------
; FindAndPlayKey
; Searches keyMap for character in AL. Triggers instant non-blocking MIDI note,
; updates UI highlight without lag, and records frequency if recording is ON.
; Receives: AL = ASCII key pressed
; Returns:  EAX = 1 if valid note played, 0 if key not found
; ----------------------------------------------------------------------------
FindAndPlayKey PROC
    push ebx
    push ecx
    push edx
    push esi

    mov esi, 0                      ; Index = 0..11
search_loop:
    cmp esi, NUM_KEYS
    jge not_found

    cmp al, keyMap[esi]
    je key_matched
    inc esi
    jmp search_loop

key_matched:
    ; 1. Compute MIDI note = (currentOctave + 1) * 12 + midiOffset[ESI]
    movzx eax, currentOctave
    inc eax
    imul eax, 12
    movzx edx, midiOffset[esi]
    add eax, edx

    ; 2. Fire instant non-blocking MIDI Grand Piano note!
    call SendMidiNoteOn

    ; 3. Calculate Hz frequency for recording & file export
    mov eax, baseFreq[esi * 4]
    mov cl, currentOctave
    dec cl
    shl eax, cl                     ; EAX = exact Hz

    ; 4. Highlight pressed key on UI immediately (no freeze!)
    mov activeKeyIdx, esi
    mov statusMsgPtr, OFFSET msgPlayed
    call DrawPiano

    ; 5. Send note to recorder if recording mode is ON
    cmp isRecording, 1
    jne done_valid
    mov ebx, DEFAULT_DUR
    call RecordNote

done_valid:
    mov eax, 1
    jmp cleanup

not_found:
    mov activeKeyIdx, -1
    mov statusMsgPtr, OFFSET msgInvalid
    mov eax, 0

cleanup:
    pop esi
    pop edx
    pop ecx
    pop ebx
    ret
FindAndPlayKey ENDP

END