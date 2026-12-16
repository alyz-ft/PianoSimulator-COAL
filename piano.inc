; ============================================================================
; piano.inc - Shared constants, global variables, and procedure prototypes
; ============================================================================
INCLUDE Irvine32.inc

; --- Windows Multimedia MIDI API Prototypes (winmm.lib) ---
midiOutOpen     PROTO, lphmo:PTR DWORD, uDeviceID:DWORD, dwCallback:DWORD, dwInstance:DWORD, fdwOpen:DWORD
midiOutShortMsg PROTO, hmo:DWORD, dwMsg:DWORD
midiOutClose    PROTO, hmo:DWORD

; --- Win32 Input & Timing API Prototypes (user32.lib & kernel32.lib) ---
GetAsyncKeyState PROTO, vKey:DWORD
GetTickCount     PROTO

; --- Project Constants ---
NUM_KEYS        EQU 12          ; 12 chromatic keys in one octave
MAX_RECORD_LEN  EQU 100         ; Maximum notes stored in recording buffer
MIN_OCTAVE      EQU 1           ; Lowest allowed octave
MAX_OCTAVE      EQU 7           ; Highest allowed octave
DEFAULT_DUR     EQU 250         ; Default note duration recorded in ms
MIDI_MAPPER     EQU -1          ; Windows default MIDI synthesizer device

; --- Shared Global State (allocated in main.asm) ---
EXTERNDEF currentOctave:BYTE
EXTERNDEF isRecording:BYTE
EXTERNDEF recCount:DWORD
EXTERNDEF activeKeyIdx:SDWORD   ; -1 when idle, 0..11 when a key is active
EXTERNDEF statusMsgPtr:DWORD    ; Pointer to current status/feedback string
EXTERNDEF hMidiOut:DWORD        ; Handle to Windows MIDI output device
EXTERNDEF lastNoteTime:DWORD    ; Timestamp (ms) of previous recorded note

; --- Shared Recording Buffers (allocated in recorder.asm) ---
EXTERNDEF recFreq:DWORD
EXTERNDEF recDur:DWORD

; --- Cross-Module Procedure Prototypes ---
InitAudio       PROTO
CloseAudio      PROTO
FindAndPlayKey  PROTO
StopActiveNote  PROTO           ; Sends MIDI Note-Off when a held key is released
PlayFreqMidi    PROTO
DrawPiano       PROTO
RecordNote      PROTO
PlayRecorded    PROTO
PlayDemoSong    PROTO
SaveRecording   PROTO