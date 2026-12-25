# How it thinks

## Level 1 does not think

It plays **at random** until move 34. If it can take a corner, it does; if not, any square that is not next to a corner:

![what it avoids](imagenes/casillas_que_evita_el_nivel_1.png)

## The others

It tries a move, then what you would answer, then what it would do... and keeps the best, supposing you also do your best. It is an **alpha-beta** search: if a branch is already worse than another it knows, it drops it. For that it starts with the moves that look good, and looks at no more than eight.

| Level | Looks ahead | When few are left |
|---|---|---|
| 2 and 3 | 1 move | 2 and 3 |
| 4 and 5 | 2 | 3 and 4 |
| 6 and 7 | 3 | 4 and 5 |
| 8 | 3 | 4 and 5 |

**It plays the ending perfectly**: with ten empty squares it works it all out, down to the last disc. Level 8, with eleven. That is the only thing in which it beats 6 and 7.

## What a good position is

**There is no table of what each square is worth.** It counts things (`valora`, 0xAEA2):

- **how many moves** each side has;
- **how many discs are exposed**, that can be turned over;
- the edges and **the corners**: those taken, those within reach and the dangerous gaps;
- **the safe discs**, which can no longer be turned.

It joins the first two with a square root, and carries its own routine for that.

What is written down is **which square it starts looking at**: the corners first, and those next to them last.

![the order](imagenes/orden_de_las_casillas.png)

## It knows openings

It carries a **book**: 58 lines for when you start, of up to 18 moves, and 40 for when it does, of up to 23. As long as you follow the book it answers at once.

![the longest line](imagenes/libro_linea_mas_larga.png)

**If you ask for a hint, it loses the book** for the rest of the game.

## How long it takes

In one game per level, measured on our emulator:

| Level | On average | At most |
|---|---|---|
| 2 | 0.6 s | 2.1 s |
| 4 | 3.5 s | 11.7 s |
| 6 | 12.8 s | 59 s |
| 8 | 12.7 s | 59 s |

The longest move we have seen, on level 8: **three minutes**.
