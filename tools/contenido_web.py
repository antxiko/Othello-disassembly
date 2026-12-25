#!/usr/bin/env python3
"""EL CONTENIDO de la web de este juego: lo unico que es de este juego. Las cifras las comprueba tests/test_web.py."""

NOMBRE = 'Othello'
EDITOR = 'Pony Canyon'
ANIO = 1986
REPOSITORIO = 'https://github.com/antxiko/Othello-disassembly'
SHA1 = '6238f9c5f4c0012b3425be203c23092f6b624fe8'
TAM = 32768
CODIGO = 16447
DATOS = 16321
RUTINAS = 1142
INSTRUCCIONES = 8845
COMENTARIOS = 4541


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {'es': '<em>Othello</em> es un juego de Pony Canyon, de 1985 seg&uacute;n su portada, para MSX. Todos los derechos sobre el '
       'juego siguen siendo de sus titulares. Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la '
       'imagen del original no se distribuye.',
 'en': '<em>Othello</em> is a Pony Canyon (1985 according to its title) game for the MSX. All rights in the game remain with '
       'their holders. This is preservation, study and documentation work, and the image of the original is not distributed.'}

PORTADA = {'es': {'titulo': 'Othello - desensamblado comentado',
        'claim': 'El juego de las fichas que se dan la vuelta, contra el ordenador o entre dos. Aqu&iacute; est&aacute; '
                 '<b>c&oacute;mo piensa</b>, explicado, y <b>una partida ganada en cada nivel</b> que puedes repetir jugada a '
                 'jugada. Y sus secretos: los ocho niveles <b>son cinco</b>, los altos <b>dejan pasar una victoria</b> que los '
                 'bajos ven, y debajo de los textos hay <b>otros, de otra m&aacute;quina</b>.',
        'ficha': ['&copy; <b>Tsukuda Original</b> 1983',
                  '&copy; <b>Pony, Inc.</b> 1985',
                  '<b>32 KB</b>',
                  'Volcado <b>6238f9c5...</b>'],
        'aviso': '<b>Aqu&iacute; no hay capturas de otro emulador.</b> Cada imagen sale de <b>los datos de la ROM</b> o de '
                 '<b>ejecutarla</b> en un emulador nuestro, solo con teclas. Donde hay otra cosa, est&aacute; dicho.'},
 'en': {'titulo': 'Othello - commented disassembly',
        'claim': 'The game of the discs that turn over, against the computer or between two. Here is <b>how it thinks</b>, '
                 'explained, and <b>a game won on each level</b> that you can repeat move by move. And its secrets: the eight '
                 'levels <b>are five</b>, the high ones <b>let a win go by</b> that the low ones see, and under the texts there '
                 'are <b>others, from another machine</b>.',
        'ficha': ['&copy; <b>Tsukuda Original</b> 1983',
                  '&copy; <b>Pony, Inc.</b> 1985',
                  '<b>32 KB</b>',
                  'Dump <b>6238f9c5...</b>'],
        'aviso': "<b>There are no screenshots from another emulator here.</b> Every picture comes from <b>the ROM's own data</b> "
                 'or from <b>running it</b> on an emulator of ours, with keys alone. Where it is something else, it says so.'}}

PAGINAS = [[('THE-GAME.html',
   'EL-JUEGO.html',
   'The game',
   'El juego',
   'the rules, the controls and the final comment',
   'las reglas, los controles y el comentario final'),
  ('HOW-IT-THINKS.html',
   'COMO-PIENSA.html',
   'How it thinks',
   'C&oacute;mo piensa',
   'the search, what it counts and the book of openings',
   'la b&uacute;squeda, lo que cuenta y el libro de aperturas'),
  ('THE-GAMES.html',
   'LAS-PARTIDAS.html',
   'The games',
   'Las partidas',
   'a win on each level, move by move',
   'una victoria en cada nivel, jugada a jugada'),
  ('THE-PICTURES.html',
   'LOS-DIBUJOS.html',
   'The pictures',
   'Los dibujos',
   'the screens, the discs and the letters',
   'las pantallas, las fichas y las letras'),
  ('THE-SOUND.html',
   'EL-SONIDO.html',
   'The sound',
   'El sonido',
   'seven tunes and eight noises',
   'siete m&uacute;sicas y ocho ruidos'),
  ('THE-TEXTS.html',
   'LOS-TEXTOS.html',
   'The texts',
   'Los textos',
   'all 80, the buried ones too',
   'los 80, tambi&eacute;n los enterrados')],
 [('SECRETS-AND-BUGS.html',
   'SECRETOS-Y-FALLOS.html',
   'Secrets and bugs',
   'Secretos y fallos',
   'the levels, the win it misses and the other machine',
   'los niveles, la victoria que no ve y la otra m&aacute;quina')],
 [('UNDER-THE-HOOD.html',
   'POR-DENTRO.html',
   'Under the hood',
   'Por dentro',
   'the figures and the two versions',
   'las cifras y las dos versiones')]]

VIEJAS = {}

LOGOTIPO = 'rotulo_othello.png'
