# Othello - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Othello** (Tsukuda Original / Pony Canyon, 1986) para MSX, un cartucho de 32 KB.

- **100 %** del binario explicado: 16.447 bytes de código y 16.321 de datos con nombre; ni un byte sin asignar.
- **51,3 %** de las instrucciones comentadas, 1.142 rutinas y etiquetas.
- El listado reensambla en el volcado **byte a byte** (`make verify`).
- Cómo piensa, explicado: [CÓMO PIENSA](docs/es/COMO-PIENSA.md). Una partida ganada en cada nivel, con sus jugadas: [LAS PARTIDAS](docs/es/LAS-PARTIDAS.md).
- Ocho niveles que son cinco, la victoria que no ve y los textos de otra máquina: [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md).
- Cada imagen y cada sonido sale de leer la ROM o de ejecutarla en un MSX emulado por nosotros.

La web: <https://antxiko.github.io/Othello-disassembly/es/>
(en inglés: <https://antxiko.github.io/Othello-disassembly/>).

## Rehacerlo

La imagen del original no se distribuye. Pon la tuya en la raíz como `othello.rom` (sha1 `6238f9c5...`) y ejecuta `make`. Los detalles están en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de sus titulares. La licencia de `LICENSE` cubre solo las herramientas, los comentarios, el análisis y la documentación. Lee [AVISO-LEGAL.md](AVISO-LEGAL.md).
