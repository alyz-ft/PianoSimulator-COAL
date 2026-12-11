; ============================================================================
; file_io.asm - Exports recorded melody arrays to a readable text file
; ============================================================================
INCLUDE piano.inc

.data
    fileName        BYTE "melody.txt", 0
    fileHandle      HANDLE ?

    fileHeader      BYTE "=== x86 Assembly Piano Simulator - Recorded Melody ===", 0dh, 0ah
                    BYTE "Format: Note_Index | Frequency_Hz | Duration_ms", 0dh, 0ah
                    BYTE "------------------------------------------------------", 0dh, 0ah, 0
    HEADER_LEN      EQU ($ - fileHeader) - 1

    ; Staging buffer for formatting ASCII output (4 KB)
    fileBuffer      BYTE 4096 DUP(0)

    strSep1         BYTE " Hz  |  ", 0
    strSep2         BYTE " ms", 0dh, 0ah, 0

    msgNoDataSave   BYTE "Nothing to save! Record first. ", 0
    msgFileErr      BYTE "Error creating melody.txt!     ", 0
    msgFileSaved    BYTE "Saved melody to melody.txt!    ", 0

.code
; ----------------------------------------------------------------------------
; AppendIntToBuf (Private Helper)
; Converts unsigned integer in EAX to ASCII digits and writes them at [EDI].
; Updates EDI to point immediately after the last written digit.
; ----------------------------------------------------------------------------
AppendIntToBuf PROC
    push eax
    push ebx
    push ecx
    push edx

    mov ebx, 10
    mov ecx, 0                      ; Digit counter

    cmp eax, 0
    jne divide_loop
    mov BYTE PTR [edi], '0'
    inc edi
    jmp append_int_done

divide_loop:
    cmp eax, 0
    je pop_digits
    xor edx, edx
    div ebx                         ; EAX = quotient, EDX = remainder (0..9)
    add dl, '0'                     ; Convert digit to ASCII
    push edx                        ; Push onto stack to reverse order
    inc ecx
    jmp divide_loop

pop_digits:
    cmp ecx, 0
    je append_int_done
    pop edx
    mov [edi], dl
    inc edi
    dec ecx
    jmp pop_digits

append_int_done:
    pop edx
    pop ecx
    pop ebx
    pop eax
    ret
AppendIntToBuf ENDP

; ----------------------------------------------------------------------------
; AppendStrToBuf (Private Helper)
; Copies null-terminated string at [ESI] into buffer at [EDI].
; Updates EDI to point to the end of copied characters.
; ----------------------------------------------------------------------------
AppendStrToBuf PROC
    push eax
copy_str_loop:
    mov al, [esi]
    cmp al, 0
    je copy_str_done
    mov [edi], al
    inc esi
    inc edi
    jmp copy_str_loop
copy_str_done:
    pop eax
    ret
AppendStrToBuf ENDP

; ----------------------------------------------------------------------------
; SaveRecording
; Formats recFreq and recDur into ASCII text and saves to melody.txt.
; ----------------------------------------------------------------------------
SaveRecording PROC
    pushad

    cmp recCount, 0
    je nothing_to_save

    ; 1. Create output file
    mov edx, OFFSET fileName
    call CreateOutputFile
    cmp eax, INVALID_HANDLE_VALUE
    je file_error
    mov fileHandle, eax

    ; 2. Write header line
    mov eax, fileHandle
    mov edx, OFFSET fileHeader
    mov ecx, HEADER_LEN
    call WriteToFile

    ; 3. Format all recorded notes into fileBuffer
    mov edi, OFFSET fileBuffer
    mov ebx, 0                      ; Note index (0 .. recCount - 1)

format_loop:
    cmp ebx, recCount
    jge write_buffer

    ; Write Note Number (1-based)
    mov eax, ebx
    inc eax
    call AppendIntToBuf

    mov BYTE PTR [edi], '.'
    inc edi
    mov BYTE PTR [edi], ' '
    inc edi

    ; Write Frequency (Hz)
    mov eax, recFreq[ebx * 4]
    call AppendIntToBuf

    mov esi, OFFSET strSep1
    call AppendStrToBuf

    ; Write Duration (ms)
    mov eax, recDur[ebx * 4]
    call AppendIntToBuf

    mov esi, OFFSET strSep2
    call AppendStrToBuf

    inc ebx
    jmp format_loop

write_buffer:
    ; Calculate total bytes written into fileBuffer (EDI - OFFSET fileBuffer)
    mov ecx, edi
    sub ecx, OFFSET fileBuffer

    mov eax, fileHandle
    mov edx, OFFSET fileBuffer
    call WriteToFile

    ; 4. Close file and update UI status
    mov eax, fileHandle
    call CloseFile

    mov statusMsgPtr, OFFSET msgFileSaved
    call DrawPiano
    jmp save_exit

nothing_to_save:
    mov statusMsgPtr, OFFSET msgNoDataSave
    call DrawPiano
    jmp save_exit

file_error:
    mov statusMsgPtr, OFFSET msgFileErr
    call DrawPiano

save_exit:
    popad
    ret
SaveRecording ENDP

END