# Secrets and bugs

## The eight levels are five

The program **divides the level by two** before thinking. 2 and 3 play **the same game**, move by move. So do 4 and 5. So do 6 and 7. Level 8 only differs from those in the ending.

The only thing that changes within a pair: from 4 on there are no hints or taking back, and from 5 on it is easier to be told VERY GOOD!

## The win it does not see

![the win it does not take](imagenes/victoria_que_no_coge.png)

White to move. At the **O** it wins on the spot. Level 2 plays there. **Levels 4, 6 and 8 play at the X.**

When a move ends the game with a win, the program notes it down as **lost**: at 0x9EC8 there is a `ret nc` where the other three identical places have a `ret c`. It only happens if it looks at least four moves ahead; that is why the low levels do not fail.

*We checked it by setting the position by hand. In games as played it has not come up.*

## There is another machine underneath

This program **was not born on an MSX**. It is full of added jumps and covered-up pieces, and the tunes are written for another sound chip. Under the texts there are others, in a different alphabet, half covered:

![the buried texts](imagenes/textos_enterrados.png)

*1983 TSUKUDA ORIGINAL, HIT ANY KEY, EXCELLENT, SECRET...* and **YOUR SKILL RANKS _ KYU**. Kyu are the learners' grades.

There is also a table of 40 numbers **that nobody reads** (`DATA_tabla_kyu`, 0x4F9E), and the final comment still works out a number from 1 to 4 that it then throws away. We suppose that was it: **it told you your grade**, according to the level and the result.

![the unused table](imagenes/tabla_sin_uso.png)

The title says "1983 Tsukuda Original". Tsukuda made a machine of its own on Sega hardware, the [Othello Multivision](https://en.wikipedia.org/wiki/SG-1000). That it comes from there is our guess: we have not seen its program.

## LEVEL where TIME should be

![the wrong sign](imagenes/nueve_jugadas.gif)

With two players, play a game and start another: where the time was counted it now says LEVEL. The program writes TIME somewhere else.

By the way, this game is **the shortest between two**: nine moves and 13 to 0. E-6 F-4 E-3 F-6 G-5 D-6 E-7 F-5 C-5.

## The rest

- **The second player places with HOME.** We suppose it was meant to be the space bar: the program is one bit shift short.
- There is **a menu nobody can reach**: it should come up when you pass, if you press F1 or F2. It asks to see the key twice in a row, and the keyboard only gives it once in 64.
- **Another control**, unused: choosing the square by typing number and letter.
- The winner's fanfare also plays if you draw.
