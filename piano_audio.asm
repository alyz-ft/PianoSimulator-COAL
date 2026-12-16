; ============================================================================
; piano_audio.asm - Chromatic key lookup, octave scaling, and MIDI Note-On/Off
; ============================================================================
INCLUDE piano.inc

.data
    ; Chromatic key layout: White keys (a,s,d,f,g,h,j) + Black keys (w,e,t,y,u)
    keyMap          BYTE 'a', 'w', 's', 'e', 'd', 'f', 't', 'g', 'y', 'h', 'u', 'j'

    ; Base frequencies (Hz) for Octave 1 (C1 through B1)
    baseFreq        DWORD 33, 35, 37, 39, 41, 44, 46, 49, 52, 55, 58, 62

    ; MIDI semitone offsets (0 = C, 1 = C#, ..., 11 = B)
    midiOffset      BYTE 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11

    activeMidiNote  SDWORD -1       ; Currently sounding MIDI note (-1 = none)

    msgPlayed       BYTE "Playing note!                  ", 0
    msgReadyNote    BYTE "Ready! Press any piano key...  ", 0
    msgInvalid      BYTE "Invalid key! Use piano/controls", 0

.code
InitAudio PROC
    pushad
    INVOKE midiOutOpen, OFFSET hMidiOut, MIDI_MAPPER, 0, 0, 0
    INVOKE midiOutShortMsg, hMidiOut, 000000C0h     ; Acoustic Grand Piano
    INVOKE midiOutShortMsg, hMidiOut, 007F40B0h     ; CC 64 (Sustain Pedal) = 127 (ON)
    popad
    ret
InitAudio ENDP

CloseAudio PROC
    pushad
    call StopActiveNote
    cmp hMidiOut, 0
    je close_done
    INVOKE midiOutClose, hMidiOut
    mov hMidiOut, 0
close_done:
    popad
    ret
CloseAudio ENDP

SendMidiNoteOn PROC
    push eax
    and eax, 07Fh
    mov activeMidiNote, eax         ; Remember which MIDI note is ringing
    shl eax, 8
    or eax, 007F0090h               ; 0x90 = Note On, Velocity = 127
    INVOKE midiOutShortMsg, hMidiOut, eax
    pop eax
    ret
SendMidiNoteOn ENDP

; ----------------------------------------------------------------------------
; StopActiveNote
; Sends MIDI Note-Off (0x80) for the currently held note and resets UI highlight.
; ----------------------------------------------------------------------------
StopActiveNote PROC
    pushad
    cmp activeMidiNote, -1
    je stop_done

    ; Let the piano note ring out naturally via Sustain Pedal;
    ; only clear the visual key highlight so the UI reacts to key-up!
    mov activeMidiNote, -1
    mov activeKeyIdx, -1
    mov statusMsgPtr, OFFSET msgReadyNote
    call DrawPiano

stop_done:
    popad
    ret
StopActiveNote ENDP

PlayFreqMidi PROC
    pushad

    mov ebx, eax
    mov ecx, 1

find_octave_loop:
    cmp ecx, 7
    jge octave_found
    mov eax, 62
    push ecx
    dec cl
    shl eax, cl
    pop ecx
    cmp ebx, eax
    jle octave_found
    inc ecx
    jmp find_octave_loop

octave_found:
    mov esi, 0
    mov edi, 0
    mov edx, 07FFFFFFFh

find_note_loop:
    cmp esi, NUM_KEYS
    jge trigger_mapped_midi

    mov eax, baseFreq[esi * 4]
    push ecx
    dec cl
    shl eax, cl
    pop ecx

    sub eax, ebx
    jns abs_diff_ok
    neg eax
abs_diff_ok:
    cmp eax, edx
    jge next_semitone
    mov edx, eax
    mov edi, esi
next_semitone:
    inc esi
    jmp find_note_loop

trigger_mapped_midi:
    mov eax, ecx
    inc eax
    imul eax, 12
    add eax, edi
    call SendMidiNoteOn

    popad
    ret
PlayFreqMidi ENDP

FindAndPlayKey PROC
    push ebx
    push ecx
    push edx
    push esi

    mov esi, 0
search_loop:
    cmp esi, NUM_KEYS
    jge not_found

    cmp al, keyMap[esi]
    je key_matched
    inc esi
    jmp search_loop

key_matched:
    ; Stop previous note cleanly before starting new one
    call StopActiveNote

    ; Compute MIDI note = (currentOctave + 1) * 12 + midiOffset[ESI]
    movzx eax, currentOctave
    inc eax
    imul eax, 12
    movzx edx, midiOffset[esi]
    add eax, edx

    ; Fire MIDI Note-On (sustains until key is released!)
    call SendMidiNoteOn

    ; Calculate Hz frequency for recording & file export
    mov eax, baseFreq[esi * 4]
    mov cl, currentOctave
    dec cl
    shl eax, cl

    ; Highlight pressed key on UI
    mov activeKeyIdx, esi
    mov statusMsgPtr, OFFSET msgPlayed
    call DrawPiano

    ; Send note to recorder if recording mode is ON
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