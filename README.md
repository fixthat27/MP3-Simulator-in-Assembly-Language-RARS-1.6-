# MP3 Simulator in RISC-V Assembly

A keyboard-controlled music player for RARS 1.6, built as a Computer Architecture lab project. It simulates the controls of an MP3 player by synthesizing MIDI notes from four built-in tracks. It does not decode MP3 files.

## Run the player

1. Launch [RARS 1.6](https://github.com/TheThirdOne/rars/releases/tag/v1.6) with Java and open [main.asm](main.asm).
2. Choose **Run → Assemble**.
3. Open **Tools → Keyboard and Display MMIO Simulator** and click **Connect to Program**.
4. Choose **Run → Go** in the main RARS window.
5. Click inside the simulator's **KEYBOARD** input area and press a number. Status messages appear in **Run I/O** in the main window.

Try pressing **1**, then **0** to pause, **0** again to resume, and **3** to switch tracks. Each key works without Enter.

| Key | Action |
| --- | --- |
| 1 | Play Never Gonna Give You Up |
| 2 | Play Umapyoi Densetsu |
| 3 | Play Machine Love |
| 4 | Play Lacie's Lullaby |
| 0 | Pause or resume the current track |
| Esc | Exit the program |

Selecting the current track starts it over. At the end of a track, the player waits three seconds before replaying it. A pause or track change can take effect after the current note or replay delay finishes.

## How playback works

- **Setup** stores four track addresses on the stack and enables keyboard interrupts. The main loop waits for the first selection.
- **handler** reads the key from the memory-mapped keyboard, prints feedback, and updates the playback state in `s7`. The main loop uses that state to pause, play, or switch tracks.
- **Extract_Note** reads decimal digits from a string and builds four values in registers `a0` through `a3`.
- **Play** starts a MIDI note with RARS syscall 31, then sleeps for its duration with syscall 32.

## Edit a track

[Tracks.csv](Tracks.csv) contains the reference note sequences grouped by song title. Playback uses the strings in [main.asm](main.asm) directly. Editing the CSV alone has no effect.

To change a song, replace the string at `Track_1` through `Track_4` and reassemble. Each note uses four comma-separated integers in this order.

| Register | Field | Value |
| --- | --- | --- |
| a0 | Pitch | MIDI note number, 0–127 |
| a1 | Duration | Milliseconds |
| a2 | Instrument | MIDI program, 0–127 |
| a3 | Volume | 0–127 |

For example, `60,500,0,100` plays middle C for half a second. Join consecutive notes with a comma. Keep the string on one line with no spaces or trailing comma. The parser uses the string terminator to detect the final note.

See the [project report](report.pdf) for the interrupt handling algorithm, a sample RARS session, the annotated source listing, and music references.
