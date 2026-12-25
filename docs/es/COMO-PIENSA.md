# Cómo piensa

## El nivel 1 no piensa

Juega **al azar** hasta la jugada 34. Si puede coger una esquina, la coge; si no, una casilla cualquiera de las que no estén pegadas a una esquina:

![lo que evita](../imagenes/casillas_que_evita_el_nivel_1.png)

## Los demás

Prueba una jugada, luego lo que contestarías tú, luego lo que haría él... y se queda con lo mejor suponiendo que tú también haces lo mejor. Es un **alfa-beta**: si una rama ya es peor que otra que conoce, la abandona. Para eso empieza por las jugadas que parecen buenas, y no mira más de ocho.

| Nivel | Mira por delante | Cuando quedan pocas |
|---|---|---|
| 2 y 3 | 1 jugada | 2 y 3 |
| 4 y 5 | 2 | 3 y 4 |
| 6 y 7 | 3 | 4 y 5 |
| 8 | 3 | 4 y 5 |

**El final lo juega perfecto**: con diez casillas vacías lo calcula entero, hasta la última ficha. El nivel 8, con once. Es lo único en lo que gana al 6 y al 7.

## Qué es una buena posición

**No hay una tabla con lo que vale cada casilla.** Cuenta cosas (`valora`, 0xAEA2):

- **cuántas jugadas** tiene cada uno;
- **cuántas fichas tiene al descubierto**, a las que se les puede dar la vuelta;
- los bordes y **las esquinas**: las que hay, las que están a tiro y los huecos peligrosos;
- **las fichas seguras**, a las que ya no se puede dar la vuelta.

Las dos primeras las junta con una raíz cuadrada, y para eso lleva su propia rutina.

Lo que sí hay escrito es **por qué casilla empieza a mirar**: las esquinas primero, y las pegadas a ellas al final.

![el orden](../imagenes/orden_de_las_casillas.png)

## Se sabe aperturas

Lleva un **libro**: 58 líneas para cuando empiezas tú, de hasta 18 jugadas, y 40 para cuando empieza él, de hasta 23. Mientras sigas el libro contesta al momento.

![la línea más larga](../imagenes/libro_linea_mas_larga.png)

**Si pides una pista, pierde el libro** para el resto de la partida.

## Cuánto tarda

En una partida por nivel, medido en nuestro emulador:

| Nivel | De media | Lo que más |
|---|---|---|
| 2 | 0,6 s | 2,1 s |
| 4 | 3,5 s | 11,7 s |
| 6 | 12,8 s | 59 s |
| 8 | 12,7 s | 59 s |

La jugada más larga que hemos visto, en el 8: **tres minutos**.
