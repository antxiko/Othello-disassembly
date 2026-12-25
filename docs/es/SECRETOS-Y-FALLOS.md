# Secretos y fallos

## Los ocho niveles son cinco

El programa **divide el nivel entre dos** antes de pensar. El 2 y el 3 juegan **la misma partida**, jugada a jugada. El 4 y el 5, también. El 6 y el 7, también. El 8 solo se distingue de ellos en el final.

Lo único que cambia dentro de una pareja: en el 4 ya no hay pistas ni deshacer, y desde el 5 cuesta menos que te diga VERY GOOD!

## La victoria que no ve

![la victoria que no coge](../imagenes/victoria_que_no_coge.png)

Mueven blancas. En la **O** ganan en el acto. El nivel 2 juega ahí. **El 4, el 6 y el 8 juegan en la X.**

Cuando una jugada acaba la partida ganando, el programa la apunta como **perdida**: en 0x9EC8 hay un `ret nc` donde en los otros tres sitios iguales hay un `ret c`. Solo pasa si mira al menos cuatro jugadas; por eso los niveles bajos no fallan.

*Lo hemos comprobado poniendo la posición a mano. En partidas jugadas no nos ha salido.*

## Debajo hay otra máquina

Este programa **no nació en un MSX**. Está lleno de saltos añadidos y trozos tapados, y las músicas están escritas para otro chip de sonido. Debajo de los textos hay otros, en un alfabeto distinto, a medio tapar:

![los textos enterrados](../imagenes/textos_enterrados.png)

*1983 TSUKUDA ORIGINAL, HIT ANY KEY, EXCELLENT, SECRET...* y **YOUR SKILL RANKS _ KYU**: «tu habilidad alcanza el grado _ kyu». El kyu es el grado de los aprendices.

Hay también una tabla de 40 números **que nadie lee** (`DATA_tabla_kyu`, 0x4F9E), y el comentario final sigue calculando un número del 1 al 4 que luego tira. Suponemos que era eso: **te decía tu grado**, según el nivel y el resultado.

![la tabla sin uso](../imagenes/tabla_sin_uso.png)

La portada dice «1983 Tsukuda Original». Tsukuda hizo una máquina propia sobre el hardware de Sega, la [Othello Multivision](https://en.wikipedia.org/wiki/SG-1000). Que venga de ella es suposición nuestra: no hemos visto su programa.

## LEVEL donde iba TIME

![el letrero equivocado](../imagenes/nueve_jugadas.gif)

Con dos jugadores, juega una partida y empieza otra: donde contaba el tiempo ahora pone LEVEL. El programa escribe TIME en otro sitio.

De paso, esta partida es **la más corta entre dos**: nueve jugadas y 13 a 0. E-6 F-4 E-3 F-6 G-5 D-6 E-7 F-5 C-5.

## Lo demás

- **El segundo jugador pone con HOME.** Suponemos que debía ser la barra: al programa le falta un giro de un bit.
- Hay **un menú al que no se llega**: tenía que salir al pasar, si pulsas F1 o F2. Pide ver la tecla dos veces seguidas, y el teclado solo la da una de cada 64.
- **Otro control**, sin usar: elegir la casilla escribiendo número y letra.
- La fanfarria de ganar suena también si empatas.
