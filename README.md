# PianoSimulator
Team Setup Checklist (Visual Studio + MASM + Irvine32)
1. Install Irvine32 in the Exact Default Path

Download/extract the Irvine32 library folder directly to C:\Irvine (verify C:\Irvine\Irvine32.inc and C:\Irvine\Irvine32.lib exist—if placed elsewhere, project include/library paths break).

2. Set Build Architecture to 32-Bit (x86)

In the top Visual Studio toolbar, set Solution Configuration to Debug and Solution Platform to x86 (not x64).

3. Verify MASM Build Customization Is Enabled (Only if .vcxproj wasn't tracked)

Right-click Project 
→
→ Build Dependencies 
→
→ Build Customizations... 
→
→ check masm(.targets, .props) 
→
→ OK.

Ensure piano.inc has Item Type = Does not participate in build, while all .asm files (main.asm, piano_audio.asm, piano_ui.asm, recorder.asm, file_io.asm) have Item Type = Microsoft Macro Assembler.

4. Verify Include & Library Directories (Right-click Project 
→
→ Properties 
→
→ All Configurations + Win32)

Microsoft Macro Assembler 
→
→ General 
→
→ Include Paths: C:\Irvine;

Linker 
→
→ General 
→
→ Additional Library Directories: C:\Irvine;

Linker 
→
→ Input 
→
→ Additional Dependencies:

Plaintext
Irvine32.lib;kernel32.lib;user32.lib;winmm.lib;
Linker 
→
→ System 
→
→ SubSystem: Console (/SUBSYSTEM:CONSOLE)

5. Quick Run & Audio Check

Ensure Windows system sound / default MIDI synth is unmuted, then press Ctrl + F5 (or Local Windows Debugger).

Verification: The blue-framed piano UI opens with 0 Errors, and pressing A S D F G H J or M plays grand piano audio immediately.
