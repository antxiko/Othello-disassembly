# Under the hood

## Rebuilding the ROM

The image is not distributed. With yours in the root as `othello.rom` (32,768 bytes, sha1 `6238f9c5f4c0012b3425be203c23092f6b624fe8`):

    make comprueba    # the sha256 of the dump
    make              # the listing, the byte for byte rebuild and the checks
    make test         # the tests (the ones on the game need gcc and an MSX BIOS)
    make web          # the pages, with Jekyll

## The figures

| | |
|---|---|
| bytes | 32,768 |
| of them, code | 16,447 |
| and data, with a name | 16,321 |
| unidentified bytes | 0 |
| instructions | 8,845 |
| commented instructions | 4,541 (51.3%) |
| routines and labels | 1,142 |

Of the data, 10,082 bytes are **padding**: seven pieces that nobody reads. Some of the comments are placed by a program of ours that says which variable each instruction touches.

**2,051 screens** of the games, painted from the ROM and compared with the cartridge running: 0 differ. Everything is measured on our emulator, not on an MSX. What it counts to judge a position is read and commented, but we have not redone it separately to compare it number by number.

## Which year it is from

The catalogues say 1986. The title, **1985**, and 1983 for Tsukuda. It carries nobody's name.

## Two versions

There is another dump, with **the same game and without three fixes**, 47 bytes shorter:

- this one carries a mark of its own to find itself among the MSX's slots; the other looks for the A of any cartridge;
- this one shuts off interrupts while writing to the screen;
- and it keeps the clock and a disc from treading on each other.

The way of thinking, the book, the pictures and the tunes are the same. That is why we suppose the other is earlier.
