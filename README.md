# x86 Assembly Interactive Piano Studio

A lag-free, 32-bit x86 Assembly piano simulator built with MASM and Irvine32, featuring a multi-row ASCII keyboard UI, real-time Windows MIDI Grand Piano audio, rhythmic melody recording, and `.txt` export.

---

## Team Setup Checklist (Visual Studio + MASM + Irvine32)

### 1. Install Irvine32 in the Exact Default Path
* Extract the **Irvine32** library folder directly to `C:\Irvine` (verify `C:\Irvine\Irvine32.inc` and `C:\Irvine\Irvine32.lib` exist—if placed elsewhere, project include/library paths will break).

### 2. Set Build Architecture to 32-Bit (`x86`)
* In the top Visual Studio toolbar, set **Solution Configuration** to **`Debug`** and **Solution Platform** to **`x86`** (not `x64`).

### 3. Verify MASM Build Customization Is Enabled *(Backup check if `.vcxproj` wasn't tracked)*
* Right-click the Project → **Build Dependencies** → **Build Customizations...** → check **`masm(.targets, .props)`** → click **OK**.
* Ensure `piano.inc` has **Item Type** = `Does not participate in build`, while all `.asm` files (`main.asm`, `piano_audio.asm`, `piano_ui.asm`, `recorder.asm`, `file_io.asm`) have **Item Type** = `Microsoft Macro Assembler`.

### 4. Verify Include & Library Directories *(Right-click Project → Properties → `All Configurations` + `Win32`)*
* **Microsoft Macro Assembler → General → Include Paths:** `C:\Irvine;`
* **Linker → General → Additional Library Directories:** `C:\Irvine;`
* **Linker → Input → Additional Dependencies:**
  ```text
  Irvine32.lib;kernel32.lib;user32.lib;winmm.lib;
