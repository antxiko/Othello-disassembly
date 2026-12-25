# Othello - commented disassembly

*(También [en español](README.es.md).)*

The commented disassembly of **Othello** (Tsukuda Original / Pony Canyon, 1986) for the MSX, a 32 KB cartridge.

- **100 %** of the binary explained: 16,447 bytes of code and 16,321 of named data; not one byte unassigned.
- **51.3 %** of the instructions commented, 1,142 routines and labels.
- The listing reassembles into the dump **byte for byte** (`make verify`).
- How it thinks, explained: [HOW IT THINKS](docs/HOW-IT-THINKS.md). A game won on each level, with its moves: [THE GAMES](docs/THE-GAMES.md).
- Eight levels that are five, the win it does not see and the texts of another machine: [SECRETS AND BUGS](docs/SECRETS-AND-BUGS.md).
- Every picture and sound comes from reading the ROM or running it on an MSX emulated by us.

The site: <https://antxiko.github.io/Othello-disassembly/>
(in Spanish: <https://antxiko.github.io/Othello-disassembly/es/>).

## Rebuilding it

The image of the original is not distributed. Put yours in the root as `othello.rom` (sha1 `6238f9c5...`) and run `make`. The details are in [UNDER THE HOOD](docs/UNDER-THE-HOOD.md).

## Legal

The game belongs to its rights holders. The licence in `LICENSE` covers only the tools, comments, analysis and documentation here. See [LEGAL-NOTICE.md](LEGAL-NOTICE.md).
