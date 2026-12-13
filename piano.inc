; ============================================================================
; piano.inc - Shared constants, global variables, and procedure prototypes
; ============================================================================
INCLUDE Irvine32.inc

; --- Windows Multimedia MIDI API Prototypes (winmm.lib) ---
midiOutOpen     PROTO, lphmo:PTR DWORD, uDeviceID:DWORD, dwCallback:DWORD, dwInstance:DWORD, fdwOpen:DWORD
midiOutShortMsg PROTO, hmo:DWORD, dwMsg:DWORD
midiOutClose    PROTO, hmo:DWORD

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

; --- Shared Recording Buffers (allocated in recorder.asm) ---
EXTERNDEF recFreq:DWORD
EXTERNDEF recDur:DWORD

; --- Cross-Module Procedure Prototypes ---
; Audio Module (piano_audio.asm)
InitAudio       PROTO           ; Opens Windows MIDI Grand Piano synthesizer
CloseAudio      PROTO           ; Closes MIDI device cleanly on exit
FindAndPlayKey  PROTO           ; Input: AL = pressed char. Returns EAX = 1 if valid, 0 if invalid
PlayFreqMidi    PROTO           ; Input: EAX = frequency (Hz) -> plays closest MIDI piano note

; UI Module (piano_ui.asm)
DrawPiano       PROTO           ; Renders ASCII piano and status bar

; Recorder Module (recorder.asm)
RecordNote      PROTO           ; Input: EAX = freq (Hz), EBX = duration (ms)
PlayRecorded    PROTO           ; Replays recorded buffer
PlayDemoSong    PROTO           ; Plays built-in demo song

; File I/O Module (file_io.asm)
SaveRecording   PROTO           ; Exports recorded notes to melody.txt