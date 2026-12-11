INCLUDE Irvine32.inc

Beep PROTO, dwFreq:DWORD, dwDuration:DWORD

.data
    msg BYTE "MASM + Irvine32 + Audio Setup Working!", 0

.code
main PROC
    mov edx, OFFSET msg
    call WriteString
    call Crlf
    INVOKE Beep, 440, 300       ; Plays A4 (440 Hz) for 300 ms
    invoke ExitProcess, 0
main ENDP
END main