# Por dentro

## Rehacer la ROM

La imagen no se distribuye. Con la tuya en la raíz como `othello.rom` (32.768 bytes, sha1 `6238f9c5f4c0012b3425be203c23092f6b624fe8`):

    make comprueba    # el sha256 del volcado
    make              # el listado, el reensamblado byte a byte y las comprobaciones
    make test         # las pruebas (las del juego necesitan gcc y una BIOS de MSX)
    make web          # las páginas, con Jekyll

## Las cifras

| | |
|---|---|
| bytes | 32.768 |
| de ellos, código | 16.447 |
| y datos, con nombre | 16.321 |
| bytes sin identificar | 0 |
| instrucciones | 8.845 |
| instrucciones comentadas | 4.541 (51,3 %) |
| rutinas y etiquetas | 1.142 |

De los datos, 10.082 bytes son **relleno**: siete trozos que nadie lee. Parte de los comentarios los pone un programa nuestro, que dice qué variable toca cada instrucción.

**2.051 pantallas** de las partidas, pintadas desde la ROM y comparadas con el cartucho ejecutado: 0 distintas. Todo está medido en nuestro emulador, no en un MSX. Lo que cuenta para valorar una posición está leído y comentado, pero no lo hemos rehecho aparte para compararlo número a número.

## De qué año es

Los catálogos dicen 1986. La portada, **1985**, y 1983 para Tsukuda. No lleva ningún nombre de persona.

## Dos versiones

Hay otro volcado, con **el mismo juego y sin tres arreglos**, 47 bytes menos:

- este lleva una marca propia para encontrarse a sí mismo entre las ranuras del MSX; el otro busca la A de cualquier cartucho;
- este cierra las interrupciones al escribir en la pantalla;
- y no deja que el reloj y una ficha se pisen.

La forma de pensar, el libro, los dibujos y las músicas son iguales. Por eso suponemos que el otro es anterior.
