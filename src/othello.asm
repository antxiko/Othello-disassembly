; ==========================================================================
; Othello - ROM de 32 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; Etiquetas que no caen en ninguna posicion emitida del listado
; (destinos fuera del binario o dentro de una instruccion).
; ----------------------------------------------------------------------
L_4754:	equ 0x04754

; ----------------------------------------------------------------------
; DATOS cabecera: "AB", la direccion de INIT (0x4010) y, en 0x400F, un 5A: la
;   marca con la que el juego se reconoce a si mismo entre las ranuras
;   0x4000..0x4010  (16 bytes)

; ----------------------------------------------------------------------
; ===== CABECERA Y ARRANQUE =====
; ----------------------------------------------------------------------
DATA_cabecera:
	defb 041h,042h	; 4000
	defw 04010h	; 4002  -> arranque
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4004  ...........
	defb 05ah	; 400f

; ======================================================================
; CODIGO 0x4010..0x41cc  (444 bytes)
; ======================================================================


arranque:		; INIT. Busca en que ranura esta el cartucho para encender tambien su segunda mitad (0x8000)
	di			;4010   ; nada de interrupciones mientras se cambian ranuras
	xor a			;4011   ; empieza por la ranura primaria 0
mira_primaria:
	ld e,a			;4012   ; E guarda la ranura que se prueba
	ld hl,0fcc1h		;4013   ; EXPTBL: que ranuras primarias estan ampliadas
	ld c,a			;4016
	ld b,000h		;4017
	add hl,bc			;4019   ; la entrada de esta ranura
	ld a,(hl)			;401a
	cp 080h		;401b   ; 0x80 = ampliada, con cuatro subranuras
	ld a,e			;401d
	jr nz,mira_sin_ampliar		;401e   ; no lo esta: se prueba entera
	set 7,a		;4020   ; bit 7: asi se pide una subranura a la BIOS
mira_subranura:
	push af			;4022   ; la ranura, a salvo: RDSLT la pisa
	ld hl,0400fh		;4023   ; el byte 5A de la cabecera, no el "AB" que tiene cualquier cartucho
	call 0000ch		;4026   ; BIOS RDSLT - Reads the value of an address in another slot
	cp 05ah		;4029   ; es el nuestro?
	jr z,enciende_pagina_2		;402b   ; si: ya se sabe donde esta
	pop af			;402d   ; A, otra vez
	add a,004h		;402e   ; la subranura va en los bits 2 y 3
	bit 4,a		;4030   ; se han probado las cuatro?
	jr z,mira_subranura		;4032
	res 7,a		;4034   ; si: fuera las marcas de subranura
	res 4,a		;4036   ; y el arrastre de la cuenta
	jr primaria_siguiente		;4038   ; a la primaria siguiente
mira_sin_ampliar:
	push af			;403a   ; A, a salvo
	ld hl,0400fh		;403b   ; la misma marca
	call 0000ch		;403e   ; BIOS RDSLT - Reads the value of an address in another slot
	cp 05ah		;4041
	jr z,enciende_pagina_2		;4043   ; encontrado
	pop af			;4045   ; A, otra vez
primaria_siguiente:
	inc a			;4046
	bit 2,a		;4047   ; van cuatro?
	jr z,mira_primaria		;4049
	jr al_titulo		;404b   ; no aparece en ninguna: sigue adelante sin tocar nada
enciende_pagina_2:
	pop af			;404d   ; la ranura donde ha aparecido
	ld hl,08000h		;404e   ; la pagina 0x8000-0xBFFF
	call 00024h		;4051   ; BIOS ENASLT - Switches to specified slot and page definitively | la segunda mitad del cartucho, a la vista
al_titulo:
	jp presentacion		;4054   ; por encima del gancho de la interrupcion

; ----------------------------------------------------------------------
; ===== LA INTERRUPCION, EN DOS PASOS =====
; ----------------------------------------------------------------------
gancho_timi:		; H.TIMI. No hace el trabajo dentro de la interrupcion: cambia la direccion de vuelta guardada en la pila para que se haga justo al salir de la BIOS
	di			;4057   ; sin otra interrupcion por medio
	ld (0ed20h),sp		;4058   ; la pila tal como la deja la BIOS
	ld hl,(0ed20h)		;405c   ; HL = la pila
	ld de,00016h		;405f   ; 22 bytes mas arriba esta la direccion del programa interrumpido
	ld bc,tras_interrupcion		;4062   ; a donde se quiere volver en su lugar
	add hl,de			;4065   ; HL apunta a la direccion de vuelta
	ld a,(hl)			;4066   ; su byte bajo
	ld (0ed22h),a		;4067   ; la vuelta de verdad se guarda en 0xED22
	ld (hl),c			;406a   ; y en la pila queda 0x4072
	inc hl			;406b
	ld a,(hl)			;406c   ; el byte alto
	ld (0ed23h),a		;406d
	ld (hl),b			;4070   ; listo: la BIOS acaba lo suyo y "vuelve" a 0x4072
	ret			;4071
tras_interrupcion:		; Aqui se llega al salir de la BIOS, como si fuera el programa interrumpido
	di			;4072   ; sin interrupciones
	dec sp			;4073   ; hueco en la pila para la direccion de vuelta
	dec sp			;4074
	push hl			;4075   ; HL del programa, debajo
	inc sp			;4076   ; y se sube al hueco
	inc sp			;4077
	ld hl,(0ed22h)		;4078   ; la direccion que se guardo en 0xED22
	ex (sp),hl			;407b   ; el hueco queda relleno: el RET final volvera al programa
	dec sp			;407c   ; otra vez abajo, donde esta HL
	dec sp			;407d
	pop hl			;407e   ; el HL del programa, recuperado
	jp guarda_registros		;407f   ; guarda todos los registros y sigue en 0x4082
trabajo_del_cuadro:		; Lo que toca en cada cuadro: sonido no; relojes, parpadeos y mandos
	ld a,0c9h		;4082   ; el codigo de `ret`
	ld (0fd9ah),a		;4084   ; el gancho, apagado mientras dura el trabajo
	ld a,(0ed14h)		;4087   ; teclas F1-F3 que ha visto el lector de mandos
	bit 7,a		;408a   ; bit 7: F3
	jp nz,presentacion		;408c   ; F3 en cualquier momento: vuelta a la presentacion
	ld a,(0ed24h)		;408f   ; se estaba escribiendo ya en la pantalla?
	or a			;4092   ; es cero?
	jp z,cuadro_normal		;4093   ; no: el trabajo normal
	call cuadro_partida		;4096   ; si: solo la parte de la pantalla
	jp cierra_cuadro		;4099
cuadro_normal:
	dec a			;409c   ; A valia 0: queda FF
	ld (0ed24h),a		;409d   ; marca de ocupado
	jp cuadro_gancho		;40a0
lee_mandos_a_ratos:
	ld hl,0e1e7h		;40a3   ; cuenta de cuadros entre lecturas
	dec (hl)			;40a6
	call z,mira_mandos		;40a7   ; a cero: se leen los mandos
cierra_cuadro:
	di			;40aa   ; sin interrupciones
	ld a,0c3h		;40ab   ; el codigo de `jp`
	ld (0fd9ah),a		;40ad   ; el gancho, encendido otra vez
	xor a			;40b0   ; cero
	ld (0ed24h),a		;40b1   ; ya no hay nadie ocupado
	jp repone_registros		;40b4   ; repone los registros
vuelve_al_programa:
	ei			;40b7   ; interrupciones, otra vez
	ret			;40b8   ; a la direccion que puso 0x407B
calla_y_apunta:
	ld a,0f0h		;40b9
	ld (0e1ebh),a		;40bb   ; nadie vuelve a leer 0xE1EB
	jp calla_psg		;40be   ; el PSG, callado

; ----------------------------------------------------------------------
; ===== PRESENTACION =====
; ----------------------------------------------------------------------
presentacion:		; La pantalla del titulo, con su musica. Aqui vuelve el juego con F3 y al acabar la demostracion
	ld sp,0efc0h		;40c1   ; la pila, debajo de las variables de 0xEFC0
	call calla_psg		;40c4   ; el PSG, callado
	xor a			;40c7   ; cero
	ld (0f3dbh),a		;40c8   ; CLIKSW = 0: las teclas no suenan
	ld a,001h		;40cb
	ld (0fcafh),a		;40cd   ; SCRMOD = 1
	call 0005fh		;40d0   ; BIOS CHGMOD - Switches to given screen mode | SCREEN 1, aunque enseguida se pasa a la 2 a mano
	call 00069h		;40d3   ; BIOS CLRSPR - Initialises all sprites | los sprites, limpios
	call 00041h		;40d6   ; BIOS DISSCR - Inhibits the screen display | pantalla apagada mientras se pinta
	call 000c3h		;40d9   ; BIOS CLS - Clears the screen
	call prepara_vdp_y_cuenta		;40dc   ; registros del VDP para SCREEN 2 y la VRAM a cero
	call borra_ram		;40df   ; RAM a cero desde 0xE000
	xor a			;40e2   ; cero
	ld (0ed14h),a		;40e3   ; ninguna tecla F pendiente
	ld (0ed16h),a		;40e6   ; 0xED16 = 0: valen las teclas 1 y 2
	ld (0ed24h),a		;40e9   ; la interrupcion, libre
	ld hl,00101h		;40ec   ; columna 1, fila 1
	ld (0ed25h),hl		;40ef   ; el cursor de blancas y del jugador, en A-1
	ld (0ed27h),a		;40f2   ; todavia no se ha pintado ninguna casilla
	ld (0ed28h),hl		;40f5   ; el cursor de negras (dos jugadores), en A-1
L_40F8:
	jp limpia_y_sigue		;40f8   ; borra la pantalla y vuelve por 0x40FB
presentacion_2:
	call 00041h		;40fb   ; BIOS DISSCR - Inhibits the screen display
	di			;40fe   ; sin interrupciones
	ld hl,0e1eah		;40ff   ; las variables de la interrupcion y del lector
rellena_ganchos:
	ld (hl),a			;4102   ; A y B llegan de lo que deja DISSCR: se rellena, pero no con un valor elegido
	inc hl			;4103
	djnz rellena_ganchos		;4104   ; B = 0: 256 bytes
	ld a,0c3h		;4106   ; el codigo de `jp`
	ld (0e1fah),a		;4108   ; 0xE1FA: gancho propio, al pulsar algo
	ld (0e1f1h),a		;410b   ; 0xE1F1: gancho propio, en cada cuadro
	ld hl,pulsado_en_titulo		;410e   ; en el titulo, pulsar arranca una partida
	ld (0e1fbh),hl		;4111   ; 0xE1FA = jp 4150
	ld hl,cuadro_del_titulo		;4114   ; en cada cuadro, la rutina de la partida
	ld (0e1f2h),hl		;4117   ; 0xE1F2 = 41A5
	ld a,00ah		;411a   ; diez cuadros hasta la primera lectura de mandos
	call mandos_en_menu		;411c
	call calla_y_apunta		;411f   ; el PSG, callado
	call carga_graficos		;4122   ; dibujos, colores, titulo y tablero, a la VRAM
	ld hl,0570ch		;4125   ; sprites de la ficha que se da la vuelta y del cursor
	ld de,05800h		;4128   ; tabla de patrones de sprite, 0x1800
	ld bc,00100h		;412b   ; 256 bytes: del 0x57 en adelante son el codigo de 0x5784, que nadie ensenia
	call copia_a_vram		;412e
	call 00044h		;4131   ; BIOS ENASCR - Displays the screen | la pantalla, encendida
	di			;4134   ; sin interrupciones
	ld hl,0fd9ah		;4135   ; H.TIMI
	ld de,gancho_timi		;4138   ; su rutina
	ld (hl),0c3h		;413b   ; `jp 4057`
	inc hl			;413d
	ld (hl),e			;413e
	inc hl			;413f
	ld (hl),d			;4140
	ei			;4141   ; interrupciones, otra vez
	ld hl,05184h		;4142   ; la voz de arriba
	ld de,05243h		;4145   ; la voz de abajo
	ld b,080h		;4148   ; 128 pasos
	call toca_dos_voces		;414a   ; la musica del titulo; si se pulsa algo, la interrupcion corta y no vuelve aqui
	jp demostracion		;414d   ; nadie ha pulsado: demostracion
pulsado_en_titulo:		; Gancho 0xE1FA durante la presentacion
	ld de,0e160h		;4150   ; no se usa: 0x5D43 solo mira A y HL
	ld hl,0e1a1h		;4153   ; lo que pulsa el jugador 1
	call es_boton		;4156   ; el boton o una tecla F
	jp z,titulo_un_jugador		;4159   ; jugador 1: una partida contra el ordenador
	jp boton_del_dos		;415c   ; y si no, se mira al jugador 2
resto_dos_jugadores:		; Sin uso: detras de un `jp`
	jp titulo_dos_jugadores		;415f
titulo_un_jugador:
	jp sale_del_titulo		;4162   ; a elegir nivel y color

; ----------------------------------------------------------------------
; ===== DE LOS MANDOS A LAS TECLAS DEL JUEGO =====
; ----------------------------------------------------------------------
mira_mandos:		; Lee mandos y teclado; si hay algo nuevo, lo convierte y llama al gancho 0xE1FA
	call lee_mandos		;4165   ; lectura con antirrebote
	ld hl,(0e1b2h)		;4168   ; lo que habia la vez anterior
	ex de,hl			;416b
	ld hl,(0e1a1h)		;416c   ; H = jugador 2, L = jugador 1
	call nada_pulsado		;416f   ; si no hay nada pulsado, vuelve desde alli
	ld a,e			;4172   ; sigue igual el jugador 1?
	cp l			;4173
	jp nz,hay_novedad		;4174
	ld a,d			;4177   ; y el jugador 2?
	cp h			;4178
	jp z,repetido_o_no		;4179   ; los dos igual que antes
hay_novedad:
	call reparte_mandos		;417c   ; a teclas del juego, o solo los botones si se esta en el titulo
	call 0e1fah		;417f   ; `jp` o `ret`, segun la pantalla
	ret			;4182
a_teclas:		; De bits a codigos: 14 arriba, 15 abajo, 16 izquierda, 17 derecha, 04 tecla F, 05 boton
	ld hl,0e1fdh		;4183   ; 0xE1FD jugador 1, 0xE1FE jugador 2
	ld de,0e1a1h		;4186   ; lo pulsado por el jugador 1
	ld a,(de)			;4189
	or a			;418a   ; es cero?
	jr z,guarda_jugador_1		;418b   ; nada: se guarda el cero
	call bit_a_tecla		;418d   ; a codigo
guarda_jugador_1:
	ld (hl),a			;4190
	call mira_segundo_mando		;4191   ; si el jugador 2 no toca nada, vuelve desde alli
	call bit_a_tecla		;4194   ; su codigo
	ld d,a			;4197
	ld a,(0e160h)		;4198   ; estado de la partida
	bit 1,a		;419b   ; dos jugadores?
	jp nz,guarda_jugador_2		;419d
	ld d,000h		;41a0   ; uno: el segundo mando no cuenta
guarda_jugador_2:
	ld a,d			;41a2
	ld (hl),a			;41a3
	ret			;41a4
cuadro_del_titulo:		; Gancho 0xE1F1 durante la presentacion
	jp cuadro_partida		;41a5   ; la misma rutina que en la partida
espera_tecla:		; Se queda hasta que la interrupcion avise de una tecla. Devuelve A = jugador 1, B = jugador 2
	ld hl,0e1fdh		;41a8   ; tecla del jugador 1
	ld a,0ffh		;41ab   ; FF = nada todavia
	ld (0e1b5h),a		;41ad   ; 0 = hay tecla
espera_tecla_bucle:
	ld a,(0e1b5h)		;41b0   ; lo pone a 0 la rutina 0x59D7
	cp 0ffh		;41b3
	jr z,espera_tecla_bucle		;41b5
L_41B7:
	ld a,(hl)			;41b7   ; tecla del jugador 1
	inc hl			;41b8
	ld b,(hl)			;41b9   ; la del jugador 2
	ret			;41ba
resto_41bb:		; Sin uso: detras de un `ret`
	dec hl			;41bb
	jr L_41B7		;41bc
bit_a_tecla:		; El primer bit encendido de A, a codigo de la tabla 0x41CC
	ld b,006h		;41be   ; seis botones
	ld de,041cch		;41c0
bit_a_tecla_bucle:
	rrca			;41c3   ; al acarreo
	jr c,bit_a_tecla_listo		;41c4   ; este es
	inc de			;41c6
	djnz bit_a_tecla_bucle		;41c7   ; el siguiente
	ret			;41c9
bit_a_tecla_listo:
	ld a,(de)			;41ca
	ret			;41cb

; ----------------------------------------------------------------------
; DATOS codigos_tecla: Codigo de cada bit: arriba 14, abajo 15, izquierda 16,
;   derecha 17, tecla F 04, boton 05
;   0x41cc..0x41d2  (6 bytes)
DATA_codigos_tecla:
	defb 014h,015h,016h,017h,004h,005h	; 41cc

; ======================================================================
; CODIGO 0x41d2..0x4237  (101 bytes)
; ======================================================================


borra_ram:		; RAM a cero desde 0xE000, BC+1 bytes
	ld hl,0e000h		;41d2   ; el tablero del motor
	ld de,0e001h		;41d5
	ld (hl),000h		;41d8   ; el primero, a cero
	ldir		;41da   ; y los demas se copian de el
	ret			;41dc
calla_psg:		; Mezclador B8 (los tres tonos, sin ruido) y los volumenes a cero
	push de			;41dd
	ld a,007h		;41de   ; registro 7
	ld e,0b8h		;41e0   ; tonos si, ruido no
calla_psg_bucle:
	call 00093h		;41e2   ; BIOS WRTPSG - Writes data to PSG-register
	ld e,000h		;41e5   ; a los volumenes: 8, 9 y 10
	inc a			;41e7
	cp 00bh		;41e8   ; 11 = ya estan
	jr nz,calla_psg_bucle		;41ea
	pop de			;41ec
	ret			;41ed
resto_41ee:		; Sin uso: escribia un caracter en B filas seguidas, 64 bytes mas abajo cada vez
	call pon_vram		;41ee   ; a la pantalla
	ld hl,00040h		;41f1
	add hl,de			;41f4
	ex de,hl			;41f5
	djnz resto_41ee		;41f6   ; el siguiente
	ret			;41f8

; ----------------------------------------------------------------------
; ===== ESCRIBIR EN LA VRAM =====
; ----------------------------------------------------------------------
pon_vram:		; Escribe A en la direccion DE de la VRAM. Las direcciones van con el bit 14 puesto (0x78xx por 0x38xx)
	ex de,hl			;41f9   ; la BIOS la quiere en HL
	di			;41fa   ; sin interrupciones
	push hl			;41fb   ; la version anterior no la guardaba
	call 0004dh		;41fc   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM
	di			;41ff   ; la BIOS vuelve con las interrupciones abiertas
	pop hl			;4200
	ex de,hl			;4201
	ret			;4202
limpia_nombres:		; La tabla de nombres, 768 casillas, a cero
	ld de,07800h		;4203   ; 0x3800
	ld bc,00300h		;4206   ; 32 x 24
	jr rellena_ceros		;4209
prepara_vdp:		; Los ocho registros del VDP, y toda la VRAM a cero
	ld d,008h		;420b   ; ocho registros
	ld hl,04237h		;420d   ; valor y registro, de dos en dos
prepara_vdp_bucle:
	ld b,(hl)			;4210   ; el valor
	inc hl			;4211
	ld c,(hl)			;4212   ; el registro
	inc hl			;4213
	call 00047h		;4214   ; BIOS WRTVDP - Writes data in the VDP-register | WRTVDP
	dec d			;4217
	jr nz,prepara_vdp_bucle		;4218
	ld de,04000h		;421a   ; la VRAM entera, desde 0
	ld bc,04000h		;421d   ; 16 KB
rellena_ceros:
	xor a			;4220   ; cero
rellena_ceros_bucle:
	ex de,hl			;4221
	call 0004dh		;4222   ; BIOS WRTVRM - Writes data in VRAM | un cero
	ex de,hl			;4225
	inc de			;4226
	dec c			;4227   ; un `ret`: antes era una espera
	call espera_vdp		;4228
	jr nz,rellena_ceros_bucle		;422b   ; Z sigue siendo el de `dec c`
	djnz rellena_ceros_bucle		;422d   ; el siguiente
	ld b,0e0h		;422f   ; B y C no se usan ya
	ld c,001h		;4231
	call 0004dh		;4233   ; BIOS WRTVRM - Writes data in VRAM | y un cero mas, donde diga HL: al empezar la demostracion, 0x27F0 de la VRAM
	ret			;4236

; ----------------------------------------------------------------------
; DATOS regs_vdp: Valor y registro: 02 R0 y A0 R1 (SCREEN 2, pantalla
;   apagada), 0E R2 (nombres 3800), FF R3 (colores 2000), 03 R4 (dibujos
;   0000), 38 R5 (sprites 1C00), 03 R6 (dibujos de sprite 1800), F1 R7
;   0x4237..0x4247  (16 bytes)
DATA_regs_vdp:
	defb 002h,000h	; 4237
	defb 0a0h,001h	; 4239
	defb 00eh,002h	; 423b
	defb 0ffh,003h	; 423d
	defb 003h,004h	; 423f
	defb 038h,005h	; 4241
	defb 003h,006h	; 4243
	defb 0f1h,007h	; 4245

; ======================================================================
; CODIGO 0x4247..0x4297  (80 bytes)
; ======================================================================


espera_vdp:		; Era una espera entre escrituras; la dejaron en un `ret`
	ret			;4247
resto_espera:		; Sin uso: lo que queda de aquella espera
	ld a,003h		;4248
L_424A:
	dec a			;424a
	jr nz,L_424A		;424b
	pop af			;424d   ; A, otra vez
	ret			;424e
copia_a_vram:		; BC bytes de HL a la direccion DE de la VRAM, uno a uno
	ex de,hl			;424f   ; DE = origen, HL = VRAM
	ld a,(de)			;4250
	call 0004dh		;4251   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM
	di			;4254   ; sin interrupciones
	ex de,hl			;4255
	inc hl			;4256
	inc de			;4257
	dec bc			;4258
	ld a,b			;4259   ; queda alguno?
	or c			;425a
	jr nz,copia_a_vram		;425b
	ret			;425d
resto_425e:		; Sin uso: rellenaba 0x140 colores en los tres tercios de la pantalla
	ld a,040h		;425e
	ld de,06238h		;4260
	ld bc,00140h		;4263
	call resto_426a		;4266
	ret			;4269
resto_426a:		; Sin uso: la llama solo 0x4266
	ld h,003h		;426a
L_426C:
	push bc			;426c
	push de			;426d
L_426E:
	ex de,hl			;426e
	call 0004dh		;426f   ; BIOS WRTVRM - Writes data in VRAM
	di			;4272   ; sin interrupciones
	ex de,hl			;4273
	inc de			;4274
	ld l,a			;4275
	dec bc			;4276
	ld a,b			;4277
	or c			;4278
	ld a,l			;4279
	jr nz,L_426E		;427a
	pop de			;427c
	push hl			;427d
	ld hl,00800h		;427e
	add hl,de			;4281
	ex de,hl			;4282
	pop hl			;4283
	pop bc			;4284
	dec h			;4285
	jr nz,L_426C		;4286
	ret			;4288
repetido_o_no:		; Igual que la vez anterior: solo cuenta si la cruceta de los dos es distinta
	push hl			;4289
	ld a,h			;428a   ; jugador 2, solo direcciones
	and 00fh		;428b
	ld h,a			;428d
	ld a,l			;428e   ; jugador 1, solo direcciones
	and 00fh		;428f
	cp h			;4291
	pop hl			;4292
	ret z			;4293   ; iguales: se ignora
	jp hay_novedad		;4294   ; distintas: a convertir

; ----------------------------------------------------------------------
; DATOS nops: Ocho ceros: hueco que nadie pisa
;   0x4297..0x429f  (8 bytes)
DATA_nops:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4297  ........

; ======================================================================
; CODIGO 0x429f..0x4367  (200 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== DEMOSTRACION: EL ORDENADOR CONTRA SI MISMO =====
; ----------------------------------------------------------------------
demostracion:
	di			;429f   ; sin interrupciones
	ld sp,0f000h		;42a0   ; otra pila, mas arriba que la del titulo
	ld hl,0e000h		;42a3   ; tablero y variables, a cero
	ld de,0e001h		;42a6
	ld bc,0019fh		;42a9   ; 0x1A0 bytes
	ld (hl),000h		;42ac
	ldir		;42ae   ; de golpe
	ld hl,0e200h		;42b0   ; las tablas del motor y la lista de jugadas
	ld de,0e201h		;42b3
	ld bc,005f0h		;42b6   ; 0x5F1 bytes
	ld (hl),000h		;42b9
	ldir		;42bb   ; de golpe
	call limpia_nombres		;42bd   ; tabla de nombres, a cero
	ld hl,055ach		;42c0   ; los pesos con los que se valora una posicion
	ld de,0e080h		;42c3   ; a 0xE080
	ld bc,00011h		;42c6   ; 17 bytes
	ldir		;42c9   ; de golpe
	ld a,0c3h		;42cb   ; el codigo de `jp`
L_42CD:
	ld (0e1f1h),a		;42cd   ; gancho de cada cuadro
	ld (0e1fah),a		;42d0   ; gancho de tecla pulsada
	ld hl,054d1h		;42d3   ; en cada cuadro, 0x54D1
	ld (0e1f2h),hl		;42d6   ; gancho de cada cuadro: destino
	ld hl,05591h		;42d9   ; al pulsar algo, 0x5591: vuelve al titulo
	ld (0e1fbh),hl		;42dc   ; gancho de tecla pulsada: destino
	xor a			;42df   ; cero
	ld (0ed1eh),a		;42e0   ; el reloj, sin bloquear
	ld (0ed1fh),a		;42e3   ; escribiendo el reloj
	call pinta_tablero		;42e6   ; el tablero
	call marcadores_a_cero		;42e9   ; marcadores y fichas a su sitio
	call pinta_centro		;42ec   ; las cuatro fichas del centro
	call pinta_colores		;42ef   ; "WHITE" y "BLACK" en los marcadores
	ld hl,058f2h		;42f2   ; "CPU"
	ld de,079f7h		;42f5   ; en el marcador de abajo
	ld bc,00003h		;42f8   ; 3 letras
	push hl			;42fb
	call copia_a_vram		;42fc
	pop hl			;42ff
	ld de,07957h		;4300   ; y en el de arriba
	ld c,003h		;4303
	call copia_a_vram		;4305
	ld a,031h		;4308   ; "1"
	ld de,0795bh		;430a   ; CPU 1, arriba
	call pon_vram		;430d   ; a la pantalla
	inc a			;4310   ; "2"
	ld de,079fbh		;4311   ; CPU 2, abajo
	call pon_vram		;4314   ; a la pantalla
	ei			;4317   ; interrupciones, otra vez
	ld hl,0e160h		;4318   ; estado de la partida
	set 0,(hl)		;431b   ; bit 0: juegan los dos solos
	set 3,(hl)		;431d   ; bit 3: mueve el de arriba
	ld hl,0ff01h		;431f   ; 01 blancas, FF negras
	ld (0e163h),hl		;4322   ; empiezan blancas, y luego se da la vuelta
	jp partida_sin_borrar		;4325   ; a jugar
demo_otro_turno:
	call cambia_colores		;4328   ; cambian los colores de quien mueve
	call invierte_tablero		;432b   ; y el tablero cambia de signo: el que mueve es siempre +1
	ld hl,0e160h		;432e   ; estado de la partida
	ld a,(hl)			;4331
	xor 008h		;4332   ; cambia de marcador
	ld (hl),a			;4334
	jp turno_del_otro		;4335   ; a pensar
resto_4338:		; Sin uso: pintaba un dibujo de 8 x 2 caracteres desde el 0x47
	ld a,047h		;4338
	ld b,008h		;433a
	ld c,002h		;433c
L_433E:
	push bc			;433e
	push de			;433f
L_4340:
	ex de,hl			;4340
	call 0004dh		;4341   ; BIOS WRTVRM - Writes data in VRAM
	ex de,hl			;4344
	inc de			;4345
	inc a			;4346
	djnz L_4340		;4347   ; el siguiente
	ld hl,00020h		;4349
	pop de			;434c
	add hl,de			;434d
	ex de,hl			;434e
	pop bc			;434f
	dec c			;4350
	jr nz,L_433E		;4351
	ret			;4353
nada:		; Un `ret`: se le llama cuatro veces y no hace nada
	ret			;4354
resto_letras:		; Sin uso: ponia los ocho caracteres B8-BF, las letras A-H, sobre el tablero
	ld a,0b8h		;4355
	ld b,008h		;4357
	ld hl,07884h		;4359
L_435C:
	ex de,hl			;435c
	call pinta_letra		;435d   ; a la pantalla
	ex de,hl			;4360
	inc hl			;4361
	inc hl			;4362
	inc a			;4363
	djnz L_435C		;4364   ; el siguiente
	ret			;4366

; ----------------------------------------------------------------------
; DATOS hueco_4367: Un cero suelto
;   0x4367..0x4368  (1 bytes)
DATA_hueco_4367:
	defb 000h	; 4367

; ======================================================================
; CODIGO 0x4368..0x48bc  (1364 bytes)
; ======================================================================


resto_numeros:		; Sin uso: ponia ocho numeros seguidos en vertical, a la izquierda del tablero
	ld b,008h		;4368
	ld de,00040h		;436a
	ld hl,078c2h		;436d
L_4370:
	ex de,hl			;4370
	call pinta_letra		;4371   ; a la pantalla
	ex de,hl			;4374
	add hl,de			;4375
	inc a			;4376
	djnz L_4370		;4377   ; el siguiente
	ret			;4379
borra_atributos:		; Los dos sprites de la ficha que gira, a cero
	ld hl,0e178h		;437a   ; copia en RAM de los atributos
	ld b,008h		;437d
borra_atributos_bucle:
	ld (hl),000h		;437f
	inc hl			;4381
	djnz borra_atributos_bucle		;4382   ; el siguiente
	ret			;4384
pinta_select:		; "SELECT" en la ventana de mensajes
	ld de,07a77h		;4385   ; primera linea de la ventana
pinta_select_en:
	ld hl,05622h		;4388   ; "SELECT", que esta en 0x5622
	ld c,006h		;438b   ; seis letras
	call pinta_texto		;438d   ; lo escribe
	ret			;4390
pinta_colores:		; "BLACK" en el marcador de arriba y "WHITE" en el de abajo
	ld de,07937h		;4391   ; marcador de arriba
	ld hl,0560eh		;4394   ; "BLACK", y detras "WHITE"
	ld bc,00005h		;4397   ; 5 letras
	call pinta_texto		;439a   ; HL queda al principio de "WHITE"
	ld de,079d7h		;439d   ; marcador de abajo
pinta_white:
	ld c,005h		;43a0   ; 5 letras
	call pinta_texto		;43a2   ; lo escribe
	ret			;43a5
resto_hit:		; Sin uso: escribia siete caracteres desde 0x58DD, "&", "HIT" y una "L"
	ld de,07ad7h		;43a6   ; ventana, cuarta linea
	ld hl,058ddh		;43a9
	ld bc,00007h		;43ac   ; 7 letras
	call pinta_texto		;43af   ; lo escribe
	ret			;43b2

; ----------------------------------------------------------------------
; ===== ELEGIR NIVEL Y COLOR =====
; ----------------------------------------------------------------------
menu_nivel:		; Un jugador: del 1 al 8, con la cruceta y el boton
	di			;43b3   ; sin interrupciones
	ld hl,0e162h		;43b4   ; banderas de la presentacion
	res 0,(hl)		;43b7
	ld a,0ffh		;43b9   ; 0xED16 = FF: las teclas 1 y 2 ya no valen de boton
	ld (0ed16h),a		;43bb   ; 0 = valen las teclas 1 y 2
	ld sp,0f000h		;43be   ; pila nueva
	ld hl,05156h		;43c1   ; melodia de "un jugador"
	ld b,00ch		;43c4   ; doce notas
	call toca_una_voz		;43c6
	nop			;43c9
	call calla_psg		;43ca   ; silencio
	call prepara_menu		;43cd   ; sprites fuera, y pulsar deja de llevar al titulo
	ei			;43d0   ; interrupciones, otra vez
	call pantalla_en_blanco		;43d1   ; la pantalla, en blanco
	call pinta_level_arriba		;43d4   ; "LEVEL", la primera vez
	ld b,008h		;43d7   ; ocho filas
	ld de,078cdh		;43d9   ; fila del nivel 1
menu_nivel_fila:
	push bc			;43dc
	push hl			;43dd
	call pinta_level		;43de   ; otra vez "LEVEL"
	pop hl			;43e1
	pop bc			;43e2
	ld hl,0003bh		;43e3   ; 59: con los 5 que ha avanzado, dos lineas mas abajo
	add hl,de			;43e6
	ex de,hl			;43e7
	djnz menu_nivel_fila		;43e8   ; el siguiente
	ld de,078d3h		;43ea   ; los numeros
	ld a,031h		;43ed   ; "1"
menu_nivel_numero:
	call pinta_letra		;43ef   ; a la pantalla
	ld hl,00040h		;43f2   ; dos lineas mas abajo
	add hl,de			;43f5
	ex de,hl			;43f6   ; el siguiente
	inc a			;43f7
	cp 039h		;43f8   ; pasado el "8"
	jr nz,menu_nivel_numero		;43fa
	ld de,0786ah		;43fc   ; "SELECT", arriba
	call pinta_select_en		;43ff
	ld a,001h		;4402   ; nivel 1 por defecto
	ld (0e174h),a		;4404   ; el nivel, de 1 a 8
	ld a,040h		;4407   ; el puntero, una flecha
	ld de,078cch		;4409   ; al lado del nivel 1
	call pon_y_abre		;440c
menu_nivel_bucle:
	call apunta_pulsado		;440f   ; lo que ya esta pulsado no cuenta
menu_nivel_otra:
	call espera_menu		;4412   ; espera una tecla
	cp 005h		;4415   ; boton
	jr z,menu_color		;4417   ; elegido
	ld hl,0e174h		;4419   ; nivel, de 1 a 8
	cp 014h		;441c   ; arriba?
	jr nz,menu_nivel_abajo		;441e
	ld a,(hl)			;4420
	call fila_del_nivel		;4421   ; donde esta el puntero; A sale valiendo 0
	call pinta_letra		;4424   ; lo borra
	ld a,(hl)			;4427
	dec a			;4428   ; estaba en el 1
	jr z,menu_nivel_al_8		;4429
	dec (hl)			;442b   ; uno menos
	jr menu_nivel_pinta		;442c
menu_nivel_al_8:
	ld (hl),008h		;442e   ; del 1 se pasa al 8
	jr menu_nivel_pinta		;4430
menu_nivel_abajo:
	cp 015h		;4432   ; abajo?
	jr nz,menu_nivel_otra		;4434
	ld a,(hl)			;4436
	call fila_del_nivel		;4437   ; donde esta el puntero
	call pinta_letra		;443a   ; lo borra
	ld a,(hl)			;443d
	cp 008h		;443e   ; el ultimo?
	jr z,menu_nivel_al_1		;4440
	inc (hl)			;4442   ; uno mas
	jr menu_nivel_pinta		;4443
fila_del_nivel:		; DE = casilla del puntero para el nivel A. A vuelve a cero
	push hl			;4445
	ld hl,0788ch		;4446   ; una fila por encima del nivel 1
	ld de,00040h		;4449   ; dos lineas por nivel
fila_del_nivel_bucle:
	add hl,de			;444c
	dec a			;444d
	jr nz,fila_del_nivel_bucle		;444e
	ex de,hl			;4450
	pop hl			;4451
	ret			;4452
menu_nivel_al_1:
	ld (hl),001h		;4453   ; del 8 se pasa al 1
menu_nivel_pinta:
	ld a,(hl)			;4455
	call fila_del_nivel		;4456
	ld a,040h		;4459   ; el puntero
	call pinta_letra		;445b   ; a la pantalla
	call pitido		;445e   ; pitido
	call calla_psg		;4461   ; y corto
	ld a,007h		;4464   ; siete cuadros
	call espera_cuadros		;4466   ; y espera
	jr menu_nivel_otra		;4469
menu_color:		; El tablero ya puesto, y la pregunta de con que color se juega
	call pitido		;446b   ; pitido
	call calla_psg		;446e   ; silencio
	call pinta_tablero		;4471   ; el tablero
	call pinta_colores		;4474   ; los nombres de los colores
	call pinta_select		;4477   ; "SELECT"
	call marcadores_y_centro		;447a   ; marcadores, fichas y las cuatro del centro
	call pinta_player_dos		;447d   ; "PLAYER" en los dos lados; luego se escribe "CPU" donde toque
	ld a,(0e174h)		;4480   ; el nivel
	add a,030h		;4483   ; en letra
	ld de,0789dh		;4485   ; detras de "LEVEL"
	call pinta_letra		;4488   ; a la pantalla
	ld hl,0560eh		;448b   ; "BLACK"
	ld de,07ab8h		;448e   ; segunda linea
	ld bc,00005h		;4491   ; 5 letras
	call pinta_texto		;4494   ; lo escribe
	ld de,07ad8h		;4497   ; "WHITE" debajo
	call pinta_white		;449a
	ld a,040h		;449d   ; el puntero
	ld de,07ab7h		;449f   ; el puntero, en "BLACK"
	call pinta_letra		;44a2   ; a la pantalla
	ld hl,001ffh		;44a5   ; negras por defecto: el jugador empieza
	ld (0e163h),hl		;44a8   ; 0xE163 = quien mueve: FF negras, 01 blancas; 0xE164 = el otro
menu_color_bucle:
	call apunta_pulsado		;44ab
L_44AE:
	call espera_menu		;44ae   ; espera una tecla
	cp 005h		;44b1   ; boton
	jr z,empieza_partida		;44b3
	cp 014h		;44b5   ; arriba
	jp z,elige_negras		;44b7
	cp 015h		;44ba   ; abajo?
	jr nz,L_44AE		;44bc
	call elige_blancas		;44be   ; a "WHITE"
menu_color_pitido:
	call pitido		;44c1   ; el pitido de elegir
	call calla_psg		;44c4   ; silencio
	jr L_44AE		;44c7
empieza_partida:
	call pitido		;44c9   ; pitido
	call calla_psg		;44cc   ; silencio
	call nombres_segun_color		;44cf   ; los nombres, segun el color elegido
L_44D2:
	call mandos_en_partida		;44d2   ; desde ahora las teclas van a 0xE1FD
	nop			;44d5

; ----------------------------------------------------------------------
; ===== EL BUCLE DE LA PARTIDA =====
; ----------------------------------------------------------------------
partida:
	call limpia_ventana		;44d6   ; ventana de mensajes, vacia
partida_sin_borrar:
	call tablero_de_salida		;44d9   ; las cuatro fichas del centro, en el tablero del motor
	ld a,(0e163h)		;44dc   ; de quien es el primer turno
	dec a			;44df
	jp z,abre_el_otro		;44e0   ; el jugador lleva blancas: abre el ordenador (o es la demostracion)
turno:		; Turno del jugador humano, o de la parte de arriba si juegan dos
	ld hl,0e160h		;44e3   ; 0xE160: bit 0 demostracion, 1 dos jugadores, 2 repeticion, 3 mueve el de arriba, 4 en la repeticion mueve el de abajo, 5 cursor puesto, 6 F2 pedida, 7 pista a la vista
	bit 2,(hl)		;44e6
	jp nz,repite_siguiente		;44e8   ; se esta repitiendo una partida
	bit 0,(hl)		;44eb
	jp nz,demo_otro_turno		;44ed   ; demostracion
	bit 1,(hl)		;44f0
	jr nz,turno_humano		;44f2   ; dos jugadores
	res 3,(hl)		;44f4   ; uno: el humano es siempre el marcador de abajo
turno_humano:
	call limpia_ventana		;44f6   ; ventana limpia
	di			;44f9   ; por si acaso: aqui casi todo vuelve con las interrupciones abiertas
	ld ix,0e080h		;44fa   ; las variables del motor
	call jugadas_del_menos		;44fe   ; puede mover el -1, el humano?
	or a			;4501   ; es cero?
	jr nz,pide_jugada		;4502   ; si: a 0x4551
	call puede_alguien		;4504   ; no: puede el otro?
	jp z,fin_partida		;4507   ; ninguno de los dos: se acabo
	ld a,(0e160h)		;450a   ; estado de la partida
	bit 1,a		;450d   ; dos jugadores?
	jr nz,pasa_un_color		;450f
	ld hl,058c5h		;4511   ; "PLAYER"
	ld bc,00006h		;4514   ; 6 letras
	jr pasa_mensaje		;4517
pasa_un_color:
	ld hl,0e165h		;4519   ; su caracter: 1 blanca, 2 negra
	ld (hl),001h		;451c   ; 1 = blancas
	ld a,(0e163h)		;451e   ; color del que mueve: 01 blancas, FF negras
	inc a			;4521   ; 0xE163 = FF?
	jr nz,pasa_nombre_color		;4522
	ld (hl),002h		;4524   ; 2 = negras
pasa_nombre_color:
	call nombre_del_color		;4526   ; "BLACK" o "WHITE"
	ld bc,00005h		;4529   ; 5 letras
pasa_mensaje:
	ld de,07a97h		;452c   ; segunda linea de la ventana
	call pinta_texto		;452f   ; lo escribe
	di			;4532   ; sin interrupciones
	ld hl,0566ch		;4533   ; "PASS !!"
	ld de,07ab7h		;4536   ; tercera linea
	ld c,007h		;4539   ; 7 letras
	call pinta_texto		;453b   ; lo escribe
	call suena_al_pasar		;453e   ; los dos pitidos de pasar
	di			;4541   ; sin interrupciones
pasa_espera:
	call espera_solo_boton		;4542   ; espera a que se pulse algo
	nop			;4545
	nop			;4546
	nop			;4547   ; fuera los bits altos
	and 03fh		;4548
	jp pasa_o_tecla_f		;454a   ; boton: juega el ordenador
resto_454d:		; Sin uso
	nop			;454d
	jp turno_del_otro		;454e
pide_jugada:		; El humano elige casilla con el cursor
	ld a,001h		;4551   ; 1 = ficha blanca
	ld (0e165h),a		;4553   ; su caracter: 1 blanca, 2 negra
	ld hl,0e163h		;4556   ; color del que mueve: 01 blancas, FF negras
	ld b,(hl)			;4559   ; quien mueve es blanco?
	dec b			;455a
	jr z,pide_jugada_2		;455b
	inc a			;455d   ; 2 = ficha negra
	ld (0e165h),a		;455e   ; su caracter: 1 blanca, 2 negra
pide_jugada_2:
	ld a,(0e160h)		;4561   ; estado de la partida
	or 020h		;4564   ; bit 5: hay cursor
	call prepara_turno		;4566   ; el cursor donde lo dejo este jugador, y el reloj a cero si son dos
pide_jugada_mensaje:		; Aqui se vuelve tras una pista o un F2 que no hace nada
	call limpia_ventana		;4569   ; ventana limpia
	di			;456c   ; sin interrupciones
	nop			;456d
	nop			;456e
	nop			;456f
	call pinta_move_now		;4570   ; "BLACK MOVE NOW!" o "WHITE MOVE NOW!"
	di			;4573   ; sin interrupciones
	ld de,07a17h		;4574   ; marcador de abajo
	ld a,(0e160h)		;4577   ; dos jugadores?
	rrca			;457a
	rrca			;457b
	jr nc,pinta_casilla_inicial		;457c   ; no: siempre abajo
	ld a,(0e165h)		;457e   ; blancas van abajo y negras arriba
	dec a			;4581
	jr z,pinta_casilla_inicial		;4582
	ld de,07977h		;4584   ; marcador de arriba
pinta_casilla_inicial:
	ld a,(0ed27h)		;4587   ; 0xED27: a cuantos marcadores se les ha puesto ya "A-1"
	cp 0ffh		;458a   ; FF: a los dos
	jp z,solo_recuadro		;458c
	cp 0f0h		;458f   ; F0: al primero
	jp z,casilla_inicial_completa		;4591
	ld a,(0e160h)		;4594   ; estado de la partida
	bit 1,a		;4597   ; un jugador: con uno basta
	jp z,casilla_inicial_completa		;4599
	ld a,0f0h		;459c
	jp casilla_inicial_pinta		;459e
casilla_inicial_completa:
	ld a,0ffh		;45a1
casilla_inicial_pinta:
	ld (0ed27h),a		;45a3   ; marcadores con casilla escrita
	ld hl,05df4h		;45a6   ; "A-1"
	ld bc,00003h		;45a9   ; 3 letras
	call texto_y_recuadro		;45ac   ; y el recuadro del cursor
	jp pide_jugada_bucle		;45af
solo_recuadro:
	call recuadro		;45b2
pide_jugada_bucle:
	call espera_mando		;45b5   ; espera una tecla
	ld a,(0e174h)		;45b8   ; el nivel
	cp 004h		;45bb   ; del 4 en adelante no hay pista ni marcha atras
	ld a,(0e173h)		;45bd   ; la ultima tecla
	jr nc,mueve_cursor		;45c0
	ld hl,0e160h		;45c2   ; dos jugadores
	bit 1,(hl)		;45c5   ; tampoco
	jr nz,mueve_cursor		;45c7
	cp 004h		;45c9   ; tecla F?
	jp z,tecla_f		;45cb   ; F1 pista, F2 deshacer
mueve_cursor:
	push af			;45ce   ; A, a salvo
	call cruceta		;45cf   ; con las flechas, columna o fila
	call recuadro_si_se_mueve		;45d2   ; el recuadro, en la casilla nueva
	ld a,(0e160h)		;45d5   ; estado de la partida
	bit 1,a		;45d8
	jr z,L_45DD		;45da
	ei			;45dc   ; interrupciones, otra vez
L_45DD:
	ld a,00ah		;45dd   ; diez cuadros: la velocidad del cursor
	call espera_cuadros		;45df   ; y espera
	pop af			;45e2   ; A, otra vez
	and 03fh		;45e3   ; fuera los bits altos
	cp 005h		;45e5   ; boton?
	jr nz,pide_jugada_bucle		;45e7
	call casilla_del_cursor		;45e9   ; A = casilla del tablero, fila x 9 + columna
	or a			;45ec   ; nunca es cero
	jr nz,prueba_jugada		;45ed
	ld a,(0e160h)		;45ef   ; estado de la partida
	rlca			;45f2
	jr nc,jugada_mala		;45f3
	ld a,(0e172h)		;45f5   ; jugaria la pista; no se llega
prueba_jugada:
	cp 00ah		;45f8   ; la primera casilla es la 0A
	jr c,jugada_mala		;45fa
	ld (0e16bh),a		;45fc   ; la jugada
	ld (0e097h),a		;45ff   ; tambien para el motor
	ld ix,0e080h		;4602   ; los pesos y variables del motor
	call pone_menos		;4606   ; la pone y da la vuelta a las que toque; A = cuantas
	or a			;4609   ; es cero?
	jr nz,jugada_buena		;460a   ; al menos una: buena
jugada_mala:		; "TRY AGAIN"
	di			;460c   ; sin interrupciones
	call limpia_ventana		;460d   ; ventana limpia
	di			;4610   ; sin interrupciones
	ld hl,058e4h		;4611   ; "TRY", y detras "AGAIN"
	ld de,07a99h		;4614   ; ventana, segunda linea
	ld bc,00003h		;4617   ; 3 letras
	call pinta_dos_lineas		;461a
	di			;461d   ; sin interrupciones
	ld hl,08028h		;461e   ; un pitido grave
	call nota_corta		;4621   ; suena
	ld a,019h		;4624   ; 25 cuadros
	call espera_cuadros		;4626   ; y espera
	call calla_psg		;4629   ; silencio
	ld a,03ch		;462c   ; otros 60
	call espera_cuadros		;462e   ; y espera
	di			;4631   ; sin interrupciones
	call limpia_ventana		;4632   ; ventana limpia
	di			;4635   ; sin interrupciones
	jp sigue_eligiendo		;4636   ; a elegir otra vez
jugada_buena:
	ld a,(0e160h)		;4639   ; estado de la partida
	push af			;463c   ; A, a salvo
	and 01fh		;463d   ; fuera cursor, F2 y pista
	ld (0e160h),a		;463f   ; estado de la partida
	pop af			;4642   ; A, otra vez
	rlca			;4643   ; habia una pista a la vista?
	jr nc,jugada_buena_2		;4644
	ld a,(0e172h)		;4646   ; su casilla
	call a_columna_fila		;4649   ; columna y fila
	call casilla_en_pantalla_2		;464c   ; direccion en la pantalla
	ld a,003h		;464f   ; casilla vacia: la pista deja de parpadear
	call pinta_letra		;4651   ; a la pantalla
	di			;4654   ; sin interrupciones
jugada_buena_2:
	call esconde_recuadro		;4655   ; esconde el recuadro
	di			;4658   ; sin interrupciones
	call limpia_ventana		;4659   ; ventana limpia
	di			;465c   ; sin interrupciones
	ld a,(0e170h)		;465d   ; el numero de esta jugada
	ld (0e171h),a		;4660   ; hasta aqui devolvera F2
	call nada		;4663   ; un `ret`
	di			;4666   ; sin interrupciones
	call apunta_y_pinta		;4667   ; la apunta, la pinta y da la vuelta a las fichas
	di			;466a   ; sin interrupciones
	ld hl,(0e169h)		;466b   ; donde ha quedado el cursor
	ld a,(0e160h)		;466e   ; blancas y el jugador unico, en 0xED25
	bit 1,a		;4671
	jp z,guarda_cursor		;4673
	bit 3,a		;4676
	jp nz,guarda_cursor		;4678
	ld (0ed28h),hl		;467b   ; negras, si son dos, en 0xED28
	jp turno_del_otro		;467e
guarda_cursor:
	ld (0ed25h),hl		;4681   ; cursor guardado
turno_del_otro:		; El ordenador, o el segundo jugador
	di			;4684   ; sin interrupciones
	ld hl,(0e160h)		;4685   ; L = estado, H = banderas de 0xE161
	bit 2,l		;4688   ; repeticion?
	jr z,turno_del_otro_2		;468a
	bit 6,h		;468c   ; la jugada ya la hizo la otra mitad: siguiente
	jp z,repite_siguiente		;468e
	call jugada_apuntada		;4691   ; donde esta la jugada en la lista
	di			;4694   ; sin interrupciones
	ld a,(hl)			;4695
	ld (0e097h),a		;4696   ; la jugada apuntada
	ld (0e16bh),a		;4699   ; la jugada
	jr color_del_que_piensa		;469c
turno_del_otro_2:
	bit 1,l		;469e
	jp nz,dos_cambio_turno		;46a0   ; dos jugadores: cambia de bando y a pedir
	bit 0,l		;46a3   ; demostracion
	jr nz,color_del_que_piensa		;46a5
	call limpia_ventana		;46a7   ; ventana limpia
	di			;46aa   ; sin interrupciones
	ld hl,0e160h		;46ab   ; estado de la partida
	set 3,(hl)		;46ae   ; bit 3: mueve el de arriba, que es el ordenador
color_del_que_piensa:
	ld a,001h		;46b0   ; 1 = blancas
	ld (0e165h),a		;46b2   ; su caracter: 1 blanca, 2 negra
	ld hl,0e163h		;46b5   ; color del que mueve: 01 blancas, FF negras
	ld b,a			;46b8
	ld a,(hl)			;46b9   ; 0xE163 es el color del contrario
	rlca			;46ba
	ld a,b			;46bb
	jr c,a_pensar		;46bc
	inc a			;46be   ; 2 = negras
	ld (0e165h),a		;46bf   ; su caracter: 1 blanca, 2 negra
a_pensar:
	ld a,(0e160h)		;46c2   ; estado de la partida
	bit 2,a		;46c5
	jp nz,pone_la_jugada		;46c7   ; en la repeticion no se piensa
	rrca			;46ca
	jr nc,fuerza_del_nivel		;46cb   ; demostracion?
	call limpia_ventana		;46cd   ; ventana limpia
	di			;46d0   ; sin interrupciones
	call pinta_move_now		;46d1   ; "BLACK MOVE NOW!"
	di			;46d4   ; sin interrupciones
juega_al_azar:		; Demostracion y nivel 1
	nop			;46d5
	ld a,010h		;46d6   ; 16 cuadros
	call espera_cuadros		;46d8   ; y espera
	di			;46db   ; sin interrupciones
	ld ix,0e080h		;46dc   ; los pesos y variables del motor
	call elige_al_azar		;46e0   ; una jugada legal cualquiera, con cuatro reglas
	ld (0e097h),a		;46e3   ; la jugada del motor
	jr ya_ha_pensado		;46e6
fuerza_del_nivel:		; Del nivel salen tres numeros: cuanto mira y cuando calcula el final
	ld a,(0e174h)		;46e8   ; nivel, de 1 a 8
	rrca			;46eb   ; nivel entre 2
	and 00fh		;46ec
	cp 004h		;46ee   ; solo el nivel 8 da 4
	jr nz,fuerza_normal		;46f0
	dec a			;46f2   ; tambien mira tres jugadas
	ld (0e08ah),a		;46f3   ; 0xE08A = profundidad
	add a,009h		;46f6
	ld (0e083h),a		;46f8   ; 0xE083 = 12: con 11 vacias, final exacto
	jr fuerza_final		;46fb
fuerza_normal:
	ld (0e08ah),a		;46fd   ; 0xE08A = nivel / 2: 1, 1, 2, 2, 3 y 3 para los niveles 2 a 7
	add a,008h		;4700
	ld (0e083h),a		;4702   ; 0xE083 = nivel / 2 + 8
fuerza_final:
	add a,003h		;4705
	ld (0e084h),a		;4707   ; 0xE084, tres mas: con menos vacias busca solo ganar, perder o empatar
	ld a,(0e160h)		;470a   ; estado de la partida
	bit 2,a		;470d
	jp nz,pone_la_jugada		;470f   ; no se llega con la repeticion
	di			;4712   ; sin interrupciones
	call guarda_gancho		;4713   ; el gancho, fuera: pensar no se interrumpe
	ld hl,05673h		;4716   ; "MOMENT"
	ld de,07ab8h		;4719   ; ventana, tercera linea
	ld bc,00006h		;471c   ; 6 letras
	call pinta_texto		;471f   ; lo escribe
	di			;4722   ; sin interrupciones
	ld de,07a97h		;4723   ; "WAIT A", encima
	ld hl,0567ch		;4726   ; "WAIT A"
	ld bc,00006h		;4729   ; 6 letras
	call pinta_texto		;472c   ; lo escribe
	di			;472f   ; sin interrupciones
	ld ix,0e080h		;4730   ; los pesos y variables del motor
	call borra_casilla_escrita		;4734   ; borra la casilla escrita en su marcador
	di			;4737   ; sin interrupciones
	ld a,009h		;4738   ; nueve cuadros
	call espera_cuadros		;473a   ; y espera
	di			;473d   ; sin interrupciones
	call repone_gancho		;473e
	ld a,(0e174h)		;4741   ; el nivel
	dec a			;4744
	jp z,juega_al_azar		;4745   ; el 1 no piensa
piensa:
	di			;4748   ; sin interrupciones
	call piensa_con_presupuesto		;4749   ; a pensar, con el presupuesto de posiciones lleno
	ld (ix+019h),b		;474c   ; B = 0 si la jugada sale del libro
ya_ha_pensado:
	ld a,(0e097h)		;474f   ; la jugada elegida
	ld (0e16bh),a		;4752   ; la jugada
	ld a,(0e16bh)		;4755   ; la jugada
	or a			;4758   ; hay alguna?
	jr nz,pone_la_jugada		;4759
	call puede_alguien		;475b   ; no: puede el otro?
	jr z,fin_desde_pensar		;475e
	ld a,(0e160h)		;4760   ; estado de la partida
	and 003h		;4763   ; demostracion o dos jugadores: se pasa sin decir nada
	jp nz,turno		;4765
	call limpia_ventana		;4768   ; ventana limpia
	di			;476b   ; sin interrupciones
	ld hl,058f2h		;476c   ; "CPU"
	ld bc,00003h		;476f   ; 3 letras
	ld de,07a97h		;4772   ; ventana, segunda linea
	call pinta_texto		;4775   ; lo escribe
	di			;4778   ; sin interrupciones
	ld hl,0566ch		;4779   ; "PASS !!"
	ld de,07ab7h		;477c   ; ventana, tercera linea
	ld bc,00007h		;477f   ; 7 letras
	call pinta_texto		;4782   ; lo escribe
	di			;4785   ; sin interrupciones
	call suena_pasa		;4786   ; los dos pitidos de pasar
	ei			;4789   ; interrupciones, otra vez
	ld a,005h		;478a   ; cinco cuadros
	call espera_cuadros		;478c   ; y espera
	jp turno		;478f
fin_desde_pensar:
	di			;4792   ; sin interrupciones
	call limpia_ventana		;4793   ; ventana limpia
	di			;4796   ; sin interrupciones
	jp fin_partida		;4797
pone_la_jugada:
	di			;479a   ; sin interrupciones
	call guarda_gancho		;479b
	ld ix,0e080h		;479e   ; el tablero del motor
	call pone_mas		;47a2   ; pone la ficha +1 y da la vuelta a las suyas
	call casilla_a_columna_fila		;47a5   ; columna y fila
	ld (0e169h),hl		;47a8   ; el cursor, en la jugada
	call escribe_casilla		;47ab   ; la escribe en su marcador
	di			;47ae   ; sin interrupciones
	call repone_gancho		;47af
	ld a,(0e161h)		;47b2   ; esperas (bits 3 y 4) y repeticion (bit 6)
	and 0dfh		;47b5   ; fuera el bit 5
	ld (0e161h),a		;47b7   ; esperas (bits 3 y 4) y repeticion (bit 6)
	call guarda_gancho		;47ba
	call apunta_y_pinta		;47bd   ; la apunta y la pinta
	di			;47c0   ; sin interrupciones
	call repone_gancho		;47c1
	jp turno		;47c4   ; el humano
recuadro:		; El recuadro del cursor, tres sprites de ancho por tres de alto, sobre la casilla 0xE169
	di			;47c7   ; sin interrupciones
	ld hl,(0e169h)		;47c8   ; L = columna, H = fila
	ld a,l			;47cb
	add a,017h		;47cc   ; en las coordenadas de 0x7109, la A es la 18
	ld (0e1a5h),a		;47ce   ; columna del recuadro
	ld a,h			;47d1
	add a,00bh		;47d2   ; y la fila 1, la 0C
	ld (0e1a4h),a		;47d4   ; fila del recuadro
	call pon_recuadro		;47d7
	di			;47da   ; sin interrupciones
	ret			;47db

; ----------------------------------------------------------------------
; ===== DOS JUGADORES =====
; ----------------------------------------------------------------------
dos_jugadores:
	call calla_y_apaga		;47dc   ; HL = 0xE162
	res 1,(hl)		;47df
	ld sp,0f000h		;47e1   ; pila nueva
	ei			;47e4   ; interrupciones, otra vez
	ld hl,0516ah		;47e5   ; melodia de "dos jugadores"
	ld b,008h		;47e8   ; ocho notas
	call toca_una_voz		;47ea
	call calla_psg		;47ed   ; silencio
	call pantalla_de_dos		;47f0   ; tablero, colores y "PLAYER1", "PLAYER2"
	res 0,(hl)		;47f3   ; no es una demostracion
	set 1,(hl)		;47f5   ; si son dos
	set 3,(hl)		;47f7   ; bit 3: empieza el marcador de arriba
	ld hl,001ffh		;47f9   ; negras primero
	ld (0e163h),hl		;47fc   ; color del que mueve: 01 blancas, FF negras
	call marcadores_a_cero		;47ff   ; marcadores y fichas, a cero
	call pinta_centro		;4802   ; las cuatro del centro
	ld hl,059d2h		;4805   ; "TIME", donde pone "LEVEL"
	ld de,07897h		;4808   ; el reloj va debajo
	ld bc,00005h		;480b   ; 5 letras
	call pinta_texto		;480e   ; lo escribe
	call borra_atributos		;4811
	jp L_44D2		;4814   ; teclas a 0xE1FD y a jugar
dos_cambio_turno:
	call invierte_tablero		;4817   ; el tablero cambia de signo
	call cambia_colores		;481a   ; y los colores
	ld hl,0e160h		;481d   ; estado de la partida
	ld a,(hl)			;4820
	xor 008h		;4821   ; bit 3: el otro marcador
	ld (hl),a			;4823
	jp turno		;4824

; ----------------------------------------------------------------------
; ===== FIN DE LA PARTIDA =====
; ----------------------------------------------------------------------
fin_partida:
	call limpia_y_esconde		;4827   ; ventana limpia y recuadro fuera
	ld hl,05687h		;482a   ; "THE END"
	ld de,07a77h		;482d   ; ventana, primera linea
	ld bc,00007h		;4830   ; 7 letras
	call pinta_texto		;4833   ; lo escribe
	ld a,0bfh		;4836   ; 191 cuadros
	call espera_cuadros		;4838   ; y espera
	call recuento		;483b   ; quita todas las fichas y las vuelve a poner, contandolas
	ld hl,(0e166h)		;483e   ; L y H = fichas de los dos
	ld a,l			;4841
	cp h			;4842
	jr z,fin_empate		;4843   ; empate
	push af			;4845   ; quien tiene mas, para luego
	ld hl,048bch		;4846   ; "WINNER"
	ld de,07ab7h		;4849   ; ventana, tercera linea
	ld bc,00006h		;484c   ; 6 letras
	call pinta_texto		;484f   ; lo escribe
	ld a,(0e160h)		;4852   ; estado de la partida
	and 003h		;4855   ; un jugador: "PLAYER" o "CPU"
	jr z,ganador_un_jugador		;4857
	pop af			;4859   ; A, otra vez
	ld hl,048c2h		;485a   ; "BLACK!"
	jr nc,pinta_ganador		;485d
el_segundo_nombre:
	ld de,00007h		;485f   ; siete letras mas alla: "WHITE!" o "CPU!"
	add hl,de			;4862
pinta_ganador:
	ld bc,00007h		;4863   ; 7 letras
	ld de,07ad7h		;4866   ; ventana, cuarta linea
	call pinta_texto		;4869   ; lo escribe
	jr fin_partida_2		;486c
fin_empate:
	ld hl,056c7h		;486e   ; "DRAW"
	ld de,07ab7h		;4871   ; ventana, tercera linea
	ld bc,00004h		;4874   ; 4 letras
	call pinta_texto		;4877   ; lo escribe
	jr fin_partida_2		;487a
ganador_un_jugador:
	ld a,(0e163h)		;487c   ; color del que mueve: 01 blancas, FF negras
	inc a			;487f   ; el jugador lleva negras?
	ld hl,048d0h		;4880   ; "PLAYER!"
	jr nz,ganador_con_blancas		;4883
	pop af			;4885   ; A, otra vez
	jr nc,pinta_ganador		;4886
	jr el_segundo_nombre		;4888
ganador_con_blancas:
	pop af			;488a   ; A, otra vez
	jr nc,el_segundo_nombre		;488b
	jr pinta_ganador		;488d
fin_partida_2:
	ld a,0bfh		;488f   ; otros 191 cuadros
	call espera_cuadros		;4891   ; y espera
	call limpia_ventana_abajo		;4894   ; borra las tres ultimas lineas
	ld a,(0e160h)		;4897   ; estado de la partida
	bit 0,a		;489a   ; demostracion: al titulo
	jp nz,vuelve_al_titulo		;489c
	bit 1,a		;489f   ; dos jugadores: sin comentario
	jp nz,menu_repetir		;48a1
	call comentario		;48a4   ; el comentario del ordenador, y la fanfarria
	jp menu_repetir		;48a7   ; repetir la partida?
vuelve_al_titulo:
	nop			;48aa
	nop			;48ab
	nop			;48ac
	di			;48ad   ; sin interrupciones
	ld a,0c9h		;48ae   ; el codigo de `ret`
	ld (0fd9ah),a		;48b0   ; el gancho, apagado
	jp presentacion		;48b3
resto_48b6:		; Sin uso: 191 cuadros y a la demostracion
	call resto_191		;48b6
	jp demostracion		;48b9

; ----------------------------------------------------------------------
; DATOS textos_ganador: "WINNER", y de siete en siete: "BLACK!", "WHITE!",
;   "PLAYER!" y "CPU!"
;   0x48bc..0x48de  (34 bytes)
DATA_textos_ganador:
	defb 057h,049h,04eh,04eh,045h,052h	; 48bc
	defb 042h,04ch,041h,043h,04bh,021h,000h	; 48c2
	defb 057h,048h,049h,054h,045h,021h,000h	; 48c9
	defb 050h,04ch,041h,059h,045h,052h,021h	; 48d0
	defb 043h,050h,055h,021h,000h,000h,000h	; 48d7

; ======================================================================
; CODIGO 0x48de..0x4da8  (1226 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== REPETIR LA PARTIDA (PLAY BACK) =====
; ----------------------------------------------------------------------
repite_partida:
	call pregunta_cambiar		;48de   ; "MOVE CHANGE?": empezar ya cambiando la primera jugada?
	jr nc,repite_desde_el_principio		;48e1   ; no
	xor a			;48e3   ; si: partida nueva, con el mismo nivel y el mismo color
	ld (0e171h),a		;48e4   ; nada que deshacer
	call marcadores_a_cero		;48e7
	call centro_y_time		;48ea
	call borra_atributos		;48ed
	xor a			;48f0   ; cero
	ld (0e1c8h),a		;48f1   ; los mandos del segundo jugador, otra vez en marcha
	jp partida		;48f4
repite_desde_el_principio:
	ld hl,(0e163h)		;48f7   ; los colores, para cuando acabe
	push hl			;48fa
	ld hl,(0e160h)		;48fb   ; estado de la partida
	set 2,l		;48fe   ; bit 2: repeticion
	set 4,l		;4900   ; bit 4
	call repite_marcador		;4902   ; bit 3 segun sean uno o dos
	nop			;4905
	ld a,(0e163h)		;4906   ; el jugador llevaba negras?
	inc a			;4909
	jr z,repite_2		;490a
	res 4,l		;490c   ; no: en la repeticion abre el ordenador
	set 3,l		;490e
repite_2:
	ld (0e160h),hl		;4910   ; estado de la partida
	call marcadores_a_cero		;4913   ; tablero de salida
	call centro_y_time		;4916
	ld hl,0ff01h		;4919   ; la repeticion se juega siempre con el +1 en blancas
	ld (0e163h),hl		;491c   ; color del que mueve: 01 blancas, FF negras
	call tablero_de_salida		;491f
	ld hl,00000h		;4922   ; sin libro de aperturas
	ld (0e0b2h),hl		;4925   ; donde va el libro
	jp turno_del_otro		;4928
repite_siguiente:		; Entre jugada y jugada de la repeticion
	ld hl,0e161h		;492b   ; esperas (bits 3 y 4) y repeticion (bit 6)
	res 6,(hl)		;492e   ; bit 6 de 0xE161: ya preguntado
	ld ix,0e080h		;4930   ; los pesos y variables del motor
	call jugadas_del_menos		;4934   ; puede mover el -1?
	or a			;4937   ; es cero?
	jr nz,repite_pregunta		;4938   ; si: es la ocasion de cambiar la jugada
	push af			;493a   ; A, a salvo
	call jugadas_del_mas		;493b   ; y el +1?
	pop bc			;493e
	or b			;493f
	jr nz,repite_otra		;4940   ; puede: se repite su jugada
	jr repite_acaba		;4942   ; ninguno: se acabo la repeticion
repite_pregunta:
	call pregunta_cambiar		;4944   ; "MOVE CHANGE?"
	jr c,repite_acaba		;4947   ; si: se sigue jugando desde aqui
	ld hl,0e161h		;4949   ; esperas (bits 3 y 4) y repeticion (bit 6)
	set 6,(hl)		;494c
	dec hl			;494e
	bit 4,(hl)		;494f   ; bit 4: a quien le toca
	jr nz,repite_otra		;4951
	ld a,(0e170h)		;4953   ; numero de jugada, en BCD
	ld (0e171h),a		;4956   ; F2 volvera a esta jugada
repite_otra:
	call invierte_tablero		;4959   ; el tablero cambia de signo
	call cambia_colores		;495c
	ld a,(0e160h)		;495f   ; estado de la partida
	xor 018h		;4962   ; cambia de marcador y de bando
	ld (0e160h),a		;4964   ; estado de la partida
	jp turno_del_otro		;4967
repite_acaba:		; Sale de la repeticion y la partida continua desde esta posicion
	pop hl			;496a   ; los colores que se guardaron
	ld (0e163h),hl		;496b   ; color del que mueve: 01 blancas, FF negras
	ld hl,00000h		;496e   ; sin libro
	ld (0e0b2h),hl		;4971   ; donde va el libro
	xor a			;4974   ; cero
	ld (0e1c8h),a		;4975   ; 1 = en el menu de repetir
	call repite_vuelve		;4978
	res 2,(hl)		;497b   ; bit 2: ya no se repite
	bit 4,(hl)		;497d   ; a quien le toca
	jp z,turno		;497f
	call invierte_tablero		;4982   ; al otro: el tablero, del reves
	jp turno_del_otro		;4985
jugada_apuntada:		; HL = 0xE600 + numero de jugada. El numero esta en BCD y se descuenta de uno en uno
	ld hl,0e600h		;4988   ; la lista de jugadas
	ld a,(0e170h)		;498b   ; numero de jugada, en BCD
jugada_apuntada_bucle:
	inc l			;498e
	sub 001h		;498f
	daa			;4991   ; en decimal
	or a			;4992   ; es cero?
	jr nz,jugada_apuntada_bucle		;4993
	ret			;4995
apunta_y_pinta:		; Guarda la jugada, pinta la ficha, da la vuelta a las demas y cuenta
	call jugada_apuntada		;4996   ; su sitio en la lista
	ld a,(0e16bh)		;4999   ; la jugada
	ld (hl),a			;499c
	call pone_ficha		;499d   ; pone la ficha, con su golpe
	di			;49a0   ; sin interrupciones
	xor a			;49a1   ; cero
	ld (0e1c7h),a		;49a2   ; el reloj, parado
	call suma_ficha		;49a5   ; una ficha mas para el que mueve
	ei			;49a8   ; interrupciones, otra vez
	ld a,01eh		;49a9   ; treinta cuadros
	call espera_cuadros		;49ab   ; y espera
	di			;49ae   ; sin interrupciones
	ld hl,0e180h		;49af   ; las que se dan la vuelta, una detras de otra
da_vueltas:
	ld a,(hl)			;49b2
	or a			;49b3   ; la lista acaba en cero
	jr z,sube_jugada		;49b4
	call gira_ficha		;49b6   ; la animacion
	di			;49b9   ; sin interrupciones
	call suma_ficha		;49ba   ; una mas para uno
	call resta_ficha		;49bd   ; y una menos para el otro
	inc hl			;49c0
	jp da_vueltas		;49c1
sube_jugada:
	ld hl,0e170h		;49c4   ; numero de jugada, en BCD
	ld a,(hl)			;49c7
	cp 060h		;49c8   ; se queda en 60
	jr z,pinta_numero		;49ca
	add a,001h		;49cc
	daa			;49ce   ; en decimal
	ld (hl),a			;49cf
pinta_numero:
	push af			;49d0   ; A, a salvo
	call pinta_jugada		;49d1   ; el numero, arriba a la derecha
	di			;49d4   ; sin interrupciones
	pop af			;49d5   ; A, otra vez
	ld hl,0e1b0h		;49d6   ; bit 5: hay sprites que mandar
	res 5,(hl)		;49d9   ; la interrupcion deja de mandar los sprites
	ld hl,0e178h		;49db   ; atributos del primer sprite
	ld de,05c00h		;49de   ; los atributos, a cero
	ld bc,00008h		;49e1   ; 8 letras
	call pinta_texto		;49e4   ; lo escribe
	di			;49e7   ; sin interrupciones
	ld a,(0e160h)		;49e8   ; estado de la partida
	and 005h		;49eb   ; demostracion o repeticion?
	ret nz			;49ed
	jp limpia_ventana		;49ee   ; no: ventana de mensajes, limpia
pinta_dos_cifras:
	ld a,l			;49f1
	call pinta_letra		;49f2   ; a la pantalla
	ld a,h			;49f5
	inc de			;49f6
	call pinta_letra		;49f7   ; a la pantalla
	ret			;49fa
marcadores_a_cero:		; "MOVE 1", "LEVEL", un 2 en cada marcador y las 64 casillas vacias
	ld b,000h		;49fb
	ld hl,058b9h		;49fd   ; "MOVE" y un 1
	ld de,078d7h		;4a00   ; linea de la jugada
	ld c,007h		;4a03   ; 7 letras
	call pinta_texto		;4a05   ; lo escribe
	ld de,07897h		;4a08   ; detras viene "LEVEL"
	ld c,005h		;4a0b   ; 5 letras
	call pinta_texto		;4a0d   ; lo escribe
	ld hl,03200h		;4a10   ; "2" con un blanco delante
	ld de,0797ch		;4a13   ; cifra del marcador de arriba
	call pinta_dos_cifras		;4a16
	ld de,07a1ch		;4a19   ; y del de abajo
	call pinta_dos_cifras		;4a1c
	ld hl,00202h		;4a1f   ; dos fichas cada uno
	ld (0e166h),hl		;4a22   ; fichas de negras, en BCD
	inc a			;4a25
	ld (0e170h),a		;4a26   ; jugada 1
	ld de,07977h		;4a29   ; marcador de arriba, la casilla
	ld hl,0560bh		;4a2c   ; tres blancos
	ld c,003h		;4a2f   ; 3 letras
	push hl			;4a31
	call pinta_texto		;4a32   ; lo escribe
	pop hl			;4a35
	ld de,07a17h		;4a36   ; marcador de abajo, la casilla
	ld c,003h		;4a39   ; 3 letras
	call pinta_texto		;4a3b   ; lo escribe
vacia_tablero:
	ld hl,078c4h		;4a3e   ; la casilla A-1 en la pantalla
	ld b,008h		;4a41
	ld d,008h		;4a43
	ld a,003h		;4a45   ; el caracter 3: casilla vacia
vacia_fila:
	push bc			;4a47
	push hl			;4a48
vacia_casilla:
	ex de,hl			;4a49
	call pinta_letra		;4a4a   ; a la pantalla
	ex de,hl			;4a4d   ; dos columnas por casilla
	inc hl			;4a4e
	inc hl			;4a4f
	djnz vacia_casilla		;4a50   ; el siguiente
	ld bc,00040h		;4a52   ; dos lineas por fila
	pop hl			;4a55
	add hl,bc			;4a56
	dec d			;4a57
	pop bc			;4a58
	jr nz,vacia_fila		;4a59
	ret			;4a5b
pinta_centro:		; Las cuatro fichas de salida
	ld a,001h		;4a5c   ; caracter 1: blanca
	ld de,0798ah		;4a5e   ; D-4
	call pinta_letra		;4a61   ; a la pantalla
	ld de,079cch		;4a64   ; E-5
	call pinta_letra		;4a67   ; a la pantalla
	inc a			;4a6a   ; caracter 2: negra
	ld de,0798ch		;4a6b   ; E-4
	call pinta_letra		;4a6e   ; a la pantalla
	ld de,079cah		;4a71   ; D-5
	call pinta_letra		;4a74   ; a la pantalla
	ret			;4a77
tablero_de_salida:		; El tablero del motor, y por que rama del libro de aperturas se empieza
	call vacia_motor		;4a78   ; vacio
	ld hl,00000h		;4a7b   ; sin libro, mientras tanto
	ld (0e0b2h),hl		;4a7e   ; donde va el libro
	ld hl,0bc35h		;4a81   ; el libro de aperturas
	ld a,(0e163h)		;4a84   ; color del que mueve: 01 blancas, FF negras
	inc a			;4a87   ; el jugador lleva negras: abre el, y el ordenador solo sigue el libro
	jr z,tablero_de_salida_2		;4a88
	ld a,r		;4a8a   ; R, el contador de refresco: lo mas parecido a un dado
	and 003h		;4a8c   ; una de las cuatro primeras jugadas
	ld e,a			;4a8e
	add a,a			;4a8f
	add a,e			;4a90   ; tres bytes por jugada
	ld e,a			;4a91
	ld d,000h		;4a92
	add hl,de			;4a94   ; D-3, C-4, F-5 o E-6
tablero_de_salida_2:
	ld (0e0b2h),hl		;4a95   ; donde va el libro
	xor a			;4a98   ; cero
	ld (0e0b4h),a		;4a99   ; el libro, sin girar
	ld a,(0e164h)		;4a9c   ; color del +1
	ld (0e028h),a		;4a9f   ; D-4
	ld (0e032h),a		;4aa2   ; E-5
	ld a,(0e163h)		;4aa5   ; color del que mueve: 01 blancas, FF negras
	ld (0e029h),a		;4aa8   ; E-4
	ld (0e031h),a		;4aab   ; D-5
	ld a,001h		;4aae
	ld (0e170h),a		;4ab0   ; numero de jugada, en BCD
	ret			;4ab3
pinta_jugada:
	ld hl,078dch		;4ab4   ; detras de "MOVE"
pinta_bcd:		; A en BCD, dos cifras; la de las decenas no se pinta si es cero
	push af			;4ab7   ; A, a salvo
	and 0f0h		;4ab8
	jr z,pinta_bcd_unidades		;4aba
	rrca			;4abc   ; las decenas, a la derecha
	rrca			;4abd
	rrca			;4abe
	rrca			;4abf
	add a,030h		;4ac0   ; en letra
pinta_bcd_unidades:
	ex de,hl			;4ac2
	call pinta_letra		;4ac3   ; a la pantalla
	ex de,hl			;4ac6
	inc hl			;4ac7
	pop af			;4ac8   ; A, otra vez
	and 00fh		;4ac9
	add a,030h		;4acb
	ex de,hl			;4acd
	call pinta_letra		;4ace   ; a la pantalla
	ex de,hl			;4ad1
	ret			;4ad2
resto_4ad3:		; Sin uso: metia una cifra en 0xE16F y la escribia
	ld hl,0e16fh		;4ad3   ; 0xE16F: sin otro uso
	rld		;4ad6
	ld a,(hl)			;4ad8
	ld hl,07ab9h		;4ad9
	jr pinta_bcd		;4adc
limpia_ventana:		; Las cuatro lineas de la ventana de mensajes
	ld hl,07a77h		;4ade   ; la primera
	ld b,007h		;4ae1   ; siete de ancho
	ld d,004h		;4ae3   ; cuatro lineas
limpia_ventana_2:
	di			;4ae5   ; sin interrupciones
	ld a,000h		;4ae6
limpia_linea:
	push bc			;4ae8
	push hl			;4ae9
	ex de,hl			;4aea
limpia_caracter:
	ex de,hl			;4aeb
	call 0004dh		;4aec   ; BIOS WRTVRM - Writes data in VRAM
	di			;4aef   ; sin interrupciones
	ex de,hl			;4af0
	inc de			;4af1
	djnz limpia_caracter		;4af2   ; el siguiente
	ex de,hl			;4af4
	ld bc,00020h		;4af5   ; una linea mas abajo
	pop hl			;4af8
	add hl,bc			;4af9
	dec d			;4afa
	pop bc			;4afb
	jr nz,limpia_linea		;4afc
	nop			;4afe
	ret			;4aff
limpia_ventana_abajo:		; Lo mismo, sin la primera
	ld hl,07a97h		;4b00   ; la segunda
	ld b,007h		;4b03
	ld d,003h		;4b05
	jp limpia_ventana_2		;4b07
cambia_colores:		; 0xE163 y 0xE164, uno por otro
	ld hl,(0e163h)		;4b0a   ; color del que mueve: 01 blancas, FF negras
	ld a,h			;4b0d
	ld h,l			;4b0e
	ld l,a			;4b0f
	ld (0e163h),hl		;4b10   ; color del que mueve: 01 blancas, FF negras
	ret			;4b13
puede_alguien:		; Z si no puede mover ninguno de los dos
	ld ix,0e080h		;4b14   ; los pesos y variables del motor
	call jugadas_del_mas		;4b18   ; jugadas del +1
	push af			;4b1b   ; A, a salvo
	call jugadas_del_menos		;4b1c   ; jugadas del -1
	pop bc			;4b1f
	or b			;4b20
	ret			;4b21
espera_mando:
	ld a,0c3h		;4b22
	ld (0fd9ah),a		;4b24   ; el gancho, encendido
	ei			;4b27   ; interrupciones, otra vez
	call espera_tecla		;4b28   ; espera
	call tecla_del_que_mueve		;4b2b   ; se queda con la del jugador al que le toca
	ret			;4b2e
casilla_del_cursor:		; A = fila x 9 + columna: la A-1 es la 0A
	ld a,(0e16ah)		;4b2f   ; fila del cursor
	push af			;4b32   ; la fila
	rlca			;4b33
	rlca			;4b34
	rlca			;4b35
	ld b,a			;4b36
	pop af			;4b37   ; por ocho, y una mas: por nueve
	add a,b			;4b38
	ld hl,0e169h		;4b39   ; columna del cursor
	add a,(hl)			;4b3c   ; mas la columna
	ret			;4b3d

; ----------------------------------------------------------------------
; ===== EL RECUENTO FINAL =====
; ----------------------------------------------------------------------
recuento:		; Vacia el tablero y coloca las fichas en orden: las de uno desde A-1 y las del otro desde H-8
	call recuento_empieza		;4b3e   ; tablero vacio
	ld hl,(0e166h)		;4b41   ; fichas de negras, en BCD
	push hl			;4b44   ; los totales, para reponerlos
	ld bc,078c4h		;4b45   ; A-1 en la pantalla
	ld de,07a92h		;4b48   ; H-8
	ld a,(0e160h)		;4b4b   ; estado de la partida
	rrca			;4b4e   ; demostracion
	jr c,recuento_blancas		;4b4f
	rrca			;4b51
	jr c,recuento_blancas		;4b52   ; dos jugadores
	ld a,(0e163h)		;4b54   ; color del que mueve: 01 blancas, FF negras
	dec a			;4b57
	jr z,recuento_blancas		;4b58   ; el jugador lleva blancas
	ld a,002h		;4b5a   ; sus fichas son negras
	ld (0e165h),a		;4b5c   ; su caracter: 1 blanca, 2 negra
recuento_negras:
	ld hl,0e166h		;4b5f   ; fichas de negras, en BCD
	ld a,(hl)			;4b62   ; quedan de estas?
	or a			;4b63   ; es cero?
	jr nz,recuento_uno		;4b64
	inc hl			;4b66
	ld a,(hl)			;4b67
	or a			;4b68   ; y de las otras?
	jr nz,recuento_otro		;4b69
	jr recuento_fin		;4b6b
recuento_uno:
	sub 001h		;4b6d   ; una menos, en BCD
	daa			;4b6f   ; en decimal
	ld (hl),a			;4b70
	call ficha_desde_abajo		;4b71   ; desde abajo
	inc hl			;4b74
	ld a,(hl)			;4b75   ; al otro le quedan?
	or a			;4b76   ; es cero?
	jr z,recuento_columna		;4b77
recuento_otro:
	sub 001h		;4b79
	daa			;4b7b   ; en decimal
	ld (hl),a			;4b7c
	call ficha_desde_arriba		;4b7d   ; desde arriba
recuento_columna:
	jp recuento_fila		;4b80   ; cada ocho, de fila
recuento_sigue:
	dec (hl)			;4b83
	jr recuento_negras		;4b84
recuento_blancas:		; Lo mismo, con los dos totales al reves
	inc hl			;4b86
	ld a,001h		;4b87
	ld (0e165h),a		;4b89   ; su caracter: 1 blanca, 2 negra
recuento_blancas_bucle:
	ld hl,0e167h		;4b8c   ; fichas de blancas, en BCD
	ld a,(hl)			;4b8f
	or a			;4b90   ; es cero?
	jr nz,recuento_blancas_uno		;4b91
	dec hl			;4b93
	ld a,(hl)			;4b94
	or a			;4b95   ; es cero?
	jr nz,recuento_blancas_otro		;4b96
	jr recuento_fin		;4b98
recuento_blancas_uno:
	sub 001h		;4b9a
	daa			;4b9c   ; en decimal
	ld (hl),a			;4b9d
	call ficha_desde_abajo		;4b9e
	dec hl			;4ba1
	ld a,(hl)			;4ba2
	or a			;4ba3   ; es cero?
	jr z,recuento_blancas_sigue		;4ba4
recuento_blancas_otro:
	sub 001h		;4ba6
	daa			;4ba8   ; en decimal
	ld (hl),a			;4ba9
	call ficha_desde_arriba		;4baa
recuento_blancas_sigue:
	call recuento_fila_2		;4bad   ; cada ocho, de fila
	dec (hl)			;4bb0
	jr recuento_blancas_bucle		;4bb1
recuento_fin:
	pop hl			;4bb3   ; los totales, otra vez
	ld (0e166h),hl		;4bb4   ; fichas de negras, en BCD
	ret			;4bb7
ficha_desde_abajo:		; Una ficha mas, hacia atras desde H-8
	ld a,(0e175h)		;4bb8   ; cuantas faltan en la fila
	or a			;4bbb   ; es cero?
	jr nz,ficha_desde_abajo_2		;4bbc
	push hl			;4bbe
	ld hl,0ffd0h		;4bbf   ; -48: a la fila de encima
	add hl,de			;4bc2
	ex de,hl			;4bc3
	pop hl			;4bc4
ficha_desde_abajo_2:
	ld a,(0e165h)		;4bc5   ; su color
	call pinta_letra		;4bc8   ; a la pantalla
	dec de			;4bcb   ; dos columnas a la izquierda
	dec de			;4bcc
	push hl			;4bcd
	push bc			;4bce
	call tic_agudo		;4bcf   ; el tic agudo
	pop bc			;4bd2
	pop hl			;4bd3
cinco_cuadros:
	ld a,005h		;4bd4
	jp espera_cuadros		;4bd6   ; y espera
ficha_desde_arriba:		; Una ficha mas, hacia delante desde A-1
	ld a,(0e175h)		;4bd9   ; fichas que faltan en la fila
	or a			;4bdc   ; es cero?
	jr nz,ficha_desde_arriba_2		;4bdd
	push hl			;4bdf
	ld hl,00030h		;4be0   ; +48: a la fila de debajo
	add hl,bc			;4be3
	ld c,l			;4be4
	ld b,h			;4be5
	pop hl			;4be6
ficha_desde_arriba_2:
	ld a,(0e165h)		;4be7   ; su caracter: 1 blanca, 2 negra
	xor 003h		;4bea   ; el otro color: 1 por 2
	push de			;4bec
	ld d,b			;4bed
	ld e,c			;4bee
	call pinta_letra		;4bef   ; a la pantalla
	pop de			;4bf2
	inc bc			;4bf3
	inc bc			;4bf4
	push hl			;4bf5
	push bc			;4bf6
	call tic_grave		;4bf7   ; el tic grave
	pop bc			;4bfa
	pop hl			;4bfb
	jr cinco_cuadros		;4bfc
resto_lee_vram:		; Sin uso: leia un byte de la VRAM
	ex (sp),hl			;4bfe
	ex (sp),hl			;4bff
	ex de,hl			;4c00
	call 0004ah		;4c01   ; BIOS RDVRM - Reads the content of VRAM
	ret			;4c04
cruceta:
	di			;4c05   ; sin interrupciones
	jp mueve_el_cursor		;4c06
resto_letra:		; Sin uso: convertia numeros en letras de la tabla de caracteres antigua
	cp 014h		;4c09   ; arriba?
	jr c,L_4C17		;4c0b
	cp 018h		;4c0d
	ret c			;4c0f
	cp 020h		;4c10
	ret nc			;4c12
	sub 017h		;4c13
	jr escribe_casilla		;4c15
L_4C17:
	set 6,a		;4c17
	sub 00bh		;4c19
escribe_casilla:		; La casilla del cursor, en el marcador del que mueve: "D-3"
	push af			;4c1b   ; A, a salvo
	call nada		;4c1c   ; un `ret`
	pop af			;4c1f   ; A, otra vez
	ld de,07a17h		;4c20   ; marcador de abajo
	ld hl,0e160h		;4c23   ; estado de la partida
	bit 3,(hl)		;4c26   ; mueve el de arriba?
	jr z,escribe_casilla_2		;4c28
	ld de,07977h		;4c2a   ; marcador de arriba, la casilla
escribe_casilla_2:
	ld hl,0e169h		;4c2d   ; columna del cursor
	ld a,(hl)			;4c30
	add a,040h		;4c31   ; columna: 1 = "A"
	call pinta_letra		;4c33   ; a la pantalla
	inc de			;4c36   ; se salta el guion
	inc de			;4c37   ; dos columnas
	inc hl			;4c38
	ld a,(hl)			;4c39
	add a,030h		;4c3a   ; fila, en cifra
	call pinta_letra		;4c3c   ; a la pantalla
	ld a,(0e160h)		;4c3f   ; estado de la partida
	bit 5,a		;4c42   ; sin cursor no suena
	ret z			;4c44
tic_grave:
	ld hl,08d11h		;4c45   ; nota 0x8D11: periodo 0x11D
	call nota_corta		;4c48   ; suena
	jp calla_psg		;4c4b   ; silencio
tic_agudo:
	ld hl,08014h		;4c4e   ; nota 0x8014: periodo 0x140
	call nota_corta		;4c51   ; suena
	jp calla_psg		;4c54   ; silencio

; ----------------------------------------------------------------------
; ===== F1: LA PISTA =====
; ----------------------------------------------------------------------
pista:		; HINT: el ordenador piensa por el jugador y la casilla parpadea
	ld hl,0e160h		;4c57   ; estado de la partida
	bit 7,(hl)		;4c5a   ; ya hay una a la vista
	jp nz,sigue_eligiendo		;4c5c
	call guarda_gancho		;4c5f   ; sin interrupcion mientras piensa
	call invierte_tablero		;4c62   ; el tablero del reves: ahora el +1 es el jugador
	call limpia_ventana		;4c65   ; ventana limpia
	ld hl,056a6h		;4c68   ; "HINT!"
	ld de,07a98h		;4c6b   ; ventana, segunda linea
	ld bc,00005h		;4c6e   ; 5 letras
	call pinta_texto		;4c71   ; lo escribe
	di			;4c74   ; sin interrupciones
	ld a,002h		;4c75   ; profundidad 2, sea cual sea el nivel
	ld (0e08ah),a		;4c77   ; profundidad del nivel
	ld hl,00000h		;4c7a   ; sin libro
	ld (0e0b2h),hl		;4c7d   ; donde va el libro
	ld ix,0e080h		;4c80   ; los pesos y variables del motor
	call piensa_la_pista		;4c84   ; piensa. El presupuesto 0xE176 no se rellena: usa lo que sobro de la jugada anterior del ordenador
	ld a,b			;4c87
	ld (ix+019h),a		;4c88
	ld a,(0e097h)		;4c8b   ; la jugada
	ld (0e172h),a		;4c8e   ; la casilla de la pista
	call invierte_tablero		;4c91   ; el tablero, como estaba
	call repone_gancho		;4c94
	call musiquita		;4c97   ; la musiquita
	ld hl,0e160h		;4c9a   ; estado de la partida
	set 7,(hl)		;4c9d   ; bit 7: que parpadee
	call guarda_gancho		;4c9f
	call limpia_pista		;4ca2   ; fuera el mensaje
	call repone_gancho		;4ca5
	jp sigue_eligiendo		;4ca8   ; sigue el turno
musiquita:		; Ocho notas: la pista y la marcha atras
	ld hl,05176h		;4cab
	ld b,008h		;4cae
	call toca_una_voz		;4cb0
	jp calla_psg		;4cb3   ; silencio

; ----------------------------------------------------------------------
; ===== F2: MARCHA ATRAS =====
; ----------------------------------------------------------------------
deshace:		; CANCEL: vuelve a jugar la partida entera, en silencio, hasta antes de la ultima jugada del humano
	di			;4cb6   ; sin interrupciones
	ld a,(0e171h)		;4cb7   ; el numero de aquella jugada
	or a			;4cba   ; es cero?
	jp z,pide_jugada_mensaje		;4cbb   ; cero: no hay nada que deshacer
	ld hl,0e160h		;4cbe   ; estado de la partida
	bit 6,(hl)		;4cc1   ; bit 6: ya se ha deshecho una vez
	jp nz,sigue_eligiendo		;4cc3   ; solo una por turno
	set 6,(hl)		;4cc6
	set 4,(hl)		;4cc8   ; quien era el +1 al empezar
	ld a,(0e163h)		;4cca   ; color del que mueve: 01 blancas, FF negras
	dec a			;4ccd   ; el jugador lleva blancas?
	jr nz,deshace_2		;4cce
	res 4,(hl)		;4cd0
deshace_2:
	call limpia_ventana		;4cd2   ; ventana limpia
	ld hl,04da8h		;4cd5   ; "CANCEL!"
	ld de,07a97h		;4cd8   ; ventana, segunda linea
	ld bc,00007h		;4cdb   ; 7 letras
	call pinta_texto		;4cde   ; lo escribe
	call musiquita		;4ce1   ; la musiquita
	ld hl,001ffh		;4ce4   ; negras primero
	ld (0e163h),hl		;4ce7   ; color del que mueve: 01 blancas, FF negras
	call tablero_de_salida		;4cea   ; el tablero de salida
deshace_bucle:
	ld hl,0e170h		;4ced   ; numero de jugada, en BCD
	ld a,(0e171h)		;4cf0   ; jugada a la que vuelve F2
	cp (hl)			;4cf3   ; se ha llegado?
	jr z,deshace_pinta		;4cf4
	call jugada_apuntada		;4cf6   ; no: la jugada siguiente de la lista
	ld a,(hl)			;4cf9
	ld (0e097h),a		;4cfa   ; la jugada del motor
	ld ix,0e080h		;4cfd   ; los pesos y variables del motor
	call pone_menos		;4d01   ; se pone en el tablero, sin pintar
	ld hl,0e170h		;4d04   ; numero de jugada, en BCD
	ld a,(hl)			;4d07
	add a,001h		;4d08
	daa			;4d0a   ; en decimal
	ld (hl),a			;4d0b
	ld ix,0e080h		;4d0c   ; los pesos y variables del motor
	call jugadas_del_mas		;4d10   ; le toca al otro?
	or a			;4d13   ; no puede: pasa, y sigue el mismo
	jr z,deshace_bucle		;4d14
	call invierte_tablero		;4d16   ; cambia el tablero de signo
	call cambia_colores		;4d19
	jp deshace_bucle		;4d1c
deshace_pinta:		; Todo el tablero, casilla a casilla
	ld hl,078c4h		;4d1f   ; A-1 en la pantalla
	ld de,0e00ah		;4d22   ; A-1 en el motor
	ld bc,00808h		;4d25   ; ocho por ocho
deshace_casilla:
	ld a,(de)			;4d28
	or a			;4d29   ; es cero?
	jr z,deshace_vacia		;4d2a   ; vacia
	ld a,(0e160h)		;4d2c   ; estado de la partida
	and 010h		;4d2f   ; de que color es el +1?
	ld a,(de)			;4d31
	jr nz,deshace_al_reves		;4d32
	dec a			;4d34
	jr z,deshace_negra		;4d35
deshace_blanca:
	ex de,hl			;4d37
	ld a,001h		;4d38   ; caracter 1: blanca
	call pinta_letra		;4d3a   ; a la pantalla
	ex de,hl			;4d3d
	jp deshace_sigue		;4d3e
deshace_vacia:
	ex de,hl			;4d41
	ld a,003h		;4d42   ; caracter 3: vacia
	call pinta_letra		;4d44   ; a la pantalla
	ex de,hl			;4d47
	jr deshace_sigue		;4d48
deshace_al_reves:
	dec a			;4d4a
	jr z,deshace_blanca		;4d4b
deshace_negra:
	ex de,hl			;4d4d
	ld a,002h		;4d4e   ; caracter 2: negra
	call pinta_letra		;4d50   ; a la pantalla
	ex de,hl			;4d53
deshace_sigue:
	inc hl			;4d54
	inc hl			;4d55
	inc de			;4d56
	djnz deshace_casilla		;4d57   ; el siguiente
	inc de			;4d59   ; se salta el borde
	push de			;4d5a
	ld de,00030h		;4d5b   ; a la fila siguiente
	add hl,de			;4d5e
	pop de			;4d5f
	dec c			;4d60
	ld b,008h		;4d61
	jr nz,deshace_casilla		;4d63
	ld hl,001ffh		;4d65   ; primero negras
	ld (0e163h),hl		;4d68   ; color del que mueve: 01 blancas, FF negras
	ld a,(0e160h)		;4d6b   ; el jugador lleva negras?
	bit 4,a		;4d6e
	jr nz,deshace_3		;4d70
	ld hl,0ff01h		;4d72   ; primero blancas
deshace_3:
	ld (0e163h),hl		;4d75   ; color del que mueve: 01 blancas, FF negras
	ld a,(0e160h)		;4d78   ; estado de la partida
	rlca			;4d7b   ; habia una pista?
	jr nc,deshace_fin		;4d7c
	di			;4d7e   ; sin interrupciones
	call apaga_pista		;4d7f   ; la apaga y devuelve su casilla
	ei			;4d82   ; interrupciones, otra vez
	or a			;4d83   ; es cero?
	jr z,deshace_fin		;4d84
	call a_columna_fila		;4d86
	call casilla_en_pantalla_2		;4d89
	ld a,003h		;4d8c
	call pinta_letra		;4d8e   ; casilla vacia
deshace_fin:
	ld hl,00000h		;4d91   ; a partir de aqui, sin libro
	ld (0e0b2h),hl		;4d94   ; donde va el libro
	call cuenta_fichas		;4d97   ; vuelve a contar las fichas
	ld hl,0e160h		;4d9a   ; estado de la partida
	res 7,(hl)		;4d9d   ; sin pista
	ld a,(0e170h)		;4d9f   ; numero de jugada, en BCD
	call pinta_numero		;4da2   ; el numero de jugada
	jp sigue_eligiendo		;4da5

; ----------------------------------------------------------------------
; DATOS texto_cancel: "CANCEL!"
;   0x4da8..0x4daf  (7 bytes)
DATA_texto_cancel:
	defb 043h,041h,04eh,043h,045h,04ch,021h	; 4da8

; ======================================================================
; CODIGO 0x4daf..0x4edc  (301 bytes)
; ======================================================================


cuenta_fichas:		; Cuenta el tablero del motor y pinta los dos totales
	ld hl,00000h		;4daf   ; H y L, en BCD
	ld de,0e00ah		;4db2   ; A-1
	ld b,008h		;4db5
cuenta_fila:
	ld c,008h		;4db7
cuenta_casilla:
	ld a,(de)			;4db9
	dec a			;4dba   ; es un +1?
	jr nz,cuenta_menos		;4dbb
	ld a,(0e163h)		;4dbd   ; su color
cuenta_color:
	dec a			;4dc0
	jr z,cuenta_blanca		;4dc1   ; blancas, en L
	ld a,h			;4dc3
	add a,001h		;4dc4   ; negras, en H
	daa			;4dc6   ; en decimal
	ld h,a			;4dc7
	jr cuenta_sigue		;4dc8
cuenta_blanca:
	ld a,l			;4dca
	add a,001h		;4dcb
	daa			;4dcd   ; en decimal
	ld l,a			;4dce
cuenta_sigue:
	inc de			;4dcf
	dec c			;4dd0
	jr nz,cuenta_casilla		;4dd1
	inc de			;4dd3   ; se salta el borde
	djnz cuenta_fila		;4dd4   ; el siguiente
	ld (0e166h),hl		;4dd6   ; 0xE166 y 0xE167
	ld de,0e166h		;4dd9   ; fichas de negras, en BCD
	ld a,(0e165h)		;4ddc   ; quien mueve
	dec a			;4ddf
	jr nz,cuenta_pinta		;4de0
	inc de			;4de2
cuenta_pinta:
	ld a,(de)			;4de3
	ld hl,07a1ch		;4de4   ; el de abajo
	call pinta_bcd		;4de7
	ld de,0e166h		;4dea   ; fichas de negras, en BCD
	ld a,(0e165h)		;4ded   ; su caracter: 1 blanca, 2 negra
	dec a			;4df0
	jr z,cuenta_pinta_2		;4df1
	inc de			;4df3
cuenta_pinta_2:
	ld a,(de)			;4df4
	ld hl,0797ch		;4df5   ; el de arriba
	jp pinta_bcd		;4df8
cuenta_menos:
	cp 0ffh		;4dfb   ; FF es un -1; 0, vacia
	jr z,cuenta_sigue		;4dfd
	ld a,(0e164h)		;4dff   ; el otro color
	jr cuenta_color		;4e02

; ----------------------------------------------------------------------
; ===== PONER Y DAR LA VUELTA =====
; ----------------------------------------------------------------------
pone_ficha:		; Pinta la ficha nueva y suena el golpe
	ld a,(0ed1fh)		;4e04   ; se esta escribiendo el reloj?
	xor a			;4e07   ; queda siempre en cero: el candado no cierra nada
	jp nz,pone_ficha		;4e08
	di			;4e0b   ; sin interrupciones
	ld a,001h		;4e0c
	ld (0ed1eh),a		;4e0e   ; que el reloj no se cuele
	call casilla_en_pantalla		;4e11   ; su sitio en la pantalla
	ld a,(0e165h)		;4e14   ; su color
	di			;4e17   ; sin interrupciones
	call pinta_letra		;4e18   ; a la pantalla
	di			;4e1b   ; sin interrupciones
	xor a			;4e1c   ; cero
	ld (0ed1eh),a		;4e1d   ; el reloj, libre
	ld hl,08d11h		;4e20   ; el golpe
	call nota_corta		;4e23   ; suena
	call calla_psg		;4e26   ; silencio
	ld a,005h		;4e29   ; cinco cuadros
	call espera_cuadros		;4e2b   ; y espera
	jp calla_psg		;4e2e   ; silencio
borra_casilla_escrita:		; Tres blancos en el marcador del que mueve
	di			;4e31   ; sin interrupciones
	ld hl,0e160h		;4e32   ; estado de la partida
	xor a			;4e35   ; cero
	bit 3,(hl)		;4e36   ; el de arriba?
	ld hl,0560bh		;4e38   ; tres blancos
	ld bc,00003h		;4e3b   ; 3 letras
	jr z,borra_casilla_abajo		;4e3e
	ld de,07977h		;4e40   ; marcador de arriba, la casilla
	call pinta_texto		;4e43   ; lo escribe
	ret			;4e46
borra_casilla_abajo:
	ld de,07a17h		;4e47   ; marcador de abajo, la casilla
	call pinta_texto		;4e4a   ; lo escribe
	ret			;4e4d
gira_ficha:		; La animacion de una ficha que se da la vuelta: siete dibujos, tres cuadros cada uno, y siete notas
	push hl			;4e4e
	ld a,(hl)			;4e4f   ; la casilla
	ld (0e16bh),a		;4e50   ; la jugada
	call a_columna_fila		;4e53
	call casilla_en_pantalla_2		;4e56   ; su sitio en la pantalla
	ld a,003h		;4e59   ; se borra del fondo: la animacion va con sprites
	call pinta_letra		;4e5b   ; a la pantalla
	ld h,d			;4e5e
	ld l,e			;4e5f
	pop hl			;4e60
	push hl			;4e61
	push de			;4e62
	call casilla_a_columna_fila		;4e63
	ld b,h			;4e66   ; B = fila, C = columna
	ld c,l			;4e67
	ld hl,02030h		;4e68   ; Y = 0x30, X = 0x20: la A-1
	ld de,01000h		;4e6b   ; 16 puntos por columna
gira_columna:
	dec c			;4e6e
	jr z,gira_fila		;4e6f
	add hl,de			;4e71
	jp gira_columna		;4e72
gira_fila:
	ld de,00010h		;4e75   ; 16 puntos por fila
gira_fila_bucle:
	dec b			;4e78
	jr z,gira_ficha_2		;4e79
	add hl,de			;4e7b
	jp gira_fila_bucle		;4e7c
gira_ficha_2:
	ld (0e17ch),hl		;4e7f   ; la misma posicion para los dos sprites
	call sprites_en_marcha		;4e82   ; 0xE178, y que la interrupcion los mande
	ld e,004h		;4e85
	ld hl,0e17bh		;4e87   ; el color del primero
	ld a,(0e165h)		;4e8a   ; quien gana la ficha
	dec a			;4e8d
	jr nz,gira_a_negra		;4e8e   ; blanco delante
	ld (hl),00fh		;4e90
	add hl,de			;4e92
	ld (hl),001h		;4e93   ; negro detras
	jr gira_ficha_3		;4e95
gira_a_negra:
	ld (hl),001h		;4e97   ; negro delante
	add hl,de			;4e99
	ld (hl),00fh		;4e9a   ; blanco detras
gira_ficha_3:
	ld a,007h		;4e9c   ; del dibujo 7 al 1
	ld b,007h		;4e9e   ; siete pasos
	ld hl,04edch		;4ea0   ; sus notas
gira_paso:
	push af			;4ea3   ; A, a salvo
	ld (0e17ah),a		;4ea4   ; el canto de un color
	add a,007h		;4ea7   ; y el del otro, siete dibujos mas alla
	ld (0e17eh),a		;4ea9   ; dibujo del segundo sprite
	ld a,001h		;4eac   ; registro 1: parte alta del periodo
	ld e,(hl)			;4eae
	call 00093h		;4eaf   ; BIOS WRTPSG - Writes data to PSG-register
	inc hl			;4eb2
	ld a,000h		;4eb3   ; registro 0: la baja
	ld e,(hl)			;4eb5
	call 00093h		;4eb6   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,008h		;4eb9   ; volumen 14
	ld e,00eh		;4ebb
	call 00093h		;4ebd   ; BIOS WRTPSG - Writes data to PSG-register
	inc hl			;4ec0
	ld a,003h		;4ec1   ; tres cuadros por dibujo
	call espera_cuadros		;4ec3   ; y espera
	pop af			;4ec6   ; A, otra vez
	dec a			;4ec7
	djnz gira_paso		;4ec8   ; el siguiente
	call calla_psg		;4eca   ; silencio
	call borra_atributos		;4ecd   ; sprites, fuera
	pop hl			;4ed0
	di			;4ed1   ; sin interrupciones
	ld a,(0e165h)		;4ed2   ; y la ficha, ya de su color, en el fondo
	ex de,hl			;4ed5
	call pinta_letra		;4ed6   ; a la pantalla
	ex de,hl			;4ed9
	pop hl			;4eda
	ret			;4edb

; ----------------------------------------------------------------------
; DATOS notas_giro: Los siete periodos del giro: 153, 17D, 1AB, 17D, 140, 11D
;   y 0D6
;   0x4edc..0x4eea  (14 bytes)
DATA_notas_giro:
	defb 001h,053h	; 4edc
	defb 001h,07dh	; 4ede
	defb 001h,0abh	; 4ee0
	defb 001h,07dh	; 4ee2
	defb 001h,040h	; 4ee4
	defb 001h,01dh	; 4ee6
	defb 000h,0d6h	; 4ee8

; ======================================================================
; CODIGO 0x4eea..0x4f9e  (180 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL COMENTARIO DEL ORDENADOR =====
; ----------------------------------------------------------------------
comentario:		; Que porcentaje de fichas ha sacado el jugador, y que se le dice: POOR, FAIR, DRAW, GOOD o VERY GOOD
	ld hl,0e166h		;4eea   ; blancas
	ld a,(0e163h)		;4eed   ; el jugador lleva negras?
	dec a			;4ef0
	jr nz,comentario_2		;4ef1
	ld hl,0e167h		;4ef3   ; 0xE167: las suyas
comentario_2:
	ld a,(0e170h)		;4ef6   ; numero de jugada, en BCD
	add a,003h		;4ef9   ; jugada + 3: 63 en una partida completa, porque el numero no pasa de 60
	ld c,a			;4efb   ; B cuenta; E, el resto
	xor a			;4efc   ; cero
	ld b,a			;4efd
	ld e,a			;4efe
	ld d,(hl)			;4eff   ; D = las fichas del jugador, en BCD
divide:		; B = fichas x 100 / C, a base de restas en BCD
	ld a,e			;4f00
	cp c			;4f01   ; cabe otra vez?
	jr nc,divide_resta		;4f02
	ld a,d			;4f04
	or a			;4f05   ; no quedan fichas
	jr z,elige_comentario		;4f06
	sub 001h		;4f08   ; una ficha menos: presta cien
	daa			;4f0a   ; en decimal
	ld d,a			;4f0b
	ld a,e			;4f0c
divide_resta:
	inc b			;4f0d
	sub c			;4f0e
	daa			;4f0f   ; en decimal
	ld e,a			;4f10
	jr divide		;4f11
elige_comentario:
	ld a,b			;4f13
	cp 032h		;4f14   ; 50 por ciento
	jr nz,no_empate		;4f16
	ld hl,056c7h		;4f18   ; "DRAW!"
	ld a,002h		;4f1b
	push af			;4f1d   ; A, a salvo
	jr pinta_comentario		;4f1e
no_empate:
	cp 021h		;4f20   ; menos de 33
	jr nc,no_pobre		;4f22
	ld hl,056d5h		;4f24   ; "POOR!"
	ld a,001h		;4f27
	push af			;4f29   ; A, a salvo
	jr pinta_comentario		;4f2a
no_pobre:
	cp 03ah		;4f2c   ; menos de 58
	jr nc,bueno		;4f2e
	ld hl,056ceh		;4f30   ; "FAIR!"
	ld a,002h		;4f33
	push af			;4f35   ; A, a salvo
	jr pinta_comentario		;4f36
bueno:
	ld a,(0e174h)		;4f38   ; el nivel
	cp 005h		;4f3b   ; del 5 en adelante se pide menos
	ld a,b			;4f3d
	jr nc,nivel_alto		;4f3e
	cp 057h		;4f40   ; niveles 1 a 4: desde el 87 por ciento
bueno_o_muy_bueno:
	jr nc,muy_bueno		;4f42
solo_bueno:
	ld hl,056c0h		;4f44   ; "GOOD!"
	ld a,003h		;4f47
	push af			;4f49   ; A, a salvo
	jr pinta_comentario		;4f4a
nivel_alto:
	cp 04ch		;4f4c   ; niveles 5 a 8: desde el 76 por ciento
	jr bueno_o_muy_bueno		;4f4e
muy_bueno:
	ld hl,058f8h		;4f50   ; "VERY", y debajo "GOOD!"
	ld de,07a97h		;4f53   ; ventana, segunda linea
	ld bc,00004h		;4f56   ; 4 letras
	call pinta_texto		;4f59   ; lo escribe
	ld a,004h		;4f5c
	jp solo_bueno		;4f5e
pinta_comentario:
	ld de,07ab8h		;4f61   ; ventana, tercera linea
	ld bc,00005h		;4f64   ; 5 letras
	call pinta_texto		;4f67   ; lo escribe
	ld hl,0e167h		;4f6a   ; fichas de blancas, en BCD
	ld de,0e166h		;4f6d   ; fichas de negras, en BCD
	ld a,(0e163h)		;4f70   ; el jugador lleva negras?
	dec a			;4f73
	jr nz,fanfarria		;4f74
	ex de,hl			;4f76
fanfarria:
	ld a,(de)			;4f77
	ld de,050d2h		;4f78   ; la segunda voz
	ld b,040h		;4f7b
	sub (hl)			;4f7d   ; gana el jugador, o empatan?
	jr nc,fanfarria_victoria		;4f7e
	ld de,0513eh		;4f80   ; pierde: una sola voz, 16 notas
	ld b,010h		;4f83
	ex de,hl			;4f85
	call toca_una_voz		;4f86
fanfarria_fin:
	call calla_psg		;4f89   ; silencio
	ld a,0ffh		;4f8c   ; 255 cuadros
	call espera_cuadros		;4f8e   ; y espera
	call limpia_ventana		;4f91   ; ventana limpia
	pop af			;4f94   ; el resultado, de 1 a 4: ya nadie lo usa
	ret			;4f95
fanfarria_victoria:
	ld hl,05079h		;4f96   ; la primera voz, 64 pasos
	call toca_dos_voces		;4f99
	jr fanfarria_fin		;4f9c

; ----------------------------------------------------------------------
; DATOS tabla_kyu: Nadie la lee. Diez filas de cuatro numeros en las letras
;   antiguas: 19 = 9, 11 = 1 y 31-34, que no son cifras de aquella tabla.
;   Encaja con "YOUR SKILL RANKS _ KYU" (0x56F2) y con el 1 a 4 que se guarda
;   en la pila en 0x4F1D: un rango por nivel y resultado, que ya no se pinta
;   0x4f9e..0x4fc6  (40 bytes)
DATA_tabla_kyu:
	defb 019h,017h,015h,014h	; 4f9e
	defb 018h,016h,015h,013h	; 4fa2
	defb 017h,016h,014h,013h	; 4fa6
	defb 017h,016h,014h,012h	; 4faa
	defb 017h,015h,014h,012h	; 4fae
	defb 016h,015h,012h,031h	; 4fb2
	defb 016h,014h,011h,031h	; 4fb6
	defb 015h,014h,031h,032h	; 4fba
	defb 014h,013h,032h,033h	; 4fbe
	defb 014h,012h,033h,034h	; 4fc2

; ======================================================================
; CODIGO 0x4fc6..0x5079  (179 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== MUSICA =====
; ----------------------------------------------------------------------
toca_una_voz:		; B notas desde HL. No usa la interrupcion: mientras suena, el programa no hace otra cosa
	ld de,05313h		;4fc6   ; los volumenes de una nota: baja poco a poco
toca_nota:
	ld c,003h		;4fc9   ; al menos tres pasos por nota
	ld a,(hl)			;4fcb   ; cero: silencio, o se alarga la anterior
	or a			;4fcc   ; es cero?
	jr z,toca_nota_2		;4fcd
	call pon_tono		;4fcf   ; el tono
	ld de,05313h		;4fd2   ; y el volumen, desde arriba
toca_nota_2:
	inc hl			;4fd5
toca_paso:
	ld a,(de)			;4fd6
	cpl			;4fd7   ; se guarda como atenuacion, a la manera del SN76489: se le da la vuelta
	and 00fh		;4fd8
	push de			;4fda
	ld e,a			;4fdb
	ld a,008h		;4fdc   ; volumen del canal A
	call 00093h		;4fde   ; BIOS WRTPSG - Writes data to PSG-register
	pop de			;4fe1
	inc de			;4fe2
	call espera_nota		;4fe3   ; espera fija, sin mirar el reloj de la pantalla
	dec c			;4fe6
	jr nz,toca_paso		;4fe7
	djnz toca_nota		;4fe9   ; el siguiente
	ret			;4feb
toca_dos_voces:		; B pasos: HL la primera voz, DE la segunda
	ld ix,05313h		;4fec   ; volumenes de la primera
	ld iy,0532bh		;4ff0   ; y de la segunda
toca_dos_notas:
	ld c,003h		;4ff4
	ld a,(hl)			;4ff6
	or a			;4ff7   ; es cero?
	jr z,segunda_voz		;4ff8
	call pon_tono		;4ffa   ; su tono
	ld ix,05313h		;4ffd   ; y vuelta a empezar el volumen
segunda_voz:
	inc hl			;5001
	ld a,(de)			;5002
	or a			;5003   ; es cero?
	jr z,segunda_voz_2		;5004
	ex de,hl			;5006
	call pon_tono		;5007
	ex de,hl			;500a
	ld iy,0532bh		;500b
segunda_voz_2:
	inc de			;500f
dos_volumenes:
	ld a,(iy+000h)		;5010   ; el volumen de la segunda
	call pon_volumen		;5013
	ld a,(ix+000h)		;5016   ; el de la primera
	call pon_volumen		;5019
	inc ix		;501c
	inc iy		;501e
	call espera_dos_voces		;5020   ; una espera algo mas larga
	dec c			;5023
	jr nz,dos_volumenes		;5024
	djnz toca_dos_notas		;5026   ; el siguiente
	ret			;5028
pon_tono:		; Dos bytes en el formato del SN76489, el chip de sonido para el que se escribio: 1cc0llll y el resto del periodo
	push bc			;5029
	push de			;502a
	ld a,(hl)			;502b
	and 060h		;502c   ; el canal, en los bits 5 y 6
	rlc a		;502e   ; a la derecha: dos por canal, que es su registro del PSG
	rlc a		;5030
	rlc a		;5032
	rlc a		;5034
	ld b,a			;5036
	ld a,(hl)			;5037
	and 00fh		;5038   ; los cuatro bits bajos del periodo
	ld c,a			;503a
	inc hl			;503b
	ld a,(hl)			;503c
	and 00fh		;503d   ; cuatro mas, en el segundo byte
	sla a		;503f
	sla a		;5041
	sla a		;5043
	sla a		;5045
	or c			;5047   ; el byte bajo
	ld e,a			;5048
	ld a,b			;5049
	call 00093h		;504a   ; BIOS WRTPSG - Writes data to PSG-register | registro 0, 2 o 4
	ld a,(hl)			;504d
	and 0f0h		;504e   ; y lo que queda, la parte alta
	srl a		;5050
	srl a		;5052
	srl a		;5054
	srl a		;5056
	ld e,a			;5058
	ld a,b			;5059
	inc a			;505a
	call 00093h		;505b   ; BIOS WRTPSG - Writes data to PSG-register | registro 1, 3 o 5
	pop de			;505e
	pop bc			;505f
	ret			;5060
pon_volumen:		; Un byte 1cc1vvvv: canal y atenuacion
	push bc			;5061
	push de			;5062
	ld b,a			;5063
	cpl			;5064   ; atenuacion por volumen
	and 00fh		;5065
	ld e,a			;5067
	ld a,b			;5068
	and 060h		;5069   ; el canal
	rlc a		;506b
	rlc a		;506d
	rlc a		;506f
	add a,008h		;5071   ; registro 8, 9 o 10
	call 00093h		;5073   ; BIOS WRTPSG - Writes data to PSG-register
	pop de			;5076
	pop bc			;5077
	ret			;5078

; ----------------------------------------------------------------------
; DATOS fanfarria_voz1: La fanfarria de ganar, primera voz: 64 pasos. Un 00 es
;   un paso sin nota nueva
;   0x5079..0x50d2  (89 bytes)
DATA_fanfarria_voz1:
	defb 08dh,011h,000h,000h,000h,083h,015h,000h,000h,080h,014h,08dh,011h,000h,000h,000h	; 5079  ................
	defb 08bh,01ah,000h,000h,000h,08dh,017h,083h,015h,080h,014h,08dh,011h,080h,014h,000h	; 5089  ................
	defb 083h,015h,000h,08dh,017h,000h,000h,000h,000h,000h,000h,000h,083h,015h,080h,014h	; 5099  ................
	defb 08dh,011h,08eh,00fh,08dh,011h,000h,08dh,011h,000h,086h,00dh,000h,000h,000h,08dh	; 50a9  ................
	defb 011h,000h,000h,000h,080h,014h,000h,083h,015h,000h,08dh,017h,000h,000h,08bh,01ah	; 50b9  ................
	defb 08bh,01ah,000h,000h,000h,000h,000h,000h,000h	; 50c9  .........

; ----------------------------------------------------------------------
; DATOS fanfarria_voz2: La segunda voz
;   0x50d2..0x513e  (108 bytes)
DATA_fanfarria_voz2:
	defb 0a3h,015h,000h,000h,000h,0abh,01ah,000h,000h,0adh,017h,0adh,011h,0a0h,014h,0a3h	; 50d2  ................
	defb 015h,0adh,017h,0abh,01ah,0adh,017h,0a3h,015h,0a0h,014h,0adh,011h,0adh,011h,0adh	; 50e2  ................
	defb 011h,0adh,011h,0adh,017h,000h,0abh,01ah,000h,0adh,017h,0abh,01ah,0adh,017h,0a3h	; 50f2  ................
	defb 015h,0adh,017h,0abh,01ah,0a4h,01ch,0ach,01fh,0abh,01ah,0adh,017h,0a3h,015h,0a0h	; 5102  ................
	defb 014h,0adh,017h,000h,0adh,017h,000h,0a6h,00dh,0a2h,00eh,0aeh,00fh,0adh,011h,0adh	; 5112  ................
	defb 011h,0aeh,00fh,0a2h,00eh,0a6h,00dh,0aeh,00fh,000h,0adh,011h,000h,0a0h,014h,000h	; 5122  ................
	defb 000h,0a3h,015h,0a3h,015h,000h,000h,000h,000h,000h,000h,000h	; 5132  ............

; ----------------------------------------------------------------------
; DATOS musica_derrota: Perder: 16 pasos
;   0x513e..0x5156  (24 bytes)
DATA_musica_derrota:
	defb 086h,00dh,000h,000h,000h,08eh,00fh,08dh,011h,080h,014h,083h,015h,08dh,017h,08bh	; 513e  ................
	defb 01ah,000h,000h,000h,000h,000h,086h,00dh	; 514e  ........

; ----------------------------------------------------------------------
; DATOS musica_un_jugador: Al entrar en "1 PLAY": 12 pasos
;   0x5156..0x516a  (20 bytes)
DATA_musica_un_jugador:
	defb 08bh,01ah,080h,014h,083h,015h,08dh,017h,08dh,011h,083h,015h,08ch,01fh,086h,00dh	; 5156  ................
	defb 000h,000h,000h,000h	; 5166

; ----------------------------------------------------------------------
; DATOS musica_dos_jugadores: Al entrar en "2 PLAY": 8 pasos
;   0x516a..0x5176  (12 bytes)
DATA_musica_dos_jugadores:
	defb 08bh,01ah,083h,015h,08dh,011h,086h,00dh,000h,000h,000h,000h	; 516a  ............

; ----------------------------------------------------------------------
; DATOS musica_pista: F1 y F2: 8 pasos, cuatro notas y cuatro blancos
;   0x5176..0x517e  (8 bytes)
DATA_musica_pista:
	defb 08eh,00bh,082h,00eh,08eh,00bh,082h,00eh	; 5176  ........

; ----------------------------------------------------------------------
; DATOS musica_reloj: El aviso del reloj: cuatro pasos; el ultimo 00 lo lee ya
;   del titulo
;   0x517e..0x5184  (6 bytes)
DATA_musica_reloj:
	defb 08eh,00bh,082h,00eh,000h,000h	; 517e

; ----------------------------------------------------------------------
; DATOS titulo_voz1: La musica del titulo, primera voz: 128 pasos
;   0x5184..0x5243  (191 bytes)
DATA_titulo_voz1:
	defb 08eh,012h,000h,08eh,012h,000h,08dh,011h,000h,08eh,00fh,000h,08eh,00fh,000h,08dh	; 5184  ................
	defb 011h,000h,08eh,012h,000h,083h,015h,000h,08dh,017h,000h,08dh,017h,000h,083h,015h	; 5194  ................
	defb 000h,08eh,012h,000h,08eh,012h,000h,000h,083h,015h,083h,015h,000h,000h,000h,08eh	; 51a4  ................
	defb 012h,000h,08eh,012h,000h,08dh,011h,000h,08eh,00fh,000h,08eh,00fh,000h,08dh,011h	; 51b4  ................
	defb 000h,08eh,012h,000h,083h,015h,000h,08dh,017h,000h,08dh,017h,000h,083h,015h,000h	; 51c4  ................
	defb 08eh,012h,000h,083h,015h,000h,000h,08dh,017h,08dh,017h,000h,000h,000h,083h,015h	; 51d4  ................
	defb 000h,083h,015h,000h,08eh,012h,000h,08dh,017h,000h,083h,015h,000h,08eh,012h,08dh	; 51e4  ................
	defb 011h,08eh,012h,000h,08dh,017h,000h,083h,015h,000h,08eh,012h,08dh,011h,08eh,012h	; 51f4  ................
	defb 000h,083h,015h,000h,08dh,017h,000h,083h,015h,000h,08ch,01fh,000h,08eh,012h,000h	; 5204  ................
	defb 000h,000h,08eh,012h,000h,08dh,011h,000h,08eh,00fh,000h,08eh,00fh,000h,08dh,011h	; 5214  ................
	defb 000h,08eh,012h,000h,08dh,011h,083h,015h,08dh,017h,000h,08dh,017h,000h,083h,015h	; 5224  ................
	defb 000h,08eh,012h,000h,083h,015h,000h,000h,08dh,017h,08dh,017h,000h,000h,000h	; 5234  ...............

; ----------------------------------------------------------------------
; DATOS titulo_voz2: La segunda voz
;   0x5243..0x5313  (208 bytes)
DATA_titulo_voz2:
	defb 0aah,02fh,000h,0aah,02fh,000h,0aah,02fh,000h,0a6h,032h,0a9h,038h,0a8h,03fh,0a9h	; 5243  ./../../..2.8.?.
	defb 038h,0a6h,032h,0aah,02fh,0a6h,02ah,0ach,025h,0aah,023h,0a6h,02ah,0ach,01fh,000h	; 5253  8.2./.*.%.#.*...
	defb 0ach,01fh,000h,0ach,01fh,000h,0ach,01fh,000h,0ach,01fh,000h,000h,0a8h,03fh,0a8h	; 5263  ..............?.
	defb 03fh,000h,0a9h,038h,0a6h,032h,0aah,02fh,000h,0aah,02fh,000h,0aah,02fh,000h,0a6h	; 5273  ?..8.2./../../..
	defb 032h,0a9h,038h,0a8h,03fh,0a9h,038h,0a6h,032h,0aah,02fh,0a6h,02ah,0ach,025h,0aah	; 5283  2.8.?.8.2./.*.%.
	defb 023h,0a6h,02ah,0ach,01fh,000h,0ach,01fh,000h,0ach,01fh,000h,0ach,01fh,000h,0ach	; 5293  #.*.............
	defb 01fh,000h,0a8h,03fh,000h,0aah,02fh,000h,0ach,01fh,000h,000h,000h,0ach,01fh,000h	; 52a3  ...?../.........
	defb 0ach,01fh,000h,000h,0a8h,03fh,0ach,01fh,0a6h,02ah,0aah,02fh,0a6h,032h,0aah,02fh	; 52b3  .....?...*./.2./
	defb 000h,000h,0ach,01fh,0ach,01fh,000h,0ach,01fh,000h,0afh,01dh,000h,0ach,025h,000h	; 52c3  ..............%.
	defb 0a4h,01ch,000h,0a6h,032h,000h,0ach,01fh,000h,0a8h,03fh,000h,0aah,02fh,000h,0aah	; 52d3  ....2.....?../..
	defb 02fh,000h,0adh,017h,000h,0a3h,019h,0a4h,01ch,0ach,01fh,0a9h,038h,0a6h,032h,0aah	; 52e3  /...........8.2.
	defb 02fh,0a6h,02ah,0ach,025h,0aah,023h,0a6h,02ah,0ach,025h,000h,0aah,02fh,000h,0a8h	; 52f3  /.*.%.#.*.%../..
	defb 03fh,000h,0a8h,03fh,000h,0ach,01fh,000h,0a8h,03fh,000h,0aah,02fh,000h,000h,000h	; 5303  ?..?.....?../...

; ----------------------------------------------------------------------
; DATOS volumenes_voz1: 24 volumenes en el formato del SN76489, de fuerte a
;   flojo
;   0x5313..0x532b  (24 bytes)
DATA_volumenes_voz1:
	defb 091h,092h,093h,093h,094h,094h,095h,095h	; 5313  ........
	defb 096h,096h,097h,097h,098h,098h,099h,09ah	; 531b  ........
	defb 09ah,09bh,09bh,09ch,09dh,09dh,09eh,09eh	; 5323  ........

; ----------------------------------------------------------------------
; DATOS volumenes_voz2: Los mismos, para el otro canal
;   0x532b..0x5343  (24 bytes)
DATA_volumenes_voz2:
	defb 0b3h,0b3h,0b4h,0b4h,0b5h,0b5h,0b6h,0b6h	; 532b  ........
	defb 0b7h,0b8h,0b8h,0b9h,0b9h,0bah,0bah,0bbh	; 5333  ........
	defb 0bbh,0bch,0bch,0bdh,0bdh,0beh,0beh,0bfh	; 533b  ........

; ======================================================================
; CODIGO 0x5343..0x54c5  (386 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== RUIDOS SUELTOS Y ESPERAS =====
; ----------------------------------------------------------------------
pitido:		; La nota de elegir: 0x860D, periodo 0x0D6
	ld hl,0860dh		;5343
nota_corta:		; Una nota HL a volumen 14 y una espera fija. Quien la llama la corta despues
	push de			;5346
	push hl			;5347
	ex de,hl			;5348
	ld hl,0ed00h		;5349   ; los dos bytes, a RAM: la rutina los lee de memoria
	ld (hl),d			;534c
	inc hl			;534d
	ld (hl),e			;534e
	dec hl			;534f
	call pon_tono		;5350   ; el tono
	ld a,008h		;5353   ; volumen del canal A
	ld e,00eh		;5355   ; 14
	call 00093h		;5357   ; BIOS WRTPSG - Writes data to PSG-register
	pop hl			;535a
	pop de			;535b
	ld h,00ah		;535c   ; H = 0A: unos 2.560 pasos de espera
	push hl			;535e
	jr espera_fija		;535f
suena_pasa:		; Dos notas: hay que pasar
	ld hl,08d11h		;5361   ; periodo 0x11D
	call nota_corta		;5364   ; suena
	ld a,004h		;5367   ; cuatro cuadros
	call espera_cuadros		;5369   ; y espera
	ld hl,08315h		;536c   ; periodo 0x153, mas grave
	call nota_corta		;536f   ; suena
	ld a,010h		;5372   ; 16 cuadros
	call espera_cuadros		;5374   ; y espera
	jp calla_psg		;5377   ; silencio
espera_nota:
	push hl			;537a
	ld hl,009c0h		;537b   ; 2.496 vueltas
	jr espera_fija		;537e
espera_dos_voces:
	push hl			;5380
	ld hl,00b40h		;5381   ; 2.880 vueltas
espera_fija:
	dec hl			;5384
	ld a,h			;5385   ; HL a cero?
	or l			;5386
	jr nz,espera_fija		;5387
	pop hl			;5389
	ret			;538a
casilla_a_columna_fila:		; L = columna, H = fila de la jugada 0xE16B
	ld a,(0e16bh)		;538b   ; la jugada
a_columna_fila:		; Lo mismo con la casilla A
	ld bc,00900h		;538e   ; B = 9, C = 0
divide_por_9:
	cp b			;5391
	jr c,divide_por_9_fin		;5392
	sub b			;5394
	inc c			;5395   ; una fila mas
	jr divide_por_9		;5396
divide_por_9_fin:
	ld l,a			;5398   ; lo que sobra, la columna
	ld h,c			;5399   ; el cociente, la fila
	ret			;539a
resto_191:		; Sin uso: espera de 191 cuadros
	ld a,0bfh		;539b
espera_cuadros:		; Espera A cuadros. Los cuenta la interrupcion
	ld (0e16ch),a		;539d   ; cuantos
	ld a,0c3h		;53a0
	ld (0fd9ah),a		;53a2   ; el gancho, encendido
	ei			;53a5   ; interrupciones, otra vez
	push hl			;53a6
	ld hl,0e161h		;53a7   ; esperas (bits 3 y 4) y repeticion (bit 6)
	ld a,(hl)			;53aa
	or 010h		;53ab   ; bit 4: hay alguien esperando
	ld (hl),a			;53ad
espera_cuadros_bucle:
	bit 3,(hl)		;53ae   ; bit 3: ya han pasado
	jr z,espera_cuadros_bucle		;53b0
	res 3,(hl)		;53b2
	pop hl			;53b4
	di			;53b5   ; vuelve con las interrupciones cerradas
	ret			;53b6
suma_ficha:		; Una mas para el que mueve
	push hl			;53b7
	call total_del_que_mueve		;53b8   ; DE = su total, HL = donde se pinta
	ld a,(de)			;53bb
	add a,001h		;53bc   ; en BCD
guarda_total:
	daa			;53be   ; en decimal
	ld (de),a			;53bf
	call pinta_bcd		;53c0
	pop hl			;53c3
	ret			;53c4
resta_ficha:		; Una menos para el otro
	push hl			;53c5
	call total_del_otro		;53c6   ; los del otro
	ld a,(de)			;53c9
	sub 001h		;53ca
	jp guarda_total		;53cc
total_del_otro:
	ld a,(0e160h)		;53cf   ; quien juega
	and 003h		;53d2
	jr z,total_otro_un_jugador		;53d4   ; un jugador
	ld a,(0e165h)		;53d6   ; blancas o negras
	cp 002h		;53d9
	jr total_por_color_2		;53db
total_del_que_mueve:
	ld a,(0e160h)		;53dd   ; estado de la partida
	and 003h		;53e0
	jr nz,total_por_color		;53e2   ; demostracion o dos
	ld de,0e167h		;53e4   ; 0xE167: blancas
	ld a,(0e165h)		;53e7   ; su caracter: 1 blanca, 2 negra
	dec a			;53ea
	jr z,total_un_jugador		;53eb   ; 0xE166: negras
	dec de			;53ed
total_un_jugador:
	ld a,(0e160h)		;53ee   ; estado de la partida
	ld hl,0797ch		;53f1   ; marcador de arriba: el ordenador
	bit 3,a		;53f4
	ret nz			;53f6
	ld hl,07a1ch		;53f7   ; marcador de abajo: el jugador
	ret			;53fa
total_otro_un_jugador:
	ld a,(0e165h)		;53fb   ; su caracter: 1 blanca, 2 negra
	ld de,0e167h		;53fe   ; 0xE167: blancas
	dec a			;5401
	jr nz,total_otro_donde		;5402
	dec de			;5404   ; 0xE166: negras
total_otro_donde:
	ld a,(0e160h)		;5405   ; estado de la partida
	ld hl,0797ch		;5408   ; marcador de arriba
	bit 3,a		;540b
	ret z			;540d
	ld hl,07a1ch		;540e   ; marcador de abajo
	ret			;5411
total_por_color:		; Con dos jugadores, blancas abajo y negras arriba
	ld a,(0e165h)		;5412   ; su caracter: 1 blanca, 2 negra
	dec a			;5415
total_por_color_2:
	ld de,0e167h		;5416   ; las blancas
	ld hl,07a1ch		;5419   ; marcador de abajo, las fichas
	ret z			;541c
	ld de,0e166h		;541d   ; las negras
	ld hl,0797ch		;5420   ; marcador de arriba, las fichas
	ret			;5423
casilla_en_pantalla:		; DE = direccion en la VRAM de la jugada 0xE16B
	call casilla_a_columna_fila		;5424
casilla_en_pantalla_2:
	ld de,07882h		;5427   ; dos lineas y dos columnas antes de A-1
	ld a,l			;542a
pantalla_columna:
	or a			;542b   ; es cero?
	jr z,pantalla_fila		;542c
	inc de			;542e   ; dos caracteres por columna
	inc de			;542f   ; dos columnas
	dec a			;5430
	jr pantalla_columna		;5431
pantalla_fila:
	ld a,h			;5433
pantalla_fila_bucle:
	ld hl,00040h		;5434   ; dos lineas por fila
	or a			;5437   ; es cero?
	ret z			;5438
	add hl,de			;5439
	ex de,hl			;543a
	dec a			;543b
	jr pantalla_fila_bucle		;543c

; ----------------------------------------------------------------------
; ===== NIVEL 1 Y DEMOSTRACION: JUGAR AL AZAR =====
; ----------------------------------------------------------------------
elige_al_azar:		; Si puede, una esquina; si no, cualquier jugada que no toque una esquina; si no, cualquiera
	ld a,(0e160h)		;543e   ; estado de la partida
	rrca			;5441   ; la demostracion es asi hasta el final
	jr c,reune_jugadas		;5442
	ld a,(0e170h)		;5444   ; numero de jugada
	cp 035h		;5447   ; el nivel 1, solo hasta la 34
	jr c,reune_jugadas		;5449
	ld hl,00000h		;544b   ; a partir de ahi piensa, sin libro
	ld (0e0b2h),hl		;544e   ; donde va el libro
	ld a,001h		;5451   ; y con profundidad 1
	ld (0e08ah),a		;5453   ; profundidad del nivel
	jp piensa		;5456
reune_jugadas:
	call prepara_lista		;5459   ; la lista, en 0xE180
reune_casilla:
	call puede_mas		;545c   ; puede el +1 en esta?
	jr nz,reune_siguiente		;545f
	ld a,l			;5461
	cp 00ah		;5462   ; A-1
	ret z			;5464
	cp 011h		;5465   ; H-1
	ret z			;5467
	cp 049h		;5468   ; A-8
	ret z			;546a
	cp 050h		;546b   ; H-8: las esquinas se cogen siempre, y por este orden
	ret z			;546d
	push hl			;546e
	push bc			;546f
	ld hl,054c5h		;5470   ; las doce casillas pegadas a una esquina
	ld b,00ch		;5473
mira_prohibidas:
	cp (hl)			;5475
	jr z,prohibida		;5476   ; es una: no se apunta
	inc hl			;5478
	djnz mira_prohibidas		;5479   ; el siguiente
	pop bc			;547b
	pop hl			;547c
	inc c			;547d   ; una jugada mas
	ld (ix+000h),l		;547e   ; a la lista
	inc ix		;5481
reune_siguiente:
	inc l			;5483
	djnz reune_casilla		;5484   ; el siguiente
	call sortea		;5486   ; una cualquiera de la lista
	or a			;5489   ; es cero?
	ret nz			;548a   ; habia alguna
	call prepara_lista		;548b   ; solo quedan las malas: se repite sin mirar
reune_todas:
	call puede_mas		;548e   ; puede el +1?
	jr nz,reune_todas_2		;5491
	inc c			;5493
	ld (ix+000h),l		;5494
	inc ix		;5497
reune_todas_2:
	inc l			;5499
	djnz reune_todas		;549a   ; el siguiente
	jr sortea		;549c
prohibida:
	pop bc			;549e
	pop hl			;549f
	jr reune_siguiente		;54a0
prepara_lista:
	ld ix,0e180h		;54a2   ; la lista de casillas
	ld hl,0e00ah		;54a6   ; A-1
	ld bc,04700h		;54a9   ; 71 casillas, contando los bordes; C = 0
	ret			;54ac
sortea:		; Una de las C jugadas de la lista
	ld a,c			;54ad
	and a			;54ae   ; es cero?
	ret z			;54af   ; no hay ninguna
	ld (ix+000h),000h		;54b0   ; fin de la lista
	ld a,r		;54b4   ; R otra vez, de 0 a 31
	and 01fh		;54b6
sortea_resto:
	sub c			;54b8   ; el resto de dividir entre C
	jr nc,sortea_resto		;54b9
	add a,c			;54bb
	ld hl,0e180h		;54bc   ; la jugada numero tal
	ld e,a			;54bf
	ld d,000h		;54c0
	add hl,de			;54c2
	ld a,(hl)			;54c3
	ret			;54c4

; ----------------------------------------------------------------------
; DATOS casillas_malas: Las que se evitan: B-1, G-1, A-2, B-2, G-2, H-2, A-7,
;   B-7, G-7, H-7, B-8 y G-8
;   0x54c5..0x54d1  (12 bytes)
DATA_casillas_malas:
	defb 00bh,010h,013h,014h,019h,01ah,040h,041h,046h,047h,04ah,04fh	; 54c5  ......@AFGJO

; ======================================================================
; CODIGO 0x54d1..0x55ac  (219 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LO QUE HACE CADA CUADRO =====
; ----------------------------------------------------------------------
cuadro_partida:		; Cuentas atras, sprites de la ficha que gira, parpadeo de la pista y reloj
	di			;54d1   ; sin interrupciones
	push de			;54d2
	push hl			;54d3
	push bc			;54d4
	push af			;54d5   ; A, a salvo
	call guarda_gancho		;54d6   ; el gancho, guardado y apagado
	ld hl,0e16eh		;54d9   ; el contador general
	dec (hl)			;54dc
	ld a,(0e161h)		;54dd   ; banderas
	bit 4,a		;54e0   ; hay alguien esperando?
	jr z,cuadro_sprites		;54e2
	ld hl,0e16ch		;54e4   ; cuadros que faltan
	dec (hl)			;54e7   ; no ha acabado la espera
	jr nz,cuadro_sprites		;54e8
	or 008h		;54ea   ; bit 3: ya
	ld (0e161h),a		;54ec   ; esperas (bits 3 y 4) y repeticion (bit 6)
cuadro_sprites:
	jp sprites_pendientes		;54ef   ; hay sprites que mandar?
manda_sprites:
	ld de,05c00h		;54f2   ; tabla de atributos, 0x1C00
	ld bc,00008h		;54f5   ; dos sprites
	call copia_a_vram		;54f8
	di			;54fb   ; sin interrupciones
cuadro_parpadeo:
	ld a,(0e16eh)		;54fc   ; contador de cuadros
	and 007h		;54ff   ; uno de cada ocho cuadros
	jr nz,L_5519		;5501
	ld a,(0e16dh)		;5503   ; fase del parpadeo
	xor 001h		;5506   ; el parpadeo, de 0 a 1
	ld (0e16dh),a		;5508   ; fase del parpadeo
	ld a,(0e160h)		;550b   ; estado de la partida
	bit 5,a		;550e   ; bit 5: cursor
	push af			;5510   ; A, a salvo
	call nz,nada_cursor		;5511   ; un `ret`: antes iluminaba la letra y el numero de la casilla
	pop af			;5514   ; A, otra vez
	rlca			;5515   ; bit 7: pista
	call c,parpadea_pista		;5516   ; que parpadee
L_5519:
	di			;5519   ; sin interrupciones
cuadro_reloj:
	ld a,(0e1c7h)		;551a   ; corre el reloj? Solo con dos jugadores
	or a			;551d   ; es cero?
	call nz,reloj		;551e
cuadro_fin:
	call repone_gancho		;5521   ; el gancho, como estaba
	pop af			;5524   ; A, otra vez
	pop bc			;5525
	pop hl			;5526
	pop de			;5527
	ret			;5528
nada_cursor:		; Un `ret`: tapa la rutina que sigue
	ret			;5529
resto_ilumina:		; Sin uso: iluminaba la letra de la columna y el numero de la fila, con los caracteres B8-BF y B0-B7
	nop			;552a
	nop			;552b
	ld hl,07882h		;552c
	ld b,a			;552f
resto_ilumina_2:
	push hl			;5530
	or a			;5531   ; es cero?
	jr z,resto_ilumina_5		;5532
L_5534:
	inc hl			;5534
resto_ilumina_3:
	inc hl			;5535
	dec a			;5536
	jr nz,L_5534		;5537
	ex de,hl			;5539
	ld hl,0e16dh		;553a   ; fase del parpadeo
	bit 0,(hl)		;553d
	jr nz,resto_ilumina_4		;553f
	xor a			;5541   ; cero
	call resto_597d		;5542
	jr resto_ilumina_5		;5545
resto_ilumina_4:
	ld a,0b7h		;5547
	add a,b			;5549
	call pon_vram		;554a   ; a la pantalla
	ex de,hl			;554d
resto_ilumina_5:
	pop hl			;554e
	ld a,(0e16ah)		;554f   ; fila del cursor
	or a			;5552   ; es cero?
	ret z			;5553
	ld de,00040h		;5554
	ld b,a			;5557
resto_ilumina_6:
	add hl,de			;5558
	dec a			;5559
	jr nz,resto_ilumina_6		;555a
	ex de,hl			;555c
	ld hl,0e16dh		;555d   ; fase del parpadeo
	bit 0,(hl)		;5560
	jr nz,resto_ilumina_7		;5562
	ld a,003h		;5564
	call pon_vram		;5566   ; a la pantalla
	ex de,hl			;5569
	ret			;556a
resto_ilumina_7:
	ld a,0afh		;556b
	add a,b			;556d
	call pon_vram		;556e   ; a la pantalla
	ex de,hl			;5571
	ret			;5572
parpadea_pista:		; La casilla de la pista: su color y el caracter BF por turnos
	di			;5573   ; sin interrupciones
	ld a,(0e172h)		;5574   ; la casilla
	call a_columna_fila		;5577
	call casilla_en_pantalla_2		;557a   ; donde esta en la pantalla
	ld hl,0e16dh		;557d   ; fase del parpadeo
	bit 0,(hl)		;5580   ; que toca ahora?
	jr nz,parpadea_ficha		;5582
	ld a,0bfh		;5584   ; el caracter BF, un hueco con marco
	jp parpadea_pinta		;5586
parpadea_ficha:
	ld a,(0e165h)		;5589   ; una ficha del jugador
parpadea_pinta:
	call pon_vram		;558c   ; a la pantalla
	ei			;558f   ; interrupciones, otra vez
	ret			;5590
pulsado_en_demo:		; Gancho 0xE1FA durante la demostracion: cualquier boton la corta
	push hl			;5591
	push af			;5592   ; A, a salvo
	ld hl,(0e1a1h)		;5593   ; los dos mandos
	ld a,010h		;5596   ; tecla F
	cp h			;5598
	jp z,L_40F8		;5599   ; al titulo
	cp l			;559c
	jr z,L_55A2		;559d
	ld a,020h		;559f   ; boton
	cp h			;55a1
L_55A2:
	jp z,L_40F8		;55a2
	cp l			;55a5
	jp z,L_40F8		;55a6
	pop af			;55a9   ; A, otra vez
	pop hl			;55aa
	ret			;55ab

; ----------------------------------------------------------------------
; DATOS pesos: Los 17 numeros del motor, que se copian a 0xE080: 04 0A 05 00
;   00 19 12 0F 08 0A 00 96 5E 01 30 40 07. Los de las posiciones 3 y 4
;   (final) y 10 (profundidad) van a cero: los pone el nivel
;   0x55ac..0x55bd  (17 bytes)
DATA_pesos:
	defb 004h,00ah,005h,000h,000h,019h,012h,00fh,008h,00ah,000h,096h,05eh,001h,030h,040h,007h	; 55ac  ............^.0@.

; ----------------------------------------------------------------------
; DATOS pares_viejos: Nadie los lee, salvo los seis primeros: 0x592B copia 23
;   bytes y los deja en 0xE091-0xE096, que el motor pisa
;   0x55bd..0x55e0  (35 bytes)
DATA_pares_viejos:
	defb 005h,006h	; 55bd
	defb 00ah,006h	; 55bf
	defb 00ah,006h	; 55c1
	defb 00ah,006h	; 55c3
	defb 00ah,006h	; 55c5
	defb 00ah,006h	; 55c7
	defb 00ah,006h	; 55c9
	defb 00ah,006h	; 55cb
	defb 004h,00fh	; 55cd
	defb 006h,00ch	; 55cf
	defb 006h,00ch	; 55d1
	defb 006h,00ch	; 55d3
	defb 006h,00ch	; 55d5
	defb 006h,00ch	; 55d7
	defb 006h,00ch	; 55d9
	defb 006h,00ch	; 55db
	defb 006h,00eh	; 55dd
	defb 03bh	; 55df

; ----------------------------------------------------------------------
; DATOS letras_antiguas: Restos en el juego de letras de otra maquina (la A es
;   1A, el 0 es 10): "1983 TSUKUDA ORIGINAL HIT ANY KEY"
;   0x55e0..0x560b  (43 bytes)
DATA_letras_antiguas:
	defb 03bh,03bh,03bh,03bh,03bh,03bh,03bh,03bh,03bh,06eh,000h,011h,019h,018h,013h,02dh	; 55e0  ;;;;;;;;;n.....-
	defb 02ch,02eh,024h,02eh,01dh,01ah,000h,028h,02bh,022h,020h,022h,027h,01ah,025h,021h	; 55f0  ,.$....(+" "'.%!
	defb 022h,02dh,000h,01ah,027h,032h,000h,024h,01eh,032h,035h	; 5600  "-..'2.$.25

; ----------------------------------------------------------------------
; DATOS tres_blancos: Para borrar la casilla escrita en el marcador
;   0x560b..0x560e  (3 bytes)
DATA_tres_blancos:
	defb 000h,02dh,000h	; 560b

; ----------------------------------------------------------------------
; DATOS textos_colores: "BLACK" y "WHITE"
;   0x560e..0x5618  (10 bytes)
DATA_textos_colores:
	defb 042h,04ch,041h,043h,04bh	; 560e
	defb 057h,048h,049h,054h,045h	; 5613

; ----------------------------------------------------------------------
; DATOS letras_antiguas_2: Restos: "WHITE COM2"
;   0x5618..0x5622  (10 bytes)
DATA_letras_antiguas_2:
	defb 030h,021h,022h,02dh,01eh,000h,01ch,028h,026h,012h	; 5618  0!"-...(&.

; ----------------------------------------------------------------------
; DATOS texto_select: "SELECT"
;   0x5622..0x5628  (6 bytes)
DATA_texto_select:
	defb 053h,045h,04ch,045h,043h,054h	; 5622

; ----------------------------------------------------------------------
; DATOS letras_antiguas_3: Restos: "AUTO", "S1 MANUAL", "S2 BLACK", "WHITE",
;   "LEVEL1:8", "TRY AGAIN", "PASS"
;   0x5628..0x5665  (61 bytes)
DATA_letras_antiguas_3:
	defb 01ah,02eh,02dh,028h,037h,037h,037h,02ch,011h,026h,01ah,027h,02eh,01ah,025h,037h	; 5628  ..-(777,.&.'..%7
	defb 02ch,012h,01bh,025h,01ah,01ch,024h,037h,037h,03dh,030h,021h,022h,02dh,01eh,037h	; 5638  ,..%..$77=0!"-.7
	defb 037h,03ch,025h,01eh,02fh,01eh,025h,011h,03ah,018h,000h,036h,02dh,02bh,032h,000h	; 5648  7<%./.%.:..6-+2.
	defb 01ah,020h,01ah,022h,027h,000h,029h,01ah,02ch,02ch,000h,035h,035h	; 5658  . ."'.).,,.55

; ----------------------------------------------------------------------
; DATOS textos_you_are: "YOU" y "ARE", que no se pintan: la frase empieza en
;   el "PASS"
;   0x5665..0x566c  (7 bytes)
DATA_textos_you_are:
	defb 059h,04fh,055h,000h,041h,052h,045h	; 5665

; ----------------------------------------------------------------------
; DATOS texto_pass: "PASS", un blanco y dos cierres de admiracion
;   0x566c..0x5673  (7 bytes)
DATA_texto_pass:
	defb 050h,041h,053h,053h,000h,021h,021h	; 566c

; ----------------------------------------------------------------------
; DATOS texto_moment: "MOMENT"
;   0x5673..0x5679  (6 bytes)
DATA_texto_moment:
	defb 04dh,04fh,04dh,045h,04eh,054h	; 5673

; ----------------------------------------------------------------------
; DATOS letras_antiguas_4: Resto: "ENT"
;   0x5679..0x567c  (3 bytes)
DATA_letras_antiguas_4:
	defb 01eh,027h,02dh	; 5679

; ----------------------------------------------------------------------
; DATOS texto_wait: "WAIT A"
;   0x567c..0x5682  (6 bytes)
DATA_texto_wait:
	defb 057h,041h,049h,054h,020h,041h	; 567c

; ----------------------------------------------------------------------
; DATOS letras_antiguas_5: Resto de "THINKING": "KING" y un blanco
;   0x5682..0x5687  (5 bytes)
DATA_letras_antiguas_5:
	defb 027h,024h,022h,027h,020h	; 5682

; ----------------------------------------------------------------------
; DATOS texto_the_end: "THE END"
;   0x5687..0x568e  (7 bytes)
DATA_texto_the_end:
	defb 054h,048h,045h,000h,045h,04eh,044h	; 5687

; ----------------------------------------------------------------------
; DATOS letras_antiguas_6: Restos: "B:2", "W:2", "A:H" y "PLAY BACK"
;   0x568e..0x56a6  (24 bytes)
DATA_letras_antiguas_6:
	defb 01bh,034h,000h,012h,000h,030h,034h,000h,012h,01ah,03ah,021h,000h,036h,029h,025h	; 568e  .4...04...:!.6)%
	defb 01ah,032h,000h,01bh,01ah,01ch,024h,036h	; 569e  .2....$6

; ----------------------------------------------------------------------
; DATOS texto_hint: "HINT!"
;   0x56a6..0x56ab  (5 bytes)
DATA_texto_hint:
	defb 048h,049h,04eh,054h,021h	; 56a6

; ----------------------------------------------------------------------
; DATOS letras_antiguas_7: Restos: "YES", "NO" y "EXCELLENT"
;   0x56ab..0x56c0  (21 bytes)
DATA_letras_antiguas_7:
	defb 035h,035h,032h,01eh,02ch,037h,03dh,027h,028h,037h,037h,03ch,01eh,031h,01ch,01eh	; 56ab  552.,7='(77<.1..
	defb 025h,025h,01eh,027h,02dh	; 56bb

; ----------------------------------------------------------------------
; DATOS textos_comentario: De siete en siete: "GOOD!", "DRAW!!!", "FAIR!!!",
;   "POOR!!!". Solo se pintan cinco letras
;   0x56c0..0x56dc  (28 bytes)
DATA_textos_comentario:
	defb 047h,04fh,04fh,044h,021h,035h,035h	; 56c0
	defb 044h,052h,041h,057h,021h,021h,021h	; 56c7
	defb 046h,041h,049h,052h,021h,021h,021h	; 56ce
	defb 050h,04fh,04fh,052h,021h,021h,021h	; 56d5

; ----------------------------------------------------------------------
; DATOS letras_antiguas_8: Restos: "YOUR SKILL RANKS KYU", "S1 OR S2 PUSH",
;   "SECRET" y "V1;TSUOM"
;   0x56dc..0x570c  (48 bytes)
DATA_letras_antiguas_8:
	defb 032h,028h,02eh,02bh,000h,02ch,024h,022h,025h,025h,02bh,01ah,027h,024h,02ch,037h	; 56dc  2(.+.,$"%%+.'$,7
	defb 024h,032h,02eh,02ch,011h,000h,028h,02bh,000h,02ch,012h,029h,02eh,02ch,021h,02ch	; 56ec  $2.,..(+.,.).,!,
	defb 01eh,01ch,02bh,01eh,02dh,000h,035h,035h,02fh,011h,03bh,02dh,02ch,02eh,028h,026h	; 56fc  ..+.-.55/.;-,.(&

; ----------------------------------------------------------------------
; DATOS sprites_giro: Quince dibujos de 8 x 8: uno vacio, siete de un lado de
;   la ficha (del disco entero al canto) y siete del otro
;   0x570c..0x5784  (120 bytes)
DATA_sprites_giro:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 570c  ........
	defb 03ch,07eh,0ffh,0ffh,0feh,0feh,07ch,030h	; 5714  <~....|0
	defb 00eh,03fh,07fh,0feh,0fch,0f8h,0e0h,000h	; 571c  .?......
	defb 006h,01eh,03ch,078h,070h,0e0h,0c0h,000h	; 5724  ..<xp...
	defb 002h,006h,00ch,018h,030h,060h,0c0h,000h	; 572c  ....0`..
	defb 006h,00ch,018h,030h,060h,0c0h,080h,000h	; 5734  ...0`...
	defb 00eh,038h,060h,0c0h,080h,000h,000h,000h	; 573c  .8`.....
	defb 030h,040h,080h,080h,000h,000h,000h,000h	; 5744  0@......
	defb 000h,000h,000h,000h,001h,001h,002h,006h	; 574c  ........
	defb 000h,000h,000h,001h,003h,006h,01ch,070h	; 5754  .......p
	defb 000h,001h,003h,006h,00ch,018h,030h,060h	; 575c  ......0`
	defb 000h,001h,003h,006h,00ch,018h,030h,060h	; 5764  ......0`
	defb 000h,003h,007h,00eh,01eh,03ch,078h,060h	; 576c  .....<x`
	defb 000h,007h,01fh,03fh,07fh,0feh,0fch,070h	; 5774  ...?...p
	defb 00ch,03eh,07fh,07fh,0ffh,0ffh,07eh,03ch	; 577c  .>....~<

; ======================================================================
; CODIGO 0x5784..0x58b9  (309 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== TROZOS LLAMADOS DESDE MEDIO PROGRAMA =====
; ----------------------------------------------------------------------
pinta_dos_lineas:		; Un texto donde diga DE y el siguiente, de cinco letras, en la tercera linea de la ventana
	call pinta_texto		;5784   ; lo escribe
	di			;5787   ; sin interrupciones
	ld de,07ab8h		;5788   ; tercera linea
	ld c,005h		;578b   ; cinco letras
	jp pinta_texto		;578d   ; lo escribe
atributos_a_vram:		; Los ocho bytes de atributos de 0xE178
	ld hl,0e178h		;5790   ; atributos del primer sprite
	ld de,05c00h		;5793   ; 0x1C00
	ld bc,00008h		;5796   ; 8 letras
	call pinta_texto		;5799   ; lo escribe
	di			;579c   ; sin interrupciones
	ret			;579d
pantalla_en_blanco:		; Las 768 casillas a cero
	ld de,07800h		;579e   ; la tabla de nombres
	xor a			;57a1   ; cero
	ld bc,00300h		;57a2
pantalla_en_blanco_bucle:
	call pinta_letra		;57a5   ; a la pantalla
	di			;57a8   ; sin interrupciones
	inc de			;57a9
	dec bc			;57aa   ; A se conserva para el `jr`
	ld h,a			;57ab
	ld a,b			;57ac
	or c			;57ad
	ld a,h			;57ae
	jr nz,pantalla_en_blanco_bucle		;57af
	ret			;57b1
pinta_level_arriba:
	ld de,07871h		;57b2   ; fila del nivel 1, a la izquierda del numero
pinta_level:
	ld hl,058c0h		;57b5   ; "LEVEL"
	ld bc,00005h		;57b8   ; 5 letras
	jp pinta_texto		;57bb   ; lo escribe
prepara_menu:
	call borra_atributos		;57be   ; sprites, a cero
	call sprites_fuera		;57c1   ; y mandados
	ld a,0c9h		;57c4   ; el codigo de `ret`
	ld (0e1fah),a		;57c6   ; pulsar ya no llama a nadie
	ret			;57c9
elige_negras:
	ld a,(0e163h)		;57ca   ; color del que mueve: 01 blancas, FF negras
	inc a			;57cd
	jp z,menu_color_bucle		;57ce   ; ya lo estaba
	ld hl,001ffh		;57d1   ; negras: el jugador abre
	ld (0e163h),hl		;57d4   ; color del que mueve: 01 blancas, FF negras
	xor a			;57d7   ; cero
	ld de,07ad7h		;57d8   ; borra el puntero de "WHITE"
	call pinta_letra		;57db   ; a la pantalla
	di			;57de   ; sin interrupciones
	ld a,040h		;57df   ; el puntero
	ld de,07ab7h		;57e1   ; y lo pone en "BLACK"
	call pinta_letra		;57e4   ; a la pantalla
	di			;57e7   ; sin interrupciones
	jp menu_color_pitido		;57e8
elige_blancas:
	ld a,(0e163h)		;57eb   ; color del que mueve: 01 blancas, FF negras
	dec a			;57ee
	jr z,elige_blancas_nada		;57ef   ; ya lo estaba
	ld hl,0ff01h		;57f1   ; blancas: abre el ordenador
	ld (0e163h),hl		;57f4   ; color del que mueve: 01 blancas, FF negras
	xor a			;57f7   ; cero
	ld de,07ab7h		;57f8   ; borra el puntero de "BLACK"
	call pinta_letra		;57fb   ; a la pantalla
	di			;57fe   ; sin interrupciones
	ld a,040h		;57ff   ; el puntero
	ld de,07ad7h		;5801   ; y lo pone en "WHITE"
	jp pinta_letra		;5804   ; a la pantalla
elige_blancas_nada:
	pop hl			;5807   ; no vuelve al que llamo: sin pitido
	jp menu_color_bucle		;5808
nombres_segun_color:		; Abajo el color del jugador, arriba el del ordenador
	ld a,(0e163h)		;580b   ; color del que mueve: 01 blancas, FF negras
	ld hl,0560eh		;580e   ; "BLACK"
	ld de,079d7h		;5811   ; abajo
	inc a			;5814   ; el jugador lleva negras?
	push af			;5815   ; A, a salvo
	jr z,nombres_1		;5816
	ld de,07937h		;5818   ; no: "BLACK" arriba
nombres_1:
	ld bc,00005h		;581b   ; 5 letras
	call pinta_texto		;581e   ; lo escribe
	di			;5821   ; sin interrupciones
	pop af			;5822   ; A, otra vez
	ld de,07937h		;5823   ; y "WHITE" en el otro
	jr z,nombres_2		;5826
	ld de,079d7h		;5828   ; marcador de abajo, el color
nombres_2:
	ld c,005h		;582b   ; 5 letras
	jp pinta_texto		;582d   ; lo escribe
marcadores_y_centro:
	call marcadores_a_cero		;5830
	di			;5833   ; sin interrupciones
	jp pinta_centro		;5834
prepara_turno:		; Guarda el estado, recupera el cursor de este jugador y, si son dos, pone el reloj a cero
	ld (0e160h),a		;5837   ; estado de la partida
	ld hl,(0ed25h)		;583a   ; cursor del jugador unico, o de blancas
	bit 1,a		;583d   ; dos jugadores?
	jp z,prepara_turno_2		;583f
	bit 3,a		;5842   ; mueve el de arriba?
	jp nz,prepara_turno_2		;5844
	ld hl,(0ed28h)		;5847   ; cursor de negras
prepara_turno_2:
	ld (0e169h),hl		;584a   ; columna del cursor
	bit 1,a		;584d
	ret z			;584f   ; uno solo: sin reloj
	ld hl,00000h		;5850
	ld (0e1c1h),hl		;5853   ; minutos y segundos a cero
	ld a,03ch		;5856   ; 60 cuadros por segundo
	ld (0e1c0h),a		;5858   ; cuadros para el segundo siguiente
	ld hl,0e1c7h		;585b   ; el reloj, en marcha
	ld (hl),001h		;585e
	ret			;5860
lee_mandos:
	call lee_con_antirrebote		;5861   ; lectura con antirrebote
	ld a,002h		;5864   ; la proxima, dentro de dos cuadros
	ld (0e1e7h),a		;5866   ; cuadros hasta leer los mandos
	ret			;5869
guarda_registros:
	di			;586a   ; sin interrupciones
	push iy		;586b
	push ix		;586d
	push hl			;586f
	push de			;5870
	push bc			;5871
	push af			;5872   ; A, a salvo
	jp trabajo_del_cuadro		;5873
repone_registros:
	pop af			;5876   ; A, otra vez
	pop bc			;5877
	pop de			;5878
	pop hl			;5879
	pop ix		;587a
	pop iy		;587c
	jp vuelve_al_programa		;587e
titulo_dos_jugadores:
	call apaga_demo		;5881
	ld a,0c9h		;5884   ; el codigo de `ret`
	ld (0e1fah),a		;5886   ; pulsar ya no llama a nadie
	jp dos_jugadores		;5889
resto_588c:		; Sin uso: escribia un texto en los dos marcadores y entraba en el modo de dos
	ld a,c			;588c
	call pinta_texto		;588d   ; lo escribe
	di			;5890   ; sin interrupciones
	ld c,007h		;5891   ; 7 letras
	ld de,079f7h		;5893   ; marcador de abajo, el nombre
	call pinta_texto		;5896   ; lo escribe
	di			;5899   ; sin interrupciones
	jp dos_jugadores		;589a
sale_del_titulo:
	call calla_psg		;589d   ; silencio
	jp entra_un_jugador		;58a0
resto_58a3:		; Sin uso: preparaba la pantalla como 0x446B
	call pinta_tablero		;58a3
	call pinta_colores		;58a6
	call pinta_select		;58a9
	call marcadores_a_cero		;58ac
	ld hl,0e160h		;58af   ; estado de la partida
	ret			;58b2
entra_un_jugador:
	call apaga_demo		;58b3
	jp pesos_y_menu		;58b6

; ----------------------------------------------------------------------
; DATOS texto_move: "MOVE", dos blancos y el "1" de la primera jugada
;   0x58b9..0x58c0  (7 bytes)
DATA_texto_move:
	defb 04dh,04fh,056h,045h,000h,000h,031h	; 58b9

; ----------------------------------------------------------------------
; DATOS texto_level: "LEVEL"
;   0x58c0..0x58c5  (5 bytes)
DATA_texto_level:
	defb 04ch,045h,056h,045h,04ch	; 58c0

; ----------------------------------------------------------------------
; DATOS textos_player: "PLAYER1" y "PLAYER2"
;   0x58c5..0x58d3  (14 bytes)
DATA_textos_player:
	defb 050h,04ch,041h,059h,045h,052h,031h	; 58c5
	defb 050h,04ch,041h,059h,045h,052h,032h	; 58cc

; ----------------------------------------------------------------------
; DATOS textos_move_now: "MOVE" y "NOW!"
;   0x58d3..0x58db  (8 bytes)
DATA_textos_move_now:
	defb 04dh,04fh,056h,045h	; 58d3
	defb 04eh,04fh,057h,021h	; 58d7

; ----------------------------------------------------------------------
; DATOS texto_hit: Sin uso: "X!&", "HIT" y una "L"
;   0x58db..0x58e4  (9 bytes)
DATA_texto_hit:
	defb 058h,021h,026h,000h,048h,049h,054h,000h,04ch	; 58db  X!&.HIT.L

; ----------------------------------------------------------------------
; DATOS textos_try_again: "TRY" y "AGAIN"
;   0x58e4..0x58ec  (8 bytes)
DATA_textos_try_again:
	defb 054h,052h,059h	; 58e4
	defb 041h,047h,041h,049h,04eh	; 58e7

; ----------------------------------------------------------------------
; DATOS texto_player: "PLAYER"
;   0x58ec..0x58f2  (6 bytes)
DATA_texto_player:
	defb 050h,04ch,041h,059h,045h,052h	; 58ec

; ----------------------------------------------------------------------
; DATOS texto_cpu: "CPU" y tres blancos
;   0x58f2..0x58f8  (6 bytes)
DATA_texto_cpu:
	defb 043h,050h,055h,000h,000h,000h	; 58f2

; ----------------------------------------------------------------------
; DATOS texto_very: "VERY"
;   0x58f8..0x58fc  (4 bytes)
DATA_texto_very:
	defb 056h,045h,052h,059h	; 58f8

; ----------------------------------------------------------------------
; DATOS texto_for_start: Sin uso: "FOR" y "START"
;   0x58fc..0x5904  (8 bytes)
DATA_texto_for_start:
	defb 046h,04fh,052h	; 58fc
	defb 053h,054h,041h,052h,054h	; 58ff

; ======================================================================
; CODIGO 0x5904..0x59d2  (206 bytes)
; ======================================================================


abre_el_otro:		; El primer turno es del ordenador
	ei			;5904   ; interrupciones, otra vez
	ld a,010h		;5905   ; 16 cuadros
	call espera_cuadros		;5907   ; y espera
	di			;590a   ; sin interrupciones
	jp turno_del_otro		;590b
pon_y_abre:
	call pinta_letra		;590e   ; a la pantalla
	ei			;5911   ; interrupciones, otra vez
	ret			;5912
limpia_y_esconde:
	call limpia_ventana		;5913   ; ventana limpia
	jp esconde_recuadro		;5916
sprites_fuera:
	call atributos_a_vram		;5919
	ld hl,0e1b0h		;591c   ; bit 5: hay sprites que mandar
	res 5,(hl)		;591f   ; que la interrupcion no los mande
	ret			;5921
resto_5922:		; Sin uso: cargaba "PLAYER"
	ld hl,058ech		;5922   ; "PLAYER"
apaga_demo:
	ld hl,0e160h		;5925   ; estado de la partida
	res 0,(hl)		;5928   ; bit 0: ya no juegan solos
	ret			;592a
pesos_y_menu:
	ld hl,055ach		;592b   ; los pesos del motor
	ld de,0e080h		;592e   ; los pesos y variables del motor
	ld bc,00017h		;5931   ; 23 bytes: seis de mas
	ldir		;5934   ; de golpe
	jp menu_nivel		;5936
espera_solo_boton:
	ld hl,0ffffh		;5939
	ld (0e1fdh),hl		;593c   ; los dos codigos, a FF
	jp espera_boton_nuevo		;593f
mira_segundo_mando:
	inc hl			;5942
	ld de,0e1a2h		;5943   ; lo pulsado por el jugador 2
	ld a,(de)			;5946
	or a			;5947   ; es cero?
	ret nz			;5948
	ld (hl),a			;5949   ; nada: a cero
	pop hl			;594a   ; y vuelve al que llamo a 0x4183
	ret			;594b
resto_594c:		; Sin uso: apuntaba a una rutina que ya no esta en su sitio
	push af			;594c   ; A, a salvo
	push hl			;594d
	ld hl,00025h		;594e
	jp L_42CD		;5951
recuento_empieza:
	ld a,008h		;5954   ; ocho fichas por fila
	ld (0e175h),a		;5956   ; fichas que faltan en la fila
	jp vacia_tablero		;5959
recuento_fila:		; Descuenta la fila; a cero, vuelve a ocho
	ld hl,0e175h		;595c   ; fichas que faltan en la fila
	ld a,(hl)			;595f
	or a			;5960   ; es cero?
	jp nz,recuento_sigue		;5961
	ld (hl),008h		;5964
	jp recuento_sigue		;5966
recuento_fila_2:
	ld hl,0e175h		;5969   ; fichas que faltan en la fila
	ld a,(hl)			;596c
	or a			;596d   ; es cero?
	ret nz			;596e
	ld (hl),008h		;596f
	ret			;5971
resto_5972:		; Sin uso
	ld hl,0e16ah		;5972   ; fila del cursor
	and 00fh		;5975
	ret			;5977
resto_5978:		; Sin uso: cuatro letras
	ld c,004h		;5978   ; 4 letras
	jp pinta_texto		;597a   ; lo escribe
resto_597d:		; Sin uso: una casilla vacia; solo la llama el codigo tapado de 0x552A
	ld a,003h		;597d
	jp pon_vram		;597f   ; a la pantalla
calla_y_apaga:
	call calla_psg		;5982   ; silencio
	ld hl,0e162h		;5985   ; 0xE162: bit 5, el limite de tiempo que ya no esta
	res 5,(hl)		;5988   ; bit 5 de 0xE162: nadie lo enciende
	ret			;598a
sprites_pendientes:
	ld hl,0e1b0h		;598b   ; hay ficha girando?
	bit 5,(hl)		;598e
	jp z,cuadro_parpadeo		;5990
	ld hl,0e178h		;5993   ; si: sus atributos, a la VRAM
	jp manda_sprites		;5996
sprites_en_marcha:
	ld (0e178h),hl		;5999   ; posicion del primero
	ld hl,0e1b0h		;599c   ; bit 5: hay sprites que mandar
	set 5,(hl)		;599f   ; bit 5: que la interrupcion los mande
	ret			;59a1
resto_59a2:		; Sin uso
	call pide_jugada		;59a2
	ld a,005h		;59a5
	call espera_cuadros		;59a7   ; y espera
	ld hl,0e1b0h		;59aa   ; bit 5: hay sprites que mandar
	res 5,(hl)		;59ad
	ret			;59af
pantalla_de_dos:
	call pinta_tablero		;59b0
	call pinta_colores		;59b3
	call marcadores_a_cero		;59b6
	ld hl,058c5h		;59b9   ; "PLAYER1"
	ld bc,00007h		;59bc   ; 7 letras
	ld de,07957h		;59bf   ; arriba
	call pinta_texto		;59c2   ; lo escribe
	di			;59c5   ; sin interrupciones
	ld c,007h		;59c6   ; y detras "PLAYER2"
	ld de,079f7h		;59c8   ; abajo
	call pinta_texto		;59cb   ; lo escribe
	ld hl,0e160h		;59ce   ; estado de la partida
	ret			;59d1

; ----------------------------------------------------------------------
; DATOS texto_time: "TIME" y un blanco
;   0x59d2..0x59d7  (5 bytes)
DATA_texto_time:
	defb 054h,049h,04dh,045h,000h	; 59d2

; ======================================================================
; CODIGO 0x59d7..0x5a89  (178 bytes)
; ======================================================================


avisa_tecla:		; Durante la partida: guarda lo pulsado y despierta a quien espera
	ld (0e1b2h),hl		;59d7   ; lo pulsado, para comparar la proxima vez
	ld a,000h		;59da
	ld (0e1b5h),a		;59dc   ; 0xE1B5 = 0: hay tecla
	jp a_teclas		;59df
nada_pulsado:		; Si no hay nada, lo apunta y vuelve un nivel mas arriba
	ld a,h			;59e2
	or l			;59e3
	ret nz			;59e4
nada_pulsado_2:
	ld hl,00000h		;59e5
	ld (0e1b2h),hl		;59e8   ; asi la misma tecla vuelve a valer
	pop hl			;59eb   ; no vuelve a 0x4165
	ret			;59ec
resto_59ed:		; Sin uso
	ld a,d			;59ed
	cp h			;59ee
	ret nz			;59ef
	jp nada_pulsado_2		;59f0
tecla_del_que_mueve:		; A = tecla del jugador 1, B = la del jugador 2: se queda con la que toque
	ld (0e173h),a		;59f3   ; la ultima tecla
	ld hl,0e160h		;59f6   ; estado de la partida
	bit 1,(hl)		;59f9   ; un jugador: siempre la primera
	ret z			;59fb
	ld a,(0e1c8h)		;59fc   ; durante el menu de repetir valen las dos
	or a			;59ff   ; es cero?
	ret nz			;5a00
	ld a,(0e165h)		;5a01   ; su caracter: 1 blanca, 2 negra
	dec a			;5a04
	jp nz,tecla_de_blancas		;5a05   ; blancas usan el primer mando
	ld a,b			;5a08   ; y negras el segundo
	ld (0e173h),a		;5a09   ; la ultima tecla
tecla_de_blancas:
	or a			;5a0c   ; es cero?
	ret nz			;5a0d   ; ha tocado algo?
	pop hl			;5a0e   ; no: sigue esperando
	jp espera_mando		;5a0f
mueve_el_cursor:
	cp 014h		;5a12   ; menos de 14: no es la cruceta
	ret c			;5a14
	cp 018h		;5a15   ; ni 18 o mas
	ret nc			;5a17
	ld hl,0e169h		;5a18   ; la columna
	cp 016h		;5a1b   ; izquierda
	jr nz,cursor_no_izquierda		;5a1d
cursor_menos:
	ld a,(hl)			;5a1f
	dec a			;5a20   ; en la primera no se mueve
	ret z			;5a21
	ld (hl),a			;5a22
	jp escribe_casilla		;5a23   ; y la escribe en el marcador
cursor_no_izquierda:
	cp 017h		;5a26   ; derecha
	jr nz,cursor_fila		;5a28
cursor_mas:
	ld a,(hl)			;5a2a
	inc a			;5a2b   ; pasada la octava
	cp 009h		;5a2c
	ret z			;5a2e
	ld (hl),a			;5a2f
	jp escribe_casilla		;5a30
cursor_fila:
	inc hl			;5a33   ; la fila
	cp 014h		;5a34   ; arriba
	jr z,cursor_menos		;5a36
	jr cursor_mas		;5a38   ; abajo
resto_5a3a:		; Sin uso: escribir en la VRAM con espera
	ex (sp),hl			;5a3a
	ex (sp),hl			;5a3b
	call 0004dh		;5a3c   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;5a3f
	ret			;5a40

; ----------------------------------------------------------------------
; ===== EL LIMITE DE TIEMPO QUE YA NO ESTA =====
; ----------------------------------------------------------------------
resto_pensar_con_limite:		; Sin uso: copiaba el tablero, contaba cuadros y, si se acababa el tiempo, jugaba una legal
	call copia_tablero		;5a41   ; guarda el tablero en 0xE500
	ld (0e176h),hl		;5a44   ; 0x1600 cuadros en dos cuentas
	ld hl,0e162h		;5a47   ; 0xE162: bit 5, el limite de tiempo que ya no esta
	set 5,(hl)		;5a4a   ; bit 5: contando
	call motor_piensa		;5a4c   ; a pensar
resto_limite_fin:
	ld hl,0e162h		;5a4f   ; 0xE162: bit 5, el limite de tiempo que ya no esta
	res 5,(hl)		;5a52
	jp 00b00h		;5a54   ; una direccion sin corregir: con el programa en 0x0000, 0x4B00 seria esta
cuadro_gancho:		; Lo que hace de verdad cada cuadro
	ld hl,0e162h		;5a57   ; 0xE162: bit 5, el limite de tiempo que ya no esta
	bit 5,(hl)		;5a5a   ; bit 5: el limite de tiempo. Nadie lo enciende
	jr nz,limite_cuenta		;5a5c
	call 0e1f1h		;5a5e   ; `jp` a 0x54D1
	jp lee_mandos_a_ratos		;5a61   ; y los mandos
limite_cuenta:		; No se llega: la cuenta atras de aquel limite
	ld hl,0e176h		;5a64   ; posiciones que quedan por mirar
	dec (hl)			;5a67   ; la cuenta baja
	jp nz,cierra_cuadro		;5a68
	inc hl			;5a6b
	dec (hl)			;5a6c   ; la alta
	jp nz,cierra_cuadro		;5a6d
	call repone_tablero		;5a70   ; se acabo: el tablero, como estaba
limite_prueba:
	push hl			;5a73
	ld a,(hl)			;5a74   ; la primera casilla de la lista
	ld l,a			;5a75
	call L_4754		;5a76   ; 0x4754 ya no es una rutina, sino mitad de otra
	ld a,l			;5a79
	pop hl			;5a7a
	jr z,limite_juega		;5a7b
	inc l			;5a7d
	jr limite_prueba		;5a7e
limite_juega:
	ld (0e097h),a		;5a80   ; la jugada del motor
	ld sp,0f000h		;5a83   ; y a la pila de siempre
	jp resto_limite_fin		;5a86

; ----------------------------------------------------------------------
; DATOS suelto_5a89: Un 1C suelto
;   0x5a89..0x5a8a  (1 bytes)
DATA_suelto_5a89:
	defb 01ch	; 5a89

; ======================================================================
; CODIGO 0x5a8a..0x5c61  (471 bytes)
; ======================================================================


copia_tablero:		; Sin uso: el tablero a 0xE500
	ld hl,0e000h		;5a8a   ; el tablero del motor
	ld de,0e500h		;5a8d
	ld bc,0005bh		;5a90
	ldir		;5a93   ; de golpe
	ld hl,01600h		;5a95
	ret			;5a98
repone_tablero:		; No se llega: el tablero desde 0xE500
	ld hl,0e500h		;5a99
	ld de,0e000h		;5a9c   ; el tablero del motor
	ld bc,0005bh		;5a9f
	ldir		;5aa2   ; de golpe
	ld hl,0e0c0h		;5aa4   ; la lista de vacias
	ret			;5aa7
resto_5aa8:		; Sin uso: salto a 0x12DC, una direccion de cuando el programa empezaba en 0x0000
	pop af			;5aa8   ; A, otra vez
	push af			;5aa9   ; A, a salvo
	cp 030h		;5aaa
	jp 012dch		;5aac
resto_5aaf:		; Sin uso: salto a 0x132E
	push af			;5aaf   ; A, a salvo
	ld hl,05884h		;5ab0
	jp 0132eh		;5ab3
resto_5ab6:		; Sin uso: nueve letras
	ld bc,00009h		;5ab6   ; 9 letras
	jp pinta_texto		;5ab9   ; lo escribe
resto_5abc:		; Sin uso: ocho letras
	ld bc,00008h		;5abc   ; 8 letras
	jp pinta_texto		;5abf   ; lo escribe
resto_5ac2:		; Sin uso: llama a 0x1004 y salta a 0x16DE
	call 01004h		;5ac2
	jp 016deh		;5ac5
piensa_la_pista:
	di			;5ac8   ; sin interrupciones
	call motor_piensa		;5ac9
	ei			;5acc   ; interrupciones, otra vez
	ret			;5acd
resto_5ace:		; Sin uso
	di			;5ace   ; sin interrupciones
	jp nada		;5acf
pinta_move_now:		; "BLACK" o "WHITE", "MOVE" y "NOW!"
	di			;5ad2   ; sin interrupciones
	ld hl,0560eh		;5ad3   ; "BLACK"
	ld a,(0e165h)		;5ad6   ; su caracter: 1 blanca, 2 negra
	dec a			;5ad9   ; blancas?
	jr nz,pinta_move_now_2		;5ada
	ld de,00005h		;5adc   ; cinco mas alla: "WHITE"
	add hl,de			;5adf
pinta_move_now_2:
	ld de,07a77h		;5ae0   ; primera linea
	ld bc,00005h		;5ae3   ; 5 letras
	call pinta_texto		;5ae6   ; lo escribe
	di			;5ae9   ; sin interrupciones
	ld hl,058d3h		;5aea   ; "MOVE"
	ld de,07a97h		;5aed   ; segunda
	ld c,004h		;5af0   ; 4 letras
	call pinta_texto		;5af2   ; lo escribe
	di			;5af5   ; sin interrupciones
	ld de,07ab7h		;5af6   ; "NOW!", en la tercera
	ld c,004h		;5af9   ; 4 letras
	call pinta_texto		;5afb   ; lo escribe
	di			;5afe   ; sin interrupciones
	xor a			;5aff   ; una espera corta
pinta_move_now_espera:
	dec a			;5b00
	jr nz,pinta_move_now_espera		;5b01
	ei			;5b03   ; interrupciones, otra vez
	ret			;5b04
limpia_pista:
	di			;5b05   ; sin interrupciones
	jp limpia_ventana		;5b06
piensa_con_presupuesto:
	ld hl,03000h		;5b09   ; 0x3000: 12.288 posiciones como mucho
	ld (0e176h),hl		;5b0c   ; la cuenta la lleva 0xBF90
	jp motor_piensa		;5b0f
resto_5b12:		; Sin uso: descontaba 0xE176
	ld hl,(0e176h)		;5b12   ; posiciones que quedan por mirar
	dec hl			;5b15
	ld (0e176h),hl		;5b16   ; posiciones que quedan por mirar
	ld a,h			;5b19
nombre_del_color:		; HL = "BLACK" o "WHITE"
	ld hl,0560eh		;5b1a   ; "BLACK"
	ld a,(0e165h)		;5b1d   ; su caracter: 1 blanca, 2 negra
	dec a			;5b20
	ret nz			;5b21   ; negras
	ld de,00005h		;5b22   ; cinco mas alla
	add hl,de			;5b25
	ret			;5b26
resto_5b27:		; Sin uso
	ret			;5b27
resto_5b28:		; Sin uso
	call pinta_texto		;5b28   ; lo escribe
	ei			;5b2b   ; interrupciones, otra vez
	ret			;5b2c
pinta_player_dos:
	ld hl,058ech		;5b2d   ; "PLAYER"
	ld de,079f7h		;5b30   ; abajo
	ld bc,00006h		;5b33   ; 6 letras
	call pinta_texto		;5b36   ; lo escribe
	di			;5b39   ; sin interrupciones
	ld de,07957h		;5b3a   ; detras van "CPU" y tres blancos, arriba
	ld c,006h		;5b3d   ; 6 letras
	jp pinta_texto		;5b3f   ; lo escribe

; ----------------------------------------------------------------------
; ===== EL RELOJ DE LAS PARTIDAS DE DOS =====
; ----------------------------------------------------------------------
reloj:		; Cuanto lleva pensando el que mueve, en minutos y segundos
	ld a,(0ed1eh)		;5b42   ; se esta pintando una ficha?
	or a			;5b45   ; es cero?
	ret nz			;5b46   ; si: este cuadro no cuenta
	ld hl,0e1c0h		;5b47   ; cuadros que faltan para el segundo
	dec (hl)			;5b4a
	ret nz			;5b4b
	ld (hl),03ch		;5b4c   ; 60: en un MSX a 50 Hz el reloj atrasa
	ld hl,0e1c2h		;5b4e   ; segundos, en BCD
	ld a,(hl)			;5b51
	add a,001h		;5b52
	daa			;5b54   ; en decimal
	ld (hl),a			;5b55
	cp 060h		;5b56   ; un minuto?
	jp nz,reloj_pinta		;5b58
	ld (hl),000h		;5b5b
	dec hl			;5b5d
	ld a,(hl)			;5b5e   ; minutos
	add a,001h		;5b5f
	daa			;5b61   ; en decimal
	ld (hl),a			;5b62
	cp 060h		;5b63   ; una hora?
	jp nz,reloj_avisa_minuto		;5b65
	ld (hl),000h		;5b68   ; vuelta a cero
	ld b,005h		;5b6a   ; y el aviso, cinco veces
reloj_avisa_hora:
	push bc			;5b6c
	call aviso_del_reloj		;5b6d
	call calla_psg		;5b70   ; silencio
	pop bc			;5b73
	djnz reloj_avisa_hora		;5b74   ; el siguiente
	jp reloj_pinta		;5b76
reloj_avisa_minuto:
	call aviso_del_reloj		;5b79   ; un aviso por minuto
	call calla_psg		;5b7c   ; silencio
reloj_pinta:
	ld a,001h		;5b7f   ; que nadie escriba a la vez
	ld (0ed1fh),a		;5b81   ; escribiendo el reloj
	di			;5b84   ; sin interrupciones
	ld hl,0e1c1h		;5b85   ; los minutos
	ld de,0e1c4h		;5b88   ; donde se arman las cinco letras
	call dos_cifras		;5b8b
	cp 030h		;5b8e   ; las decenas, si son cero
	jp nz,reloj_pinta_2		;5b90
	xor a			;5b93   ; se quitan
	ld (de),a			;5b94
reloj_pinta_2:
	inc de			;5b95
	inc de			;5b96   ; dos columnas
	inc hl			;5b97
	ld a,03ah		;5b98   ; ":"
	ld (de),a			;5b9a
	inc de			;5b9b
	inc de			;5b9c   ; dos columnas
	call dos_cifras		;5b9d   ; los segundos
	ld hl,0e1c3h		;5ba0
	ld de,078b9h		;5ba3   ; debajo de "TIME"
	ld bc,00005h		;5ba6   ; 5 letras
	call copia_a_vram		;5ba9
	di			;5bac   ; sin interrupciones
	xor a			;5bad   ; cero
	ld (0ed1fh),a		;5bae   ; libre
	ret			;5bb1
dos_cifras:		; Un numero BCD, en dos letras: primero las unidades
	ld a,(hl)			;5bb2
	push af			;5bb3   ; A, a salvo
	and 00fh		;5bb4
	add a,030h		;5bb6   ; en letra
	ld (de),a			;5bb8
	dec de			;5bb9
	pop af			;5bba   ; A, otra vez
	srl a		;5bbb   ; las decenas
	srl a		;5bbd
	srl a		;5bbf
	srl a		;5bc1
	add a,030h		;5bc3
	ld (de),a			;5bc5
	ret			;5bc6

; ----------------------------------------------------------------------
; ===== PLAY BACK? =====
; ----------------------------------------------------------------------
menu_repetir:		; "PLAY BACK? NO / YES". Si nadie contesta, vuelve al titulo
	ld a,001h		;5bc7
	ld (0e1c8h),a		;5bc9   ; valen los dos mandos
	call limpia_ventana		;5bcc   ; ventana limpia
	di			;5bcf   ; sin interrupciones
	ld hl,05c61h		;5bd0   ; el texto
	call pinta_lista		;5bd3
	di			;5bd6   ; sin interrupciones
	ld bc,00a00h		;5bd7   ; diez vueltas; C = 0, "NO"
menu_repetir_vuelta:
	push bc			;5bda
	ld hl,00480h		;5bdb   ; 1.152 lecturas por vuelta
menu_repetir_mira:
	push hl			;5bde
	call mira_mandos		;5bdf   ; los mandos, sin esperar a la interrupcion
	ld a,(0e1fdh)		;5be2   ; tecla del jugador 1
	cp 005h		;5be5   ; boton
	jp z,menu_repetir_elegido		;5be7
	cp 014h		;5bea   ; arriba
	jp z,menu_repetir_no		;5bec
	cp 015h		;5bef   ; abajo
	jp nz,menu_repetir_sigue		;5bf1
	pop hl			;5bf4
	pop bc			;5bf5
	xor a			;5bf6   ; estaba en "NO"?
	cp c			;5bf7
	push bc			;5bf8
	push hl			;5bf9
	jp nz,menu_repetir_sigue		;5bfa
	call pitido		;5bfd   ; el pitido de elegir
	call calla_psg		;5c00   ; silencio
	ld de,07ab7h		;5c03   ; borra el puntero de "NO"
	xor a			;5c06   ; cero
	call pinta_letra		;5c07   ; a la pantalla
	di			;5c0a   ; sin interrupciones
	ld de,07ad7h		;5c0b   ; y lo pone en "YES"
	ld a,040h		;5c0e   ; el puntero
	call pinta_letra		;5c10   ; a la pantalla
	di			;5c13   ; sin interrupciones
	pop hl			;5c14
	pop bc			;5c15
	ld c,001h		;5c16   ; C = 1: "YES"
	push bc			;5c18
	jp menu_repetir_cuenta		;5c19
menu_repetir_no:
	pop hl			;5c1c
	pop bc			;5c1d
	xor a			;5c1e   ; cero
	cp c			;5c1f
	push bc			;5c20
	push hl			;5c21
	jp z,menu_repetir_sigue		;5c22   ; ya estaba en "NO"
	call pitido		;5c25   ; el pitido de elegir
	call calla_psg		;5c28   ; silencio
	ld de,07ad7h		;5c2b   ; borra el puntero de "YES"
	xor a			;5c2e   ; cero
	call pinta_letra		;5c2f   ; a la pantalla
	di			;5c32   ; sin interrupciones
	ld de,07ab7h		;5c33   ; y lo pone en "NO"
	ld a,040h		;5c36   ; el puntero
	call pinta_letra		;5c38   ; a la pantalla
	di			;5c3b   ; sin interrupciones
	pop hl			;5c3c
	pop bc			;5c3d
	ld c,000h		;5c3e
	push bc			;5c40
	jp menu_repetir_cuenta		;5c41
menu_repetir_sigue:
	pop hl			;5c44
menu_repetir_cuenta:
	dec hl			;5c45
	ld a,h			;5c46
	or l			;5c47
	jp nz,menu_repetir_mira		;5c48
	pop bc			;5c4b
	djnz menu_repetir_vuelta		;5c4c   ; el siguiente
	jp vuelve_al_titulo		;5c4e   ; se acabo el tiempo: al titulo
menu_repetir_elegido:
	call pitido		;5c51   ; el pitido de elegir
	call calla_psg		;5c54   ; silencio
	pop hl			;5c57
	pop bc			;5c58
	xor a			;5c59   ; cero
	cp c			;5c5a
	jp z,vuelve_al_titulo		;5c5b   ; "NO": al titulo
	jp repite_partida		;5c5e   ; "YES"

; ----------------------------------------------------------------------
; DATOS lista_play_back: Direccion, longitud y letras: "PLAY", "BACK?", el
;   puntero con "NO" y "YES". Acaba en FF
;   0x5c61..0x5c81  (32 bytes)
DATA_lista_play_back:
	defw 00278h,00004h	; 5c61
	defb 050h,04ch,041h,059h	; 5c65
	defw 00298h,00005h	; 5c69
	defb 042h,041h,043h,04bh,03fh	; 5c6d
	defw 002b7h,00003h	; 5c72
	defb 040h,04eh,04fh	; 5c76
	defw 002d8h,00003h	; 5c79
	defb 059h,045h,053h	; 5c7d
	defb 0ffh	; 5c80

; ======================================================================
; CODIGO 0x5c81..0x5df4  (371 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LAS TECLAS F =====
; ----------------------------------------------------------------------
tecla_f:
	ld a,(0e160h)		;5c81   ; estado de la partida
	bit 7,a		;5c84   ; hay una pista a la vista?
	jp z,tecla_f_2		;5c86
	bit 6,a		;5c89   ; y un F2 ya gastado?
	jp nz,tecla_f_nada		;5c8b
	bit 7,a		;5c8e   ; con una pista a la vista no vale ninguna de las dos
	jp nz,tecla_f_nada		;5c90
tecla_f_2:
	call limpia_ventana		;5c93   ; ventana limpia
	di			;5c96   ; sin interrupciones
	call pitido		;5c97   ; el pitido de elegir
	call calla_psg		;5c9a   ; silencio
	ld a,(0ed14h)		;5c9d   ; cual de las tres
	ld b,a			;5ca0
	xor a			;5ca1   ; cero
	ld (0ed14h),a		;5ca2   ; y se da por atendida
	bit 5,b		;5ca5   ; bit 5: F1
	jp nz,pista		;5ca7
	bit 6,b		;5caa   ; bit 6: F2
	jp nz,deshace		;5cac
tecla_f_nada:
	xor a			;5caf   ; cero
	ld (0e1a1h),a		;5cb0   ; lo pulsado por el jugador 1
	ld (0e1a2h),a		;5cb3   ; lo pulsado por el jugador 2
	ld (0ed14h),a		;5cb6   ; teclas F pulsadas
	jp pide_jugada_bucle		;5cb9   ; a seguir eligiendo casilla
resto_menu_f:		; Sin uso: un menu "SELECT: HINT / CANCEL" que se abria con una sola tecla. Lo sustituyen F1 y F2
	ld hl,05e04h		;5cbc
	call resto_5f97		;5cbf
	ld c,000h		;5cc2
resto_menu_f_otra:
	push bc			;5cc4
resto_menu_f_espera:
	call espera_boton_nuevo		;5cc5
	cp 004h		;5cc8   ; tecla F?
	jp z,resto_menu_f_elige		;5cca
	cp 005h		;5ccd   ; boton?
	jp z,resto_menu_f_elige		;5ccf
	cp 014h		;5cd2   ; arriba?
	jp z,resto_menu_f_mueve		;5cd4
	cp 015h		;5cd7   ; abajo?
	jp nz,resto_menu_f_espera		;5cd9
resto_menu_f_mueve:
	pop bc			;5cdc
	ld b,a			;5cdd
	cp 014h		;5cde   ; arriba?
	jp z,resto_menu_f_arriba		;5ce0
	xor a			;5ce3   ; cero
	cp c			;5ce4
	jp nz,resto_menu_f_otra		;5ce5
resto_menu_f_baja:
	push bc			;5ce8
	ld a,b			;5ce9
	push af			;5cea   ; A, a salvo
	call pitido		;5ceb   ; el pitido de elegir
	call calla_psg		;5cee   ; silencio
	pop af			;5cf1   ; A, otra vez
	cp 014h		;5cf2   ; arriba?
	jp z,resto_menu_f_sube		;5cf4
	ld de,07ab7h		;5cf7   ; ventana, tercera linea
	xor a			;5cfa   ; cero
	call pinta_letra		;5cfb   ; a la pantalla
	di			;5cfe   ; sin interrupciones
	ld de,07ad7h		;5cff   ; ventana, cuarta linea
	ld a,040h		;5d02   ; el puntero
	call pinta_letra		;5d04   ; a la pantalla
	di			;5d07   ; sin interrupciones
	pop bc			;5d08
	ld c,001h		;5d09
	jp resto_menu_f_otra		;5d0b
resto_menu_f_arriba:
	xor a			;5d0e   ; cero
	cp c			;5d0f
	jp z,resto_menu_f_otra		;5d10
	jp resto_menu_f_baja		;5d13
resto_menu_f_sube:
	ld de,07ad7h		;5d16   ; ventana, cuarta linea
	xor a			;5d19   ; cero
	call pinta_letra		;5d1a   ; a la pantalla
	di			;5d1d   ; sin interrupciones
	ld de,07ab7h		;5d1e   ; ventana, tercera linea
	ld a,040h		;5d21   ; el puntero
	call pinta_letra		;5d23   ; a la pantalla
	di			;5d26   ; sin interrupciones
	pop bc			;5d27
	ld c,000h		;5d28
	jp resto_menu_f_otra		;5d2a
resto_menu_f_elige:
	push af			;5d2d   ; A, a salvo
	call pitido		;5d2e   ; el pitido de elegir
	call calla_psg		;5d31   ; silencio
	pop af			;5d34   ; A, otra vez
	cp 004h		;5d35   ; tecla F?
	pop bc			;5d37
	jp z,sigue_eligiendo		;5d38
	xor a			;5d3b   ; cero
	cp c			;5d3c
	jp z,pista		;5d3d
	jp deshace		;5d40
es_boton:		; Z si (HL) es 10, una tecla F, o 20, el boton
	ld a,010h		;5d43
	cp (hl)			;5d45
	ret z			;5d46
	ld a,020h		;5d47
	cp (hl)			;5d49
	ret			;5d4a
boton_del_dos:
	inc hl			;5d4b
	cp (hl)			;5d4c   ; 20, que es lo que queda en A
	jp z,titulo_dos_jugadores		;5d4d
	ld a,010h		;5d50   ; o 10
	cp (hl)			;5d52
	jp z,titulo_dos_jugadores		;5d53
	ret			;5d56
pinta_texto:		; BC letras de HL en la direccion DE de la pantalla
	di			;5d57   ; sin interrupciones
	call copia_a_vram		;5d58
	di			;5d5b   ; sin interrupciones
	ret			;5d5c
pinta_letra:		; La letra A en la direccion DE
	di			;5d5d   ; sin interrupciones
	call pon_vram		;5d5e   ; a la pantalla
	di			;5d61   ; sin interrupciones
	ret			;5d62
pregunta_cambiar:		; "MOVE CHANGE? NO / YES". Acarreo = "YES"
	call limpia_ventana		;5d63   ; ventana limpia
	di			;5d66   ; sin interrupciones
	call pinta_pregunta		;5d67   ; la pregunta
	xor a			;5d6a   ; empieza en "NO"
pregunta_bucle:
	push af			;5d6b   ; A, a salvo
	call espera_mando		;5d6c
	ld a,(0e173h)		;5d6f   ; la ultima tecla
	cp 005h		;5d72   ; boton
	jr z,pregunta_fin		;5d74
	pop af			;5d76   ; A, otra vez
	call pregunta_mueve		;5d77
	jr pregunta_bucle		;5d7a
pregunta_fin:
	pop af			;5d7c   ; A, otra vez
	ret			;5d7d
pregunta_mueve:
	ld a,(0e173h)		;5d7e   ; la ultima tecla
	push af			;5d81   ; A, a salvo
	cp 014h		;5d82   ; arriba
	jr nz,pregunta_abajo		;5d84
	pop af			;5d86   ; A, otra vez
	ret nc			;5d87   ; ya estaba en "NO"
	xor a			;5d88   ; cero
	ld de,07ad7h		;5d89   ; borra el puntero de "YES"
	call pinta_letra		;5d8c   ; a la pantalla
	di			;5d8f   ; sin interrupciones
	ld a,040h		;5d90   ; el puntero
	ld de,07ab7h		;5d92   ; y lo pone en "NO"
	call pinta_letra		;5d95   ; a la pantalla
	di			;5d98   ; sin interrupciones
	call pitido		;5d99   ; el pitido de elegir
	call calla_psg		;5d9c   ; silencio
	xor a			;5d9f   ; cero
	ret			;5da0
pregunta_abajo:
	cp 015h		;5da1   ; abajo?
	jr nz,pregunta_fin		;5da3
	pop af			;5da5   ; A, otra vez
	ret c			;5da6   ; ya estaba en "YES"
	xor a			;5da7   ; cero
	ld de,07ab7h		;5da8   ; borra el puntero de "NO"
	call pinta_letra		;5dab   ; a la pantalla
	di			;5dae   ; sin interrupciones
	ld a,040h		;5daf   ; el puntero
	ld de,07ad7h		;5db1   ; y lo pone en "YES"
	call pinta_letra		;5db4   ; a la pantalla
	di			;5db7   ; sin interrupciones
	call pitido		;5db8   ; el pitido de elegir
	call calla_psg		;5dbb   ; silencio
	scf			;5dbe   ; acarreo: "YES"
	ret			;5dbf
pinta_pregunta:
	ld hl,058b9h		;5dc0   ; "MOVE"
	ld de,07a77h		;5dc3   ; ventana, primera linea
	ld bc,00004h		;5dc6   ; 4 letras
	call pinta_texto		;5dc9   ; lo escribe
	di			;5dcc   ; sin interrupciones
	ld hl,05df7h		;5dcd   ; "CHANGE?"
	ld c,007h		;5dd0   ; 7 letras
	ld de,07a97h		;5dd2   ; ventana, segunda linea
	call pinta_texto		;5dd5   ; lo escribe
	di			;5dd8   ; sin interrupciones
	ld de,07ab7h		;5dd9   ; el puntero y "NO"
	ld c,003h		;5ddc   ; 3 letras
	call pinta_texto		;5dde   ; lo escribe
	di			;5de1   ; sin interrupciones
	ld de,07ad8h		;5de2   ; "YES"
	ld c,003h		;5de5   ; 3 letras
	call pinta_texto		;5de7   ; lo escribe
	di			;5dea   ; sin interrupciones
	ret			;5deb
recuadro_si_se_mueve:
	ld a,(0e173h)		;5dec   ; la ultima tecla
	or a			;5def   ; no se ha pulsado nada
	ret z			;5df0
	jp recuadro		;5df1

; ----------------------------------------------------------------------
; DATOS texto_a1: "A-1"
;   0x5df4..0x5df7  (3 bytes)
DATA_texto_a1:
	defb 041h,02dh,031h	; 5df4

; ----------------------------------------------------------------------
; DATOS textos_change: "CHANGE?", el puntero con "NO" y "YES"
;   0x5df7..0x5e04  (13 bytes)
DATA_textos_change:
	defb 043h,048h,041h,04eh,047h,045h,03fh	; 5df7
	defb 040h,04eh,04fh	; 5dfe
	defb 059h,045h,053h	; 5e01

; ----------------------------------------------------------------------
; DATOS lista_menu_f: Solo la lee el menu sin uso de 0x5CBC: "SELECT", el
;   puntero con "HINT" y "CANCEL"
;   0x5e04..0x5e22  (30 bytes)
DATA_lista_menu_f:
	defw 00277h,00006h	; 5e04
	defb 053h,045h,04ch,045h,043h,054h	; 5e08
	defw 002b7h,00005h	; 5e0e
	defb 040h,048h,049h,04eh,054h	; 5e12
	defw 002d8h,00006h	; 5e17
	defb 043h,041h,04eh,043h,045h,04ch	; 5e1b
	defb 0ffh	; 5e21

; ======================================================================
; CODIGO 0x5e22..0x5e62  (64 bytes)
; ======================================================================


aviso_del_reloj:		; Cuatro pasos de musica
	ld hl,0517eh		;5e22
	ld b,004h		;5e25
L_5E27:
	call toca_una_voz		;5e27
	jp calla_psg		;5e2a   ; silencio
resto_5e2d:		; Sin uso: lo que queda de un bucle de espera
	ld bc,0ff06h		;5e2d
L_5E30:
	djnz L_5E30		;5e30   ; el siguiente
	pop bc			;5e32
	djnz L_5E27		;5e33   ; el siguiente
	ret			;5e35
repite_marcador:
	bit 1,l		;5e36   ; dos jugadores?
	jr z,repite_marcador_uno		;5e38
	set 3,l		;5e3a   ; empieza el de arriba
	jr repite_marcador_2		;5e3c
repite_marcador_uno:
	res 3,l		;5e3e
repite_marcador_2:
	set 6,h		;5e40   ; bit 6 de 0xE161
	ret			;5e42
repite_vuelve:
	ld hl,0e160h		;5e43   ; estado de la partida
	bit 1,(hl)		;5e46   ; un jugador: nada
	ret z			;5e48
	ld a,(0e165h)		;5e49   ; su caracter: 1 blanca, 2 negra
	dec a			;5e4c   ; blancas, abajo
	ret nz			;5e4d
	ld a,008h		;5e4e   ; negras: bit 3, arriba
	or (hl)			;5e50
	ld (hl),a			;5e51
	ret			;5e52
centro_y_time:
	jp centro_y_time_2		;5e53
pinta_time_mal:		; "TIME" en 0x9597. El sitio es 0x7897: en la VRAM cae en 0x1597, dentro de los dibujos de los caracteres B2 y B3
	ld hl,059d2h		;5e56   ; "TIME"
	ld de,09597h		;5e59   ; la VRAM solo mira 14 bits: 0x1597
	ld bc,00005h		;5e5c   ; 5 letras
	jp pinta_texto		;5e5f   ; lo escribe

; ----------------------------------------------------------------------
; DATOS suelto_5e62: Un FF suelto
;   0x5e62..0x5e63  (1 bytes)
DATA_suelto_5e62:
	defb 0ffh	; 5e62

; ======================================================================
; CODIGO 0x5e63..0x5e6a  (7 bytes)
; ======================================================================


prepara_vdp_y_cuenta:
	call prepara_vdp		;5e63
	ld bc,007d0h		;5e66   ; 2.001 bytes de RAM que borrar
	ret			;5e69

; ----------------------------------------------------------------------
; DATOS sueltos_5e6a: E5, FF y FF
;   0x5e6a..0x5e6d  (3 bytes)
DATA_sueltos_5e6a:
	defb 0e5h,0ffh,0ffh	; 5e6a

; ======================================================================
; CODIGO 0x5e6d..0x5e9f  (50 bytes)
; ======================================================================


limpia_y_sigue:		; Tabla de nombres, sprites y el principio de la RAM, a cero
	di			;5e6d   ; sin interrupciones
	ld de,07800h		;5e6e   ; la tabla de nombres
	ld bc,00300h		;5e71
limpia_y_sigue_bucle:
	xor a			;5e74   ; cero
	call pon_vram		;5e75   ; a la pantalla
	di			;5e78   ; sin interrupciones
	inc de			;5e79
	dec bc			;5e7a
	ld a,b			;5e7b
	or c			;5e7c
	jr nz,limpia_y_sigue_bucle		;5e7d
	ld sp,0efc0h		;5e7f   ; la pila, otra vez
	call borra_atributos		;5e82
	ld hl,0e178h		;5e85   ; atributos del primer sprite
	ld de,05c00h		;5e88   ; 0x1C00
	ld bc,00008h		;5e8b   ; 8 letras
	call copia_a_vram		;5e8e
	di			;5e91   ; sin interrupciones
	ld a,0c0h		;5e92   ; nadie usa este A
	ld b,006h		;5e94   ; ni este B: lo pisa la linea siguiente
	ld bc,00200h		;5e96   ; 0x201 bytes desde 0xE000
	call borra_ram		;5e99
	jp presentacion_2		;5e9c

; ----------------------------------------------------------------------
; DATOS suelto_5e9f: Un FF suelto
;   0x5e9f..0x5ea0  (1 bytes)
DATA_suelto_5e9f:
	defb 0ffh	; 5e9f

; ======================================================================
; CODIGO 0x5ea0..0x609b  (507 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== PASAR, Y UN MENU AL QUE NO SE LLEGA =====
; ----------------------------------------------------------------------
pasa_o_tecla_f:
	cp 005h		;5ea0   ; boton: juega el ordenador
	jp z,turno_del_otro		;5ea2
	jp menu_al_pasar_nivel		;5ea5
menu_al_pasar:		; Sin uso en la practica: un menu con una tecla F cuando toca pasar. 0x604D exige ver el boton en dos lecturas seguidas y 0x7D71 solo da la tecla F una vez de cada 64
	bit 1,(hl)		;5ea8   ; dos jugadores: no hay menu
	jp nz,pasa_espera		;5eaa
	cp 004h		;5ead   ; no es una tecla F
	jp nz,pasa_espera		;5eaf
	call limpia_ventana		;5eb2   ; ventana limpia
	di			;5eb5   ; sin interrupciones
	ld hl,06616h		;5eb6   ; y la direccion del texto esta mal: 0x6616 es relleno (FF en la otra version)
	call pinta_lista		;5eb9
	di			;5ebc   ; sin interrupciones
	ld b,000h		;5ebd   ; B = 0: la primera opcion
menu_al_pasar_bucle:
	push bc			;5ebf
	call espera_mando		;5ec0
	ld a,(0e173h)		;5ec3   ; la ultima tecla
	cp 004h		;5ec6   ; otra vez la tecla F: lo cierra
	jp nz,menu_al_pasar_boton		;5ec8
	pop bc			;5ecb
menu_al_pasar_cierra:
	ld a,055h		;5ecc   ; que no vuelvan a sonar los pitidos de pasar
	ld (0e1c9h),a		;5ece   ; 55 = no repetir los pitidos de pasar
	jp turno_humano		;5ed1
menu_al_pasar_boton:
	cp 005h		;5ed4   ; boton?
	jp nz,menu_al_pasar_arriba		;5ed6
	pop bc			;5ed9
	bit 0,b		;5eda   ; la segunda opcion?
	jp nz,deshace_al_pasar		;5edc
	ld hl,0e028h		;5edf   ; periodo 0x080
	call nota_corta		;5ee2   ; suena
	ld a,020h		;5ee5   ; la espera no mira este 20
	call espera_larga		;5ee7
	call calla_psg		;5eea   ; silencio
	jp menu_al_pasar_cierra		;5eed
menu_al_pasar_arriba:
	cp 014h		;5ef0   ; arriba?
	jp nz,menu_al_pasar_abajo		;5ef2
	pop bc			;5ef5
	bit 0,b		;5ef6
	jp z,menu_al_pasar_bucle		;5ef8
	xor a			;5efb   ; cero
	ld de,097d7h		;5efc   ; tambien mal: 0x97D7 cae en los dibujos, no en la pantalla
	call pinta_letra		;5eff   ; a la pantalla
	di			;5f02   ; sin interrupciones
	ld a,040h		;5f03   ; el puntero
	ld de,097b7h		;5f05   ; lo mismo
	call pinta_letra		;5f08   ; a la pantalla
	ld b,000h		;5f0b
menu_al_pasar_pitido:
	push bc			;5f0d
	call pitido		;5f0e   ; el pitido de elegir
	call calla_psg		;5f11   ; silencio
	pop bc			;5f14
	jp menu_al_pasar_bucle		;5f15
menu_al_pasar_abajo:
	cp 015h		;5f18   ; abajo?
	jp nz,menu_al_pasar_sigue		;5f1a
	pop bc			;5f1d
	bit 0,b		;5f1e
	jp nz,menu_al_pasar_bucle		;5f20
	xor a			;5f23   ; cero
	ld de,097b7h		;5f24   ; y aqui
	call pinta_letra		;5f27   ; a la pantalla
	di			;5f2a   ; sin interrupciones
	ld a,040h		;5f2b
	ld de,097d7h		;5f2d   ; y aqui
	ld b,001h		;5f30
	jp menu_al_pasar_pinta		;5f32
menu_al_pasar_sigue:
	pop bc			;5f35
	jp menu_al_pasar_bucle		;5f36
menu_al_pasar_pinta:
	call pinta_letra		;5f39   ; a la pantalla
	di			;5f3c   ; sin interrupciones
	jp menu_al_pasar_pitido		;5f3d
suena_al_pasar:
	ld a,(0e1c9h)		;5f40   ; 55 = no repetir los pitidos de pasar
	cp 055h		;5f43   ; se viene de cerrar aquel menu?
	ld a,000h		;5f45
	ld (0e1c9h),a		;5f47   ; 55 = no repetir los pitidos de pasar
	ret z			;5f4a
	jp suena_pasa		;5f4b
centro_y_time_2:
	call pinta_centro		;5f4e
	ld hl,0e160h		;5f51   ; estado de la partida
	bit 1,(hl)		;5f54   ; un jugador: sin reloj
	ret z			;5f56
	jp pinta_time_mal		;5f57
deshace_al_pasar:		; La segunda opcion de ese menu: volver atras
	ld hl,00101h		;5f5a   ; el cursor, a A-1
	ld (0e169h),hl		;5f5d   ; columna del cursor
	ld a,(0e165h)		;5f60   ; su caracter: 1 blanca, 2 negra
	xor 003h		;5f63   ; el otro color
	ld (0e165h),a		;5f65   ; su caracter: 1 blanca, 2 negra
	ld hl,0e160h		;5f68   ; estado de la partida
	set 5,(hl)		;5f6b   ; bit 5: hay cursor
	jp deshace_al_pasar_2		;5f6d
resto_5f70:		; Sin uso
	xor a			;5f70   ; cero
	ld (0e1c8h),a		;5f71   ; 1 = en el menu de repetir
	jp L_40F8		;5f74
sigue_eligiendo:		; De vuelta de F1 o F2
	call guarda_gancho		;5f77
	call limpia_ventana		;5f7a   ; ventana limpia
	di			;5f7d   ; sin interrupciones
	call pinta_move_now		;5f7e
	call repone_gancho		;5f81
	jp pide_jugada_bucle		;5f84   ; sin tocar el reloj ni el cursor
menu_al_pasar_nivel:
	ld b,a			;5f87
	ld a,(0e174h)		;5f88   ; nivel, de 1 a 8
	cp 004h		;5f8b   ; del 4 en adelante, nada
	jp nc,pasa_espera		;5f8d
	ld a,b			;5f90
	ld hl,0e160h		;5f91   ; estado de la partida
	jp menu_al_pasar		;5f94
resto_5f97:		; Sin uso: pintaba una lista de textos
	di			;5f97   ; sin interrupciones
	call pinta_lista		;5f98
	ei			;5f9b   ; interrupciones, otra vez
	ld a,010h		;5f9c
	ld (0e1ceh),a		;5f9e   ; botones ya vistos
	ret			;5fa1
espera_boton_nuevo:		; Hasta que se pulse algo que no estuviera ya pulsado
	call lee_dos_veces		;5fa2
	ld a,(0e1ceh)		;5fa5   ; lo que habia
	push af			;5fa8   ; lo que hay ahora
	ld hl,0e1cfh		;5fa9   ; botones de ahora
	ld a,(hl)			;5fac
	ld (0e1ceh),a		;5fad   ; botones ya vistos
	pop af			;5fb0   ; A, otra vez
	xor (hl)			;5fb1   ; lo que ha cambiado
	and (hl)			;5fb2   ; y esta pulsado
	or a			;5fb3   ; es cero?
	jr z,espera_boton_nuevo		;5fb4
	jp bit_a_tecla		;5fb6   ; a codigo
deshace_al_pasar_2:
	ld de,09717h		;5fb9   ; mal tambien: el marcador es 0x7A17
	ld a,(0e165h)		;5fbc   ; su caracter: 1 blanca, 2 negra
	dec a			;5fbf
	jp nz,deshace_al_pasar_3		;5fc0
	ld de,09677h		;5fc3   ; y este 0x7977
deshace_al_pasar_3:
	ld hl,05df4h		;5fc6   ; "A-1"
	ld bc,00003h		;5fc9   ; 3 letras
	call pinta_texto		;5fcc   ; lo escribe
	di			;5fcf   ; sin interrupciones
	call recuadro		;5fd0
	di			;5fd3   ; sin interrupciones
	jp deshace		;5fd4   ; a deshacer
pon_recuadro:
	di			;5fd7   ; sin interrupciones
	call calcula_recuadro		;5fd8
	ei			;5fdb   ; interrupciones, otra vez
	ret			;5fdc
espera_larga:		; 61.440 vueltas, unos 0,45 segundos
	ld hl,0f000h		;5fdd
espera_larga_bucle:
	dec hl			;5fe0
	ld a,h			;5fe1
	or l			;5fe2
	jp nz,espera_larga_bucle		;5fe3
	ret			;5fe6
apunta_pulsado:		; Lo que ya esta pulsado al entrar no cuenta
	di			;5fe7   ; sin interrupciones
	call lee_con_antirrebote		;5fe8
	ld a,(0e1a1h)		;5feb   ; lo pulsado por el jugador 1
	ld (0e1ceh),a		;5fee   ; botones ya vistos
	ei			;5ff1   ; interrupciones, otra vez
	ret			;5ff2
espera_menu:		; Espera una tecla nueva en los menus de nivel y color. A = codigo
	di			;5ff3   ; sin interrupciones
espera_menu_bucle:
	call lee_con_antirrebote		;5ff4
	ld a,(0e1a1h)		;5ff7   ; lo pulsado por el jugador 1
	ld b,a			;5ffa
	ld a,(0e1ceh)		;5ffb   ; lo que habia, solo botones
	and 030h		;5ffe
	xor b			;6000   ; lo que ha cambiado y esta pulsado
	and 030h		;6001
	and b			;6003
	jp z,espera_menu_cruceta		;6004   ; ningun boton nuevo
espera_menu_listo:
	call bit_a_tecla		;6007
	ld a,(0e1a1h)		;600a   ; lo pulsado por el jugador 1
	ld (0e1ceh),a		;600d   ; botones ya vistos
	ld a,(de)			;6010   ; el codigo, que esta en la tabla
	ei			;6011   ; interrupciones, otra vez
	ret			;6012
espera_menu_cruceta:
	ld a,(0e1a1h)		;6013   ; lo pulsado por el jugador 1
	and 00fh		;6016   ; con la cruceta apretada se repite
	jp nz,espera_menu_listo		;6018
	ld a,(0e1a1h)		;601b   ; lo pulsado por el jugador 1
	or a			;601e   ; es cero?
	jp nz,espera_menu_bucle		;601f
	xor a			;6022   ; todo suelto
	ld (0e1ceh),a		;6023   ; botones ya vistos
	jp espera_menu_bucle		;6026
mandos_en_menu:
	ld (0e1e7h),a		;6029   ; cuadros hasta la proxima lectura
	xor a			;602c   ; cero
	ld (0e1d0h),a		;602d   ; 0xE1D0 = 0: solo valen los botones
	ret			;6030
mandos_en_partida:
	ld a,055h		;6031   ; 0xE1D0 = 55: cruceta y botones, por 0xE1FD
	ld (0e1d0h),a		;6033   ; 55 = en la partida; 0 = en un menu
	ret			;6036
reparte_mandos:
	ld a,(0e1d0h)		;6037   ; 55 = en la partida; 0 = en un menu
	or a			;603a   ; es cero?
	jp nz,avisa_tecla		;603b   ; en la partida
	ld hl,(0e1a1h)		;603e   ; en el titulo y los menus
	ld a,h			;6041
	and 030h		;6042   ; solo tecla F y boton
	ld h,a			;6044
	ld a,l			;6045
	and 030h		;6046
	ld l,a			;6048
	ld (0e1a1h),hl		;6049   ; lo pulsado por el jugador 1
	ret			;604c
lee_dos_veces:
	call lee_con_antirrebote		;604d
	call mando_del_que_mueve		;6050
	ld (0e1cfh),a		;6053   ; la primera lectura
	ld b,001h		;6056   ; una mas
lee_dos_veces_bucle:
	push bc			;6058
	call lee_con_antirrebote		;6059
	call mando_del_que_mueve		;605c
	ld hl,0e1cfh		;605f   ; botones de ahora
	and (hl)			;6062   ; solo vale lo que sale en las dos
	ld (hl),a			;6063
	pop bc			;6064
	djnz lee_dos_veces_bucle		;6065   ; el siguiente
	ret			;6067
mando_del_que_mueve:
	ld a,(0e1a1h)		;6068   ; lo pulsado por el jugador 1
	ld hl,0e160h		;606b   ; estado de la partida
	bit 1,(hl)		;606e   ; un jugador: el primero
	ret z			;6070
	bit 3,(hl)		;6071   ; el de arriba?
	ret nz			;6073
	ld a,(0e1a2h)		;6074   ; el segundo mando
	ret			;6077

; ----------------------------------------------------------------------
; ===== PUERTAS AL MOTOR =====
; ----------------------------------------------------------------------
invierte_tablero:		; El tablero cambia de signo: el +1 pasa a ser -1
	di			;6078   ; sin interrupciones
	call m_invierte		;6079
	ret			;607c
jugadas_del_menos:		; Cuantas jugadas tiene el -1
	di			;607d   ; sin interrupciones
	call m_jugadas_menos		;607e
	ret			;6081
pone_menos:		; Pone una ficha -1 y da la vuelta
	di			;6082   ; sin interrupciones
	call m_pone_menos		;6083
	ret			;6086
jugadas_del_mas:		; Cuantas jugadas tiene el +1
	di			;6087   ; sin interrupciones
	call m_jugadas_mas		;6088
	ret			;608b
pone_mas:		; Pone una ficha +1 y da la vuelta
	di			;608c   ; sin interrupciones
	call m_pone_mas		;608d
	ret			;6090
vacia_motor:		; Tablero vacio y libro al principio
	di			;6091   ; sin interrupciones
	call m_vacia		;6092
	ret			;6095
motor_piensa:		; Piensa por el +1
	di			;6096   ; sin interrupciones
	call m_piensa		;6097
	ret			;609a

; ----------------------------------------------------------------------
; DATOS relleno_1: Relleno que el juego no usa: 3.941 bytes sin forma, como
;   los de una memoria sin escribir. En la otra version son todos FF. Dentro
;   cae 0x6616, la direccion equivocada de 0x5EB6
;   0x609b..0x7000  (3941 bytes)
DATA_relleno_1:
	defb 094h,0bfh,090h,095h,090h,000h,0feh,000h,0f1h,000h,0fbh,002h,0f1h,000h,0fah,000h,0f7h,000h,0f7h,050h,0f4h,0fdh,000h,0f7h,000h,0ffh,010h,0fbh,020h,0ffh,000h,0f1h	; 609b  ...................P........ ...
	defb 000h,0ffh,000h,0ffh,000h,0b8h,0bfh,0b0h,0ffh,0b0h,0beh,0b4h,0bbh,030h,0bfh,0bch,0bch,0b8h,0beh,0b6h,0bbh,0bfh,0b0h,0bfh,0b4h,0ffh,090h,0bfh,0b0h,0ffh,090h,0bch	; 60bb  .............0..................
	defb 0b4h,0bfh,0b0h,0ffh,0b8h,000h,0f3h,000h,0f4h,000h,0feh,040h,0f7h,010h,0fbh,054h,0f6h,004h,0feh,000h,0fch,0feh,000h,0feh,040h,0f2h,000h,0f0h,014h,0ffh,000h,0ffh	; 60db  ...........@...T........@.......
	defb 050h,0ffh,000h,0ffh,004h,014h,03fh,018h,011h,010h,015h,014h,01dh,014h,055h,01ch,094h,011h,0dfh,010h,017h,09fh,010h,037h,014h,0b7h,010h,097h,014h,01fh,000h,09fh	; 60fb  P.....?.......U........7........
	defb 014h,07fh,010h,01fh,010h,009h,0ffh,004h,0f3h,000h,0ffh,002h,0f9h,00bh,0fbh,006h,0f3h,000h,0f7h,009h,0d3h,0ffh,002h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0fah	; 611b  ................................
	defb 004h,0ffh,000h,0ffh,002h,081h,0cfh,080h,08dh,084h,08fh,080h,08dh,081h,08fh,084h,0c3h,080h,0cfh,080h,08dh,0cfh,080h,08dh,080h,09fh,080h,0cfh,080h,0cfh,080h,0cfh	; 613b  ................................
	defb 080h,0cfh,080h,0cfh,081h,002h,0ffh,005h,0fah,000h,0ffh,009h,0fah,005h,0ffh,00bh,0feh,001h,0ffh,001h,0fbh,0ffh,000h,0f7h,002h,0f7h,000h,0ffh,000h,0fbh,00ah,0ffh	; 615b  ................................
	defb 000h,0ffh,004h,0feh,000h,004h,005h,004h,00fh,005h,00fh,004h,005h,004h,00fh,004h,005h,001h,007h,001h,00dh,087h,000h,08fh,000h,00fh,000h,007h,000h,027h,004h,087h	; 617b  .............................'..
	defb 000h,007h,000h,00fh,000h,000h,0f3h,004h,0f3h,000h,0feh,000h,0f0h,000h,0ffh,040h,0f3h,000h,0fbh,000h,0f4h,0ffh,000h,0ffh,000h,0ffh,000h,0fdh,000h,0f7h,020h,0ffh	; 619b  ...............@.............. .
	defb 000h,0ffh,000h,0ffh,000h,0a0h,0eeh,0c0h,0eeh,0c0h,0eeh,0e0h,0efh,0e4h,0ffh,0ech,0e7h,0e0h,0e7h,0e4h,0e7h,0ffh,084h,0efh,0e0h,0efh,0c0h,0efh,0e0h,0e7h,0e0h,0f6h	; 61bb  ................................
	defb 0e0h,0ffh,0e0h,0efh,0c0h,004h,0f7h,004h,0f3h,040h,0feh,080h,0f0h,000h,0f7h,000h,0fah,000h,0ffh,004h,0f3h,0feh,000h,0f6h,004h,0ffh,000h,0f3h,000h,0feh,000h,0f2h	; 61db  .........@......................
	defb 000h,0fbh,010h,0ffh,000h,010h,03eh,010h,01eh,010h,01fh,019h,01bh,010h,01fh,01eh,01fh,010h,01eh,010h,01eh,01fh,010h,01fh,010h,01fh,010h,01fh,010h,0bfh,012h,01eh	; 61fb  ......>.........................
	defb 004h,01fh,010h,09bh,012h,001h,0f7h,000h,0f2h,002h,0ffh,008h,0feh,008h,0f7h,000h,0f1h,000h,0ffh,00ah,0f3h,0fdh,000h,0fbh,004h,0feh,000h,0feh,000h,0ffh,000h,0feh	; 621b  ................................
	defb 000h,0fbh,000h,0fbh,000h,0f0h,0fdh,0f3h,0fbh,0e8h,0fbh,0f3h,0fbh,0f0h,0fbh,0fah,0fbh,0f0h,0fbh,0f2h,0fbh,0ffh,0d2h,0fbh,0f8h,0fbh,0f0h,0f7h,0f0h,0fbh,0f0h,0ffh	; 623b  ................................
	defb 0f2h,0fbh,0f0h,0fbh,0f0h,000h,0ffh,005h,0f2h,002h,0fch,005h,0f2h,004h,0ffh,008h,0f1h,001h,0fbh,000h,0f2h,0ffh,000h,0f7h,000h,0ffh,000h,0f7h,000h,0ffh,001h,0fdh	; 625b  ................................
	defb 000h,0ffh,000h,0fbh,000h,074h,0ffh,0f5h,0f7h,0f0h,0ffh,0f1h,0f7h,0f2h,0f7h,0f0h,0f7h,0f4h,0ffh,0f3h,0f7h,0ffh,0c1h,0f7h,0f4h,0f7h,0c0h,0f7h,0f4h,0ffh,0f0h,0f7h	; 627b  .....t..........................
	defb 0f0h,0ffh,0f0h,0ffh,0f0h,000h,0f7h,004h,0f3h,000h,0f6h,020h,0f0h,000h,0f6h,020h,0f2h,000h,0f7h,050h,0f2h,0f7h,000h,0f7h,000h,0fbh,000h,0f3h,060h,0ffh,000h,0ffh	; 629b  ........... ... ...P........`...
	defb 000h,0feh,000h,0fbh,0c0h,0d2h,0fbh,0dch,0dfh,058h,0deh,0d0h,0dfh,0d0h,0dfh,0d8h,0dfh,0d0h,0dfh,0d8h,0deh,0dfh,0d0h,0feh,0d0h,0dfh,0d4h,0dfh,0d0h,0dfh,0d0h,0dfh	; 62bb  .........X......................
	defb 0d8h,0dfh,0d8h,0dbh,0d0h,004h,0f3h,000h,0f2h,010h,0f3h,000h,0f4h,000h,0ffh,000h,0f0h,000h,0fah,000h,0f1h,0f7h,000h,0feh,000h,0f7h,000h,0f7h,004h,0fch,000h,0f5h	; 62db  ................................
	defb 000h,0f7h,000h,0feh,004h,0e8h,0efh,0e8h,0eeh,0c4h,0efh,0c0h,0edh,0e0h,0eeh,0e0h,0e9h,0e4h,0ffh,0e8h,0eeh,0ffh,0e0h,0ffh,0e8h,0ffh,0e0h,0efh,0e0h,0ffh,0c0h,0efh	; 62fb  ................................
	defb 0e0h,0ffh,0c0h,0ffh,0e0h,000h,0ffh,004h,0e7h,000h,0feh,008h,0f3h,000h,0ffh,00ah,0ffh,001h,0fbh,001h,0cfh,0ffh,000h,0fbh,000h,0f6h,000h,0fbh,001h,0f7h,000h,0fbh	; 631b  ................................
	defb 004h,0fah,000h,0ffh,006h,014h,017h,011h,0b7h,010h,094h,014h,011h,010h,037h,010h,015h,014h,095h,006h,01fh,0bfh,010h,0b7h,010h,017h,010h,016h,010h,077h,010h,017h	; 633b  ..............7..............w..
	defb 014h,03eh,010h,016h,010h,000h,0ffh,004h,0f4h,000h,0ffh,003h,0f7h,000h,0ffh,009h,0fbh,000h,0ffh,001h,0f2h,0ffh,000h,0fbh,002h,0f7h,000h,0fbh,002h,0ffh,001h,0fdh	; 635b  .>..............................
	defb 000h,0ffh,008h,0f6h,000h,0f0h,0feh,0d8h,0f7h,074h,0ffh,0f4h,0f6h,070h,0ffh,0f0h,0f1h,0f0h,0ffh,0f2h,0fdh,0ffh,0c0h,0ffh,0f0h,0ffh,0d0h,0ffh,0f8h,0ffh,0f0h,0feh	; 637b  .........t...p..................
	defb 0f0h,0ffh,0d0h,0ffh,0fch,000h,0f3h,004h,0f3h,000h,0f5h,004h,0f2h,000h,0f2h,000h,0f1h,000h,0fdh,000h,0f2h,0f6h,000h,0fbh,000h,0f6h,000h,0f0h,000h,0f7h,000h,0f0h	; 639b  ................................
	defb 000h,0ffh,000h,0fch,000h,000h,00eh,008h,00eh,000h,04fh,000h,00eh,004h,04fh,00dh,002h,000h,00fh,000h,00eh,08eh,000h,00fh,000h,00fh,000h,04fh,004h,02fh,000h,00fh	; 63bb  ..........O...O............O./..
	defb 000h,00fh,000h,007h,000h,000h,0feh,000h,0f3h,000h,0fah,004h,0f0h,000h,0feh,000h,0f7h,000h,0feh,000h,0f2h,0ffh,000h,0f2h,000h,0fah,000h,0ffh,000h,0f6h,000h,0fbh	; 63db  ................................
	defb 000h,0ffh,000h,0feh,000h,070h,077h,071h,077h,070h,0f7h,077h,077h,070h,077h,070h,073h,074h,077h,060h,077h,07fh,070h,0f7h,070h,0f7h,070h,077h,060h,07fh,070h,076h	; 63fb  .....pwqwp.wwpwpstw`w.p.p.pw`.pv
	defb 070h,07fh,050h,07fh,070h,000h,0fbh,000h,0f3h,000h,0f3h,002h,0ffh,000h,0f3h,000h,0ffh,000h,0ffh,003h,0f3h,0f7h,000h,0ffh,000h,0ffh,000h,0f4h,004h,0ffh,000h,0fbh	; 641b  p.P.p...........................
	defb 000h,0ffh,000h,0feh,000h,0d0h,0d7h,0d4h,0d7h,051h,0d7h,0d0h,0d7h,0d0h,0d7h,0d4h,0d3h,0d0h,0d7h,0d0h,0d7h,0d7h,050h,0d7h,0d4h,0d7h,050h,0d6h,0d0h,0f7h,0d0h,0d7h	; 643b  .........Q............P...P.....
	defb 0d0h,0d7h,050h,0d5h,0d0h,000h,0fdh,005h,0f2h,004h,0fbh,001h,0f3h,000h,0fbh,008h,0f3h,000h,0efh,000h,0f1h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0fdh,000h,0f6h	; 645b  ..P.............................
	defb 000h,0ffh,000h,0fch,000h,0c0h,0cfh,0c4h,0cfh,0c0h,0cfh,0c1h,0c7h,0c0h,0cfh,0c4h,0cfh,0c4h,0cdh,0c4h,0cbh,0efh,0c0h,0c7h,0c0h,0cfh,0c0h,0c7h,0c0h,0dfh,040h,0cfh	; 647b  ..............................@.
	defb 0c4h,0cfh,0c0h,0cfh,0c4h,000h,0feh,084h,0f3h,000h,0feh,000h,0f4h,000h,0fbh,084h,0f7h,000h,0f2h,004h,0feh,0fah,000h,0fbh,000h,0f7h,000h,0f6h,000h,0f7h,000h,0f2h	; 649b  ................................
	defb 000h,0f7h,000h,0f7h,000h,0a0h,0abh,0a8h,0a5h,0a0h,0abh,0a8h,0ebh,0a0h,0adh,0ach,0a3h,0a0h,0ebh,0a8h,0a3h,0ffh,080h,0afh,0a0h,0afh,080h,0abh,0a0h,0abh,0a0h,0b8h	; 64bb  ................................
	defb 0a0h,0afh,0a0h,0abh,0a0h,000h,0fah,004h,0f8h,000h,0f7h,000h,0f5h,000h,0feh,000h,0f7h,004h,0feh,000h,0f4h,0f7h,000h,0fbh,000h,0fdh,004h,0fbh,000h,0f7h,010h,0f3h	; 64db  ................................
	defb 000h,0feh,000h,0f6h,000h,091h,09fh,090h,09fh,095h,09bh,095h,09fh,090h,09fh,095h,0bfh,090h,0dfh,095h,097h,0bfh,090h,0ffh,094h,09fh,090h,09fh,090h,0ffh,010h,0bfh	; 64fb  ................................
	defb 090h,09fh,080h,09bh,098h,000h,0fbh,007h,0fbh,000h,0ffh,002h,0f2h,008h,0ffh,00ah,0f8h,000h,0fdh,002h,0f3h,0ffh,000h,0f3h,002h,0ffh,000h,0fbh,000h,0ffh,000h,0f7h	; 651b  ................................
	defb 000h,0ffh,000h,0fbh,004h,080h,0a7h,080h,0a5h,080h,0a1h,0a3h,0a1h,080h,0e5h,0a0h,0a0h,0a0h,0e7h,0a0h,0a2h,0e5h,080h,0a6h,0a0h,0a7h,0a0h,0a3h,080h,0efh,020h,0a5h	; 653b  .............................. .
	defb 0a0h,0a7h,080h,0a6h,0a0h,000h,0fbh,00bh,0f8h,000h,0ffh,007h,0d2h,000h,0f6h,008h,0f6h,002h,0feh,002h,0f3h,0ffh,002h,0fbh,006h,0ffh,000h,0ffh,000h,0fbh,000h,0feh	; 655b  ................................
	defb 001h,0ffh,000h,0ffh,000h,014h,03eh,01ch,01fh,010h,0deh,010h,017h,014h,01fh,01ch,01fh,010h,03fh,012h,014h,05fh,010h,05fh,018h,03fh,010h,05fh,014h,01fh,010h,0bdh	; 657b  ......>...........?.._._.?._....
	defb 01ch,03fh,010h,05fh,014h,000h,0f5h,000h,0d3h,000h,0ffh,020h,0f0h,000h,0f7h,034h,0f2h,000h,0ffh,040h,0f6h,0fah,000h,0fdh,004h,0ffh,000h,0f3h,040h,0ffh,000h,0f8h	; 659b  .?._....... ...4...@........@...
	defb 010h,0ffh,000h,0f5h,000h,0c4h,0efh,0ceh,0cfh,0cah,0cfh,0cch,0cdh,0c4h,0cfh,0c0h,0cfh,0cah,0dfh,0c4h,0dfh,0efh,0c8h,0cfh,0c0h,0efh,0c8h,0cfh,0c0h,0dfh,0c8h,0cfh	; 65bb  ................................
	defb 0cch,0cfh,0c0h,0cfh,0c4h,000h,0feh,004h,0f9h,000h,0f8h,004h,0f0h,080h,0f2h,004h,0f6h,000h,0fbh,050h,0f0h,0f7h,000h,0ffh,004h,0feh,000h,0fch,080h,0fdh,000h,0f3h	; 65db  ...................P............
	defb 004h,0feh,000h,0fbh,050h,060h,0eah,060h,06ah,060h,06fh,060h,068h,068h,068h,068h,069h,060h,068h,060h,069h,0efh,060h,0e9h,061h,07bh,040h,0efh,060h,06fh,020h,0e8h	; 65fb  ....P`.`j`o`hhhhi`h`i.`.a{@.`o .
	defb 060h,06fh,020h,069h,060h,000h,0ffh,001h,0fah,008h,0fbh,000h,0f2h,001h,0fbh,005h,0d1h,001h,0f8h,000h,0bbh,0ffh,000h,0ffh,001h,0ffh,000h,0ffh,002h,0ffh,001h,0fbh	; 661b  `o i`...........................
	defb 001h,0f7h,000h,0ffh,000h,090h,09fh,092h,09fh,098h,0bfh,091h,09fh,090h,09fh,09ch,09fh,092h,09fh,098h,09fh,09fh,090h,09fh,090h,0bfh,010h,09fh,09ch,09fh,090h,09dh	; 663b  ................................
	defb 094h,0bfh,080h,09fh,090h,000h,0feh,00ch,0f7h,00bh,0ffh,006h,0feh,000h,0ffh,000h,0fbh,000h,0f9h,008h,0fah,0fch,000h,0fbh,000h,0ffh,000h,0e7h,000h,0ffh,000h,0f9h	; 665b  ................................
	defb 002h,0fdh,001h,0f7h,002h,090h,0bah,0b0h,0bbh,0b0h,0bfh,0b0h,0bah,0b0h,0bbh,0b1h,0b8h,010h,0b3h,0b9h,0bbh,0fbh,0b0h,0bbh,0b8h,0bfh,080h,0bah,0b0h,0bbh,030h,0bbh	; 667b  ..............................0.
	defb 010h,0bdh,030h,0bbh,030h,004h,0f7h,004h,0f3h,000h,0f2h,000h,0f1h,001h,0feh,004h,0f3h,000h,0fah,000h,0f6h,0ffh,000h,0fbh,080h,0ffh,000h,0f2h,000h,0ffh,000h,0f3h	; 669b  ..0.0...........................
	defb 000h,0f6h,000h,0fdh,000h,092h,09fh,090h,0b9h,090h,09eh,098h,09dh,090h,09bh,098h,092h,090h,09bh,090h,0bfh,0bfh,090h,0fbh,092h,0bbh,090h,0dbh,090h,09bh,090h,09fh	; 66bb  ................................
	defb 092h,0fbh,090h,09dh,090h,000h,0fdh,000h,0fah,000h,0f7h,008h,0f3h,000h,0f3h,004h,0f6h,040h,0f2h,010h,0f1h,0ffh,000h,0f7h,000h,0ffh,000h,0fah,000h,0ffh,000h,0f6h	; 66db  .................@..............
	defb 000h,0ffh,000h,0f7h,000h,030h,03bh,030h,03fh,030h,039h,030h,039h,030h,03fh,039h,03bh,030h,03bh,030h,07bh,0bfh,030h,03fh,030h,039h,012h,0b9h,030h,07fh,030h,03fh	; 66fb  .....0;0?09090?9;0;0{.0?09..0.0?
	defb 030h,03bh,010h,03bh,030h,000h,0ffh,003h,0f9h,004h,0feh,007h,0feh,000h,0fbh,00ah,0fbh,000h,0feh,004h,0f7h,0ffh,000h,0f7h,000h,0ffh,000h,0ffh,000h,0fah,008h,0ffh	; 671b  0;.;0...........................
	defb 000h,0ffh,002h,0ffh,008h,082h,0c7h,082h,083h,080h,083h,081h,087h,082h,087h,082h,0c3h,080h,083h,082h,083h,097h,000h,087h,080h,0afh,080h,0c3h,080h,093h,080h,0d3h	; 673b  ................................
	defb 080h,087h,080h,087h,080h,000h,0ffh,000h,0fah,000h,0ffh,008h,0f3h,000h,0ffh,001h,0f3h,001h,0fbh,001h,0f3h,0ffh,000h,0ebh,000h,0ffh,000h,0ffh,001h,0ffh,000h,0fbh	; 675b  ................................
	defb 000h,0ffh,000h,0ffh,000h,0d0h,0f9h,0f0h,0fbh,0d0h,0fbh,0f8h,0f9h,0f8h,0fbh,0f0h,0fbh,0f0h,0fdh,0f8h,0fbh,0fbh,0f0h,0f9h,0f0h,0fbh,0f0h,0fbh,0d0h,0ffh,0d0h,0fbh	; 677b  ................................
	defb 0f0h,0fbh,0f0h,0f3h,0f0h,000h,0fbh,000h,0f0h,000h,0fdh,000h,0f7h,000h,0f1h,000h,0f3h,000h,0ffh,000h,0f3h,0ffh,000h,0fbh,000h,0ffh,000h,0f5h,000h,0ffh,000h,0feh	; 679b  ................................
	defb 000h,0f7h,000h,0feh,000h,000h,0ceh,000h,00fh,008h,0cfh,008h,02fh,000h,00fh,000h,08fh,000h,08eh,00ch,00ah,02fh,000h,0cfh,000h,0ffh,004h,0cfh,004h,0dfh,000h,08fh	; 67bb  ............/......../..........
	defb 004h,07dh,000h,01fh,004h,004h,0ffh,004h,0f0h,000h,0f5h,000h,0f6h,000h,0f8h,000h,0f5h,000h,0ffh,000h,0d0h,0fdh,000h,0f5h,000h,0ffh,000h,0f5h,000h,0f7h,000h,0f8h	; 67db  .}..............................
	defb 000h,0ffh,000h,0f5h,000h,000h,085h,000h,084h,000h,0c7h,004h,006h,000h,0c6h,004h,086h,000h,0c7h,004h,086h,09dh,000h,094h,000h,0f7h,000h,0c6h,004h,087h,000h,084h	; 67fb  ................................
	defb 000h,0aeh,000h,085h,000h,000h,0f7h,000h,0bah,000h,0fbh,018h,0f2h,000h,0ffh,004h,0f2h,000h,0ffh,000h,0f2h,0fbh,004h,0fbh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0fbh	; 681b  ................................
	defb 000h,0ffh,000h,0fbh,008h,010h,09eh,010h,012h,010h,01eh,010h,01fh,010h,05fh,016h,01eh,014h,01fh,012h,096h,0dfh,010h,09eh,010h,09fh,010h,01eh,014h,05fh,010h,09eh	; 683b  .............._.............._..
	defb 010h,0dfh,010h,09eh,010h,000h,0feh,000h,0fah,000h,0ffh,004h,0fbh,000h,0fbh,005h,0f2h,000h,0ffh,000h,0f3h,0fbh,000h,0fah,000h,0ffh,000h,0f6h,000h,0ffh,000h,0f3h	; 685b  ................................
	defb 000h,0ffh,000h,0f8h,000h,0d0h,0dfh,0d4h,0ddh,050h,0dfh,0d4h,0d7h,0d0h,0dfh,0d4h,0d4h,0d4h,0dfh,0d4h,0d1h,0dfh,0d4h,0ffh,0d0h,0ffh,0d0h,0dfh,0d0h,0dfh,0d0h,0dfh	; 687b  .........P......................
	defb 0d0h,0dfh,0d0h,0ddh,0d4h,000h,0fbh,004h,0feh,080h,0fah,080h,0f2h,000h,0fah,00ah,0f3h,010h,0ffh,000h,0f2h,0f6h,000h,0feh,004h,0f5h,000h,0f7h,000h,0ffh,000h,0f4h	; 689b  ................................
	defb 000h,0ffh,004h,0ffh,084h,09ah,0bbh,090h,0bbh,0b0h,0bbh,0b4h,0fah,0b0h,0fbh,0bah,0bfh,0a0h,0fbh,0bch,0b3h,0ffh,030h,0bbh,030h,0fbh,0b0h,0fbh,0b8h,0ffh,090h,0b9h	; 68bb  ......................0.0.......
	defb 090h,0ffh,010h,0bfh,0b0h,000h,0f7h,000h,0f3h,000h,0f1h,010h,0f6h,000h,0f3h,004h,0f1h,000h,0fch,000h,0fah,0ffh,000h,0f2h,001h,0ffh,000h,0fdh,000h,0ffh,040h,0f9h	; 68db  ..............................@.
	defb 004h,0f7h,000h,0feh,000h,030h,037h,030h,0b4h,010h,0f7h,030h,0b6h,010h,0f7h,032h,031h,030h,076h,031h,076h,0f7h,010h,037h,010h,07fh,030h,03fh,034h,0beh,030h,036h	; 68fb  .....070...0...210v1v..7..0?4.06
	defb 034h,03fh,030h,035h,030h,003h,0f7h,004h,0f6h,000h,0ffh,00dh,0f5h,000h,0f7h,004h,0fbh,004h,0fbh,000h,0f3h,0ffh,000h,0f7h,000h,0ffh,000h,0feh,002h,0f7h,000h,0ffh	; 691b  4?050...........................
	defb 004h,0f7h,000h,0ffh,000h,0d0h,0dfh,0d5h,0dbh,090h,0dfh,0d4h,0dfh,0d4h,0dfh,0d8h,0dfh,0d9h,0dfh,0d1h,0dfh,0dfh,090h,0dfh,0d1h,0dfh,0c0h,0dfh,0d0h,0dfh,0d0h,0dfh	; 693b  ................................
	defb 0d0h,0ffh,0d0h,0dfh,0d4h,000h,0ffh,002h,0fdh,000h,0f7h,007h,0f0h,00fh,0ffh,00ch,0f7h,000h,0ffh,006h,0fah,0f7h,000h,0fch,001h,0ffh,000h,0f7h,002h,0ffh,000h,0ffh	; 695b  ................................
	defb 000h,0f7h,002h,0fbh,001h,010h,0bfh,01ch,01ah,010h,0b6h,018h,01eh,010h,01fh,010h,015h,010h,01fh,010h,01eh,09fh,010h,01fh,018h,01fh,010h,01fh,014h,01fh,010h,01eh	; 697b  ................................
	defb 010h,03fh,010h,01bh,010h,000h,0f7h,004h,0f3h,000h,0fdh,040h,0f0h,000h,0f6h,010h,0f0h,000h,0f2h,000h,0f2h,0fdh,000h,0f2h,010h,0fbh,000h,0ffh,000h,0f7h,000h,0ffh	; 699b  .?.........@....................
	defb 000h,0ffh,000h,0feh,000h,0d0h,0dfh,0d8h,0d7h,0d4h,0dfh,0d8h,0dbh,0dch,0ddh,0d0h,0fbh,0d0h,0f7h,0dch,0d3h,0ffh,0d0h,0dfh,0d0h,0ffh,0d0h,0dfh,0d4h,0ffh,0d0h,0ffh	; 69bb  ................................
	defb 0d0h,0dfh,0c4h,0ffh,0d4h,000h,0f7h,004h,0f1h,000h,0ffh,044h,0f0h,000h,0f7h,000h,0f3h,000h,0f3h,004h,0f2h,0f7h,000h,0f3h,000h,0ffh,000h,0fbh,004h,0ffh,000h,0f7h	; 69db  ...........D....................
	defb 010h,0f7h,000h,0f7h,000h,0c0h,0ech,0efh,0eah,0e4h,0efh,0e6h,0efh,0ech,0eeh,0e2h,0efh,0e0h,0ffh,0e0h,0e5h,0efh,080h,0eeh,0e4h,0ffh,0c0h,0efh,0e5h,0ffh,0e0h,0eeh	; 69fb  ................................
	defb 0e4h,0efh,0c4h,0ffh,0e0h,000h,0fbh,00dh,0f2h,000h,0ffh,00dh,0f0h,000h,0ffh,003h,0fbh,001h,0f8h,006h,0fah,0ffh,000h,0f3h,000h,0ffh,001h,0fdh,002h,0ffh,000h,0b9h	; 6a1b  ................................
	defb 001h,0ffh,001h,0ffh,000h,080h,087h,084h,0a3h,080h,0f6h,082h,086h,080h,0c3h,081h,087h,084h,087h,080h,087h,0ffh,080h,0a7h,081h,0e7h,085h,0a7h,080h,0e7h,080h,0e7h	; 6a3b  ................................
	defb 080h,08fh,084h,087h,081h,002h,0fbh,009h,0ffh,000h,0f7h,001h,0f3h,000h,0ffh,001h,0f3h,002h,0fah,003h,0f3h,0fbh,000h,0feh,000h,0ffh,000h,0f7h,004h,0ffh,000h,0fbh	; 6a5b  ................................
	defb 000h,0feh,002h,0f7h,002h,010h,01dh,010h,098h,010h,01fh,014h,017h,011h,01fh,014h,01eh,010h,01fh,014h,012h,01fh,010h,09fh,018h,09fh,010h,01fh,014h,01fh,010h,05bh	; 6a7b  ...............................[
	defb 014h,01fh,010h,01fh,010h,000h,0ffh,004h,0f2h,000h,0f7h,000h,0f0h,000h,0f3h,044h,0f3h,000h,0f7h,014h,0feh,0fbh,000h,0fbh,010h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh	; 6a9b  ...............D................
	defb 000h,0fbh,000h,0ffh,000h,030h,0bfh,030h,03fh,030h,03fh,030h,0bah,030h,03fh,038h,032h,030h,0bfh,030h,07ah,03dh,010h,03bh,030h,07bh,030h,03eh,030h,07bh,030h,03bh	; 6abb  .....0.0?0?0.0?820.0z=.;0{0>0{0;
	defb 030h,03fh,030h,03fh,030h,001h,0f5h,004h,0f9h,000h,0f2h,000h,0f7h,000h,0f7h,020h,0f2h,010h,0f2h,050h,0f3h,0ffh,000h,0f2h,010h,0ffh,000h,0f3h,000h,0ffh,000h,0ffh	; 6adb  0?0?0.......... ...P............
	defb 004h,0f3h,000h,0f4h,050h,0d0h,0dfh,0dch,0dfh,0d0h,0ffh,0d4h,0deh,0d8h,0dfh,0ddh,0deh,090h,0deh,0dch,0dah,0f7h,0d0h,0dfh,0d5h,0dfh,0c0h,0dfh,0d2h,0dfh,0d0h,0deh	; 6afb  ....P...........................
	defb 0d4h,0feh,0d0h,0dfh,0d0h,000h,0f7h,006h,0f3h,009h,0fbh,001h,0f3h,000h,0ffh,000h,0f3h,001h,0f7h,009h,0fbh,0ffh,000h,0feh,000h,0ffh,002h,0ffh,000h,0ffh,000h,0fbh	; 6b1b  ................................
	defb 002h,0ffh,000h,0f7h,000h,0a0h,0b6h,0a2h,0a7h,0a4h,0a7h,0a2h,0a7h,0a0h,0a7h,0a2h,0afh,0a0h,0b7h,0a1h,0b3h,0f7h,0a0h,0b7h,0a0h,0bfh,0a0h,0afh,0a4h,0f6h,0a0h,0f7h	; 6b3b  ................................
	defb 0a4h,0bfh,0a0h,0b7h,0a0h,001h,0f5h,000h,0ffh,008h,0ffh,001h,0f1h,000h,0ffh,009h,0fbh,000h,0f5h,003h,0f3h,0ffh,000h,0ffh,003h,0fbh,000h,0f5h,000h,0ffh,000h,0f9h	; 6b5b  ................................
	defb 009h,0fbh,000h,0ffh,001h,030h,03fh,024h,03fh,030h,03fh,03ch,037h,030h,03fh,03ch,03bh,008h,0bfh,030h,03fh,0bfh,020h,03fh,010h,03fh,020h,03fh,030h,0bfh,038h,03eh	; 6b7b  .....0?$?0?<70?<;..0?. ?.? ?0.8>
	defb 014h,03fh,020h,03fh,024h,000h,0ffh,000h,0f4h,000h,0fdh,000h,0fbh,000h,0f7h,008h,0f2h,000h,0f6h,000h,0f2h,0ffh,000h,0fah,000h,0ffh,000h,0fdh,000h,0feh,000h,0feh	; 6b9b  .? ?$...........................
	defb 000h,0ffh,000h,0fch,000h,020h,02fh,020h,02fh,020h,0afh,021h,02dh,020h,02fh,020h,02fh,020h,0aeh,021h,027h,0afh,020h,02fh,020h,02fh,020h,02fh,020h,0aeh,020h,0afh	; 6bbb  ..... / / .!- / / .!'. / / / . .
	defb 000h,02fh,020h,02fh,020h,000h,0fbh,000h,0f2h,000h,0f7h,004h,0f0h,000h,0f8h,004h,0f2h,000h,0feh,014h,0f2h,0fbh,000h,0f2h,000h,0fbh,000h,0f3h,000h,0f4h,000h,0f7h	; 6bdb  ./ / ...........................
	defb 000h,0fbh,000h,0f6h,000h,010h,015h,014h,01dh,014h,014h,010h,017h,014h,014h,014h,017h,010h,01dh,014h,015h,0b7h,010h,095h,014h,057h,010h,094h,014h,014h,010h,055h	; 6bfb  .........................W.....U
	defb 010h,015h,010h,054h,014h,000h,0ffh,002h,0f4h,000h,0feh,00ch,0f8h,000h,0ffh,002h,0fbh,000h,0fbh,004h,0eeh,0ffh,000h,0fah,000h,0ffh,000h,0f2h,000h,0ffh,000h,0fbh	; 6c1b  ...T............................
	defb 000h,0ffh,000h,0ffh,000h,090h,09fh,094h,09fh,094h,0dfh,094h,09fh,090h,0dfh,094h,09fh,090h,09fh,094h,0dbh,0dfh,090h,0dfh,090h,0dfh,090h,0dfh,090h,0dfh,090h,09fh	; 6c3b  ................................
	defb 090h,09fh,090h,0dfh,090h,000h,0fbh,000h,0fah,000h,0bfh,004h,0e2h,000h,0ddh,000h,0fbh,002h,0fdh,001h,0f7h,0ffh,000h,0ffh,002h,0ffh,000h,0f7h,000h,0ffh,000h,0feh	; 6c5b  ................................
	defb 000h,0ffh,000h,0feh,000h,020h,0afh,020h,025h,020h,0b3h,020h,023h,020h,067h,020h,0f3h,020h,0a3h,020h,0a3h,0efh,020h,07fh,020h,02fh,020h,0bbh,020h,027h,020h,063h	; 6c7b  ..... . % . # g . . .. . / . ' c
	defb 020h,027h,020h,033h,020h,000h,0f6h,002h,0feh,000h,0ffh,000h,0feh,080h,0ffh,002h,0f0h,000h,0f4h,004h,0fdh,0f6h,000h,0f1h,000h,0feh,000h,0fbh,004h,0ffh,000h,0fah	; 6c9b   ' 3 ...........................
	defb 000h,0f6h,000h,0f1h,000h,018h,05fh,018h,01eh,014h,01eh,01ch,01eh,014h,01fh,01ch,01fh,01ch,05fh,014h,01eh,0ffh,010h,09fh,014h,05fh,010h,05eh,018h,0dfh,010h,01fh	; 6cbb  ......_..........._......_.^....
	defb 010h,05fh,010h,05dh,01ch,000h,0f6h,00ch,0f5h,000h,0f5h,000h,0f5h,000h,0fch,010h,0f2h,000h,0f2h,00ah,0f0h,0ffh,010h,0f2h,004h,0feh,000h,0f7h,000h,0ffh,000h,0fbh	; 6cdb  ._.]............................
	defb 030h,0f6h,000h,0f1h,000h,014h,03fh,005h,0ffh,011h,07fh,010h,05fh,011h,01fh,01dh,05bh,011h,07fh,011h,05fh,0ffh,010h,0bfh,010h,01fh,010h,0dfh,015h,0bfh,010h,0ffh	; 6cfb  0.....?....._...[..._...........
	defb 012h,0bfh,000h,07fh,010h,000h,0bbh,006h,0f3h,001h,0ffh,00ch,0f3h,001h,0fah,000h,0f2h,009h,0fbh,004h,0fbh,0fbh,000h,0f7h,001h,0ffh,000h,0efh,000h,0ffh,000h,0f7h	; 6d1b  ................................
	defb 000h,0ffh,000h,0fbh,003h,0b0h,0beh,0b0h,0b3h,0b0h,0fbh,0b0h,0b2h,0b0h,0b7h,0b0h,0b2h,090h,0f2h,0b2h,0b3h,0bfh,080h,0b7h,0b0h,0b7h,090h,0b7h,0b0h,0ffh,0b0h,0b3h	; 6d3b  ................................
	defb 0b2h,0b2h,090h,0b7h,0b0h,002h,0f7h,001h,0e1h,000h,0b7h,005h,0e4h,000h,0ffh,005h,0d7h,009h,0f7h,001h,0f3h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,002h,0ffh,004h,0f3h	; 6d5b  ................................
	defb 001h,0ffh,001h,0fdh,002h,040h,0efh,044h,048h,044h,0cfh,044h,043h,040h,06eh,044h,04fh,040h,0cfh,04ch,047h,0dfh,040h,0cfh,04ch,05fh,040h,04fh,040h,0cfh,044h,04fh	; 6d7b  .....@.DHD.DC@nDO@.LG.@.L_@O@.DO
	defb 044h,0dfh,040h,04fh,040h,000h,0f7h,080h,0f8h,000h,0feh,000h,0f1h,000h,0f2h,0c4h,0f6h,000h,0fch,000h,0f2h,0f7h,000h,0fah,000h,0ffh,000h,0fch,000h,0f6h,000h,0f6h	; 6d9b  D.@O@...........................
	defb 010h,0fah,000h,0f2h,080h,0c0h,0e7h,0c0h,0cbh,0c0h,0c7h,0c0h,0c3h,0c0h,0c5h,0c0h,0c3h,0c0h,0c3h,0c0h,0c0h,0cfh,040h,0c3h,0c0h,0cfh,0c0h,0c7h,0c0h,0c3h,0c0h,0c3h	; 6dbb  ......................@.........
	defb 0c0h,0f3h,0c0h,0c3h,0c0h,000h,0f4h,000h,0f0h,000h,0fdh,000h,0f6h,000h,0f4h,004h,0f6h,000h,0fbh,000h,0f0h,0ffh,000h,0f7h,000h,0ffh,000h,0f5h,000h,0f7h,000h,0fch	; 6ddb  ................................
	defb 004h,0ffh,000h,0f3h,000h,090h,09bh,093h,09fh,098h,0dfh,090h,09eh,090h,09fh,090h,09bh,080h,0dfh,080h,09dh,0dfh,090h,0dfh,092h,0bfh,090h,0bbh,090h,0dfh,090h,09bh	; 6dfb  ................................
	defb 090h,09fh,090h,0ffh,098h,000h,0fbh,000h,0f2h,001h,0fah,000h,0f0h,000h,0ffh,001h,0fah,001h,0fbh,006h,0feh,0ffh,002h,0f6h,006h,0ffh,003h,0fah,004h,0feh,000h,0ffh	; 6e1b  ................................
	defb 000h,0ffh,000h,0f3h,000h,0c0h,0efh,0e5h,0eah,0e0h,0efh,0e0h,0efh,0e0h,0efh,0edh,0efh,0c4h,0efh,0e4h,0efh,0efh,0c0h,0efh,0c4h,0efh,040h,0efh,0e0h,0efh,0c8h,0efh	; 6e3b  ..........................@.....
	defb 0e0h,0efh,0e0h,0ebh,0c0h,001h,0ffh,00fh,0f3h,004h,0ffh,00eh,0f4h,000h,0f7h,00ch,0f6h,002h,0fbh,004h,0f0h,0ffh,008h,0f3h,003h,0f7h,000h,0bfh,003h,0ffh,000h,0ffh	; 6e5b  ................................
	defb 002h,0ffh,000h,0ffh,000h,080h,083h,080h,081h,080h,087h,080h,083h,081h,083h,080h,082h,081h,087h,080h,082h,08fh,080h,087h,080h,0efh,080h,083h,080h,0c7h,080h,087h	; 6e7b  ................................
	defb 080h,0cfh,080h,0c8h,080h,000h,0f5h,014h,0f2h,000h,0f1h,004h,0f6h,000h,0f6h,004h,0f8h,010h,0f9h,000h,0f3h,0feh,000h,0f6h,000h,0f7h,000h,0f3h,000h,0ffh,000h,0f4h	; 6e9b  ................................
	defb 000h,0ffh,000h,0f5h,000h,0d0h,0dfh,0d4h,0dfh,0d0h,0dfh,0dch,0dch,0d0h,0deh,0d0h,0d7h,0d8h,0dfh,0d8h,0deh,0dfh,0c0h,0dfh,0d0h,0dfh,0d0h,0dfh,0d4h,0ffh,090h,0ddh	; 6ebb  ................................
	defb 0d4h,0dfh,0d0h,0dch,0d0h,000h,0fdh,004h,0f3h,000h,0feh,080h,0f2h,000h,0f2h,000h,0f0h,000h,0f6h,080h,0f2h,0ffh,000h,0feh,000h,0ffh,020h,0ffh,004h,0ffh,000h,0f7h	; 6edb  .......................... .....
	defb 000h,0feh,000h,0ffh,000h,084h,08fh,080h,085h,081h,0c7h,080h,083h,080h,087h,085h,081h,080h,0edh,084h,0c5h,0a7h,080h,09fh,084h,0bfh,080h,085h,080h,08fh,080h,087h	; 6efb  ................................
	defb 084h,0adh,000h,087h,081h,000h,0fbh,001h,0f1h,002h,0f7h,002h,0e9h,002h,0fch,000h,0f6h,002h,0f7h,004h,0f3h,0ffh,000h,0feh,002h,0fbh,002h,0fah,002h,0ffh,000h,0f5h	; 6f1b  ................................
	defb 002h,0ffh,000h,0fbh,002h,000h,0e3h,000h,001h,000h,0c7h,001h,013h,000h,0d7h,001h,001h,000h,043h,000h,001h,0d7h,000h,003h,000h,0d7h,000h,04dh,000h,04fh,000h,041h	; 6f3b  ..................C........M.O.A
	defb 000h,05fh,000h,059h,000h,000h,0f3h,00fh,0f1h,001h,0feh,007h,0f6h,000h,0fbh,00bh,0f3h,000h,0f8h,007h,0fbh,0f6h,000h,0f7h,000h,0fdh,000h,0ffh,004h,0fdh,000h,0feh	; 6f5b  ._.Y............................
	defb 000h,0ffh,000h,0f7h,000h,0e0h,0efh,0ech,0eeh,0c0h,0efh,0e8h,0efh,0e8h,0ffh,0e0h,0efh,060h,0fbh,0e4h,0eeh,0ffh,0e0h,0efh,0e0h,0ffh,0c0h,0efh,0c0h,0ffh,0e4h,0ffh	; 6f7b  .................`..............
	defb 0c0h,0efh,0c0h,0eeh,060h,000h,0f9h,004h,0fah,000h,0f6h,000h,0f6h,000h,0f1h,004h,0f2h,000h,0ffh,000h,0f4h,0feh,000h,0f3h,000h,0f7h,000h,0fch,000h,0ffh,000h,0f6h	; 6f9b  ....`...........................
	defb 000h,0feh,000h,0feh,000h,080h,0ech,0c8h,0cdh,040h,0cfh,0c0h,0cah,080h,0cfh,0c0h,0cfh,0c0h,0cdh,0c0h,0ceh,0cfh,080h,0eeh,0c0h,0cfh,0c0h,0ceh,044h,0cdh,0c0h,0cch	; 6fbb  .........@..................D...
	defb 0c0h,0cdh,0c0h,0cdh,0cch,000h,0f7h,000h,0f9h,000h,0f6h,004h,0f9h,000h,0ffh,004h,0f0h,000h,0ffh,000h,0f0h,0f7h,000h,0f6h,008h,0ffh,000h,0f6h,000h,0ffh,000h,0fbh	; 6fdb  ................................
	defb 000h,0ffh,000h,0fbh,000h	; 6ffb

; ======================================================================
; CODIGO 0x7000..0x700e  (14 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== GRAFICOS Y MANDOS =====
; ----------------------------------------------------------------------
carga_graficos:		; Guarda todos los registros y monta el titulo
	push af			;7000   ; A, a salvo
	push bc			;7001
	push de			;7002
	push hl			;7003
	push ix		;7004
	push iy		;7006
	call monta_titulo		;7008
	jp repone_todo		;700b

; ----------------------------------------------------------------------
; DATOS hueco_700e: Dos ceros hasta la direccion redonda
;   0x700e..0x7010  (2 bytes)
DATA_hueco_700e:
	defb 000h,000h	; 700e

; ======================================================================
; CODIGO 0x7010..0x701e  (14 bytes)
; ======================================================================


pinta_tablero:		; Guarda todos los registros y pinta el tablero
	push af			;7010   ; A, a salvo
	push bc			;7011
	push de			;7012
	push hl			;7013
	push ix		;7014
	push iy		;7016
	call tablero_a_pantalla		;7018
	jp repone_todo		;701b

; ----------------------------------------------------------------------
; DATOS hueco_701e: Lo mismo
;   0x701e..0x7020  (2 bytes)
DATA_hueco_701e:
	defb 000h,000h	; 701e

; ======================================================================
; CODIGO 0x7020..0x702e  (14 bytes)
; ======================================================================


resto_puerta_3:		; Sin uso: puerta a la lectura de casillas por letra y numero
	push af			;7020   ; A, a salvo
	push bc			;7021
	push de			;7022
	push hl			;7023
	push ix		;7024
	push iy		;7026
	call resto_lee_casilla		;7028
	jp repone_todo		;702b

; ----------------------------------------------------------------------
; DATOS hueco_702e: Lo mismo
;   0x702e..0x7030  (2 bytes)
DATA_hueco_702e:
	defb 000h,000h	; 702e

; ======================================================================
; CODIGO 0x7030..0x703e  (14 bytes)
; ======================================================================


resto_puerta_4:		; Sin uso: esperar a que se suelte todo
	push af			;7030   ; A, a salvo
	push bc			;7031
	push de			;7032
	push hl			;7033
	push ix		;7034
	push iy		;7036
	call resto_espera_suelto		;7038
	jp repone_todo		;703b

; ----------------------------------------------------------------------
; DATOS hueco_703e: Lo mismo
;   0x703e..0x7040  (2 bytes)
DATA_hueco_703e:
	defb 000h,000h	; 703e

; ======================================================================
; CODIGO 0x7040..0x704e  (14 bytes)
; ======================================================================


resto_puerta_5:		; Sin uso: el recuadro
	push af			;7040   ; A, a salvo
	push bc			;7041
	push de			;7042
	push hl			;7043
	push ix		;7044
	push iy		;7046
	call calcula_recuadro		;7048
	jp repone_todo		;704b

; ----------------------------------------------------------------------
; DATOS relleno_2: Relleno, igual en las dos versiones
;   0x704e..0x7100  (178 bytes)
DATA_relleno_2:
	defb 000h,000h,0a0h,016h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,01fh,000h,0fbh,021h,000h	; 704e  ......!.......!.
	defb 0fbh,0c1h,0a0h,007h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,010h,000h,0fbh,021h,000h	; 705e  ......!.......!.
	defb 0fbh,0c1h,0a0h,019h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,01fh,000h,0fbh,021h,000h	; 706e  ......!.......!.
	defb 0fbh,0c1h,0a0h,00bh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,001h,000h,0fbh,021h,000h	; 707e  ......!.......!.
	defb 0fbh,0c1h,0a8h,004h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,000h,000h,0fbh,021h,000h	; 708e  ......!.......!.
	defb 0fbh,0c1h,0a8h,00eh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,017h,000h,0fbh,021h,000h	; 709e  ......!.......!.
	defb 0fbh,0c1h,0a8h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,009h,000h,0fbh,021h,000h	; 70ae  ......!.......!.
	defb 0fbh,0c1h,0a8h,012h,000h,075h,021h,000h,0fbh,0c1h,0b0h,001h,000h,0fbh,021h,000h	; 70be  .....u!.......!.
	defb 0fbh,0c1h,0a0h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,001h,000h,0fbh,021h,000h	; 70ce  ......!.......!.
	defb 0fbh,0c1h,0a0h,015h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,01eh,000h,0fbh,021h,000h	; 70de  ......!.......!.
	defb 0fbh,0c1h,0a0h,006h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,010h,000h,0fbh,021h,000h	; 70ee  ......!.......!.
	defb 0fbh,061h	; 70fe

; ======================================================================
; CODIGO 0x7100..0x7184  (132 bytes)
; ======================================================================


repone_todo:		; El final comun de las puertas
	pop iy		;7100
	pop ix		;7102
	pop hl			;7104
	pop de			;7105
	pop bc			;7106
	pop af			;7107   ; A, otra vez
	ret			;7108

; ----------------------------------------------------------------------
; ===== EL RECUADRO DEL CURSOR =====
; ----------------------------------------------------------------------
calcula_recuadro:		; De columna y fila a nueve sprites. Las columnas van de 18 a 1F y las filas de 0C a 13
	di			;7109   ; sin interrupciones
	push bc			;710a
	ld a,(0e1a8h)		;710b   ; 0xE1A8 no se borra nunca durante la partida
	cp 000h		;710e   ; la primera vez de la partida
	jp nz,recuadro_pinta		;7110
	inc a			;7113
	ld (0e1a8h),a		;7114   ; recuadro ya colocado?
	ld a,(0e1a5h)		;7117   ; la columna
	cp 000h		;711a   ; nunca es cero al llegar aqui
	jp nz,recuadro_primera_vez		;711c
	ld a,00ch		;711f   ; fila 1
	ld (0e1a4h),a		;7121   ; fila del recuadro
	ld (0e16ah),a		;7124   ; fila del cursor
	ld a,018h		;7127   ; columna A
	ld (0e1a5h),a		;7129   ; columna del recuadro
	ld (0e169h),a		;712c   ; columna del cursor
	jp recuadro_descuenta		;712f
recuadro_primera_vez:
	ld a,(0e1a4h)		;7132   ; fila del recuadro
	ld (0e16ah),a		;7135   ; fila del cursor
	ld a,(0e1a5h)		;7138   ; columna del recuadro
	ld (0e169h),a		;713b   ; columna del cursor
recuadro_descuenta:
	ld a,(0e169h)		;713e   ; columna del cursor
	sub 017h		;7141   ; otra vez de 1 a 8
	ld (0e169h),a		;7143   ; columna del cursor
	ld a,(0e16ah)		;7146   ; fila del cursor
	sub 00bh		;7149
	ld (0e16ah),a		;714b   ; fila del cursor
	ld a,(0e160h)		;714e   ; el estado
	ld b,a			;7151
	bit 1,b		;7152   ; dos jugadores
	jp nz,recuadro_dos		;7154
	bit 5,b		;7157   ; hay cursor?
	jp nz,recuadro_marcador		;7159
	jp recuadro_pinta		;715c
recuadro_dos:
	bit 3,b		;715f   ; mueve el de arriba?
	jp z,recuadro_marcador		;7161
	ld de,07977h		;7164   ; marcador de arriba, la casilla
	call nada_marcador		;7167
	jp recuadro_pinta		;716a
recuadro_marcador:
	ld de,07a17h		;716d   ; marcador de abajo, la casilla
	call nada_marcador		;7170   ; un `ret`
recuadro_pinta:
	ld a,020h		;7173   ; los dibujos 20 a 28, del 0x5900
	ld (0e1abh),a		;7175   ; dibujo del sprite
	ld a,00fh		;7178   ; blanco
	ld (0e1ach),a		;717a   ; color del sprite
	call recuadro_tres_filas		;717d   ; nueve sprites
	pop bc			;7180
	ei			;7181   ; interrupciones, otra vez
	ret			;7182
nada_marcador:		; Un `ret`: tapa los nueve bytes que siguen
	ret			;7183

; ----------------------------------------------------------------------
; DATOS hueco_7184: Dos ceros
;   0x7184..0x7186  (2 bytes)
DATA_hueco_7184:
	defb 000h,000h	; 7184

; ======================================================================
; CODIGO 0x7186..0x7279  (243 bytes)
; ======================================================================


resto_7186:		; Sin uso: escribia la columna y la fila
	add a,040h		;7186
	call pinta_letra		;7188   ; a la pantalla
	inc de			;718b
	inc de			;718c   ; dos columnas
	ld a,(0e16ah)		;718d   ; fila del cursor
	add a,030h		;7190
	call pinta_letra		;7192   ; a la pantalla
	ret			;7195
esconde_recuadro:
	push bc			;7196
	ld a,0d0h		;7197   ; el dibujo D0
	ld (0e1abh),a		;7199   ; dibujo del sprite
	ld (0e1ach),a		;719c   ; y el color D0: transparente
	call recuadro_tres_filas		;719f
	pop bc			;71a2
	ret			;71a3
recuadro_tres_filas:
	call recuadro_origen		;71a4
	call recuadro_primer_sprite		;71a7   ; los tres de arriba, desde el sprite 2
	call recuadro_origen		;71aa
	ld a,(0e1a9h)		;71ad   ; la Y
	add a,008h		;71b0   ; ocho puntos mas abajo
	ld (0e1a9h),a		;71b2   ; Y del sprite
	call recuadro_fila		;71b5
	call recuadro_origen		;71b8
	ld a,(0e1a9h)		;71bb   ; Y del sprite
	add a,010h		;71be   ; dieciseis
	ld (0e1a9h),a		;71c0   ; Y del sprite
	call recuadro_fila		;71c3
	ret			;71c6
recuadro_origen:		; De casilla a puntos
	ld a,(0e1a4h)		;71c7   ; fila del recuadro
	sub 00ch		;71ca   ; fila, de 0 a 7
	ld hl,02718h		;71cc   ; Y = 0x27, X = 0x18: ocho puntos antes de la A-1
	ld bc,01000h		;71cf   ; 16 puntos por fila
recuadro_origen_fila:
	cp 000h		;71d2   ; es cero?
	jp z,recuadro_origen_columna		;71d4
	add hl,bc			;71d7
	dec a			;71d8
	jp recuadro_origen_fila		;71d9
recuadro_origen_columna:
	ld a,(0e1a5h)		;71dc   ; columna del recuadro
	sub 018h		;71df   ; columna, de 0 a 7
	ld bc,00010h		;71e1   ; 16 puntos por columna
recuadro_origen_columna_2:
	cp 000h		;71e4   ; es cero?
	jp z,recuadro_origen_fin		;71e6
	add hl,bc			;71e9
	dec a			;71ea
	jp recuadro_origen_columna_2		;71eb
recuadro_origen_fin:
	ld a,h			;71ee
	ld (0e1a9h),a		;71ef   ; la Y
	ld a,l			;71f2
	ld (0e1aah),a		;71f3   ; la X
	ret			;71f6
recuadro_primer_sprite:
	ld de,05c08h		;71f7   ; 0x1C08: detras de los dos de la ficha que gira
recuadro_fila:
	ld a,003h		;71fa   ; tres sprites
	ld hl,0e1a9h		;71fc   ; Y, X, dibujo y color
	ld bc,00004h		;71ff   ; 4 letras
recuadro_sprite:
	di			;7202   ; sin interrupciones
	push af			;7203   ; A, a salvo
	call guarda_gancho		;7204   ; el gancho, fuera
	call bloque_a_vram		;7207   ; a la VRAM; DE queda en el siguiente
	di			;720a   ; sin interrupciones
	call repone_gancho		;720b   ; el gancho, como estaba
	ld a,(0e1abh)		;720e   ; dibujo del sprite
	cp 000h		;7211   ; dibujo 0: no avanza
	jp z,recuadro_sprite_2		;7213
	inc a			;7216   ; el dibujo siguiente
	ld (0e1abh),a		;7217   ; dibujo del sprite
recuadro_sprite_2:
	ld a,(0e1aah)		;721a   ; X del sprite
	add a,008h		;721d   ; ocho puntos a la derecha
	ld (0e1aah),a		;721f   ; X del sprite
	pop af			;7222   ; A, otra vez
	dec a			;7223
	jp nz,recuadro_sprite		;7224
	di			;7227   ; sin interrupciones
	ret			;7228
resto_espera_suelto:		; Sin uso: espera a que no haya nada pulsado
	call lee_jugador_1		;7229   ; otra lectura
	cp 000h		;722c   ; es cero?
	jp nz,resto_espera_suelto		;722e
	ret			;7231
resto_lee_casilla:		; Sin uso: fila 1, columna A, y a leer
	ld a,(0e1a3h)		;7232   ; 0xE1A3: el paso, solo la usa este resto
	cp 004h		;7235
	jp nz,lee_con_antirrebote		;7237
	ld a,(0e1a5h)		;723a   ; columna del recuadro
	cp 000h		;723d   ; es cero?
	jp nz,lee_con_antirrebote		;723f
	ld a,00ch		;7242
	ld (0e1a4h),a		;7244   ; fila del recuadro
	ld a,018h		;7247
	ld (0e1a5h),a		;7249   ; columna del recuadro

; ----------------------------------------------------------------------
; ===== ANTIRREBOTE =====
; ----------------------------------------------------------------------
lee_con_antirrebote:		; Los mandos solo valen si dan lo mismo ocho veces seguidas
	call lee_jugador_1		;724c   ; la primera
	ld b,007h		;724f   ; siete mas
	ld c,a			;7251
lee_con_antirrebote_2:
	call lee_jugador_1		;7252   ; otra lectura
	cp c			;7255
	jp nz,sin_novedad		;7256   ; ha cambiado: no vale
	dec b			;7259
	jp nz,lee_con_antirrebote_2		;725a
	ld a,(0e1a6h)		;725d   ; igual que la ultima vez?
	cp c			;7260
	jp z,sin_novedad		;7261   ; si
	ld a,c			;7264
	ld (0e1a6h),a		;7265   ; lo nuevo
	nop			;7268   ; ocho `nop`: tapan el principio de la rutina de abajo
	nop			;7269
	nop			;726a
	nop			;726b
	nop			;726c
	nop			;726d
	nop			;726e
	nop			;726f
	ld a,(0e1fdh)		;7270   ; hay una tecla por atender?
	cp 0ffh		;7273   ; FF = ninguna
	jp nz,sin_novedad		;7275
	ret			;7278

; ----------------------------------------------------------------------
; DATOS suelto_7279: A3 C1: el final de un `ld a,(...)` tapado
;   0x7279..0x727b  (2 bytes)
DATA_suelto_7279:
	defb 0a3h,0c1h	; 7279

; ======================================================================
; CODIGO 0x727b..0x73cc  (337 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== SIN USO: ELEGIR CASILLA POR LETRA Y NUMERO =====
; ----------------------------------------------------------------------
resto_casilla:		; Sin uso, hasta 0x74C7: un control anterior, por pasos: "SELECT 1-8 ?", "A-H ?", "MODOSHI" y "HINT". 0xE1A3 llevaba el paso
	cp 001h		;727b
	jp z,resto_paso_1		;727d
	cp 002h		;7280
	jp z,resto_paso_2		;7282
	cp 003h		;7285
	jp z,resto_paso_3		;7287
	cp 004h		;728a   ; tecla F?
	jp z,resto_paso_4		;728c
	ld c,004h		;728f
	jp resto_paso_siguiente		;7291
resto_paso_1:
	ld a,004h		;7294
	bit 4,c		;7296
	jp nz,resto_paso_1b		;7298
	bit 5,c		;729b
	jp z,sin_novedad		;729d
	ld a,003h		;72a0
	ld (0e1a3h),a		;72a2   ; 0xE1A3: el paso, solo la usa este resto
	ld a,005h		;72a5
resto_paso_1b:
	ld c,a			;72a7
	jp resto_paso_siguiente		;72a8
resto_paso_2:
	bit 0,c		;72ab
	jp nz,resto_paso_2b		;72ad
	bit 1,c		;72b0
	jp nz,resto_paso_2c		;72b2
	bit 4,c		;72b5
	jp z,sin_novedad		;72b7
	call resto_borra_cifra		;72ba
	ld a,(0e1a4h)		;72bd   ; fila del recuadro
	cp 000h		;72c0   ; es cero?
	jp z,sin_novedad		;72c2
	ld c,a			;72c5
	jp resto_paso_siguiente		;72c6
resto_paso_2b:
	call resto_nivel_mas		;72c9
	jp resto_paso_2d		;72cc
resto_paso_2c:
	call resto_nivel_menos		;72cf
resto_paso_2d:
	call resto_cifra_fila		;72d2
	jp sin_novedad		;72d5
resto_paso_3:
	bit 4,c		;72d8
	jp nz,resto_paso_3b		;72da
	bit 5,c		;72dd
	jp z,sin_novedad		;72df
	ld c,015h		;72e2
	jp resto_paso_siguiente		;72e4
resto_paso_3b:
	ld c,014h		;72e7
	jp resto_paso_siguiente		;72e9
resto_paso_4:
	bit 0,c		;72ec
	jp nz,resto_mano_arriba		;72ee
	bit 1,c		;72f1
	jp nz,resto_mano_abajo		;72f3
	bit 2,c		;72f6
	jp nz,resto_mano_izquierda		;72f8
	bit 3,c		;72fb
	jp nz,resto_mano_derecha		;72fd
	bit 4,c		;7300
	jp nz,resto_mano_boton		;7302
	jp sin_novedad		;7305
resto_conmuta:		; Sin uso: "MODOSHI" y "HINT" por turnos
	ld a,(0e1a7h)		;7308   ; 0xE1A7: solo la usa este resto
	bit 0,a		;730b
	jp nz,resto_conmuta_2		;730d
	call resto_pinta_modoshi		;7310
	jp resto_conmuta_3		;7313
resto_conmuta_2:
	call resto_pinta_hint		;7316
resto_conmuta_3:
	ld hl,0e1a7h		;7319   ; 0xE1A7: solo la usa este resto
	inc (hl)			;731c
	jp sin_novedad		;731d
resto_mano_izquierda:
	call resto_columna_menos		;7320
	jp resto_mano_columna		;7323
resto_mano_derecha:
	call resto_columna_mas		;7326
resto_mano_columna:
	ld hl,0e1a5h		;7329   ; columna del recuadro
	jp resto_mano_pinta		;732c
resto_mano_arriba:
	call resto_fila_menos		;732f
	jp resto_mano_fila		;7332
resto_mano_abajo:
	call resto_fila_mas		;7335
resto_mano_fila:
	ld hl,0e1a4h		;7338   ; fila del recuadro
resto_mano_pinta:
	ld c,(hl)			;733b
	call calcula_recuadro		;733c
	jp apunta_novedad		;733f
resto_textos_select:
	ld hl,073e1h		;7342   ; "SELECT 1-8 ?  A-H ?"
	ld de,07a77h		;7345   ; ventana, primera linea
	ld bc,00007h		;7348   ; 7 letras
	call pinta_texto		;734b   ; lo escribe
	ld de,07ab7h		;734e   ; ventana, tercera linea
	ld c,007h		;7351
	call pinta_texto		;7353   ; lo escribe
	ld de,07ad7h		;7356   ; ventana, cuarta linea
	ld c,007h		;7359
	call pinta_texto		;735b   ; lo escribe
	jp apunta_novedad		;735e
resto_mano_boton:
	ld a,(0e1a7h)		;7361   ; 0xE1A7: solo la usa este resto
	cp 000h		;7364   ; es cero?
	jp z,resto_mano_boton_2		;7366
	ld c,014h		;7369
	bit 0,a		;736b
	jp nz,resto_mano_boton_3		;736d
	inc c			;7370
	jp resto_paso_siguiente_2		;7371
resto_mano_boton_2:
	ld a,(0e1a4h)		;7374   ; fila del recuadro
	cp 000h		;7377   ; es cero?
	jp z,sin_novedad		;7379
	ld a,(0e1a5h)		;737c   ; columna del recuadro
	cp 000h		;737f   ; es cero?
	jp z,sin_novedad		;7381
	ld c,004h		;7384
resto_mano_boton_3:
	call esconde_recuadro		;7386
	jp resto_paso_siguiente_2		;7389
resto_pinta_modoshi:
	ld hl,073cch		;738c   ; "MODOSHI"
	jp resto_pinta_textos		;738f
resto_pinta_hint:
	ld hl,073d3h		;7392   ; "HINT"
	jp resto_pinta_textos		;7395
resto_borra_textos:
	ld a,000h		;7398
	ld (0e1a7h),a		;739a   ; 0xE1A7: solo la usa este resto
	ld hl,073dah		;739d
resto_pinta_textos:
	ld de,07a97h		;73a0   ; ventana, segunda linea
	ld bc,00007h		;73a3   ; 7 letras
	call pinta_texto		;73a6   ; lo escribe
	ld hl,073dah		;73a9
	ld de,07a77h		;73ac   ; ventana, primera linea
	ld bc,00007h		;73af   ; 7 letras
	call pinta_texto		;73b2   ; lo escribe
	ld hl,073dah		;73b5
	ld de,07aa7h		;73b8
	ld c,007h		;73bb
	call pinta_texto		;73bd   ; lo escribe
	ld hl,073dah		;73c0
	ld de,07ad7h		;73c3   ; ventana, cuarta linea
	ld c,007h		;73c6
	call pinta_texto		;73c8   ; lo escribe
	ret			;73cb

; ----------------------------------------------------------------------
; DATOS texto_modoshi: Sin uso: "MODOSHI", deshacer
;   0x73cc..0x73d3  (7 bytes)
DATA_texto_modoshi:
	defb 04dh,04fh,044h,04fh,053h,048h,049h	; 73cc

; ----------------------------------------------------------------------
; DATOS texto_hint_2: Sin uso: "HINT" y blancos
;   0x73d3..0x73e1  (14 bytes)
DATA_texto_hint_2:
	defb 048h,049h,04eh,054h,020h,020h,020h	; 73d3
	defb 020h,020h,020h,020h,020h,020h,020h	; 73da

; ----------------------------------------------------------------------
; DATOS textos_select_2: Sin uso: "SELECT", "1-8 ?" y "A-H ?"
;   0x73e1..0x73f6  (21 bytes)
DATA_textos_select_2:
	defb 053h,045h,04ch,045h,043h,054h,020h	; 73e1
	defb 031h,02dh,038h,020h,03fh,020h,020h	; 73e8
	defb 041h,02dh,048h,020h,03fh,020h,020h	; 73ef

; ======================================================================
; CODIGO 0x73f6..0x74e8  (242 bytes)
; ======================================================================


resto_columna_mas:
	ld a,(0e1a5h)		;73f6   ; columna del recuadro
	cp 000h		;73f9   ; es cero?
	jp z,resto_columna_mas_2		;73fb
	cp 01fh		;73fe
	jp nz,resto_columna_mas_3		;7400
resto_columna_mas_2:
	ld a,017h		;7403
resto_columna_mas_3:
	inc a			;7405
	ld (0e1a5h),a		;7406   ; columna del recuadro
	ret			;7409
resto_columna_menos:
	ld a,(0e1a5h)		;740a   ; columna del recuadro
	cp 000h		;740d   ; es cero?
	jp z,resto_columna_menos_2		;740f
	cp 018h		;7412
	jp nz,resto_columna_menos_3		;7414
resto_columna_menos_2:
	ld a,020h		;7417
resto_columna_menos_3:
	dec a			;7419
	ld (0e1a5h),a		;741a   ; columna del recuadro
	ret			;741d
resto_letra_columna:
	ld a,(0e1a5h)		;741e   ; columna del recuadro
	sub 017h		;7421
	or 040h		;7423
	jp resto_pinta_letra		;7425
resto_borra_letra:
	ld a,020h		;7428
resto_pinta_letra:
	ld de,07abdh		;742a
	call pinta_letra		;742d   ; a la pantalla
	call resto_borra_textos		;7430
	ret			;7433
resto_fila_mas:
	ld a,(0e1a4h)		;7434   ; fila del recuadro
	cp 000h		;7437   ; es cero?
	jp z,resto_fila_mas_2		;7439
	cp 013h		;743c
	jp nz,resto_fila_mas_3		;743e
resto_fila_mas_2:
	ld a,00bh		;7441
resto_fila_mas_3:
	inc a			;7443
	ld (0e1a4h),a		;7444   ; fila del recuadro
	ret			;7447
resto_nivel_mas:
	ld a,(0e1a4h)		;7448   ; fila del recuadro
	cp 000h		;744b   ; es cero?
	jp z,resto_fila_mas_2		;744d
	cp 010h		;7450
	jp nz,resto_fila_mas_3		;7452
	jp resto_fila_mas_2		;7455
resto_fila_menos:
	ld a,(0e1a4h)		;7458   ; fila del recuadro
	cp 000h		;745b   ; es cero?
	jp z,resto_fila_menos_2		;745d
	cp 00ch		;7460
	jp nz,resto_fila_menos_3		;7462
resto_fila_menos_2:
	ld a,014h		;7465
resto_fila_menos_3:
	dec a			;7467
	ld (0e1a4h),a		;7468   ; fila del recuadro
	ret			;746b
resto_nivel_menos:
	ld a,(0e1a4h)		;746c   ; fila del recuadro
	cp 000h		;746f   ; es cero?
	jp z,resto_nivel_menos_2		;7471
	cp 00ch		;7474
	jp nz,resto_fila_menos_3		;7476
resto_nivel_menos_2:
	ld a,011h		;7479
	jp resto_fila_menos_3		;747b
resto_cifra_fila:
	ld a,(0e1a4h)		;747e   ; fila del recuadro
	sub 00bh		;7481
	or 030h		;7483
	jp resto_pinta_cifra		;7485
resto_borra_cifra:
	ld a,020h		;7488
resto_pinta_cifra:
	ld de,07addh		;748a
	call pinta_letra		;748d   ; a la pantalla
	ret			;7490
resto_columna_mas_4:
	ld a,(0e1a5h)		;7491   ; columna del recuadro
	cp 000h		;7494   ; es cero?
	jp z,resto_columna_mas_5		;7496
	cp 01fh		;7499
	jp nz,resto_columna_mas_6		;749b
resto_columna_mas_5:
	ld a,017h		;749e
resto_columna_mas_6:
	inc a			;74a0
	ld (0e1a5h),a		;74a1   ; columna del recuadro
	ret			;74a4
resto_columna_menos_4:
	ld a,(0e1a5h)		;74a5   ; columna del recuadro
	cp 018h		;74a8
	jp nz,resto_columna_menos_5		;74aa
	ld a,020h		;74ad
resto_columna_menos_5:
	dec a			;74af
	ld (0e1a5h),a		;74b0   ; columna del recuadro
	ret			;74b3
resto_letra_columna_2:
	ld a,(0e1a5h)		;74b4   ; columna del recuadro
	sub 017h		;74b7
	or 040h		;74b9
	jp resto_pinta_letra_2		;74bb
resto_borra_letra_2:
	ld a,020h		;74be
resto_pinta_letra_2:
	ld de,07abdh		;74c0
	call pinta_letra		;74c3   ; a la pantalla
	ret			;74c6
sin_novedad:
	ld c,0ffh		;74c7   ; FF: ninguna tecla
	jp apunta_novedad		;74c9
resto_paso_siguiente:
	ld hl,0e1a3h		;74cc   ; 0xE1A3: el paso, solo la usa este resto
	inc (hl)			;74cf
resto_paso_siguiente_2:
	ld a,(0e1a3h)		;74d0   ; 0xE1A3: el paso, solo la usa este resto
	cp 004h		;74d3   ; tecla F?
	jp z,apunta_novedad		;74d5
	ld a,000h		;74d8
	ld (0e1a4h),a		;74da   ; fila del recuadro
	ld (0e1a5h),a		;74dd   ; columna del recuadro
	ld (0e1a7h),a		;74e0   ; 0xE1A7: solo la usa este resto
apunta_novedad:
	ld a,c			;74e3
	ld (0e1fdh),a		;74e4   ; tecla del jugador 1
	ret			;74e7

; ----------------------------------------------------------------------
; DATOS suelto_74e8: 79, tres ceros y C9: sobras
;   0x74e8..0x74ed  (5 bytes)
DATA_suelto_74e8:
	defb 079h,000h,000h,000h,0c9h	; 74e8

; ======================================================================
; CODIGO 0x74ed..0x7609  (284 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== GRAFICOS DEL TITULO =====
; ----------------------------------------------------------------------
monta_titulo:		; Sprites del recuadro, los 256 caracteres en los tres tercios, sus colores y los textos del titulo
	ld hl,0e1a0h		;74ed   ; las variables de los mandos
	ld de,0e1a1h		;74f0   ; lo pulsado por el jugador 1
	ld bc,00010h		;74f3   ; 17 bytes a cero, menos el ultimo
	ld (hl),000h		;74f6
	ldir		;74f8   ; de golpe
	xor a			;74fa   ; cero
	ld (0ed14h),a		;74fb   ; ninguna tecla F
	ld (0ed15h),a		;74fe   ; el teclado de funciones, listo
	ld (0ed16h),a		;7501   ; valen las teclas 1 y 2
	ld hl,09500h		;7504   ; sprites del recuadro
	ld de,05900h		;7507   ; dibujo 20 en adelante
	ld bc,00080h		;750a   ; 128 bytes: 9 dibujos de verdad y 7 vacios
	call bloque_a_vram		;750d
	ld hl,08d00h		;7510   ; los dibujos de los 256 caracteres
	ld de,04000h		;7513   ; tercio de arriba
	ld bc,00800h		;7516   ; dos kilos
	call bloque_a_vram		;7519
	call bloque_a_vram		;751c   ; tercio de en medio
	call bloque_a_vram		;751f   ; tercio de abajo
	ld hl,06000h		;7522   ; los colores, 0x2000
	ld a,000h		;7525   ; caracter 0: transparente
	ld bc,00008h		;7527   ; 8 letras
	call rellena_vram		;752a
	ld a,0f2h		;752d   ; caracter 1: blanco sobre verde, la ficha blanca
	call rellena_vram		;752f
	ld a,012h		;7532   ; caracter 2: negro sobre verde, la ficha negra
	call rellena_vram		;7534
	ld a,022h		;7537   ; caracter 3: verde sobre verde, la casilla vacia
	call rellena_vram		;7539
	ld a,040h		;753c   ; del 04 al 1F: azul oscuro
	ld bc,000e0h		;753e
	call rellena_vram		;7541
	ld a,0f0h		;7544   ; del 20 al 5F: blanco. Son las letras
	ld bc,00200h		;7546
	call rellena_vram		;7549
	ld a,090h		;754c   ; del 60 al 62, en rojo claro
	ld bc,00018h		;754e   ; 24 letras
	call rellena_vram		;7551
	ld a,090h		;7554   ; y del 63 al 7F, tambien: el emblema de PONYCA, arriba a la derecha
	ld bc,000e8h		;7556
	call rellena_vram		;7559
	ex de,hl			;755c
	ld hl,07616h		;755d   ; del 80 al BF: el marco y el tablero, con un color por linea
	ld bc,00200h		;7560
	call bloque_a_vram		;7563
	ex de,hl			;7566
	ld a,040h		;7567   ; del C0 al FF: el rotulo del titulo, en azul oscuro
	ld bc,00200h		;7569
	call rellena_vram		;756c
	ld a,000h		;756f   ; tercio de en medio
	ld bc,00008h		;7571   ; 8 letras
	call rellena_vram		;7574
	ld a,0f2h		;7577
	call rellena_vram		;7579
	ld a,012h		;757c
	call rellena_vram		;757e
	ld a,022h		;7581
	call rellena_vram		;7583
	ld a,040h		;7586
	ld bc,000e0h		;7588
	call rellena_vram		;758b
	ld a,0f0h		;758e
	ld bc,00200h		;7590
	call rellena_vram		;7593
	ld a,0f0h		;7596   ; 60 a 62, aqui en blanco
	ld bc,00018h		;7598   ; 24 letras
	call rellena_vram		;759b
	ld a,0f0h		;759e   ; 63 a 7F, en blanco
	ld bc,000e8h		;75a0
	call rellena_vram		;75a3
	ex de,hl			;75a6
	ld hl,07616h		;75a7
	ld bc,00200h		;75aa
	call bloque_a_vram		;75ad
	ex de,hl			;75b0
	ld a,040h		;75b1
	ld bc,00200h		;75b3
	call rellena_vram		;75b6
	ld a,000h		;75b9   ; tercio de abajo
	ld bc,00008h		;75bb   ; 8 letras
	call rellena_vram		;75be
	ld a,0f2h		;75c1
	call rellena_vram		;75c3
	ld a,012h		;75c6
	call rellena_vram		;75c8
	ld a,022h		;75cb
	call rellena_vram		;75cd
	ld a,040h		;75d0
	ld bc,000e0h		;75d2
	call rellena_vram		;75d5
	ld a,0f0h		;75d8
	ld bc,00200h		;75da
	call rellena_vram		;75dd
	ld a,0f0h		;75e0
	ld bc,00018h		;75e2   ; 24 letras
	call rellena_vram		;75e5
	ld a,0f0h		;75e8
	ld bc,000e8h		;75ea
	call rellena_vram		;75ed
	ex de,hl			;75f0
	ld hl,07616h		;75f1
	ld bc,00200h		;75f4
	call bloque_a_vram		;75f7
	ex de,hl			;75fa
	ld a,040h		;75fb
	ld bc,00200h		;75fd
	call rellena_vram		;7600
	ld hl,07816h		;7603   ; el rotulo y los textos del titulo
	jp titulo_y_firma		;7606   ; y "1983 TSUKUDA ORIGINAL"

; ----------------------------------------------------------------------
; DATOS suelto_7609: Un `ret` suelto
;   0x7609..0x760a  (1 bytes)
DATA_suelto_7609:
	defb 0c9h	; 7609

; ======================================================================
; CODIGO 0x760a..0x7616  (12 bytes)
; ======================================================================


tablero_a_pantalla:
	ld a,0ffh		;760a   ; 0xED16 = FF: las teclas 1 y 2 dejan de ser botones
	ld (0ed16h),a		;760c   ; 0 = valen las teclas 1 y 2
	ld hl,078e0h		;760f   ; la pantalla de la partida
	call pinta_lista		;7612
	ret			;7615

; ----------------------------------------------------------------------
; DATOS colores_tablero: Los ocho colores de cada caracter del 80 al BF:
;   marco, rejilla, marcadores y letras y numeros del borde
;   0x7616..0x7816  (512 bytes)
DATA_colores_tablero:
	defb 022h,022h,022h,022h,022h,022h,022h,022h	; 7616  """"""""
	defb 022h,022h,022h,022h,022h,022h,022h,022h	; 761e  """"""""
	defb 022h,022h,022h,022h,022h,022h,022h,022h	; 7626  """"""""
	defb 022h,022h,022h,022h,022h,022h,022h,022h	; 762e  """"""""
	defb 022h,022h,022h,022h,022h,022h,022h,022h	; 7636  """"""""
	defb 022h,022h,022h,022h,022h,022h,022h,022h	; 763e  """"""""
	defb 022h,022h,022h,022h,022h,022h,022h,022h	; 7646  """"""""
	defb 022h,022h,022h,022h,022h,022h,022h,022h	; 764e  """"""""
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 7656  ........
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 765e  ........
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 7666  ........
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 766e  ........
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 7676  ........
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 767e  ........
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 7686  ........
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 768e  ........
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 7696  ........
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 769e  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76a6  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76ae  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76b6  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76be  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76c6  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76ce  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76d6  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76de  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76e6  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76ee  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76f6  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 76fe  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 7706  ........
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 770e  ........
	defb 022h,022h,022h,022h,022h,022h,022h,022h	; 7716  """"""""
	defb 011h,011h,011h,011h,011h,011h,011h,011h	; 771e  ........
	defb 011h,011h,011h,011h,011h,011h,011h,011h	; 7726  ........
	defb 011h,011h,011h,011h,011h,011h,011h,011h	; 772e  ........
	defb 073h,073h,093h,093h,093h,093h,023h,023h	; 7736  ss....##
	defb 032h,032h,092h,092h,092h,092h,0c2h,0c2h	; 773e  22......
	defb 071h,07eh,071h,07eh,031h,03eh,031h,03eh	; 7746  q~q~1>1>
	defb 073h,073h,0f3h,0f3h,0f3h,0f3h,023h,023h	; 774e  ss....##
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 7756  @@@@@@@@
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 775e  ........
	defb 0f6h,0f6h,0f6h,0f6h,0f6h,0f6h,0f6h,0f6h	; 7766  ........
	defb 016h,016h,016h,016h,016h,016h,016h,016h	; 776e  ........
	defb 073h,073h,093h,093h,093h,093h,023h,023h	; 7776  ss....##
	defb 032h,032h,092h,092h,092h,092h,0c2h,0c2h	; 777e  22......
	defb 012h,012h,012h,012h,012h,012h,012h,012h	; 7786  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 778e  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 7796  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 779e  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77a6  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77ae  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77b6  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77be  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77c6  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77ce  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77d6  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77de  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77e6  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77ee  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77f6  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 77fe  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 7806  ........
	defb 0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h,0f2h	; 780e  ........

; ----------------------------------------------------------------------
; DATOS lista_titulo: Direccion, longitud y letras: el rotulo OTHELLO en cinco
;   lineas de caracteres C0-F7, "PUSH 1 PLAY START BUTTON", "OR" y "PUSH 2
;   PLAY START BUTTON"
;   0x7816..0x78e0  (202 bytes)
DATA_lista_titulo:
	defw 0001bh,00005h	; 7816
	defb 000h,000h,000h,000h,000h	; 781a
	defw 00065h,00016h	; 781f
	defb 0c0h,0c1h,0c2h,0c3h,0c4h,0c0h,0c5h,0c0h,0c6h,0c0h,0c0h,0c0h,0c0h,0c0h,0c7h,0c8h,0c6h,0c0h,0c0h,0c0h,0c9h,0cah	; 7823  ......................
	defw 00085h,00016h	; 7839
	defb 0cbh,0cch,0cdh,0ceh,0cfh,0d0h,0c6h,0d1h,0c6h,0d2h,0d3h,0d4h,0d2h,0d3h,0c7h,0c8h,0c6h,0d4h,0d2h,0d3h,0d5h,0d6h	; 783d  ......................
	defw 000a5h,00016h	; 7853
	defb 0c7h,0c8h,0c0h,0c0h,0c7h,0d7h,0c6h,0d8h,0c6h,0d9h,0c6h,0dah,0dbh,0dch,0ddh,0c8h,0c6h,0dah,0deh,0dfh,0e0h,0c0h	; 7857  ......................
	defw 000c5h,00016h	; 786d
	defb 0e1h,0e2h,0c0h,0c0h,0e3h,0e4h,0c6h,0c0h,0c6h,0c0h,0c6h,0e5h,0e6h,0e7h,0e8h,0c8h,0c6h,0e5h,0e9h,0eah,0ebh,0c0h	; 7871  ......................
	defw 000e5h,00016h	; 7887
	defb 0c0h,0ech,0edh,0eeh,0efh,0c0h,0f0h,0f1h,0c6h,0c0h,0c6h,0f2h,0f3h,0f4h,0f6h,0c8h,0c6h,0f2h,0f3h,0f4h,0f7h,0c0h	; 788b  ......................
	defw 00184h,00018h	; 78a1
	defb 050h,055h,053h,048h,000h,031h,000h,050h,04ch,041h,059h,000h,053h,054h,041h,052h,054h,000h,042h,055h,054h,054h,04fh,04eh	; 78a5  PUSH.1.PLAY.START.BUTTON
	defw 001cfh,00002h	; 78bd
	defb 04fh,052h	; 78c1
	defw 00204h,00018h	; 78c3
	defb 050h,055h,053h,048h,000h,032h,000h,050h,04ch,041h,059h,000h,053h,054h,041h,052h,054h,000h,042h,055h,054h,054h,04fh,04eh	; 78c7  PUSH.2.PLAY.START.BUTTON
	defb 0ffh	; 78df

; ----------------------------------------------------------------------
; DATOS lista_tablero: La pantalla de la partida, en tres trozos de 256
;   casillas: tablero, marcadores y ventana
;   0x78e0..0x7bed  (781 bytes)
DATA_lista_tablero:
	defw 00000h,00100h	; 78e0
	defb 020h,020h,020h,020h,020h,020h,004h,005h,006h,007h,008h,009h,00ah,00bh,00ch,00ah,00dh,020h,020h,020h,020h,020h,020h,061h,062h,063h,064h,065h,066h,020h,020h,020h	; 78e4        ...........      abcdef   
	defb 020h,020h,020h,020h,020h,020h,00eh,020h,00fh,010h,011h,012h,013h,014h,015h,016h,017h,020h,020h,020h,020h,020h,020h,067h,068h,069h,06ah,06bh,06ch,020h,020h,020h	; 7904        . .........      ghijkl   
	defb 020h,020h,020h,020h,020h,020h,018h,019h,01ah,01bh,01ch,01dh,01eh,01fh,01dh,01eh,0a8h,020h,020h,020h,020h,020h,020h,06dh,06eh,06fh,070h,071h,072h,020h,020h,020h	; 7924        ...........      mnopqr   
	defb 020h,080h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,082h,092h,093h,093h,093h,093h,093h,093h,093h,094h,020h	; 7944   .............................. 
	defb 020h,087h,0a0h,0a0h,0b8h,0a0h,0b9h,0a0h,0bah,0a0h,0bbh,0a0h,0bch,0a0h,0bdh,0a0h,0beh,0a0h,0bfh,0a0h,0a0h,083h,09ah,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0afh,020h	; 7964   .............................. 
	defb 020h,087h,0a0h,088h,089h,08ah,089h,08ah,089h,08ah,089h,08ah,089h,08ah,089h,08ah,089h,08ah,089h,08bh,0a0h,083h,09ah,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0afh,020h	; 7984   .............................. 
	defb 020h,087h,0b0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,083h,09ah,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0afh,020h	; 79a4   .............................. 
	defb 020h,087h,0a0h,09fh,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,08dh,0a0h,083h,09bh,09dh,09dh,09dh,09dh,09dh,09dh,09dh,095h,020h	; 79c4   .............................. 
	defw 00100h,00100h	; 79e4
	defb 020h,087h,0b1h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,083h,09ch,09eh,09eh,09eh,09eh,09eh,09eh,09eh,096h,020h	; 79e8   .............................. 
	defb 020h,087h,0a0h,09fh,089h,090h,089h,091h,089h,090h,089h,090h,089h,090h,089h,091h,089h,090h,089h,08dh,0a0h,083h,09ah,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0afh,020h	; 7a08   .............................. 
	defb 020h,087h,0b2h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,083h,09ah,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0afh,020h	; 7a28   .............................. 
	defb 020h,087h,0a0h,09fh,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,08dh,0a0h,083h,09ah,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0afh,020h	; 7a48   .............................. 
	defb 020h,087h,0b3h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,083h,09bh,09dh,09dh,09dh,09dh,09dh,09dh,09dh,095h,020h	; 7a68   .............................. 
	defb 020h,087h,0a0h,09fh,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,08dh,0a0h,083h,09ah,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0afh,020h	; 7a88   .............................. 
	defb 020h,087h,0b4h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,083h,09ah,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0afh,020h	; 7aa8   .............................. 
	defb 020h,087h,0a0h,09fh,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,08dh,0a0h,083h,09ah,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0afh,020h	; 7ac8   .............................. 
	defw 00200h,00100h	; 7ae8
	defb 020h,087h,0b5h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,083h,09ah,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0afh,020h	; 7aec   .............................. 
	defb 020h,087h,0a0h,09fh,089h,090h,089h,091h,089h,090h,089h,090h,089h,090h,089h,091h,089h,090h,089h,08dh,0a0h,083h,09bh,09dh,09dh,09dh,09dh,09dh,09dh,09dh,095h,020h	; 7b0c   .............................. 
	defb 020h,087h,0b6h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,083h,09ch,09eh,09eh,09eh,09eh,09eh,09eh,09eh,096h,020h	; 7b2c   .............................. 
	defb 020h,087h,0a0h,09fh,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,090h,089h,08dh,0a0h,083h,09ah,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0afh,020h	; 7b4c   .............................. 
	defb 020h,087h,0b7h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,08ch,0a0h,083h,09ah,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0afh,020h	; 7b6c   .............................. 
	defb 020h,087h,0a0h,08fh,089h,0aeh,089h,0aeh,089h,0aeh,089h,0aeh,089h,0aeh,089h,0aeh,089h,0aeh,089h,08eh,0a0h,083h,09ah,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0afh,020h	; 7b8c   .............................. 
	defb 020h,087h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h,083h,09ah,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0a2h,0afh,020h	; 7bac   .............................. 
	defb 020h,086h,085h,085h,085h,085h,085h,085h,085h,085h,085h,085h,085h,085h,085h,085h,085h,085h,085h,085h,085h,084h,099h,098h,098h,098h,098h,098h,098h,098h,097h,020h	; 7bcc   .............................. 
	defb 0ffh	; 7bec

; ----------------------------------------------------------------------
; DATOS suelto_7bed: EB y C9: el final de otra rutina
;   0x7bed..0x7bef  (2 bytes)
DATA_suelto_7bed:
	defb 0ebh,0c9h	; 7bed

; ======================================================================
; CODIGO 0x7bef..0x7e1b  (556 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== COPIAS A LA VRAM Y EL GANCHO =====
; ----------------------------------------------------------------------
bloque_a_vram:		; BC bytes de HL a DE. DE queda detras de lo escrito
	push af			;7bef   ; A, a salvo
	push bc			;7bf0
	push de			;7bf1
	push hl			;7bf2
	call 0005ch		;7bf3   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	pop hl			;7bf6
	pop de			;7bf7
	pop bc			;7bf8
	pop af			;7bf9   ; A, otra vez
	ex de,hl			;7bfa   ; DE + BC
	add hl,bc			;7bfb
	ex de,hl			;7bfc
	ret			;7bfd
guarda_gancho:		; Apaga H.TIMI y recuerda como estaba
	ld a,(0fd9ah)		;7bfe   ; `jp` o `ret`
	ld (0ed17h),a		;7c01   ; como estaba el gancho
	ld a,0c9h		;7c04   ; el codigo de `ret`
	ld (0fd9ah),a		;7c06   ; H.TIMI
	ret			;7c09
repone_gancho:
	ld a,(0ed17h)		;7c0a   ; como estaba el gancho
	ld (0fd9ah),a		;7c0d   ; H.TIMI
	ret			;7c10
rellena_vram:		; BC bytes de A desde HL. HL queda detras
	push af			;7c11   ; A, a salvo
	push bc			;7c12
	push de			;7c13
	ld d,a			;7c14
rellena_vram_bucle:
	ld a,d			;7c15
	call 0004dh		;7c16   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;7c19
	dec bc			;7c1a
	ld a,c			;7c1b
	or b			;7c1c
	jr nz,rellena_vram_bucle		;7c1d
	pop de			;7c1f
	pop bc			;7c20
	pop af			;7c21   ; A, otra vez
	ret			;7c22
resto_7c23:		; Sin uso: rellenaba con un valor cada ocho bytes
	push af			;7c23   ; A, a salvo
	push bc			;7c24
	push de			;7c25
resto_7c23_2:
	ld a,008h		;7c26
resto_7c23_3:
	push af			;7c28   ; A, a salvo
	ld a,(de)			;7c29
	call 0004dh		;7c2a   ; BIOS WRTVRM - Writes data in VRAM
	dec bc			;7c2d
	ld a,c			;7c2e
	or b			;7c2f
	jr z,resto_7c23_4		;7c30
	inc hl			;7c32
	pop af			;7c33   ; A, otra vez
	dec a			;7c34
	jr nz,resto_7c23_3		;7c35
	inc de			;7c37
	jp resto_7c23_2		;7c38
resto_7c23_4:
	pop af			;7c3b   ; A, otra vez
	pop de			;7c3c
	pop bc			;7c3d
	pop af			;7c3e   ; A, otra vez
	ret			;7c3f

; ----------------------------------------------------------------------
; ===== LEER MANDOS Y TECLADO =====
; ----------------------------------------------------------------------
lee_jugador_1:		; A = lo pulsado por el jugador 1: bits 0-3 arriba, abajo, izquierda y derecha; 4 tecla F; 5 boton
	call lee_todo		;7c40
	ld a,(0e1a1h)		;7c43   ; lo pulsado por el jugador 1
	or a			;7c46   ; es cero?
	jr nz,lee_jugador_1_fin		;7c47
	nop			;7c49   ; seis `nop`
	nop			;7c4a
	nop			;7c4b
	nop			;7c4c
	nop			;7c4d
	nop			;7c4e
lee_jugador_1_fin:
	ld a,(0e1a1h)		;7c4f   ; lo pulsado por el jugador 1
	or a			;7c52
	ret			;7c53
lee_todo:		; Jugador 1: cursores, espacio, RETURN, 1 y el mando 1. Jugador 2: los mismos cursores, HOME, SELECT, 2 y el mando 2
	push af			;7c54   ; A, a salvo
	push bc			;7c55
	push de			;7c56
	push hl			;7c57
	push ix		;7c58
	push iy		;7c5a
	ld a,(0ed15h)		;7c5c   ; pausa entre teclas F
	or a			;7c5f   ; es cero?
	jp z,lee_todo_2		;7c60
	dec a			;7c63
	ld (0ed15h),a		;7c64   ; una lectura menos
lee_todo_2:
	call teclado_1		;7c67   ; teclado, para el 1
	call teclado_2		;7c6a   ; teclado, para el 2
	call mando_1		;7c6d   ; el mando 1
	call mando_2		;7c70   ; el mando 2
	call teclas_f		;7c73   ; F1, F2 y F3
	call teclas_1_2		;7c76   ; las teclas 1 y 2
	ld a,(0ed10h)		;7c79   ; el teclado y el mando, juntos
	ld b,a			;7c7c
	ld a,(0e1a1h)		;7c7d   ; lo pulsado por el jugador 1
	or b			;7c80
	ld (0e1a1h),a		;7c81   ; lo pulsado por el jugador 1
	ld a,(0ed11h)		;7c84   ; y los del 2
	ld b,a			;7c87
	ld a,(0e1a2h)		;7c88   ; lo pulsado por el jugador 2
	or b			;7c8b
	ld (0e1a2h),a		;7c8c   ; lo pulsado por el jugador 2
	pop iy		;7c8f
	pop ix		;7c91
	pop hl			;7c93
	pop de			;7c94
	pop bc			;7c95
	pop af			;7c96   ; A, otra vez
	ret			;7c97
teclado_1:
	ld a,000h		;7c98
	call 000d5h		;7c9a   ; BIOS GTSTCK - Returns the joystick status | GTSTCK 0: los cursores
	call cruceta_a_bits		;7c9d   ; a bits
	ld a,008h		;7ca0   ; fila 8: espacio y cursores
	call 00141h		;7ca2   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT
	cpl			;7ca5   ; 1 = pulsada
	sla a		;7ca6   ; el espacio, del bit 0 al 5
	sla a		;7ca8
	sla a		;7caa
	sla a		;7cac
	sla a		;7cae
	and 020h		;7cb0   ; bit 5: boton
	ld (0e1a1h),a		;7cb2   ; lo pulsado por el jugador 1
	ld a,007h		;7cb5   ; fila 7
	call 00141h		;7cb7   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;7cba
	srl a		;7cbb   ; RETURN, del bit 7 al 5
	srl a		;7cbd
	and 020h		;7cbf
	ld b,a			;7cc1
	ld a,(0e1a1h)		;7cc2   ; lo pulsado por el jugador 1
	or b			;7cc5
	ld b,a			;7cc6
	ld a,(0ed12h)		;7cc7   ; la cruceta
	or b			;7cca
	ld (0e1a1h),a		;7ccb   ; lo pulsado por el jugador 1
	ret			;7cce
teclado_2:
	ld a,008h		;7ccf   ; fila 8
	call 00141h		;7cd1   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;7cd4
	ld b,a			;7cd5
	and 0f0h		;7cd6   ; los cuatro cursores
	bit 4,a		;7cd8   ; izquierda
	jr z,teclado_2_arriba		;7cda
	set 2,a		;7cdc   ; bit 2
teclado_2_arriba:
	bit 5,a		;7cde   ; arriba
	jr z,teclado_2_abajo		;7ce0
	set 0,a		;7ce2   ; bit 0
teclado_2_abajo:
	bit 6,a		;7ce4   ; abajo
	jr z,teclado_2_derecha		;7ce6
	set 1,a		;7ce8   ; bit 1
teclado_2_derecha:
	bit 7,a		;7cea   ; derecha
	jr z,teclado_2_boton		;7cec
	set 3,a		;7cee   ; bit 3
teclado_2_boton:
	and 00fh		;7cf0
	ld c,a			;7cf2
	ld a,b			;7cf3
	sla a		;7cf4   ; cuatro giros, uno menos que en 0x7CA6: al bit 5 llega la tecla HOME, no el espacio
	sla a		;7cf6
	sla a		;7cf8
	sla a		;7cfa
	and 020h		;7cfc
	or c			;7cfe
	ld (0e1a2h),a		;7cff   ; lo pulsado por el jugador 2
	ld a,007h		;7d02   ; fila 7
	call 00141h		;7d04   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;7d07
	srl a		;7d08   ; SELECT, del bit 6 al 5
	and 020h		;7d0a
	ld b,a			;7d0c
	ld a,(0e1a2h)		;7d0d   ; lo pulsado por el jugador 2
	or b			;7d10
	ld (0e1a2h),a		;7d11   ; lo pulsado por el jugador 2
	ret			;7d14
mando_1:
	ld a,001h		;7d15
	call 000d5h		;7d17   ; BIOS GTSTCK - Returns the joystick status | GTSTCK 1
	call cruceta_a_bits		;7d1a
	ld a,001h		;7d1d   ; boton A
	call 000d8h		;7d1f   ; BIOS GTTRIG - Returns current trigger status
	ld (0ed10h),a		;7d22   ; botones del mando 1
	ld a,003h		;7d25   ; boton B
	call 000d8h		;7d27   ; BIOS GTTRIG - Returns current trigger status
	ld b,000h		;7d2a
	cp 0ffh		;7d2c   ; FF = pulsado
	jr nz,mando_1_a		;7d2e
	set 5,b		;7d30   ; bit 5
mando_1_a:
	ld a,(0ed10h)		;7d32   ; botones del mando 1
	cp 0ffh		;7d35
	jr nz,mando_1_junta		;7d37
	set 5,b		;7d39
mando_1_junta:
	ld a,(0ed12h)		;7d3b   ; y la cruceta
	or b			;7d3e
	ld (0ed10h),a		;7d3f   ; botones del mando 1
	ret			;7d42
mando_2:
	ld a,002h		;7d43
	call 000d5h		;7d45   ; BIOS GTSTCK - Returns the joystick status | GTSTCK 2
	call cruceta_a_bits		;7d48
	ld a,002h		;7d4b   ; boton A
	call 000d8h		;7d4d   ; BIOS GTTRIG - Returns current trigger status
	ld (0ed11h),a		;7d50   ; botones del mando 2
	ld a,004h		;7d53   ; boton B
	call 000d8h		;7d55   ; BIOS GTTRIG - Returns current trigger status
	ld b,000h		;7d58
	cp 0ffh		;7d5a
	jr nz,mando_2_a		;7d5c
	set 5,b		;7d5e   ; bit 5
mando_2_a:
	ld a,(0ed11h)		;7d60   ; botones del mando 2
	cp 0ffh		;7d63
	jr nz,mando_2_junta		;7d65
	set 5,b		;7d67
mando_2_junta:
	ld a,(0ed12h)		;7d69   ; cruceta, en bits
	or b			;7d6c
	ld (0ed11h),a		;7d6d   ; botones del mando 2
	ret			;7d70
teclas_f:		; F1, F2 y F3 pasan por boton aparte
	ld a,(0ed15h)		;7d71   ; pausa entre teclas F
	or a			;7d74   ; hace poco que se pulso una
	ret nz			;7d75
	ld a,006h		;7d76   ; fila 6
	call 00141h		;7d78   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;7d7b
	and 0e0h		;7d7c   ; F1, F2 y F3: bits 5, 6 y 7
	ld (0ed14h),a		;7d7e   ; cual, para quien la atienda
	or a			;7d81   ; es cero?
	ret z			;7d82
	ld a,040h		;7d83   ; 64 lecturas sin mirar otra vez
	ld (0ed15h),a		;7d85   ; pausa entre teclas F
	ld a,010h		;7d88   ; bit 4: tecla F
	ld (0e1a1h),a		;7d8a   ; lo pulsado por el jugador 1
	xor a			;7d8d   ; y todo lo demas, suelto
	ld (0e1a2h),a		;7d8e   ; lo pulsado por el jugador 2
	ld (0ed10h),a		;7d91   ; botones del mando 1
	ld (0ed11h),a		;7d94   ; botones del mando 2
	ret			;7d97
teclas_1_2:		; Solo en el titulo: 1 y 2 hacen de boton de cada jugador
	ld a,(0ed16h)		;7d98   ; 0 = valen las teclas 1 y 2
	or a			;7d9b   ; 0xED16 = FF: ya no valen
	ret nz			;7d9c
	ld a,000h		;7d9d   ; fila 0
	call 00141h		;7d9f   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;7da2
	ld hl,0e1a1h		;7da3   ; jugador 1
	bit 1,a		;7da6   ; el 1
	jp nz,teclas_1_2_pon		;7da8
	inc hl			;7dab   ; jugador 2
	bit 2,a		;7dac   ; el 2
	ret z			;7dae
teclas_1_2_pon:
	ld a,020h		;7daf   ; bit 5: boton
	ld (hl),a			;7db1
	ret			;7db2
cruceta_a_bits:		; De las ocho direcciones de GTSTCK a cuatro bits, en 0xED12
	ld b,000h		;7db3
	or a			;7db5   ; quieta
	jr z,cruceta_fin		;7db6
	cp 001h		;7db8   ; arriba
	jr nz,cruceta_2		;7dba
	set 0,b		;7dbc   ; bit 0
cruceta_2:
	cp 002h		;7dbe   ; arriba y derecha
	jr nz,cruceta_3		;7dc0
	set 0,b		;7dc2
	set 3,b		;7dc4
cruceta_3:
	cp 003h		;7dc6   ; derecha
	jr nz,cruceta_4		;7dc8
	set 3,b		;7dca   ; bit 3
cruceta_4:
	cp 004h		;7dcc   ; abajo y derecha
	jr nz,cruceta_5		;7dce
	set 1,b		;7dd0
	set 3,b		;7dd2
cruceta_5:
	cp 005h		;7dd4   ; abajo
	jr nz,cruceta_6		;7dd6
	set 1,b		;7dd8   ; bit 1
cruceta_6:
	cp 006h		;7dda   ; abajo e izquierda
	jr nz,cruceta_7		;7ddc
	set 1,b		;7dde
	set 2,b		;7de0
cruceta_7:
	cp 007h		;7de2   ; izquierda
	jr nz,cruceta_8		;7de4
	set 2,b		;7de6   ; bit 2
cruceta_8:
	cp 008h		;7de8   ; arriba e izquierda
	jr nz,cruceta_fin		;7dea
	set 0,b		;7dec
	set 2,b		;7dee
cruceta_fin:
	ld a,b			;7df0
	ld (0ed12h),a		;7df1   ; cruceta, en bits
	ret			;7df4

; ----------------------------------------------------------------------
; ===== LISTAS DE TEXTOS =====
; ----------------------------------------------------------------------
texto_en_casilla:		; BC letras de HL en la casilla DE de la pantalla
	push af			;7df5   ; A, a salvo
	push bc			;7df6
	push de			;7df7
	push hl			;7df8
	push hl			;7df9
	ex de,hl			;7dfa
	ld de,07800h		;7dfb   ; la tabla de nombres
	add hl,de			;7dfe
	ex de,hl			;7dff
	pop hl			;7e00
	call bloque_a_vram		;7e01
	pop hl			;7e04
	pop de			;7e05
	pop bc			;7e06
	pop af			;7e07   ; A, otra vez
	ret			;7e08
pinta_lista:		; Textos seguidos: direccion, longitud y letras. Un FF al principio de uno, y se acabo
	ld a,(hl)			;7e09
	cp 0ffh		;7e0a
	ret z			;7e0c
	ld e,(hl)			;7e0d   ; la direccion
	inc hl			;7e0e
	ld d,(hl)			;7e0f
	inc hl			;7e10
	ld c,(hl)			;7e11   ; la longitud
	inc hl			;7e12
	ld b,(hl)			;7e13
	inc hl			;7e14
	call texto_en_casilla		;7e15
	add hl,bc			;7e18   ; al siguiente
	jr pinta_lista		;7e19

; ----------------------------------------------------------------------
; DATOS relleno_3: Relleno, igual en las dos versiones
;   0x7e1b..0x80af  (660 bytes)
DATA_relleno_3:
	defb 021h,000h,0fbh,0c1h,080h,001h,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,001h,000h,0fbh,021h,000h,0fbh,0c1h,088h,012h,000h,0fbh	; 7e1b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,088h,01bh,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,088h,00dh,000h,0fbh,021h,000h,0fbh,0c1h,088h,016h,000h,0fbh	; 7e3b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,088h,000h,000h,0fbh,021h,000h,0fbh,0c1h,088h,007h,000h,0fbh,021h,000h,0fbh,0c1h,088h,010h,000h,0fbh,021h,000h,0fbh,0c1h,090h,019h,000h,0fbh	; 7e5b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,00ah,000h,0fbh,021h,000h,0fbh,0c1h,080h,013h,000h,0fbh,021h,000h,0fbh,0c1h,080h,01ch,000h,0fbh	; 7e7b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,00eh,000h,0fbh,021h,000h,0fbh,0c1h,080h,000h,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh	; 7e9b  !.......!.......!.......!.......
	defb 021h,000h,0a1h,063h,000h,0fbh,027h,033h,021h,000h,0fbh,0c1h,088h,011h,000h,0fbh,021h,000h,0fbh,0c1h,088h,01ah,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh	; 7ebb  !..c..'3!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,088h,00ch,000h,0fbh,021h,000h,0fbh,0c1h,088h,015h,000h,0fbh,021h,000h,0fbh,0c1h,088h,001h,000h,0fbh,021h,000h,0fbh,0c1h,0b0h,004h,000h,0fbh	; 7edb  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,0a0h,00fh,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,018h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,00ah,000h,0fbh	; 7efb  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,0a0h,013h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,01ch,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,00dh,000h,0fbh	; 7f1b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,0a8h,016h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,007h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,010h,000h,0fbh	; 7f3b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,0a8h,019h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,00bh,000h,0fbh,021h,000h,0fbh,0c1h,0b0h,000h,000h,0fbh	; 7f5b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,0a0h,004h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,000h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,00eh,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,017h,000h,0fbh	; 7f7b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,0a0h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,009h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,012h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,000h,000h,0fbh	; 7f9b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,0a8h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,000h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,015h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,01eh,000h,0fbh	; 7fbb  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,0a8h,006h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,010h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,019h,000h,0fbh,021h,000h,0fbh,0c1h,090h,01fh,000h,0fbh	; 7fdb  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,080h,00ah,000h,0fbh,021h,000h,0fbh,0c1h,080h,013h,000h,0fbh,021h,000h,0fbh,0c1h,080h,01ch,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh	; 7ffb  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,080h,00dh,000h,0fbh,021h,000h,0fbh,0c1h,080h,016h,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,088h,008h,000h,0fbh	; 801b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,088h,001h,000h,0fbh,021h,000h,0fbh,0c1h,088h,001h,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,088h,00bh,000h,0fbh	; 803b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,088h,014h,000h,0fbh,021h,000h,0fbh,0c1h,088h,01dh,000h,0fbh,021h,000h,0fbh,0c1h,088h,002h,000h,0fbh,021h,000h,0fbh,0c1h,090h,00fh,000h,0fbh	; 805b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,080h,000h,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,001h,000h,0fbh,021h,000h,0fbh,0c1h,080h,012h,000h,0fbh	; 807b  !.......!.......!.......!.......
	defb 021h,000h,0fbh,0c1h,080h,01bh,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 809b  !.......!.......!...

; ======================================================================
; CODIGO 0x80af..0x80b8  (9 bytes)
; ======================================================================


titulo_y_firma:
	call pinta_lista		;80af   ; el titulo
	ld hl,080b8h		;80b2   ; y la firma
	jp pinta_lista		;80b5

; ----------------------------------------------------------------------
; DATOS lista_firma: ";1983 TSUKUDA ORIGINAL" y "COPYRIGHT;1985 BY PONY INC.";
;   el punto y coma se pinta como el simbolo de copyright
;   0x80b8..0x80f2  (58 bytes)
DATA_lista_firma:
	defw 00285h,00016h	; 80b8
	defb 03bh,031h,039h,038h,033h,020h,054h,053h,055h,04bh,055h,044h,041h,020h,04fh,052h,049h,047h,049h,04eh,041h,04ch	; 80bc  ;1983 TSUKUDA ORIGINAL
	defw 002e3h,0001bh	; 80d2
	defb 043h,04fh,050h,059h,052h,049h,047h,048h,054h,03bh,031h,039h,038h,035h,020h,042h,059h,020h,050h,04fh,04eh,059h,020h,049h,04eh,043h,02eh	; 80d6  COPYRIGHT;1985 BY PONY INC.
	defb 0ffh	; 80f1

; ======================================================================
; CODIGO 0x80f2..0x80f8  (6 bytes)
; ======================================================================


texto_y_recuadro:
	call pinta_texto		;80f2   ; lo escribe
	jp recuadro		;80f5

; ----------------------------------------------------------------------
; DATOS relleno_4: Relleno: 3.080 bytes; en la otra version son FF
;   0x80f8..0x8d00  (3080 bytes)
DATA_relleno_4:
	defb 0ffh,000h,0ffh,000h,0feh,000h,0ffh,000h,0f1h,00eh,000h,08eh,000h,04fh,004h,05eh,000h,0feh,004h,0deh,004h,0deh,004h,08fh,0efh,000h,0aeh,000h,07fh,004h,0dfh,004h	; 80f8  .............O.^................
	defb 0dfh,004h,08eh,004h,0dfh,004h,0cfh,004h,020h,0feh,000h,0f6h,020h,0ffh,020h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0feh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8118  ........ ... . .................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0f2h,0ddh,000h,04ch,004h,0cfh,004h,0dch,004h,0ddh,004h,0ddh,000h,05dh,004h,0dfh,0ffh,000h,04fh,004h,0cfh,000h,05dh,000h	; 8138  ...........L.........]....O...].
	defb 0fdh,000h,07dh,004h,0cfh,000h,0dfh,004h,000h,0ffh,000h,0ffh,000h,0feh,000h,0ffh,000h,0feh,000h,0fdh,000h,0feh,000h,0fch,0ffh,020h,0ffh,000h,0ffh,000h,0ffh,020h	; 8158  ..}...................... ..... 
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,07fh,0ffh,080h,0ffh,000h,0ffh,000h,0dbh,080h,0ffh,080h,0feh,080h,0dfh,080h,0fah,09fh,000h,0beh,000h,0bfh,000h,0bfh,080h	; 8178  ................................
	defb 0ffh,000h,0dah,080h,0dfh,080h,0dfh,000h,000h,0feh,000h,0d6h,000h,0feh,000h,0dfh,000h,0ffh,000h,0ffh,000h,0feh,000h,0feh,0ffh,008h,0ffh,000h,0ffh,000h,0feh,000h	; 8198  ................................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0feh,000h,035h,0dfh,0c0h,0f2h,080h,0dah,0c0h,0dah,080h,0fbh,0c0h,0dfh,0c0h,0dbh,080h,0deh,0fbh,000h,0dbh,000h,0dbh,000h,0dah,080h	; 81b8  ........5.......................
	defb 0ffh,080h,0deh,000h,0ffh,040h,0dfh,040h,000h,0ffh,001h,0feh,000h,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0fch,0ffh,000h,0ffh,000h,0ffh,000h,0feh,000h	; 81d8  .....@.@........................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,010h,0e2h,0ddh,000h,09dh,004h,09fh,000h,05dh,000h,0fdh,000h,09ch,000h,0ddh,004h,0dfh,0ffh,000h,0dfh,000h,0dfh,000h,0dch,014h	; 81f8  ...............]................
	defb 0dfh,004h,0ddh,004h,09dh,000h,0ddh,004h,000h,0fdh,000h,0ffh,000h,0ffh,000h,0f7h,000h,0ffh,000h,0fdh,000h,0ffh,000h,0fch,0ffh,020h,0ffh,000h,0ffh,000h,0feh,020h	; 8218  ......................... ..... 
	defb 0feh,000h,0ffh,000h,0feh,000h,0ffh,000h,0c8h,07fh,030h,0f7h,020h,07fh,024h,0bfh,024h,0ffh,024h,07fh,014h,0ffh,024h,03fh,0ffh,000h,0ffh,024h,0ffh,014h,0ffh,024h	; 8238  ..........0. .$.$.$...$?...$...$
	defb 0f7h,020h,0ffh,020h,0ffh,034h,07fh,024h,000h,0ffh,000h,0fbh,000h,0ffh,000h,0feh,000h,0ffh,000h,0fdh,000h,0ffh,000h,0ffh,0ffh,020h,0feh,000h,0ffh,000h,0feh,000h	; 8258  . . .4.$................. ......
	defb 0ffh,000h,0fdh,000h,0ffh,000h,0ffh,000h,04dh,0fbh,0b1h,0fah,0b0h,0fah,010h,0bbh,0b0h,0ffh,0b0h,0ffh,030h,0fbh,0b0h,0feh,0fbh,090h,0fah,012h,0bfh,0b0h,0ffh,030h	; 8278  ........M...........0..........0
	defb 0fah,0a0h,0feh,030h,0ffh,090h,0ffh,0a0h,000h,0ffh,000h,0feh,000h,0ffh,000h,0f6h,000h,0ffh,000h,0fch,000h,0ffh,000h,0feh,0ffh,000h,0dfh,004h,0ffh,000h,0ffh,000h	; 8298  ...0............................
	defb 0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h,07ch,09fh,080h,09fh,080h,0dfh,080h,0ffh,080h,0deh,080h,0bfh,080h,0dfh,081h,09eh,0dfh,080h,0ffh,080h,0fbh,000h,0beh,080h	; 82b8  ........|.......................
	defb 0ffh,080h,0dfh,000h,0ffh,000h,09fh,080h,000h,0ffh,000h,0f7h,000h,0ffh,004h,0feh,000h,0ffh,000h,0dfh,000h,0feh,004h,0ffh,0ffh,000h,0fdh,000h,0ffh,000h,0feh,000h	; 82d8  ................................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,061h,0bfh,084h,0bfh,080h,0dfh,084h,0dfh,000h,0deh,084h,09fh,004h,0dfh,084h,0dfh,0ffh,084h,0ffh,084h,0feh,080h,0ffh,084h	; 82f8  ........a.......................
	defb 0ffh,000h,0deh,084h,0dfh,090h,0ffh,084h,000h,0fdh,020h,0feh,000h,0ffh,000h,0f7h,000h,0ffh,000h,0fdh,000h,0fdh,000h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8318  .......... .....................
	defb 0ffh,000h,0ffh,020h,0fdh,000h,0ffh,000h,0a9h,05eh,004h,0d6h,004h,0deh,010h,05eh,054h,0dfh,004h,0d6h,044h,0d7h,014h,0deh,0ffh,000h,0deh,004h,0deh,000h,0deh,004h	; 8338  ... .....^.....^T...D...........
	defb 0feh,000h,0deh,004h,0feh,000h,0d6h,064h,020h,0ffh,000h,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h,0feh,000h,0ffh,000h,0fch,0ffh,000h,0ffh,000h,0ffh,000h,0feh,000h	; 8358  .......d .......................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,03ah,0feh,080h,0ddh,000h,0dfh,0c0h,0ffh,084h,0dfh,084h,0ffh,0c0h,0feh,005h,0dfh,0ffh,000h,0ffh,0c4h,0ffh,084h,0ffh,0c0h	; 8378  ........:.......................
	defb 0dfh,000h,0ffh,080h,0dfh,000h,0ffh,080h,000h,0ffh,000h,0fdh,000h,0fdh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0feh,0ffh,000h,0ffh,000h,0feh,000h,0ffh,000h	; 8398  ................................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,062h,0dfh,094h,0dfh,094h,0dfh,094h,09eh,094h,0dfh,094h,0fch,094h,0ffh,094h,0ffh,0dfh,015h,09fh,014h,0ffh,000h,0dfh,094h	; 83b8  ........b.......................
	defb 0ffh,000h,0dfh,094h,0ffh,090h,09fh,094h,000h,0ffh,000h,0dfh,000h,0fdh,000h,0fch,000h,0ffh,000h,0feh,000h,0ffh,000h,0ffh,0ffh,000h,0feh,000h,0feh,000h,0ffh,000h	; 83d8  ................................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0a1h,07eh,040h,07eh,040h,0ffh,004h,05eh,044h,0ffh,044h,05fh,004h,0feh,044h,0ffh,0ffh,000h,0feh,044h,07fh,004h,0feh,004h	; 83f8  .........~@~@..^D.D_..D....D....
	defb 0ffh,044h,0deh,044h,0ffh,044h,0ffh,040h,000h,0ffh,000h,0fch,000h,0f7h,000h,0f6h,000h,0ffh,000h,0feh,000h,0ffh,000h,0f7h,0ffh,000h,0ffh,000h,0fdh,000h,0ffh,000h	; 8418  .D.D.D.@........................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0c4h,0ffh,000h,0bah,020h,0fbh,030h,0fbh,010h,0bfh,020h,0fbh,000h,0fbh,000h,0bbh,0fbh,020h,0fbh,000h,0fbh,000h,0fbh,020h	; 8438  ............ .0... ...... ..... 
	defb 0fbh,000h,03bh,020h,0ffh,020h,0fbh,000h,000h,0feh,000h,0ffh,000h,0fch,000h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0f6h,0ffh,000h,0ffh,000h,0ffh,000h,0feh,000h	; 8458  ..; . ..........................
	defb 0ffh,000h,0f5h,000h,0ffh,000h,0ffh,000h,032h,0dfh,084h,0dfh,004h,0ffh,084h,0f7h,004h,0ffh,084h,0dfh,084h,0ffh,084h,0dfh,0ffh,080h,0ffh,085h,0ffh,004h,0ffh,084h	; 8478  ........2.......................
	defb 0ffh,004h,0dfh,084h,0ffh,084h,0dfh,004h,000h,0ffh,000h,0ffh,000h,0dfh,000h,0ffh,000h,0ffh,008h,0ffh,000h,0ffh,000h,0feh,0ffh,000h,0feh,000h,0feh,000h,0ffh,000h	; 8498  ................................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0dfh,000h,0e5h,09fh,012h,05eh,010h,0ffh,010h,0bfh,010h,0deh,010h,0ffh,010h,05fh,010h,05eh,0dfh,010h,09eh,010h,0dfh,010h,09eh,010h	; 84b8  ...........^........._.^........
	defb 0ffh,010h,0dfh,010h,0ffh,010h,0feh,010h,000h,0fdh,000h,0f6h,000h,0feh,000h,0fdh,000h,0ffh,000h,0f6h,000h,0ffh,000h,0feh,0ffh,000h,0feh,004h,0ffh,000h,0feh,000h	; 84d8  ................................
	defb 0feh,000h,0feh,000h,0ffh,000h,0ffh,000h,0dch,0ffh,000h,0bfh,020h,0bfh,020h,0abh,020h,0bbh,000h,06fh,020h,0e7h,000h,0feh,0afh,000h,0afh,020h,0ffh,000h,0ffh,000h	; 84f8  ............ . . ..o ...... ....
	defb 0ebh,000h,0f7h,000h,0fbh,020h,0fbh,000h,020h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0fdh,000h,0fch,000h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0feh,000h	; 8518  ..... .. .......................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0fdh,000h,0c1h,0feh,024h,0beh,020h,03eh,014h,0beh,024h,07fh,024h,0feh,014h,0feh,004h,03eh,0bfh,000h,07eh,004h,0feh,024h,0beh,004h	; 8538  ..........$. >..$.$....>..~..$..
	defb 03fh,024h,0ffh,020h,0ffh,000h,07eh,004h,000h,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,020h,0ffh,020h,0ffh,000h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8558  ?$. ..~........... . ...........
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,09ah,0fdh,024h,0ffh,065h,07fh,024h,0ffh,004h,0ffh,064h,07fh,004h,0ffh,064h,07eh,0ffh,004h,07fh,064h,07fh,004h,0ffh,024h	; 8578  ..........$.e.$...d...d~...d...$
	defb 0ffh,064h,0ffh,024h,0ffh,024h,0ffh,064h,000h,0ffh,000h,0fdh,000h,0feh,000h,0dfh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,0ffh,000h,0feh,000h,0ffh,000h,0f7h,000h	; 8598  .d.$.$.d........................
	defb 0ffh,000h,0dfh,000h,0ffh,000h,0ffh,000h,0d6h,03fh,021h,0bfh,020h,0ffh,020h,0bfh,020h,0ffh,020h,0ffh,020h,0ffh,000h,0bbh,0ffh,000h,0fdh,020h,0ffh,000h,0bbh,020h	; 85b8  .........?!. . . . . ...... ... 
	defb 0ffh,020h,0bfh,020h,0ffh,020h,03fh,020h,000h,0ffh,004h,0feh,000h,0feh,000h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,005h,0f6h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 85d8  . . . ? ........................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,061h,0dfh,004h,0deh,080h,0bfh,084h,09fh,004h,0deh,084h,0dfh,084h,0feh,084h,09eh,0ffh,004h,0feh,084h,0ffh,084h,0feh,094h	; 85f8  ........a.......................
	defb 0ffh,000h,0deh,084h,0ffh,000h,0deh,084h,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h	; 8618  ................................
	defb 0ffh,000h,0ffh,000h,0fdh,000h,0ffh,000h,0d2h,0ffh,004h,0ffh,004h,0fdh,004h,02fh,020h,0fdh,004h,07dh,004h,0fdh,004h,0bdh,07fh,000h,0edh,024h,0fdh,004h,0bdh,004h	; 8638  .............../ ..}.......$....
	defb 0ffh,004h,03dh,024h,0ffh,000h,0edh,004h,000h,0ffh,000h,0fdh,000h,0fdh,000h,0feh,000h,0ffh,000h,0f7h,000h,0ffh,000h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8658  ..=$............................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,03bh,0ffh,08ch,0dch,084h,0ffh,044h,0dfh,084h,0ffh,084h,0deh,0c4h,0ffh,044h,0ffh,0ffh,084h,0dfh,084h,0feh,004h,0ffh,004h	; 8678  ........;.....D.......D.........
	defb 0ffh,004h,0feh,080h,0ffh,084h,0deh,084h,000h,0fdh,000h,0ffh,000h,0ffh,00ch,0dfh,000h,0ffh,040h,0feh,000h,0ffh,004h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8698  ..................@.............
	defb 0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h,00fh,0ffh,0f0h,0ffh,030h,0ffh,090h,0fah,070h,0fdh,0d0h,0ffh,050h,0fbh,0b0h,0ffh,0fbh,0b0h,0fah,0f0h,0ffh,0b0h,0fbh,0d0h	; 86b8  ............0...p...P...........
	defb 0fbh,0a0h,0feh,0f0h,0ffh,030h,0ffh,030h,000h,0ffh,000h,0dfh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0feh,000h,0ffh,000h,0ffh,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h	; 86d8  .....0.0........................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0a8h,0dfh,044h,0dfh,050h,0ffh,040h,0dfh,014h,0dfh,004h,0dfh,000h,0dfh,004h,0dch,0dfh,004h,0ffh,050h,0ffh,000h,0dfh,054h	; 86f8  ..........D.P.@............P...T
	defb 0ffh,000h,0dfh,004h,0dfh,044h,0dfh,044h,020h,0ffh,000h,0ffh,000h,0feh,000h,0feh,000h,0feh,000h,0feh,000h,0feh,000h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,020h	; 8718  .....D.D ...................... 
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,096h,07bh,060h,0e9h,000h,06dh,040h,0fdh,060h,0ffh,020h,0ebh,000h,0fdh,060h,0fdh,0ffh,000h,06fh,020h,0f9h,000h,0efh,040h	; 8738  .........{`..m@.`. ...`...o ...@
	defb 0f9h,020h,0e9h,020h,0fbh,020h,0fbh,000h,000h,0ffh,000h,0feh,000h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0feh,0ffh,000h,0ffh,000h,0feh,000h,0ffh,000h	; 8758  . . . ..........................
	defb 0ffh,000h,0ffh,020h,0ffh,000h,0ffh,000h,045h,0ffh,0b2h,0fbh,010h,0ffh,090h,0fbh,030h,0beh,090h,0beh,0b0h,0bfh,030h,0bfh,0fbh,000h,0bbh,0a0h,0ffh,020h,0ffh,018h	; 8778  ... ....E.......0.....0...... ..
	defb 0fbh,010h,0ffh,0b2h,0ffh,020h,0feh,0b0h,000h,0feh,000h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0feh,000h,0ffh,000h,0f7h,0ffh,000h,0ffh,000h,0ffh,000h,0feh,000h	; 8798  ..... ..........................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,039h,0dfh,004h,0deh,004h,0dfh,0c6h,0deh,044h,0deh,084h,0dfh,004h,0ffh,0c4h,0dfh,0ffh,004h,0ffh,084h,0feh,000h,0ffh,0c6h	; 87b8  ........9.......D...............
	defb 0ffh,000h,0dfh,044h,0dfh,084h,0deh,084h,000h,0dfh,000h,0ffh,000h,0ffh,000h,0f5h,000h,0ffh,000h,0ffh,000h,0ffh,000h,0feh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 87d8  ...D............................
	defb 0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h,0e5h,05ah,000h,09ah,000h,0dah,000h,0dah,000h,0dbh,000h,05ah,000h,0dbh,000h,09ah,0fbh,000h,09bh,000h,0fah,000h,05ah,000h	; 87f8  .........Z.........Z..........Z.
	defb 0fbh,000h,0dah,000h,0dah,000h,0bah,000h,000h,0ffh,000h,0feh,000h,0feh,000h,0ffh,000h,0ffh,000h,0f7h,000h,0ffh,000h,0f7h,0ffh,000h,0feh,000h,0ffh,000h,0fdh,000h	; 8818  ................................
	defb 0feh,000h,0ffh,000h,0ffh,000h,0feh,000h,012h,0edh,0a4h,0fch,0a4h,0ffh,084h,0edh,024h,0ffh,0e0h,0edh,024h,0ffh,0c4h,0fch,0efh,080h,0ffh,004h,0edh,004h,0ffh,044h	; 8838  ................$...$..........D
	defb 0ffh,084h,0ffh,080h,0efh,044h,0fdh,0c4h,000h,0ffh,000h,0feh,000h,0feh,000h,0fch,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8858  .....D..........................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,04fh,0ffh,0b0h,0fah,030h,0fbh,0b0h,0fah,010h,0bbh,090h,0feh,030h,0ffh,0b0h,0ffh,0fbh,030h,0ffh,0b0h,0fbh,090h,0ffh,0b0h	; 8878  ........O...0.......0....0......
	defb 0ffh,0b0h,0fbh,030h,0feh,090h,0ffh,0b0h,000h,0ffh,000h,0feh,000h,0feh,000h,0d6h,000h,0ffh,000h,0ffh,000h,0feh,040h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0feh,008h	; 8898  ...0..................@.........
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,09fh,0ffh,020h,07ah,060h,07ah,060h,0fah,060h,0ffh,040h,0fah,020h,0feh,020h,07eh,0fbh,000h,0fbh,020h,0ffh,040h,0ffh,020h	; 88b8  .......... z`z`.`.@. . ~... .@. 
	defb 0ffh,020h,07bh,060h,0ffh,020h,07ah,040h,000h,0ffh,000h,0fch,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h	; 88d8  . {`. z@........................
	defb 0ffh,000h,0deh,000h,0ffh,000h,0ffh,000h,0c5h,0f2h,020h,07ah,000h,07bh,000h,0bah,000h,07bh,000h,0bah,000h,0fbh,020h,07eh,0fbh,020h,0f2h,020h,0fah,010h,0feh,000h	; 88f8  .......... z.{...{.... ~. . ....
	defb 0ffh,000h,0feh,020h,0fah,020h,0fah,020h,020h,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0feh,0ffh,020h,0ffh,000h,0ffh,000h,0ffh,000h	; 8918  ... . .  ................ ......
	defb 0ffh,000h,0ffh,020h,0ffh,000h,0ffh,000h,0e5h,0fbh,000h,052h,000h,0dbh,000h,09bh,010h,0dfh,000h,0dah,010h,0deh,010h,0dah,0fbh,000h,09bh,000h,0ffh,000h,05bh,000h	; 8938  ... .......R..................[.
	defb 0dbh,000h,0dfh,000h,0fbh,000h,0dah,000h,020h,0feh,000h,0fdh,000h,0ffh,000h,0f4h,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8958  ........ .......................
	defb 0ffh,000h,0ffh,000h,0ffh,020h,0ffh,000h,047h,0bbh,0b0h,0beh,0b0h,0feh,0b0h,0ffh,0b0h,0ffh,0b0h,0feh,0b0h,0fbh,0b0h,0f8h,0fbh,030h,0ffh,0b0h,0ffh,030h,0ffh,030h	; 8978  ..... ..G................0...0.0
	defb 0fbh,010h,0fbh,0b0h,0fbh,0b0h,0bfh,0b0h,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0dfh,0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8998  ................................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0bfh,0dfh,000h,07bh,040h,05fh,000h,05ah,000h,07bh,000h,0dfh,000h,05eh,040h,0dfh,0deh,000h,0dah,000h,05fh,000h,07bh,000h	; 89b8  ...........{@_.Z.{...^@....._.{.
	defb 0dfh,000h,0deh,000h,0ffh,000h,0deh,000h,000h,0ffh,000h,0feh,000h,0ffh,000h,0fdh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0feh,000h	; 89d8  ................................
	defb 0ffh,000h,0ffh,000h,0feh,000h,0feh,000h,0f5h,0cah,000h,09ah,000h,0fah,000h,0ebh,000h,0ebh,000h,0b2h,000h,04bh,000h,0dah,0ebh,000h,0eah,000h,0fbh,000h,0cbh,000h	; 89f8  .....................K..........
	defb 0dah,000h,0cfh,000h,0cbh,000h,0fah,000h,020h,0ffh,000h,0feh,000h,0ffh,000h,0f7h,000h,0ffh,000h,0ffh,020h,0ffh,000h,0feh,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h	; 8a18  ........ ........... ...........
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0f9h,09fh,004h,09eh,004h,0d7h,004h,01eh,004h,0deh,004h,0d6h,004h,05fh,004h,0dfh,0ffh,004h,05eh,004h,0cfh,000h,0dfh,000h	; 8a38  ....................._....^.....
	defb 0feh,004h,0deh,004h,0dfh,000h,0ceh,004h,000h,0feh,000h,0ffh,000h,0ffh,000h,0f6h,000h,0ffh,000h,0feh,000h,0ffh,000h,0fch,0ffh,020h,0feh,000h,0ffh,000h,0ffh,000h	; 8a58  ......................... ......
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,068h,0ffh,094h,09dh,094h,09fh,094h,0ffh,090h,0dfh,094h,0bfh,094h,09fh,094h,0bfh,0ffh,014h,0dfh,015h,0ffh,094h,0dfh,095h	; 8a78  ........h.......................
	defb 0ffh,094h,0dfh,014h,0ffh,000h,0ffh,014h,000h,0ffh,000h,0feh,000h,0ffh,010h,0ffh,000h,0f7h,000h,0deh,000h,0ffh,000h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8a98  ................................
	defb 0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0beh,05fh,001h,0ffh,000h,05fh,040h,05fh,000h,0dfh,000h,0dfh,001h,0dfh,001h,0deh,0dbh,000h,0dbh,000h,0ffh,000h,0dfh,000h	; 8ab8  ........._..._@_................
	defb 0dfh,000h,05fh,000h,0ffh,000h,05fh,000h,000h,0ffh,000h,0ffh,000h,0feh,000h,0d7h,000h,0ffh,00ch,0fdh,000h,0ffh,000h,0f6h,0ffh,000h,0dfh,000h,0ffh,000h,0feh,000h	; 8ad8  .._..._.........................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0e6h,0ffh,000h,05bh,000h,0fbh,000h,0fbh,000h,0f9h,000h,059h,000h,0ddh,000h,0d9h,0fbh,000h,0d9h,000h,0fbh,000h,0bbh,000h	; 8af8  ...........[.......Y............
	defb 0dbh,000h,0d9h,000h,0dbh,000h,0d9h,000h,020h,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,020h,0ffh,0ffh,000h,0feh,000h,0ffh,000h,0feh,000h	; 8b18  ........ ............. .........
	defb 0ffh,000h,0ffh,020h,0ffh,000h,0ffh,000h,0d4h,0bbh,020h,0ffh,020h,0bbh,020h,0e9h,020h,0fbh,020h,0fbh,020h,07bh,000h,0bfh,0fbh,000h,0fbh,000h,0efh,000h,07bh,000h	; 8b38  ... ...... . . . . . {........{.
	defb 0ffh,000h,0fbh,000h,0ffh,000h,0ffh,000h,000h,0ffh,020h,0feh,000h,0ffh,000h,0fdh,000h,0ffh,020h,0feh,000h,0ffh,000h,0fdh,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h	; 8b58  .......... ....... .............
	defb 0ffh,000h,0feh,000h,0ffh,000h,0fdh,000h,003h,0ffh,014h,0feh,0b4h,0ffh,0b4h,0ffh,030h,0ffh,0b4h,0ffh,094h,0ffh,0f4h,0feh,0ffh,010h,0f6h,0f4h,0ffh,020h,0feh,0f4h	; 8b78  ................0............ ..
	defb 0ffh,0f0h,0feh,074h,0ffh,070h,0feh,0f4h,000h,0ffh,000h,0ffh,000h,0f7h,000h,0ffh,000h,0ffh,000h,0f7h,000h,0ffh,000h,0feh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8b98  ...t.p..........................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,01fh,0ffh,0e0h,0fbh,0a0h,0ffh,0a0h,0ffh,0a0h,0feh,0a0h,0efh,000h,0ffh,0a0h,0feh,0ffh,000h,0feh,000h,0feh,000h,0feh,0a0h	; 8bb8  ................................
	defb 0ffh,080h,0ffh,0a0h,0feh,020h,0ffh,020h,000h,0ffh,000h,0feh,000h,0feh,000h,0ffh,000h,0f7h,000h,0feh,000h,0ffh,010h,0dfh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8bd8  ..... . ........................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,07dh,08ah,080h,092h,080h,09eh,080h,082h,080h,09ah,080h,08ah,000h,09ah,080h,09ah,0fbh,080h,0a2h,080h,0ebh,080h,09ah,080h	; 8bf8  ........}.......................
	defb 0cbh,080h,0ceh,080h,0cbh,080h,0aah,080h,000h,0feh,000h,0ffh,000h,0feh,000h,0fch,000h,0ffh,000h,0ffh,000h,0ffh,000h,0fch,0ffh,000h,0feh,000h,0ffh,000h,0feh,000h	; 8c18  ................................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0f0h,09fh,004h,07fh,000h,0dfh,004h,05fh,004h,00fh,000h,05fh,004h,05fh,004h,05fh,07fh,004h,08fh,000h,0dfh,004h,05fh,004h	; 8c38  ..............._..._._._......_.
	defb 0cfh,004h,04fh,004h,0ffh,000h,05fh,004h,000h,0ffh,000h,0feh,000h,0ffh,002h,0ffh,000h,0ffh,002h,0ffh,000h,0ffh,000h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8c58  ..O..._.........................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,0dfh,010h,0bfh,010h,09fh,010h,0bah,010h,0dfh,010h,0ffh,010h,0bbh,010h,0dah,0fbh,010h,0fah,010h,0dfh,010h,0dfh,010h	; 8c78  ................................
	defb 0ffh,010h,0dfh,010h,0bfh,000h,0dfh,010h,000h,0ffh,008h,0ffh,000h,0ffh,000h,0deh,000h,0ffh,004h,0feh,000h,0ffh,004h,0fch,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8c98  ................................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0bch,05fh,000h,0fah,000h,0deh,000h,05bh,000h,05fh,002h,0ffh,000h,0dfh,000h,07fh,0dfh,000h,05fh,000h,0dfh,000h,0dfh,000h	; 8cb8  ........._.....[._........_.....
	defb 0feh,000h,0dfh,000h,0dfh,000h,05fh,000h,000h,0ffh,000h,0feh,000h,0fch,000h,0ffh,000h,0feh,000h,0ffh,000h,0ffh,00ch,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8cd8  ......_.........................
	defb 0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 8cf8  ........

; ----------------------------------------------------------------------
; DATOS dibujos_caracteres: Los 256 caracteres, de 8 x 8: fichas, letras,
;   marco, tablero y el rotulo del titulo
;   0x8d00..0x9500  (2048 bytes)
DATA_dibujos_caracteres:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 8d00  ........
	defb 03ch,07eh,0ffh,0ffh,0ffh,0ffh,07eh,03ch	; 8d08  <~....~<
	defb 03ch,07eh,0ffh,0ffh,0ffh,0ffh,07eh,03ch	; 8d10  <~....~<
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 8d18  ........
	defb 000h,001h,007h,00fh,00fh,01fh,01eh,03eh	; 8d20  .......>
	defb 07eh,0ffh,0ffh,0c3h,000h,000h,000h,000h	; 8d28  ~.......
	defb 000h,080h,0e0h,0f0h,0f0h,0f8h,07fh,07fh	; 8d30  ........
	defb 000h,000h,0f0h,0f0h,0f0h,0f0h,0feh,0feh	; 8d38  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f7h,0ffh	; 8d40  ........
	defb 000h,000h,000h,000h,000h,000h,080h,0e1h	; 8d48  ........
	defb 000h,000h,000h,000h,000h,000h,078h,0feh	; 8d50  ......x.
	defb 03ch,03ch,03ch,03ch,03ch,03ch,03ch,03ch	; 8d58  <<<<<<<<
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f1h	; 8d60  ........
	defb 000h,000h,01eh,023h,029h,023h,029h,01eh	; 8d68  ...#)#).
	defb 03ch,03ch,03ch,03ch,03eh,01eh,01fh,00fh	; 8d70  <<<<>...
	defb 03fh,03ch,03ch,03ch,07ch,078h,078h,0f0h	; 8d78  ?<<<|xx.
	defb 0feh,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 8d80  ........
	defb 0ffh,0f9h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 8d88  ........
	defb 0f3h,0f7h,0f7h,0ffh,0ffh,0ffh,0ffh,0f7h	; 8d90  ........
	defb 0ffh,0cfh,087h,0ffh,0ffh,0ffh,000h,080h	; 8d98  ........
	defb 03ch,0bch,0bch,0fch,0fch,0fch,03ch,03ch	; 8da0  <.....<<
	defb 0f3h,0f7h,0f7h,0ffh,0ffh,0ffh,0ffh,0f7h	; 8da8  ........
	defb 0ffh,0cfh,087h,003h,003h,003h,003h,087h	; 8db0  ........
	defb 000h,080h,080h,0c0h,0c0h,0c0h,0c0h,080h	; 8db8  ........
	defb 00fh,007h,001h,000h,000h,000h,000h,000h	; 8dc0  ........
	defb 0c3h,0ffh,0ffh,0ffh,000h,000h,000h,000h	; 8dc8  ........
	defb 0f0h,0e0h,080h,000h,000h,000h,000h,000h	; 8dd0  ........
	defb 0f8h,07fh,07fh,01fh,000h,000h,000h,000h	; 8dd8  ........
	defb 0f0h,0f0h,0f0h,0f0h,000h,000h,000h,000h	; 8de0  ........
	defb 0f7h,0f3h,0f1h,0f0h,000h,000h,000h,000h	; 8de8  ........
	defb 0cfh,0ffh,0feh,078h,000h,000h,000h,000h	; 8df0  ...x....
	defb 0bch,03ch,03ch,03ch,000h,000h,000h,000h	; 8df8  .<<<....
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 8e00  ........
	defb 00eh,01eh,01ch,038h,070h,000h,0e0h,000h	; 8e08  ...8p...
	defb 050h,050h,050h,000h,000h,000h,000h,000h	; 8e10  PPP.....
	defb 050h,050h,0f8h,050h,0f8h,050h,050h,000h	; 8e18  PP.P.PP.
	defb 020h,078h,0a0h,070h,028h,030h,0e0h,000h	; 8e20   x.p(0..
	defb 0c0h,0c8h,010h,020h,040h,098h,018h,000h	; 8e28  ... @...
	defb 03ch,064h,060h,036h,06fh,066h,03fh,000h	; 8e30  <d`6of?.
	defb 020h,020h,020h,000h,000h,000h,000h,000h	; 8e38     .....
	defb 000h,01ch,030h,060h,040h,060h,030h,01ch	; 8e40  ..0`@`0.
	defb 000h,070h,018h,00ch,004h,00ch,018h,070h	; 8e48  .p.....p
	defb 020h,0a8h,070h,020h,070h,0a8h,020h,000h	; 8e50   .p p. .
	defb 000h,020h,020h,0f8h,020h,020h,000h,000h	; 8e58  .  .  ..
	defb 000h,000h,000h,000h,020h,020h,040h,000h	; 8e60  ....  @.
	defb 000h,000h,000h,03eh,000h,000h,000h,000h	; 8e68  ...>....
	defb 000h,000h,000h,000h,000h,000h,030h,030h	; 8e70  ......00
	defb 000h,008h,010h,020h,040h,080h,000h,000h	; 8e78  ... @...
	defb 03eh,063h,063h,063h,063h,063h,03eh,000h	; 8e80  >ccccc>.
	defb 01ch,03ch,01ch,01ch,01ch,01ch,03eh,000h	; 8e88  .<....>.
	defb 07eh,003h,007h,01eh,03ch,070h,07fh,000h	; 8e90  ~...<p..
	defb 07eh,003h,003h,03eh,003h,003h,07eh,000h	; 8e98  ~..>..~.
	defb 00eh,01eh,036h,066h,046h,07fh,006h,000h	; 8ea0  ..6fF...
	defb 07eh,060h,07eh,003h,003h,003h,07eh,000h	; 8ea8  ~`~...~.
	defb 03eh,060h,060h,07eh,063h,063h,03eh,000h	; 8eb0  >``~cc>.
	defb 07fh,007h,00eh,01ch,038h,070h,060h,000h	; 8eb8  ....8p`.
	defb 03eh,063h,063h,03eh,063h,063h,03eh,000h	; 8ec0  >cc>cc>.
	defb 03eh,063h,063h,03fh,003h,003h,07eh,000h	; 8ec8  >cc?..~.
	defb 000h,018h,018h,000h,018h,018h,000h,000h	; 8ed0  ........
	defb 03eh,063h,05dh,051h,05dh,063h,03eh,000h	; 8ed8  >c]Q]c>.
	defb 010h,020h,040h,080h,040h,020h,010h,000h	; 8ee0  . @.@ ..
	defb 000h,000h,0f8h,000h,0f8h,000h,000h,000h	; 8ee8  ........
	defb 040h,020h,010h,008h,010h,020h,040h,000h	; 8ef0  @ ... @.
	defb 03eh,063h,067h,00eh,01ch,000h,01ch,000h	; 8ef8  >cg.....
	defb 010h,018h,0fch,0feh,0fch,018h,010h,000h	; 8f00  ........
	defb 01ch,036h,063h,063h,07fh,063h,063h,000h	; 8f08  .6cc.cc.
	defb 07eh,063h,063h,07eh,063h,063h,07eh,000h	; 8f10  ~cc~cc~.
	defb 03fh,060h,060h,060h,060h,060h,03fh,000h	; 8f18  ?`````?.
	defb 07eh,063h,063h,063h,063h,063h,07eh,000h	; 8f20  ~ccccc~.
	defb 07fh,060h,060h,07eh,060h,060h,07fh,000h	; 8f28  .``~``..
	defb 07fh,060h,060h,07eh,060h,060h,060h,000h	; 8f30  .``~```.
	defb 03fh,060h,060h,06fh,063h,063h,03fh,000h	; 8f38  ?``occ?.
	defb 063h,063h,063h,07fh,063h,063h,063h,000h	; 8f40  ccc.ccc.
	defb 03eh,01ch,01ch,01ch,01ch,01ch,03eh,000h	; 8f48  >.....>.
	defb 003h,003h,003h,063h,063h,063h,03eh,000h	; 8f50  ...ccc>.
	defb 063h,066h,06ch,07eh,077h,063h,063h,000h	; 8f58  cfl~wcc.
	defb 060h,060h,060h,060h,060h,060h,07fh,000h	; 8f60  ``````..
	defb 063h,077h,07fh,06bh,063h,063h,063h,000h	; 8f68  cw.kccc.
	defb 063h,073h,07bh,06fh,067h,063h,061h,000h	; 8f70  cs{ogca.
	defb 03eh,063h,063h,063h,063h,063h,03eh,000h	; 8f78  >ccccc>.
	defb 07eh,063h,063h,063h,07eh,060h,060h,000h	; 8f80  ~ccc~``.
	defb 03eh,063h,063h,063h,06fh,066h,03fh,000h	; 8f88  >cccof?.
	defb 07eh,063h,063h,07eh,067h,063h,063h,000h	; 8f90  ~cc~gcc.
	defb 03fh,060h,078h,03eh,00fh,003h,07eh,000h	; 8f98  ?`x>..~.
	defb 07fh,01ch,01ch,01ch,01ch,01ch,01ch,000h	; 8fa0  ........
	defb 063h,063h,063h,063h,063h,063h,03eh,000h	; 8fa8  cccccc>.
	defb 063h,063h,063h,063h,063h,036h,01ch,000h	; 8fb0  ccccc6..
	defb 063h,063h,063h,063h,06bh,07fh,036h,000h	; 8fb8  cccck.6.
	defb 063h,077h,03eh,01ch,03eh,077h,063h,000h	; 8fc0  cw>.>wc.
	defb 063h,063h,063h,036h,01ch,01ch,01ch,000h	; 8fc8  ccc6....
	defb 07fh,007h,00eh,01ch,038h,070h,07fh,000h	; 8fd0  ....8p..
	defb 000h,097h,094h,096h,093h,0f1h,067h,000h	; 8fd8  ......g.
	defb 000h,000h,002h,077h,042h,072h,012h,072h	; 8fe0  ...wBr.r
	defb 000h,000h,001h,041h,071h,057h,055h,057h	; 8fe8  ...AqWUW
	defb 000h,000h,001h,051h,061h,047h,045h,047h	; 8ff0  ...QaGEG
	defb 000h,000h,004h,024h,077h,025h,025h,025h	; 8ff8  ...$w%%%
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9000  ........
	defb 000h,007h,00fh,01fh,03fh,03fh,07fh,07fh	; 9008  ....??..
	defb 000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9010  ........
	defb 000h,000h,0c0h,0f0h,0f8h,0fch,0feh,0feh	; 9018  ........
	defb 000h,003h,007h,00fh,01fh,01fh,03fh,03fh	; 9020  ......??
	defb 000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0f0h	; 9028  ........
	defb 000h,080h,0e0h,0f8h,0fch,0feh,0ffh,000h	; 9030  ........
	defb 07fh,07fh,07fh,07fh,07fh,07fh,07fh,000h	; 9038  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,000h	; 9040  ........
	defb 0feh,0feh,0fch,0f8h,0f0h,0c0h,000h,000h	; 9048  ........
	defb 03fh,03fh,01fh,01fh,00fh,007h,003h,000h	; 9050  ??......
	defb 0f0h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,000h	; 9058  ........
	defb 000h,0ffh,0feh,0fch,0f8h,0e0h,080h,000h	; 9060  ........
	defb 07eh,063h,063h,063h,07eh,060h,060h,000h	; 9068  ~ccc~``.
	defb 03eh,063h,063h,063h,063h,063h,03eh,000h	; 9070  >ccccc>.
	defb 063h,073h,07bh,06fh,067h,063h,061h,000h	; 9078  cs{ogca.
	defb 063h,063h,063h,036h,01ch,01ch,01ch,000h	; 9080  ccc6....
	defb 03fh,060h,060h,060h,060h,060h,03fh,000h	; 9088  ?`````?.
	defb 01ch,036h,063h,063h,07fh,063h,063h,000h	; 9090  .6cc.cc.
	defb 03fh,080h,0ffh,0ffh,000h,000h,000h,000h	; 9098  ?.......
	defb 0ech,00eh,0e7h,0e3h,000h,000h,000h,000h	; 90a0  ........
	defb 0fdh,001h,0ffh,0ffh,000h,000h,000h,000h	; 90a8  ........
	defb 0b7h,0f6h,0e6h,0eeh,000h,000h,000h,000h	; 90b0  ........
	defb 0fdh,001h,0ffh,0ffh,000h,000h,000h,000h	; 90b8  ........
	defb 080h,0c0h,0c0h,0c0h,000h,000h,000h,000h	; 90c0  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 90c8  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 90d0  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 90d8  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 90e0  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 90e8  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 90f0  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 90f8  ........
	defb 0ffh,07fh,03fh,01fh,00fh,00fh,00fh,00fh	; 9100  ..?.....
	defb 0ffh,0ffh,0ffh,0ffh,000h,000h,000h,000h	; 9108  ........
	defb 0ffh,0feh,0fch,0f8h,0f0h,0f0h,0f0h,0f0h	; 9110  ........
	defb 00fh,00fh,00fh,00fh,00fh,00fh,00fh,00fh	; 9118  ........
	defb 00fh,00fh,00fh,00fh,007h,003h,001h,000h	; 9120  ........
	defb 000h,000h,000h,000h,0ffh,0ffh,0ffh,0ffh	; 9128  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0e0h,0c0h,080h	; 9130  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 9138  ........
	defb 000h,000h,000h,000h,00fh,008h,008h,008h	; 9140  ........
	defb 000h,000h,000h,000h,0ffh,000h,000h,000h	; 9148  ........
	defb 000h,000h,000h,000h,0ffh,008h,008h,008h	; 9150  ........
	defb 000h,000h,000h,000h,0f8h,008h,008h,008h	; 9158  ........
	defb 008h,008h,008h,008h,008h,008h,008h,008h	; 9160  ........
	defb 008h,008h,008h,008h,0f8h,008h,008h,008h	; 9168  ........
	defb 008h,008h,008h,008h,0f8h,000h,000h,000h	; 9170  ........
	defb 008h,008h,008h,008h,00fh,000h,000h,000h	; 9178  ........
	defb 008h,008h,008h,008h,0ffh,008h,008h,008h	; 9180  ........
	defb 008h,008h,008h,01ch,0ffh,01ch,008h,008h	; 9188  ........
	defb 0ffh,0ffh,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h	; 9190  ........
	defb 0ffh,0ffh,000h,000h,000h,000h,000h,000h	; 9198  ........
	defb 0ffh,0ffh,003h,003h,003h,003h,003h,003h	; 91a0  ........
	defb 003h,003h,003h,003h,003h,003h,003h,0ffh	; 91a8  ........
	defb 0ffh,003h,003h,003h,003h,003h,003h,003h	; 91b0  ........
	defb 003h,003h,003h,003h,003h,003h,0ffh,0ffh	; 91b8  ........
	defb 000h,000h,000h,000h,000h,000h,0ffh,0ffh	; 91c0  ........
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0ffh,0ffh	; 91c8  ........
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h	; 91d0  ........
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0ffh	; 91d8  ........
	defb 0ffh,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h	; 91e0  ........
	defb 000h,000h,000h,000h,000h,000h,000h,0ffh	; 91e8  ........
	defb 0ffh,000h,000h,000h,000h,000h,000h,000h	; 91f0  ........
	defb 008h,008h,008h,008h,00fh,008h,008h,008h	; 91f8  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9200  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9208  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9210  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9218  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9220  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9228  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9230  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9238  ........
	defb 080h,000h,000h,000h,000h,000h,000h,000h	; 9240  ........
	defb 000h,066h,066h,07eh,07eh,066h,066h,000h	; 9248  .ff~~ff.
	defb 03ch,07eh,0ffh,0ffh,0ffh,0ffh,07eh,03ch	; 9250  <~....~<
	defb 03ch,07eh,0ffh,0ffh,0ffh,0ffh,07eh,03ch	; 9258  <~....~<
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9260  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9268  ........
	defb 008h,008h,008h,008h,0ffh,000h,000h,000h	; 9270  ........
	defb 003h,003h,003h,003h,003h,003h,003h,003h	; 9278  ........
	defb 038h,078h,038h,038h,038h,038h,07ch,000h	; 9280  8x8888|.
	defb 0fch,006h,00eh,03ch,078h,0e0h,0feh,000h	; 9288  ...<x...
	defb 0fch,006h,006h,07ch,006h,006h,0fch,000h	; 9290  ...|....
	defb 01ch,03ch,06ch,0cch,08ch,0feh,00ch,000h	; 9298  .<l.....
	defb 0fch,0c0h,0fch,006h,006h,006h,0fch,000h	; 92a0  ........
	defb 07ch,0c0h,0c0h,0fch,0c6h,0c6h,07ch,000h	; 92a8  |.....|.
	defb 0feh,00eh,01ch,038h,070h,0e0h,0c0h,000h	; 92b0  ...8p...
	defb 07ch,0c6h,0c6h,07ch,0c6h,0c6h,07ch,000h	; 92b8  |..|..|.
	defb 038h,06ch,0c6h,0c6h,0feh,0c6h,0c6h,000h	; 92c0  8l......
	defb 0fch,0c6h,0c6h,0fch,0c6h,0c6h,0feh,000h	; 92c8  ........
	defb 07eh,0c0h,0c0h,0c0h,0c0h,0c0h,07eh,000h	; 92d0  ~.....~.
	defb 0fch,0c6h,0c6h,0c6h,0c6h,0c6h,0fch,000h	; 92d8  ........
	defb 0feh,0c0h,0c0h,0fch,0c0h,0c0h,0feh,000h	; 92e0  ........
	defb 0feh,0c0h,0c0h,0fch,0c0h,0c0h,0c0h,000h	; 92e8  ........
	defb 07eh,0c0h,0c0h,0deh,0c6h,0c6h,07eh,000h	; 92f0  ~.....~.
	defb 0c6h,0c6h,0c6h,0feh,0c6h,0c6h,0c6h,000h	; 92f8  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9300  ........
	defb 000h,000h,003h,00fh,01fh,03fh,07fh,0ffh	; 9308  .....?..
	defb 03fh,0ffh,0ffh,0ffh,0ffh,0ffh,0f0h,0c0h	; 9310  ?.......
	defb 0fch,0ffh,0ffh,0ffh,0ffh,0ffh,00fh,003h	; 9318  ........
	defb 000h,000h,0c0h,0f0h,0f8h,0fch,0feh,0ffh	; 9320  ........
	defb 000h,000h,000h,000h,0ffh,0ffh,0ffh,0ffh	; 9328  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9330  ........
	defb 00fh,00fh,00fh,00fh,00fh,00fh,00fh,00fh	; 9338  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 9340  ........
	defb 000h,000h,01fh,030h,060h,0dfh,098h,098h	; 9348  ...0`...
	defb 000h,000h,0c0h,060h,030h,098h,0c8h,048h	; 9350  ...`0..H
	defb 001h,001h,003h,003h,007h,007h,00fh,00fh	; 9358  ........
	defb 0ffh,0ffh,0feh,0feh,0fch,0fch,0f8h,0f8h	; 9360  ........
	defb 080h,000h,000h,000h,000h,000h,000h,000h	; 9368  ........
	defb 001h,000h,000h,000h,000h,000h,000h,000h	; 9370  ........
	defb 0ffh,0ffh,07fh,07fh,03fh,03fh,01fh,01fh	; 9378  ....??..
	defb 000h,080h,080h,0c0h,0ffh,0ffh,0ffh,0ffh	; 9380  ........
	defb 000h,000h,000h,000h,0fch,0fch,0fch,0fch	; 9388  ........
	defb 000h,000h,000h,000h,03fh,0ffh,0ffh,0ffh	; 9390  ....?...
	defb 000h,000h,000h,000h,0c0h,0f0h,0fch,0feh	; 9398  ........
	defb 000h,000h,000h,000h,000h,000h,003h,007h	; 93a0  ........
	defb 098h,09fh,09bh,0d9h,060h,030h,01fh,000h	; 93a8  ....`0..
	defb 0c8h,088h,008h,0d8h,030h,060h,0c0h,000h	; 93b0  ....0`..
	defb 0ffh,0ffh,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 93b8  ........
	defb 0fch,0fch,000h,000h,000h,000h,000h,000h	; 93c0  ........
	defb 0ffh,0ffh,0c3h,081h,000h,000h,000h,000h	; 93c8  ........
	defb 00fh,01fh,03fh,03fh,07fh,07fh,0ffh,0ffh	; 93d0  ..??....
	defb 0ffh,0ffh,0ffh,0ffh,0f0h,0e0h,0c0h,080h	; 93d8  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,07fh,03fh,01fh	; 93e0  ......?.
	defb 00fh,08fh,0cfh,0cfh,0efh,0efh,0ffh,0ffh	; 93e8  ........
	defb 0ffh,0ffh,0f0h,0e0h,0c0h,080h,000h,000h	; 93f0  ........
	defb 0ffh,0ffh,0ffh,07fh,03fh,01fh,00fh,00fh	; 93f8  ....?...
	defb 000h,080h,0c0h,0c0h,0e0h,0e0h,0f0h,0f0h	; 9400  ........
	defb 00fh,00fh,007h,007h,003h,003h,001h,001h	; 9408  ........
	defb 0f8h,0f8h,0fch,0fch,0feh,0feh,0ffh,0ffh	; 9410  ........
	defb 00fh,00fh,01fh,01fh,03fh,03fh,07fh,07fh	; 9418  ....??..
	defb 0f0h,0f0h,0e0h,0e0h,0c0h,0c0h,080h,080h	; 9420  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,07fh	; 9428  ........
	defb 0ffh,0ffh,0ffh,0ffh,000h,000h,080h,0c0h	; 9430  ........
	defb 0ffh,0ffh,0ffh,0ffh,000h,000h,000h,000h	; 9438  ........
	defb 0ffh,0ffh,0ffh,0ffh,00fh,00fh,00fh,00fh	; 9440  ........
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h	; 9448  ........
	defb 00fh,00fh,00fh,00fh,00fh,00fh,01fh,03fh	; 9450  .......?
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0e0h,0e0h	; 9458  ........
	defb 0ffh,0ffh,07fh,03fh,00fh,003h,000h,000h	; 9460  ...?....
	defb 0c0h,0f0h,0ffh,0ffh,0ffh,0ffh,0ffh,03fh	; 9468  .......?
	defb 001h,007h,0ffh,0ffh,0ffh,0ffh,0ffh,0fch	; 9470  ........
	defb 0ffh,0ffh,0feh,0fch,0f0h,0c0h,000h,000h	; 9478  ........
	defb 0ffh,0ffh,07fh,07fh,03fh,01fh,007h,001h	; 9480  ....?...
	defb 080h,0c0h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9488  ........
	defb 03fh,03fh,01fh,00fh,007h,003h,000h,000h	; 9490  ??......
	defb 0e0h,0f0h,0ffh,0ffh,0ffh,0ffh,0ffh,03fh	; 9498  .......?
	defb 07fh,0ffh,0ffh,0ffh,0feh,0fch,0f0h,0c0h	; 94a0  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 94a8  ........
	defb 0efh,0cfh,08fh,00fh,00fh,00fh,00fh,00fh	; 94b0  ........
	defb 0c0h,0c0h,080h,000h,000h,000h,000h,000h	; 94b8  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 94c0  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 94c8  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 94d0  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 94d8  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 94e0  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 94e8  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 94f0  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 94f8  ........

; ----------------------------------------------------------------------
; DATOS sprites_recuadro: El recuadro del cursor, en nueve dibujos de 8 x 8, y
;   siete vacios
;   0x9500..0x9580  (128 bytes)
DATA_sprites_recuadro:
	defb 000h,000h,000h,000h,00fh,00fh,00ch,00ch	; 9500  ........
	defb 000h,000h,000h,000h,0ffh,0ffh,000h,000h	; 9508  ........
	defb 000h,000h,000h,000h,0f8h,0f8h,018h,018h	; 9510  ........
	defb 00ch,00ch,00ch,00ch,00ch,00ch,00ch,00ch	; 9518  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9520  ........
	defb 018h,018h,018h,018h,018h,018h,018h,018h	; 9528  ........
	defb 00ch,00ch,00ch,00fh,00fh,000h,000h,000h	; 9530  ........
	defb 000h,000h,000h,0ffh,0ffh,000h,000h,000h	; 9538  ........
	defb 018h,018h,018h,0f8h,0f8h,000h,000h,000h	; 9540  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9548  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9550  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9558  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9560  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9568  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9570  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9578  ........

; ----------------------------------------------------------------------
; DATOS relleno_5: Relleno, igual en las dos versiones
;   0x9580..0x9d00  (1920 bytes)
DATA_relleno_5:
	defb 0a0h,010h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,019h,000h,0fbh,081h,083h,000h,0fbh,089h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,00ah,000h,0fbh,021h,000h,0fbh,0c1h	; 9580  ....!...............!.......!...
	defb 0a8h,013h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,01ch,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,00eh,000h,0fbh,021h,000h,0fbh,0c1h	; 95a0  ....!.......!.......!.......!...
	defb 0a8h,001h,000h,0fbh,021h,000h,0fbh,0c1h,0b0h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,000h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,011h,000h,0fbh,021h,000h,0fbh,0c1h	; 95c0  ....!.......!.......!.......!...
	defb 0a0h,01ah,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,00ch,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,015h,000h,0fbh,021h,000h,0fbh,0c1h	; 95e0  ....!.......!.......!.......!...
	defb 0a0h,001h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,004h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,007h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,018h,000h,0fbh,021h,000h,0fbh,0c1h	; 9600  ....!.......!.......!.......!...
	defb 0a8h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,00ah,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,013h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,01ch,000h,0fbh,081h,092h,000h,0fbh	; 9620  ....!.......!.......!...........
	defb 089h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,050h,00dh,000h,0fbh,021h,000h,0fbh,0c1h,000h,016h,000h,0fbh,021h,000h,0fbh,0c1h,000h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 9640  ....!...P...!.......!.......!...
	defb 000h,007h,000h,0fbh,021h,000h,0fbh,0c1h,000h,010h,000h,0fbh,021h,000h,0fbh,0c1h,000h,019h,000h,0fbh,021h,000h,0fbh,0c1h,000h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 9660  ....!.......!.......!.......!...
	defb 000h,00bh,000h,0fbh,021h,000h,0fbh,0c1h,008h,000h,000h,0fbh,021h,000h,0fbh,0c1h,008h,004h,000h,0fbh,021h,000h,0fbh,0c1h,008h,000h,000h,0fbh,021h,000h,0fbh,0c1h	; 9680  ....!.......!.......!.......!...
	defb 008h,00eh,000h,0fbh,021h,000h,0fbh,0c1h,008h,017h,000h,0fbh,021h,000h,0fbh,0c1h,008h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,008h,009h,000h,0fbh,021h,000h,0fbh,0c1h	; 96a0  ....!.......!.......!.......!...
	defb 008h,012h,000h,0fbh,021h,000h,0fbh,0c1h,010h,001h,000h,0fbh,021h,000h,0fbh,0c1h,000h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,000h,000h,000h,0fbh,021h,000h,0fbh,0c1h	; 96c0  ....!.......!.......!.......!...
	defb 000h,015h,000h,0fbh,021h,000h,0fbh,0c1h,000h,01eh,000h,0fbh,081h,092h,000h,0fbh,089h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,000h,010h,000h,0fbh,021h,000h,0fbh,0c1h	; 96e0  ....!...............!.......!...
	defb 000h,019h,000h,0fbh,021h,000h,0fbh,0c1h,008h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,008h,00ah,000h,0fbh,021h,000h,0fbh,0c1h,008h,013h,000h,0fbh,021h,000h,0fbh,0c1h	; 9700  ....!.......!.......!.......!...
	defb 008h,01ch,000h,0fbh,021h,000h,0fbh,0c1h,008h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,008h,00dh,000h,0fbh,021h,000h,0fbh,0c1h,008h,016h,000h,0fbh,021h,000h,0fbh,0c1h	; 9720  ....!.......!.......!.......!...
	defb 008h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,030h,008h,000h,0fbh,021h,000h,0fbh,0c1h,020h,000h,000h,0fbh,021h,000h,0fbh,0c1h,020h,001h,000h,0fbh,021h,000h,0fbh,0c1h	; 9740  ....!...0...!... ...!... ...!...
	defb 020h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,020h,00bh,000h,0fbh,021h,000h,0fbh,0c1h,020h,014h,000h,0fbh,021h,000h,0fbh,0c1h,020h,01dh,000h,0fbh,021h,000h,0fbh,0c1h	; 9760   ...!... ...!... ...!... ...!...
	defb 020h,002h,000h,0fbh,021h,000h,0fbh,0c1h,028h,00fh,000h,0fbh,021h,000h,0fbh,0c1h,028h,000h,000h,0fbh,021h,000h,0fbh,0c1h,028h,01fh,000h,0fbh,089h,09ah,000h,0fbh	; 9780   ...!...(...!...(...!...(.......
	defb 089h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,028h,012h,000h,0fbh,021h,000h,0fbh,0c1h,028h,01bh,000h,0fbh,021h,000h,0fbh,0c1h,028h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 97a0  ....!...(...!...(...!...(...!...
	defb 028h,00dh,000h,0fbh,021h,000h,0fbh,0c1h,030h,016h,000h,0fbh,021h,000h,0fbh,0c1h,020h,001h,000h,0fbh,021h,000h,0fbh,0c1h,020h,007h,000h,0fbh,021h,000h,0fbh,0c1h	; 97c0  (...!...0...!... ...!... ...!...
	defb 020h,010h,000h,0fbh,021h,000h,0fbh,0c1h,020h,019h,000h,0fbh,021h,000h,0fbh,0c1h,020h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,020h,00ah,000h,0fbh,021h,000h,0fbh,0c1h	; 97e0   ...!... ...!... ...!... ...!...
	defb 020h,013h,000h,0fbh,021h,000h,0fbh,0c1h,028h,01ch,000h,0fbh,021h,000h,0fbh,0c1h,028h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,028h,00eh,000h,0fbh,021h,000h,0fbh,0c1h	; 9800   ...!...(...!...(...!...(...!...
	defb 028h,001h,000h,0fbh,021h,000h,0fbh,0c1h,028h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,028h,000h,000h,0fbh,021h,000h,0fbh,0c1h,028h,011h,000h,0fbh,021h,000h,0fbh,0c1h	; 9820  (...!...(...!...(...!...(...!...
	defb 028h,01ah,000h,0fbh,021h,000h,0fbh,0c1h,010h,01fh,000h,0fbh,02dh,07fh,000h,0fbh,089h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,000h,015h,000h,0fbh,021h,000h,0fbh,0c1h	; 9840  (...!.......-.......!.......!...
	defb 000h,001h,000h,0fbh,021h,000h,0fbh,0c1h,000h,004h,000h,0fbh,021h,000h,0fbh,0c1h,000h,007h,000h,0fbh,021h,000h,0fbh,0c1h,000h,018h,000h,0fbh,021h,000h,0fbh,0c1h	; 9860  ....!.......!.......!.......!...
	defb 000h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,008h,00ah,000h,0fbh,021h,000h,0fbh,0c1h,008h,013h,000h,0fbh,021h,000h,0fbh,0c1h,008h,01ch,000h,0fbh,021h,000h,0fbh,0c1h	; 9880  ....!.......!.......!.......!...
	defb 008h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,008h,00dh,000h,0fbh,021h,000h,0fbh,0c1h,008h,016h,000h,0fbh,021h,000h,0fbh,0c1h,008h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 98a0  ....!.......!.......!.......!...
	defb 008h,007h,000h,0fbh,021h,000h,0fbh,0c1h,010h,010h,000h,0fbh,021h,000h,0fbh,0c1h,000h,019h,000h,0fbh,021h,000h,0fbh,0c1h,000h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 98c0  ....!.......!.......!.......!...
	defb 000h,00bh,000h,0fbh,021h,000h,0fbh,0c1h,000h,000h,000h,0fbh,021h,000h,0fbh,0c1h,000h,004h,000h,0fbh,021h,000h,0fbh,0c1h,000h,000h,000h,0fbh,02dh,07bh,000h,0fbh	; 98e0  ....!.......!.......!.......-{..
	defb 089h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,008h,017h,000h,0fbh,021h,000h,0fbh,0c1h,008h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,008h,009h,000h,0fbh,021h,000h,0fbh,0c1h	; 9900  ....!.......!.......!.......!...
	defb 008h,012h,000h,0fbh,021h,000h,0fbh,0c1h,008h,001h,000h,0fbh,021h,000h,0fbh,0c1h,008h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,008h,001h,000h,0fbh,021h,000h,0fbh,0c1h	; 9920  ....!.......!.......!.......!...
	defb 008h,015h,000h,0fbh,021h,000h,0fbh,0c1h,030h,01eh,000h,0fbh,021h,000h,0fbh,0c1h,020h,006h,000h,0fbh,021h,000h,0fbh,0c1h,020h,010h,000h,0fbh,021h,000h,0fbh,0c1h	; 9940  ....!...0...!... ...!... ...!...
	defb 020h,019h,000h,0fbh,021h,000h,0fbh,0c1h,020h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,020h,00ah,000h,0fbh,021h,000h,0fbh,0c1h,020h,013h,000h,0fbh,021h,000h,0fbh,0c1h	; 9960   ...!... ...!... ...!... ...!...
	defb 020h,01ch,000h,0fbh,021h,000h,0fbh,0c1h,028h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,028h,00dh,000h,0fbh,021h,000h,0fbh,0c1h,028h,016h,000h,0fbh,021h,000h,0fbh,0c1h	; 9980   ...!...(...!...(...!...(...!...
	defb 028h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,028h,008h,000h,0fbh,02dh,069h,000h,0fbh,089h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,028h,000h,000h,0fbh,021h,000h,0fbh,0c1h	; 99a0  (...!...(...-i......!...(...!...
	defb 028h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,030h,00bh,000h,0fbh,021h,000h,0fbh,0c1h,020h,014h,000h,0fbh,021h,000h,0fbh,0c1h,020h,01dh,000h,0fbh,021h,000h,0fbh,0c1h	; 99c0  (...!...0...!... ...!... ...!...
	defb 020h,002h,000h,0fbh,021h,000h,0fbh,0c1h,020h,00fh,000h,0fbh,021h,000h,0fbh,0c1h,020h,000h,000h,0fbh,021h,000h,0fbh,0c1h,020h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 99e0   ...!... ...!... ...!... ...!...
	defb 020h,000h,000h,0fbh,021h,000h,0fbh,0c1h,028h,012h,000h,0fbh,021h,000h,0fbh,0c1h,028h,01bh,000h,0fbh,021h,000h,0fbh,0c1h,028h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 9a00   ...!...(...!...(...!...(...!...
	defb 028h,00dh,000h,0fbh,021h,000h,0fbh,0c1h,028h,016h,000h,0fbh,021h,000h,0fbh,0c1h,028h,001h,000h,0fbh,021h,000h,0fbh,0c1h,028h,007h,000h,0fbh,021h,000h,0fbh,0c1h	; 9a20  (...!...(...!...(...!...(...!...
	defb 028h,010h,000h,0fbh,021h,000h,0fbh,0c1h,094h,019h,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,00ah,000h,0fbh,02dh,06dh,000h,0fbh	; 9a40  (...!.......!.......!.......-m..
	defb 089h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,01ch,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,00eh,000h,0fbh,021h,000h,0fbh,0c1h	; 9a60  ....!.......!.......!.......!...
	defb 080h,001h,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,088h,000h,000h,0fbh,021h,000h,0fbh,0c1h,088h,011h,000h,0fbh,021h,000h,0fbh,0c1h	; 9a80  ....!.......!.......!.......!...
	defb 088h,01ah,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,088h,00ch,000h,0fbh,021h,000h,0fbh,0c1h,088h,015h,000h,0fbh,021h,000h,0fbh,0c1h	; 9aa0  ....!.......!.......!.......!...
	defb 088h,000h,000h,0fbh,021h,000h,0fbh,0c1h,090h,004h,000h,0fbh,021h,000h,0fbh,0c1h,080h,007h,000h,0fbh,021h,000h,0fbh,0c1h,080h,018h,000h,0fbh,021h,000h,0fbh,0c1h	; 9ac0  ....!.......!.......!.......!...
	defb 080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,00ah,000h,0fbh,021h,000h,0fbh,0c1h,080h,013h,000h,0fbh,021h,000h,0fbh,0c1h,080h,01ch,000h,0fbh,021h,000h,0fbh,0c1h	; 9ae0  ....!.......!.......!.......!...
	defb 080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,088h,00dh,000h,0fbh,025h,071h,000h,0fbh,089h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 9b00  ....!.......%q......!.......!...
	defb 088h,007h,000h,0fbh,021h,000h,0fbh,0c1h,088h,010h,000h,0fbh,021h,000h,0fbh,0c1h,088h,019h,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 9b20  ....!.......!.......!.......!...
	defb 088h,00bh,000h,0fbh,021h,000h,0fbh,0c1h,0b0h,001h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,004h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,000h,000h,0fbh,021h,000h,0fbh,0c1h	; 9b40  ....!.......!.......!.......!...
	defb 0a0h,00eh,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,017h,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,009h,000h,0fbh,021h,000h,0fbh,0c1h	; 9b60  ....!.......!.......!.......!...
	defb 0a0h,012h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,001h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,001h,000h,0fbh,021h,000h,0fbh,0c1h	; 9b80  ....!.......!.......!.......!...
	defb 0a8h,015h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,01eh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,006h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,010h,000h,0fbh,089h,08eh,000h,0fbh	; 9ba0  ....!.......!.......!...........
	defb 089h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0b0h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,00ah,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,013h,000h,0fbh,021h,000h,0fbh,0c1h	; 9bc0  ....!.......!.......!.......!...
	defb 0a0h,01ch,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,01fh,000h,0c1h,000h,0fbh,087h,01dh,0a0h,00dh,000h,0fbh,021h,000h,0fbh,0c1h,0a0h,016h,000h,0fbh,021h,000h,0fbh,0c1h	; 9be0  ....!...............!.......!...
	defb 0a0h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,008h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,000h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,000h,000h,0fbh,021h,000h,0fbh,0c1h	; 9c00  ....!.......!.......!.......!...
	defb 0a8h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,044h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,044h,000h,0fbh,021h,000h,0fbh,0c1h,0a8h,004h,000h,0fbh,021h,000h,0fbh,0c1h	; 9c20  ....!....D..!....D..!.......!...
	defb 0a8h,044h,000h,0fbh,021h,000h,0fbh,0c1h,090h,044h,000h,0fbh,021h,000h,0fbh,0c1h,080h,044h,000h,0fbh,021h,000h,0fbh,0c1h,080h,004h,000h,0fbh,021h,000h,0fbh,0c1h	; 9c40  .D..!....D..!....D..!.......!...
	defb 080h,044h,000h,0fbh,021h,000h,0fbh,0c1h,080h,044h,000h,0fbh,021h,000h,0fbh,0c1h,080h,044h,000h,0fbh,021h,000h,0fbh,0c1h,080h,004h,000h,0fbh,021h,000h,0fbh,0c1h	; 9c60  .D..!....D..!....D..!.......!...
	defb 080h,004h,000h,0fbh,021h,000h,0fbh,0c1h,088h,016h,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,008h,00eh,000h,0fbh,089h,01fh	; 9c80  ....!.......!.......!...........
	defb 088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 9ca0  ....!.......!.......!.......!...
	defb 088h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,090h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 9cc0  ....!.......!.......!.......!...
	defb 080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h,080h,01fh,000h,0fbh,021h,000h,0fbh,0c1h	; 9ce0  ....!.......!.......!.......!...

; ======================================================================
; CODIGO 0x9d00..0x9f6b  (619 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL MOTOR: COMO PIENSA =====
; ----------------------------------------------------------------------
m_invierte:		; Siete puertas de tres bytes: por aqui entra el resto del juego
	jp cambia_signo		;9d00
m_jugadas_menos:
	jp cuenta_jugadas_menos		;9d03
m_pone_menos:
	jp juega_menos		;9d06
m_jugadas_mas:
	jp cuenta_jugadas_mas		;9d09
m_pone_mas:
	jp juega_mas		;9d0c
m_vacia:
	jp tablero_vacio		;9d0f
m_piensa:
	jp elige_jugada		;9d12
resto_puerta_salta:		; Sin uso: tres puertas mas; esta va a un `ret`
	jp L_9D28		;9d15
resto_puerta_vacia:		; Sin uso
	jp tablero_vacio		;9d18
resto_puerta_invierte:		; Sin uso
	jp cambia_signo		;9d1b
libro_al_principio:		; 0xE0B2 = donde va el libro de aperturas
	ld hl,0bc35h		;9d1e
	ld (0e0b2h),hl		;9d21   ; donde va el libro
	xor a			;9d24
	ld (0e0b4h),a		;9d25   ; 0xE0B4 = 0: sin girar
L_9D28:
	ret			;9d28
resto_valora:		; Sin uso: valorar la posicion suelta
	ld ix,0e080h		;9d29   ; los pesos y variables del motor
	ld (ix+01ch),080h		;9d2d   ; el centro de la escala
	ld (ix+016h),000h		;9d31   ; 1 = medio juego, 2 = quien gana
	jp valora_mas		;9d35
elige_jugada:		; La jugada del +1, en 0xE097. Primero el libro; si no, segun las casillas vacias, busca en el medio juego o calcula el final. B = 0 si sale del libro
	ld ix,0e080h		;9d38   ; IX = 0xE080, los pesos y las variables del motor
	ld hl,(0e0b2h)		;9d3c   ; seguimos dentro del libro?
	ld a,h			;9d3f
	or l			;9d40
	jr z,fuera_del_libro		;9d41
	ld a,(hl)			;9d43   ; la primera jugada de este punto
	inc hl			;9d44   ; y a donde sigue
	ld e,(hl)			;9d45
	inc hl			;9d46
	ld d,(hl)			;9d47
	ld (0e0b2h),de		;9d48   ; donde va el libro
	bit 7,a		;9d4c   ; bit 7: no es una jugada, sino un giro del tablero
	jr z,jugada_del_libro		;9d4e
	ld (0e0b4h),a		;9d50   ; como hay que leer el libro desde aqui
	jr elige_jugada		;9d53
jugada_del_libro:
	call gira_casilla		;9d55   ; la gira si hace falta
	ld (0e097h),a		;9d58   ; la jugada del motor
	ld b,000h		;9d5b   ; sale del libro
	ret			;9d5d
fuera_del_libro:
	call cuenta_jugadas_mas		;9d5e   ; cuantas puede hacer
	ret z			;9d61   ; ninguna
	dec a			;9d62
	ret z			;9d63   ; una sola: no hay nada que pensar
	ld hl,0acf9h		;9d64   ; la tabla de clases de casilla y sus saltos, a la RAM
	ld de,0e200h		;9d67   ; en 0xE200
	ld bc,00100h		;9d6a
	ldir		;9d6d
	ld (ix+013h),000h		;9d6f   ; lo que falta por mirar
	ld (ix+02ch),000h		;9d73   ; cortes rapidos, permitidos
	ld hl,0e0c0h		;9d77   ; las casillas vacias, en este orden
	ld iy,0acbch		;9d7a   ; primero las esquinas; las ultimas, las pegadas en diagonal a una
	ld d,h			;9d7e
	ld b,03ch		;9d7f   ; 60: las cuatro del centro no cuentan
lista_vacias:
	ld a,(iy+000h)		;9d81
	ld e,a			;9d84
	ld a,(de)			;9d85
	and a			;9d86   ; ocupada: fuera
	jr nz,lista_vacias_2		;9d87
	ld (hl),e			;9d89
	inc l			;9d8a
	inc (ix+013h)		;9d8b   ; 0xE093 = cuantas vacias hay
lista_vacias_2:
	inc iy		;9d8e
	djnz lista_vacias		;9d90
	ld (hl),000h		;9d92   ; acaba en cero
	ld hl,0e00ah		;9d94   ; la diferencia de fichas
	ld bc,04880h		;9d97   ; 0x80 es empate a fichas
suma_fichas:
	ld a,(hl)			;9d9a
	cp 055h		;9d9b   ; los bordes no son fichas
	jr z,suma_fichas_2		;9d9d
	add a,c			;9d9f
	ld c,a			;9da0   ; lo mejor para el -1
suma_fichas_2:
	inc hl			;9da1
	djnz suma_fichas		;9da2
	ld (ix+015h),c		;9da4   ; 0xE095 = 0x80 + las del +1 - las del -1
	ld a,(0e087h)		;9da7   ; el margen, de los pesos
	ld (0e09bh),a		;9daa   ; margen de los cortes rapidos, 0F
	ld a,(0e088h)		;9dad   ; otro peso
	ld (0e09ah),a		;9db0   ; 08; nadie lo lee
	ld a,(0e090h)		;9db3
	ld (0e0b1h),a		;9db6   ; siete: el ancho de la busqueda
	ld (ix+02bh),002h		;9db9   ; 2: valorar sin mirar si hay pocas jugadas
	ld (ix+01ch),080h		;9dbd   ; el centro de la escala: 0x80
	ld (ix+016h),000h		;9dc1   ; todavia no se busca el final
	call valora_mas		;9dc5   ; cuanto vale la posicion de partida
	neg		;9dc8   ; y se resta de todas: asi el 0x80 es "igual que ahora"
	ld (0e09ch),a		;9dca   ; valor de la posicion de partida
	ld a,(0e093h)		;9dcd   ; cuantas vacias quedan
	ld bc,03fc1h		;9dd0   ; ventana de busqueda: de 0x3F a 0xC1, todo
	push hl			;9dd3
	ld hl,0e160h		;9dd4   ; estado de la partida
	bit 7,(hl)		;9dd7   ; es una pista?
	pop hl			;9dd9
	jr nz,medio_juego		;9dda   ; la pista no calcula finales
	cp 00bh		;9ddc   ; con 10 vacias o menos, final exacto en todos los niveles
	jr c,final_exacto		;9dde
	cp (ix+003h)		;9de0   ; lo mismo, con el limite del nivel
	jp c,final_ordenado		;9de3
	cp (ix+004h)		;9de6   ; y un poco antes, solo ganar, perder o empatar
	jp c,final_quien_gana		;9de9
medio_juego:
	ld d,001h		;9dec   ; marca de medio juego
	ld e,(ix+00ah)		;9dee   ; E = profundidad del nivel
	cp (ix+005h)		;9df1   ; quedan menos de 25?
	jr nc,medio_juego_2		;9df4
	push hl			;9df6
	ld hl,0e160h		;9df7   ; estado de la partida
	bit 7,(hl)		;9dfa   ; la pista no profundiza mas
	pop hl			;9dfc
	jr nz,medio_juego_2		;9dfd
	inc e			;9dff   ; una jugada mas
	dec (ix+031h)		;9e00   ; y un poco mas estrecha
	cp (ix+006h)		;9e03   ; y menos de 18?
	jr nc,medio_juego_2		;9e06
	inc e			;9e08   ; otra mas
	dec (ix+031h)		;9e09   ; ancho de la busqueda
medio_juego_2:
	sub e			;9e0c
	neg		;9e0d
	add a,040h		;9e0f   ; cuantas fichas habra al llegar al fondo
	ld (0e0b5h),a		;9e11   ; para saber si alguien se ha quedado sin fichas
	ld (ix+013h),e		;9e14   ; lo que falta por bajar
	ld (ix+014h),e		;9e17   ; y lo que se empezo
	ld (ix+016h),d		;9e1a   ; 1 = medio juego, 2 = quien gana
	xor a			;9e1d   ; aun no ha pasado nadie
	ld (0e0ach),a		;9e1e   ; 1 = sin cortes rapidos
	ld (0e0abh),a		;9e21   ; 0 y 2: mirar si hay pocas jugadas
	ld bc,03fc1h		;9e24
busca_y_amplia:
	call nivel_mas		;9e27   ; busca con esa ventana
	ld a,d			;9e2a   ; D = la mejor jugada
	ld (0e097h),a		;9e2b   ; la jugada del motor
	and a			;9e2e
	ret nz			;9e2f   ; ha salido alguna
	ld c,b			;9e30   ; si no, la ventana se baja
	ld a,b			;9e31
	sub (ix+009h)		;9e32   ; 10 por debajo, dos veces
	sub (ix+009h)		;9e35   ; peso 10: cuanto se baja la ventana
	ld b,a			;9e38
	inc c			;9e39
	jr busca_y_amplia		;9e3a   ; y se repite
final_exacto:
	call final_raiz		;9e3c
	ld (ix+017h),d		;9e3f   ; la jugada elegida
	ret			;9e42
final_quien_gana:
	ld bc,07f81h		;9e43   ; ventana de 0x7F a 0x81: ganar, empatar o perder
	ld (ix+016h),002h		;9e46   ; 1 = medio juego, 2 = quien gana
final_ordenado:
	call final_mas		;9e4a
	ld (ix+017h),d		;9e4d   ; la jugada elegida
	ret			;9e50

; ----------------------------------------------------------------------
; ===== LA BUSQUEDA: ALFA-BETA =====
; ----------------------------------------------------------------------
nivel_mas:		; Mueve el +1. B = lo mejor que ya tiene, C = lo que el otro no va a consentir. Vuelve A = valor, D = jugada
	ld a,(0e093h)		;9e51   ; lo que falta por mirar
	sub 003h		;9e54   ; quedan menos de tres jugadas?
	jp c,nivel_mas_corto		;9e56   ; si: sin ordenar
	ld iy,00000h		;9e59   ; IY = la pila, para tirar la lista de golpe
	add iy,sp		;9e5d
	call ordena_mas		;9e5f   ; las jugadas, con una nota de una busqueda corta, de mejor a peor
	and a			;9e62
	jr z,nivel_mas_pasa		;9e63   ; no puede mover
	ld hl,00000h		;9e65
	add hl,sp			;9e68
	ld a,(0e0b1h)		;9e69   ; 7
	sub (ix+014h)		;9e6c   ; la profundidad del principio
	add a,(ix+013h)		;9e6f   ; y lo que falta: cuanto mas abajo, menos jugadas se miran
	jp p,nivel_mas_ancho		;9e72
	xor a			;9e75   ; al menos una
nivel_mas_ancho:
	inc a			;9e76   ; D = cuantas se miran
	ld d,a			;9e77
nivel_mas_recorta:
	pop af			;9e78
	and a			;9e79   ; la lista era mas corta
	jr z,nivel_mas_empieza		;9e7a
	dec d			;9e7c
	jr nz,nivel_mas_recorta		;9e7d
	pop af			;9e7f   ; la primera que sobra, borrada: ahi acaba
	ld e,d			;9e80
	push de			;9e81   ; la jugada, a salvo
nivel_mas_empieza:
	ld sp,hl			;9e82   ; la pila, al principio de la lista
	ld d,000h		;9e83   ; todavia sin jugada
nivel_mas_prueba:
	pop hl			;9e85   ; L = casilla, H = su nota
	ld a,b			;9e86
	sub (ix+01bh)		;9e87   ; la nota mas el margen no llega a lo que ya se tiene?
	sub (ix+013h)		;9e8a   ; lo que falta por mirar
	cp h			;9e8d
	jr nc,nivel_mas_fin		;9e8e   ; no: ni esta ni las que siguen
	ld e,l			;9e90
	call come_mas		;9e91   ; la pone, y deja en la pila lo necesario para quitarla
	push bc			;9e94   ; la ventana, a salvo
	push de			;9e95   ; la jugada, a salvo
	push iy		;9e96   ; por donde iba
	ld (ix+011h),001h		;9e98   ; el +1 ha movido
	call nivel_menos		;9e9c   ; le toca al -1
	pop iy		;9e9f   ; por donde iba
	pop de			;9ea1   ; la jugada
	pop bc			;9ea2   ; la ventana
	call deshace_mas		;9ea3   ; deshace la jugada
	cp b			;9ea6   ; es mejor?
	jr c,nivel_mas_prueba		;9ea7
	jr z,nivel_mas_prueba		;9ea9
	ld b,a			;9eab   ; lo mejor hasta ahora
	ld d,e			;9eac
	cp c			;9ead   ; el otro no lo consentira?
	jr c,nivel_mas_prueba		;9eae
nivel_mas_fin:
	ld sp,iy		;9eb0
	ld a,b			;9eb2
	ret			;9eb3
nivel_mas_pasa:
	ld sp,iy		;9eb4
	ld (ix+011h),000h		;9eb6   ; el +1 ha podido mover
	bit 0,(ix+012h)		;9eba   ; el otro tambien ha pasado?
	jp nz,nivel_menos		;9ebe   ; no: mueve el otro
	ld a,(0e095h)		;9ec1   ; si: fin de la partida, cuentan las fichas
	cp 080h		;9ec4
	ld a,040h		;9ec6   ; 0x40 es que pierde el +1
	ret nc			;9ec8   ; FALLO: devuelve "pierde" cuando va ganando. En 0x9F87, 0x9FFF y 0xA0B6 es `ret c`
	ld a,0c0h		;9ec9   ; y 0xC0, "gana", cuando va perdiendo
	ret			;9ecb
nivel_mas_corto:		; Lo mismo cerca del fondo: por el orden de las casillas, sin notas
	ld a,(0e093h)		;9ecc   ; lo que falta por mirar
	and a			;9ecf
	jr nz,nivel_mas_corto_bucle		;9ed0   ; queda por mirar
	push bc			;9ed2   ; la ventana, a salvo
	call valora_mas		;9ed3   ; el fondo: valora la posicion
	pop bc			;9ed6   ; la ventana
	ld e,(ix+028h)		;9ed7   ; se ha podido valorar?
	dec e			;9eda
	jr nz,nivel_mas_corto_2		;9edb   ; si
	ld (ix+013h),001h		;9edd   ; el que mueve tiene una jugada o ninguna: se baja una mas
	inc (ix+035h)		;9ee1   ; con una ficha mas en la cuenta
	call nivel_mas_corto		;9ee4
	dec (ix+035h)		;9ee7   ; fichas al llegar al fondo
	ld (ix+013h),000h		;9eea   ; lo que falta por mirar
	ret			;9eee
nivel_mas_corto_2:
	dec e			;9eef
	ret nz			;9ef0
	ld (ix+02bh),001h		;9ef1   ; tiene dos: tambien, pero solo una vez
	ld (ix+013h),001h		;9ef5   ; lo que falta por mirar
	inc (ix+035h)		;9ef9   ; fichas al llegar al fondo
	call nivel_mas_corto		;9efc
	dec (ix+035h)		;9eff   ; fichas al llegar al fondo
	ld (ix+013h),000h		;9f02   ; lo que falta por mirar
	ld (ix+02bh),000h		;9f06   ; bajar mas con dos jugadas?
	ret			;9f0a
nivel_mas_corto_bucle:
	ld d,000h		;9f0b
	ld (ix+011h),d		;9f0d   ; el +1 ha podido mover
	ld iy,0e0bfh		;9f10   ; la lista de vacias
nivel_mas_corto_casilla:
	inc iy		;9f14
	ld a,(iy+000h)		;9f16
	and a			;9f19   ; se acabo la lista?
	jp z,nivel_mas_corto_pasa		;9f1a   ; se acabo la lista
	ld l,a			;9f1d   ; la casilla
	ld h,0e0h		;9f1e
	bit 0,(hl)		;9f20   ; ocupada
	jr nz,nivel_mas_corto_casilla		;9f22
	ld e,l			;9f24
	call come_mas		;9f25   ; la pone, si da la vuelta a alguna
	jr z,nivel_mas_corto_casilla		;9f28
	bit 0,(ix+02ch)		;9f2a   ; cortes rapidos?
	jr nz,nivel_mas_corto_baja		;9f2e
	ld a,(0e093h)		;9f30   ; si es la ultima jugada, no hacen falta
	and a			;9f33
	jr z,nivel_mas_corto_baja		;9f34
	push bc			;9f36   ; la ventana, a salvo
	push de			;9f37   ; la jugada, a salvo
	push iy		;9f38   ; por donde iba
	ld (ix+02bh),002h		;9f3a   ; valora ya, sin bajar
	call valora_menos		;9f3e
	ld (ix+02bh),000h		;9f41   ; bajar mas con dos jugadas?
	pop iy		;9f45   ; por donde iba
	pop de			;9f47   ; la jugada
	pop bc			;9f48   ; la ventana
	add a,(ix+01bh)		;9f49   ; valor mas margen
	jr c,nivel_mas_corto_baja		;9f4c
	cp b			;9f4e   ; ni con el margen: descartada
	jr c,nivel_mas_corto_mira		;9f4f
nivel_mas_corto_baja:
	push bc			;9f51   ; la ventana, a salvo
	push de			;9f52   ; la jugada, a salvo
	push iy		;9f53   ; por donde iba
	ld (ix+011h),001h		;9f55   ; el +1 ha podido mover
	call nivel_menos_corto		;9f59   ; le toca al -1
	pop iy		;9f5c   ; por donde iba
	pop de			;9f5e   ; la jugada
	pop bc			;9f5f   ; la ventana
nivel_mas_corto_mira:
	ld (ix+011h),001h		;9f60   ; el +1 ha podido mover
	call deshace_mas		;9f64   ; deshace la jugada
	cp b			;9f67   ; contra lo mejor que ya hay
	jp gasta_posicion		;9f68   ; descuenta una posicion del presupuesto; si se acaba, sale con lo que tenga

; ----------------------------------------------------------------------
; DATOS hueco_9f6b: El hueco que dejo ese parche: antes habia aqui dos saltos
;   0x9f6b..0x9f6c  (1 bytes)
DATA_hueco_9f6b:
	defb 000h	; 9f6b

; ======================================================================
; CODIGO 0x9f6c..0xacbc  (3408 bytes)
; ======================================================================


nivel_mas_corto_mejor:
	ld b,a			;9f6c
	ld d,e			;9f6d
	cp c			;9f6e   ; el otro no lo consentira?
	jp c,nivel_mas_corto_casilla		;9f6f
	ret			;9f72
nivel_mas_corto_pasa:
	ld a,b			;9f73
	bit 0,(ix+011h)		;9f74   ; ha movido alguna
	ret nz			;9f78
	bit 0,(ix+012h)		;9f79   ; el otro tampoco pudo?
	jp nz,nivel_menos_corto		;9f7d
	ld a,(0e095h)		;9f80   ; fin de la partida: cuentan las fichas
	cp 080h		;9f83
	ld a,040h		;9f85   ; 0x40: pierde
	ret c			;9f87
	ld a,0c0h		;9f88   ; 0xC0: gana
	ret			;9f8a
nivel_menos:		; Mueve el -1: lo mismo, al reves
	ld a,(0e093h)		;9f8b   ; lo que falta por mirar
	sub 003h		;9f8e
	jp c,nivel_menos_corto		;9f90   ; sin ordenar
	ld iy,00000h		;9f93
	add iy,sp		;9f97
	call ordena_menos		;9f99   ; sus jugadas, de mejor a peor para el
	and a			;9f9c
	jr z,nivel_menos_pasa		;9f9d   ; no puede mover
	ld hl,00000h		;9f9f
	add hl,sp			;9fa2
	ld a,(0e093h)		;9fa3   ; lo que falta por mirar
	sub (ix+014h)		;9fa6   ; la profundidad del principio
	add a,(ix+031h)		;9fa9   ; el mismo ancho
	jp p,nivel_menos_ancho		;9fac
	xor a			;9faf
nivel_menos_ancho:
	inc a			;9fb0
	ld d,a			;9fb1
nivel_menos_recorta:
	pop af			;9fb2
	and a			;9fb3
	jr z,nivel_menos_empieza		;9fb4
	dec d			;9fb6
	jr nz,nivel_menos_recorta		;9fb7
	pop af			;9fb9
	ld e,d			;9fba
	push de			;9fbb   ; la jugada, a salvo
nivel_menos_empieza:
	ld sp,hl			;9fbc   ; la pila, al principio de la lista
nivel_menos_prueba:
	pop hl			;9fbd
	ld a,c			;9fbe
	add a,(ix+01bh)		;9fbf   ; con el margen
	add a,(ix+013h)		;9fc2   ; lo que falta por mirar
	sub 002h		;9fc5
	dec h			;9fc7
	cp h			;9fc8
	jr c,nivel_menos_fin		;9fc9   ; ni esta ni las que siguen
	call come_menos		;9fcb   ; la pone
	push bc			;9fce   ; la ventana, a salvo
	push iy		;9fcf   ; por donde iba
	ld (ix+012h),001h		;9fd1   ; el -1 ha podido mover
	call nivel_mas		;9fd5   ; le toca al +1
	pop iy		;9fd8   ; por donde iba
	pop bc			;9fda   ; la ventana
	call deshace_menos		;9fdb   ; deshace la jugada
	cp c			;9fde   ; contra el limite del otro
	jr nc,nivel_menos_prueba		;9fdf
	ld c,a			;9fe1   ; la mejor para el -1
	cp b			;9fe2   ; contra lo mejor que ya hay
	jr z,nivel_menos_fin		;9fe3
	jr nc,nivel_menos_prueba		;9fe5
nivel_menos_fin:
	ld sp,iy		;9fe7
	ld a,c			;9fe9
	ret			;9fea
nivel_menos_pasa:
	ld sp,iy		;9feb
	ld (ix+012h),000h		;9fed   ; el -1 ha podido mover
	bit 0,(ix+011h)		;9ff1   ; el otro tambien ha pasado?
	jp nz,nivel_mas		;9ff5
	ld a,(0e095h)		;9ff8   ; fin: cuentan las fichas
	cp 080h		;9ffb
	ld a,040h		;9ffd
	ret c			;9fff
	ld a,0c0h		;a000
	ret			;a002
nivel_menos_corto_2:
	ld (ix+02bh),001h		;a003   ; bajar mas con dos jugadas?
nivel_menos_corto:		; Cerca del fondo, sin notas
	ld a,(0e093h)		;a007   ; lo que falta por mirar
	and a			;a00a
	jr nz,nivel_menos_corto_bucle		;a00b
	push bc			;a00d   ; la ventana, a salvo
	call valora_menos		;a00e   ; valora la posicion
	pop bc			;a011   ; la ventana
	ld e,(ix+028h)		;a012   ; 1 o 2 = hay que bajar mas
	dec e			;a015
	jr nz,nivel_menos_corto_3		;a016
	ld (ix+013h),001h		;a018   ; una jugada o ninguna: se baja una mas
	inc (ix+035h)		;a01c   ; fichas al llegar al fondo
	call nivel_menos_corto		;a01f
	dec (ix+035h)		;a022   ; fichas al llegar al fondo
	ld (ix+013h),000h		;a025   ; lo que falta por mirar
	ret			;a029
nivel_menos_corto_3:
	dec e			;a02a
	ret nz			;a02b
	ld (ix+013h),001h		;a02c   ; lo que falta por mirar
	inc (ix+035h)		;a030   ; fichas al llegar al fondo
	call nivel_menos_corto_2		;a033
	dec (ix+035h)		;a036   ; fichas al llegar al fondo
	ld (ix+013h),000h		;a039   ; lo que falta por mirar
	ld (ix+02bh),000h		;a03d   ; bajar mas con dos jugadas?
	ret			;a041
nivel_menos_corto_bucle:
	ld (ix+012h),000h		;a042   ; el -1 ha podido mover
	ld iy,0e0bfh		;a046   ; la lista de vacias
nivel_menos_corto_casilla:
	inc iy		;a04a
	ld a,(iy+000h)		;a04c
	and a			;a04f   ; se acabo la lista?
	jp z,nivel_menos_corto_pasa		;a050
	ld l,a			;a053   ; la casilla
	ld h,0e0h		;a054
	bit 0,(hl)		;a056
	jr nz,nivel_menos_corto_casilla		;a058
	call come_menos		;a05a   ; la pone
	jr z,nivel_menos_corto_casilla		;a05d
	bit 0,(ix+02ch)		;a05f   ; cortes rapidos?
	jr nz,nivel_menos_corto_baja		;a063
	ld a,(0e093h)		;a065   ; lo que falta por mirar
	and a			;a068
	jr z,nivel_menos_corto_baja		;a069
	push bc			;a06b   ; la ventana, a salvo
	push iy		;a06c   ; por donde iba
	ld (ix+02bh),002h		;a06e   ; valora ya, sin bajar
	call valora_mas		;a072
	ld (ix+02bh),000h		;a075   ; bajar mas con dos jugadas?
	pop iy		;a079   ; por donde iba
	pop bc			;a07b   ; la ventana
	sub (ix+01bh)		;a07c   ; valor menos margen
	jr c,nivel_menos_corto_baja		;a07f
	cp c			;a081   ; contra el limite del otro
	jr nc,nivel_menos_corto_mira		;a082   ; descartada
nivel_menos_corto_baja:
	push bc			;a084   ; la ventana, a salvo
	push iy		;a085   ; por donde iba
	ld (ix+012h),001h		;a087   ; el -1 ha podido mover
	call nivel_mas_corto		;a08b   ; le toca al +1
	pop iy		;a08e   ; por donde iba
	pop bc			;a090   ; la ventana
nivel_menos_corto_mira:
	ld (ix+012h),001h		;a091   ; el -1 ha podido mover
	call deshace_menos		;a095   ; deshace la jugada
	cp c			;a098   ; contra el limite del otro
	jr nc,nivel_menos_corto_casilla		;a099
	ld c,a			;a09b   ; lo mejor para el -1
	cp b			;a09c   ; contra lo mejor que ya hay
	ret c			;a09d
	ret z			;a09e
	jp nivel_menos_corto_casilla		;a09f
nivel_menos_corto_pasa:
	ld a,c			;a0a2
	bit 0,(ix+012h)		;a0a3   ; el -1 ha podido mover
	ret nz			;a0a7
	bit 0,(ix+011h)		;a0a8   ; el +1 ha podido mover
	jp nz,nivel_mas_corto		;a0ac
	ld a,(0e095h)		;a0af   ; fin: cuentan las fichas
	cp 080h		;a0b2
	ld a,040h		;a0b4
	ret c			;a0b6
	ld a,0c0h		;a0b7
	ret			;a0b9

; ----------------------------------------------------------------------
; ===== PONER FICHAS, DESENROLLADO =====
; ----------------------------------------------------------------------
pon_mas_8:		; Pone una ficha +1. columnas G y H
	ld d,0f6h		;a0ba   ; arriba a la izquierda
	ld a,e			;a0bc
	add a,d			;a0bd
	ld l,a			;a0be   ; la de al lado, en esa direccion
	ld a,(hl)			;a0bf
	inc a			;a0c0   ; es del -1?
	call z,linea_mas		;a0c1   ; hay una del otro: sigue la linea
	inc d			;a0c4   ; arriba
	ld a,e			;a0c5
	add a,d			;a0c6
	ld l,a			;a0c7   ; la de al lado, en esa direccion
	ld a,(hl)			;a0c8
	inc a			;a0c9   ; es del -1?
	call z,linea_mas		;a0ca   ; hay una del otro: sigue la linea
pon_mas_3:		; Pone una ficha +1. esquina de arriba a la derecha y sus vecinas
	ld d,008h		;a0cd   ; abajo a la izquierda
	jp L_A0D4		;a0cf
pon_mas_6:		; Pone una ficha +1. esquina de abajo a la derecha y sus vecinas
	ld d,0f6h		;a0d2   ; arriba a la izquierda
L_A0D4:
	ld l,e			;a0d4   ; desde la casilla jugada
	dec l			;a0d5   ; izquierda
	ld a,(hl)			;a0d6
	inc a			;a0d7   ; es del -1?
	jr nz,L_A0EE		;a0d8
	ld b,000h		;a0da
	dec a			;a0dc
L_A0DD:
	dec l			;a0dd
	inc b			;a0de
	cp (hl)			;a0df   ; otra mas del contrario
	jr z,L_A0DD		;a0e0
	add a,(hl)			;a0e2   ; acaba en una propia?
	jr nz,L_A0EE		;a0e3
	ld a,c			;a0e5
	add a,b			;a0e6   ; las de esta linea, a la cuenta
	ld c,a			;a0e7
L_A0E8:
	inc l			;a0e8
	push hl			;a0e9   ; su direccion, a la pila: para deshacer
	ld (hl),001h		;a0ea   ; pasa a ser +1
	djnz L_A0E8		;a0ec   ; todas las de la linea
L_A0EE:
	ld a,e			;a0ee
	add a,d			;a0ef
	ld l,a			;a0f0   ; la de al lado, en esa direccion
	ld a,(hl)			;a0f1
	inc a			;a0f2   ; es del -1?
	call z,linea_mas		;a0f3   ; hay una del otro: sigue la linea
	inc d			;a0f6   ; la direccion siguiente: se llega con dos valores de D
	ld a,e			;a0f7
	add a,d			;a0f8
	ld l,a			;a0f9   ; la de al lado, en esa direccion
	ld a,(hl)			;a0fa
	inc a			;a0fb   ; es del -1?
	call z,linea_mas		;a0fc   ; hay una del otro: sigue la linea
	jp come_mas_fin		;a0ff
pon_mas_7:		; Pone una ficha +1. columnas A y B
	ld d,0f7h		;a102   ; arriba
	ld a,e			;a104
	add a,d			;a105
	ld l,a			;a106   ; la de al lado, en esa direccion
	ld a,(hl)			;a107
	inc a			;a108   ; es del -1?
	call z,linea_mas		;a109   ; hay una del otro: sigue la linea
	inc d			;a10c   ; arriba a la derecha
	ld a,e			;a10d
	add a,d			;a10e
	ld l,a			;a10f   ; la de al lado, en esa direccion
	ld a,(hl)			;a110
	inc a			;a111   ; es del -1?
	call z,linea_mas		;a112   ; hay una del otro: sigue la linea
	jp pon_mas_2		;a115
come_mas:		; Pone una ficha +1 en la casilla L y da la vuelta a las que toque. Deja en la pila lo necesario para deshacerlo. Z si no come ninguna
	ld a,l			;a118
	pop hl			;a119   ; la vuelta, a HL prima: la pila es para las fichas
	exx			;a11a   ; el otro juego de registros
	ld e,a			;a11b   ; E = la casilla
	ld l,a			;a11c
	ld c,000h		;a11d   ; C = cuantas da la vuelta
	ld h,0e2h		;a11f   ; la tabla de 0xE200, con la clase de cada casilla
	ld a,(hl)			;a121
	add a,056h		;a122   ; 0xE256: los nueve saltos de poner +1
	ld l,a			;a124
	jp (hl)			;a125   ; solo mira las direcciones en las que cabe una linea
pon_mas_0:		; Pone una ficha +1. interior: las ocho direcciones
	ld d,0f6h		;a126   ; arriba a la izquierda
	ld a,e			;a128
	add a,d			;a129
	ld l,a			;a12a   ; la de al lado, en esa direccion
	ld a,(hl)			;a12b
	inc a			;a12c   ; es del -1?
	call z,linea_mas		;a12d   ; hay una del otro: sigue la linea
	inc d			;a130   ; arriba
	ld a,e			;a131
	add a,d			;a132
	ld l,a			;a133   ; la de al lado, en esa direccion
	ld a,(hl)			;a134
	inc a			;a135   ; es del -1?
	call z,linea_mas		;a136   ; hay una del otro: sigue la linea
	inc d			;a139   ; arriba a la derecha
	ld a,e			;a13a
	add a,d			;a13b
	ld l,a			;a13c   ; la de al lado, en esa direccion
	ld a,(hl)			;a13d
	inc a			;a13e   ; es del -1?
	call z,linea_mas		;a13f   ; hay una del otro: sigue la linea
pon_mas_1:		; Pone una ficha +1. filas 1 y 2: hacia los lados y abajo
	ld l,e			;a142   ; desde la casilla jugada
	dec l			;a143   ; izquierda
	ld a,(hl)			;a144
	inc a			;a145   ; es del -1?
	jr nz,L_A15B		;a146
	ld b,a			;a148
	dec a			;a149
L_A14A:
	dec l			;a14a
	inc b			;a14b
	cp (hl)			;a14c   ; otra mas del contrario
	jr z,L_A14A		;a14d
	add a,(hl)			;a14f   ; acaba en una propia?
	jr nz,L_A15B		;a150
	ld a,c			;a152
	add a,b			;a153   ; las de esta linea, a la cuenta
	ld c,a			;a154
L_A155:
	inc l			;a155
	push hl			;a156   ; su direccion, a la pila: para deshacer
	ld (hl),001h		;a157   ; pasa a ser +1
	djnz L_A155		;a159   ; todas las de la linea
L_A15B:
	ld d,008h		;a15b   ; abajo a la izquierda
	ld a,e			;a15d
	add a,d			;a15e
	ld l,a			;a15f   ; la de al lado, en esa direccion
	ld a,(hl)			;a160
	inc a			;a161   ; es del -1?
	call z,linea_mas		;a162   ; hay una del otro: sigue la linea
pon_mas_2:		; Pone una ficha +1. esquina de arriba a la izquierda y sus vecinas
	ld d,009h		;a165   ; abajo
	jp L_A190		;a167
pon_mas_4:		; Pone una ficha +1. filas 7 y 8: hacia los lados y arriba
	ld l,e			;a16a   ; desde la casilla jugada
	dec l			;a16b   ; izquierda
	ld a,(hl)			;a16c
	inc a			;a16d   ; es del -1?
	jr nz,L_A184		;a16e
	ld b,000h		;a170
	dec a			;a172
L_A173:
	dec l			;a173
	inc b			;a174
	cp (hl)			;a175   ; otra mas del contrario
	jr z,L_A173		;a176
	add a,(hl)			;a178   ; acaba en una propia?
	jr nz,L_A184		;a179
	ld a,c			;a17b
	add a,b			;a17c   ; las de esta linea, a la cuenta
	ld c,a			;a17d
L_A17E:
	inc l			;a17e
	push hl			;a17f   ; su direccion, a la pila: para deshacer
	ld (hl),001h		;a180   ; pasa a ser +1
	djnz L_A17E		;a182   ; todas las de la linea
L_A184:
	ld d,0f6h		;a184   ; arriba a la izquierda
	ld a,e			;a186
	add a,d			;a187
	ld l,a			;a188   ; la de al lado, en esa direccion
	ld a,(hl)			;a189
	inc a			;a18a   ; es del -1?
	call z,linea_mas		;a18b   ; hay una del otro: sigue la linea
pon_mas_5:		; Pone una ficha +1. esquina de abajo a la izquierda y sus vecinas
	ld d,0f7h		;a18e   ; arriba
L_A190:
	ld l,e			;a190   ; desde la casilla jugada
	inc l			;a191   ; derecha
	ld a,(hl)			;a192
	inc a			;a193   ; es del -1?
	jr nz,L_A1A9		;a194
	ld b,a			;a196
	dec a			;a197
L_A198:
	inc l			;a198
	inc b			;a199
	cp (hl)			;a19a   ; otra mas del contrario
	jr z,L_A198		;a19b
	add a,(hl)			;a19d   ; acaba en una propia?
	jr nz,L_A1A9		;a19e
	ld a,c			;a1a0
	add a,b			;a1a1   ; las de esta linea, a la cuenta
	ld c,a			;a1a2
L_A1A3:
	dec l			;a1a3
	push hl			;a1a4   ; su direccion, a la pila: para deshacer
	ld (hl),001h		;a1a5   ; pasa a ser +1
	djnz L_A1A3		;a1a7   ; todas las de la linea
L_A1A9:
	ld a,e			;a1a9
	add a,d			;a1aa
	ld l,a			;a1ab   ; la de al lado, en esa direccion
	ld a,(hl)			;a1ac
	inc a			;a1ad   ; es del -1?
	call z,linea_mas		;a1ae   ; hay una del otro: sigue la linea
	inc d			;a1b1   ; la direccion siguiente: se llega con dos valores de D
	ld a,e			;a1b2
	add a,d			;a1b3
	ld l,a			;a1b4   ; la de al lado, en esa direccion
	ld a,(hl)			;a1b5
	inc a			;a1b6   ; es del -1?
	call z,linea_mas		;a1b7   ; hay una del otro: sigue la linea
come_mas_fin:
	ld ix,0e080h		;a1ba   ; IX se habia usado de vuelta
	ld a,c			;a1be
	and a			;a1bf   ; no ha comido ninguna
	jr z,L_A1D5		;a1c0
	dec (ix+013h)		;a1c2   ; una vacia menos
	ld l,e			;a1c5   ; desde la casilla jugada
	ld (hl),001h		;a1c6   ; la ficha nueva
	push hl			;a1c8   ; su direccion
	ld b,c			;a1c9
	ld a,(0e095h)		;a1ca   ; la diferencia de fichas de antes
	ld c,a			;a1cd
	push bc			;a1ce   ; B = cuantas y C = la diferencia, para deshacer
	add a,b			;a1cf
	add a,b			;a1d0   ; cada una que cambia cuenta doble
	inc a			;a1d1   ; y la nueva
	ld (0e095h),a		;a1d2   ; diferencia de fichas; 0x80, empate
L_A1D5:
	exx			;a1d5   ; el otro juego de registros
	jp (hl)			;a1d6   ; vuelve
cuenta_mas_8:		; Ultima casilla, juega el +1: no pone nada, solo cuenta cuantas daria la vuelta. columnas G y H
	ld d,0f6h		;a1d7   ; arriba a la izquierda
	ld a,e			;a1d9
	add a,d			;a1da
	ld l,a			;a1db   ; la de al lado, en esa direccion
	ld a,(hl)			;a1dc
	inc a			;a1dd   ; es del -1?
	call z,mide_linea_mas		;a1de   ; hay una del otro: sigue la linea
	inc d			;a1e1   ; arriba
	ld a,e			;a1e2
	add a,d			;a1e3
	ld l,a			;a1e4   ; la de al lado, en esa direccion
	ld a,(hl)			;a1e5
	inc a			;a1e6   ; es del -1?
	call z,mide_linea_mas		;a1e7   ; hay una del otro: sigue la linea
cuenta_mas_3:		; Ultima casilla, juega el +1: no pone nada, solo cuenta cuantas daria la vuelta. esquina de arriba a la derecha y sus vecinas
	ld d,008h		;a1ea   ; abajo a la izquierda
	jp L_A1F1		;a1ec
cuenta_mas_6:		; Ultima casilla, juega el +1: no pone nada, solo cuenta cuantas daria la vuelta. esquina de abajo a la derecha y sus vecinas
	ld d,0f6h		;a1ef   ; arriba a la izquierda
L_A1F1:
	ld a,e			;a1f1
	add a,d			;a1f2
	ld l,a			;a1f3   ; la de al lado, en esa direccion
	ld a,(hl)			;a1f4
	inc a			;a1f5   ; es del -1?
	call z,mide_linea_mas		;a1f6   ; hay una del otro: sigue la linea
	inc d			;a1f9   ; la direccion siguiente: se llega con dos valores de D
	ld a,e			;a1fa
	add a,d			;a1fb
	ld l,a			;a1fc   ; la de al lado, en esa direccion
	ld a,(hl)			;a1fd
	inc a			;a1fe   ; es del -1?
	call z,mide_linea_mas		;a1ff   ; hay una del otro: sigue la linea
	ld l,e			;a202   ; desde la casilla jugada
	dec l			;a203   ; izquierda
	ld a,(hl)			;a204
	inc a			;a205   ; es del -1?
	call z,mide_izquierda_mas		;a206   ; hay una del otro: sigue la linea
	jp L_A289		;a209
cuenta_mas_7:		; Ultima casilla, juega el +1: no pone nada, solo cuenta cuantas daria la vuelta. columnas A y B
	ld d,0f7h		;a20c   ; arriba
	ld a,e			;a20e
	add a,d			;a20f
	ld l,a			;a210   ; la de al lado, en esa direccion
	ld a,(hl)			;a211
	inc a			;a212   ; es del -1?
	call z,mide_linea_mas		;a213   ; hay una del otro: sigue la linea
	inc d			;a216   ; arriba a la derecha
	ld a,e			;a217
	add a,d			;a218
	ld l,a			;a219   ; la de al lado, en esa direccion
	ld a,(hl)			;a21a
	inc a			;a21b   ; es del -1?
	call z,mide_linea_mas		;a21c   ; hay una del otro: sigue la linea
	jp cuenta_mas_2		;a21f
ultima_mas:		; Queda una casilla: la diferencia de fichas si juega el +1
	ld e,l			;a222
L_A223:
	ld h,0e2h		;a223
	ld c,000h		;a225
	ld a,(hl)			;a227
	add a,083h		;a228   ; 0xE283: los nueve saltos de contar
	ld l,a			;a22a
	jp (hl)			;a22b
cuenta_mas_0:		; Ultima casilla, juega el +1: no pone nada, solo cuenta cuantas daria la vuelta. interior: las ocho direcciones
	ld d,0f6h		;a22c   ; arriba a la izquierda
	ld a,e			;a22e
	add a,d			;a22f
	ld l,a			;a230   ; la de al lado, en esa direccion
	ld a,(hl)			;a231
	inc a			;a232   ; es del -1?
	call z,mide_linea_mas		;a233   ; hay una del otro: sigue la linea
	inc d			;a236   ; arriba
	ld a,e			;a237
	add a,d			;a238
	ld l,a			;a239   ; la de al lado, en esa direccion
	ld a,(hl)			;a23a
	inc a			;a23b   ; es del -1?
	call z,mide_linea_mas		;a23c   ; hay una del otro: sigue la linea
	inc d			;a23f   ; arriba a la derecha
	ld a,e			;a240
	add a,d			;a241
	ld l,a			;a242   ; la de al lado, en esa direccion
	ld a,(hl)			;a243
	inc a			;a244   ; es del -1?
	call z,mide_linea_mas		;a245   ; hay una del otro: sigue la linea
cuenta_mas_1:		; Ultima casilla, juega el +1: no pone nada, solo cuenta cuantas daria la vuelta. filas 1 y 2: hacia los lados y abajo
	ld l,e			;a248   ; desde la casilla jugada
	dec l			;a249   ; izquierda
	ld a,(hl)			;a24a
	inc a			;a24b   ; es del -1?
	call z,mide_izquierda_mas		;a24c   ; hay una del otro: sigue la linea
	ld d,008h		;a24f   ; abajo a la izquierda
	ld a,e			;a251
	add a,d			;a252
	ld l,a			;a253   ; la de al lado, en esa direccion
	ld a,(hl)			;a254
	inc a			;a255   ; es del -1?
	call z,mide_linea_mas		;a256   ; hay una del otro: sigue la linea
cuenta_mas_2:		; Ultima casilla, juega el +1: no pone nada, solo cuenta cuantas daria la vuelta. esquina de arriba a la izquierda y sus vecinas
	ld d,009h		;a259   ; abajo
	jp L_A271		;a25b
cuenta_mas_4:		; Ultima casilla, juega el +1: no pone nada, solo cuenta cuantas daria la vuelta. filas 7 y 8: hacia los lados y arriba
	ld l,e			;a25e   ; desde la casilla jugada
	dec l			;a25f   ; izquierda
	ld a,(hl)			;a260
	inc a			;a261   ; es del -1?
	call z,mide_izquierda_mas		;a262   ; hay una del otro: sigue la linea
	ld d,0f6h		;a265   ; arriba a la izquierda
	ld a,e			;a267
	add a,d			;a268
	ld l,a			;a269   ; la de al lado, en esa direccion
	ld a,(hl)			;a26a
	inc a			;a26b   ; es del -1?
	call z,mide_linea_mas		;a26c   ; hay una del otro: sigue la linea
cuenta_mas_5:		; Ultima casilla, juega el +1: no pone nada, solo cuenta cuantas daria la vuelta. esquina de abajo a la izquierda y sus vecinas
	ld d,0f7h		;a26f   ; arriba
L_A271:
	ld a,e			;a271
	add a,d			;a272
	ld l,a			;a273   ; la de al lado, en esa direccion
	ld a,(hl)			;a274
	inc a			;a275   ; es del -1?
	call z,mide_linea_mas		;a276   ; hay una del otro: sigue la linea
	inc d			;a279   ; la direccion siguiente: se llega con dos valores de D
	ld a,e			;a27a
	add a,d			;a27b
	ld l,a			;a27c   ; la de al lado, en esa direccion
	ld a,(hl)			;a27d
	inc a			;a27e   ; es del -1?
	call z,mide_linea_mas		;a27f   ; hay una del otro: sigue la linea
	ld l,e			;a282   ; desde la casilla jugada
	inc l			;a283   ; derecha
	ld a,(hl)			;a284
	inc a			;a285   ; es del -1?
	call z,mide_derecha_mas		;a286   ; hay una del otro: sigue la linea
L_A289:
	ld a,c			;a289
	and a			;a28a
	jr z,L_A294		;a28b
	ld a,(0e095h)		;a28d   ; come: la diferencia de fichas al final
	add a,c			;a290
	add a,c			;a291
	inc a			;a292
	ret			;a293
L_A294:
	ld l,e			;a294   ; desde la casilla jugada
	ld (0e091h),a		;a295   ; no come ninguna
	add a,(ix+012h)		;a298   ; el otro ya habia pasado?
	jp nz,L_A3F6		;a29b   ; no: que pruebe el otro
	ld a,(0e095h)		;a29e   ; fin: la diferencia, como esta
	ret			;a2a1
pon_menos_8:		; Pone una ficha -1. columnas G y H
	ld d,0f6h		;a2a2   ; arriba a la izquierda
	ld a,e			;a2a4
	add a,d			;a2a5
	ld l,a			;a2a6   ; la de al lado, en esa direccion
	ld a,(hl)			;a2a7
	dec a			;a2a8   ; es del +1?
	call z,linea_menos		;a2a9   ; hay una del otro: sigue la linea
	inc d			;a2ac   ; arriba
	ld a,e			;a2ad
	add a,d			;a2ae
	ld l,a			;a2af   ; la de al lado, en esa direccion
	ld a,(hl)			;a2b0
	dec a			;a2b1   ; es del +1?
	call z,linea_menos		;a2b2   ; hay una del otro: sigue la linea
pon_menos_3:		; Pone una ficha -1. esquina de arriba a la derecha y sus vecinas
	ld d,008h		;a2b5   ; abajo a la izquierda
	jp L_A2BC		;a2b7
pon_menos_6:		; Pone una ficha -1. esquina de abajo a la derecha y sus vecinas
	ld d,0f6h		;a2ba   ; arriba a la izquierda
L_A2BC:
	ld l,e			;a2bc   ; desde la casilla jugada
	dec l			;a2bd   ; izquierda
	ld a,(hl)			;a2be
	dec a			;a2bf   ; es del +1?
	jr nz,L_A2D6		;a2c0
	ld b,000h		;a2c2
	inc a			;a2c4
L_A2C5:
	dec l			;a2c5
	inc b			;a2c6
	cp (hl)			;a2c7   ; otra mas del contrario
	jr z,L_A2C5		;a2c8
	add a,(hl)			;a2ca   ; acaba en una propia?
	jr nz,L_A2D6		;a2cb
	ld a,c			;a2cd
	add a,b			;a2ce   ; las de esta linea, a la cuenta
	ld c,a			;a2cf
L_A2D0:
	inc l			;a2d0
	push hl			;a2d1   ; su direccion, a la pila: para deshacer
	ld (hl),0ffh		;a2d2   ; pasa a ser -1
	djnz L_A2D0		;a2d4   ; todas las de la linea
L_A2D6:
	ld a,e			;a2d6
	add a,d			;a2d7
	ld l,a			;a2d8   ; la de al lado, en esa direccion
	ld a,(hl)			;a2d9
	dec a			;a2da   ; es del +1?
	call z,linea_menos		;a2db   ; hay una del otro: sigue la linea
	inc d			;a2de   ; la direccion siguiente: se llega con dos valores de D
	ld a,e			;a2df
	add a,d			;a2e0
	ld l,a			;a2e1   ; la de al lado, en esa direccion
	ld a,(hl)			;a2e2
	dec a			;a2e3   ; es del +1?
	call z,linea_menos		;a2e4   ; hay una del otro: sigue la linea
	jp come_menos_fin		;a2e7
pon_menos_7:		; Pone una ficha -1. columnas A y B
	ld d,0f7h		;a2ea   ; arriba
	ld a,e			;a2ec
	add a,d			;a2ed
	ld l,a			;a2ee   ; la de al lado, en esa direccion
	ld a,(hl)			;a2ef
	dec a			;a2f0   ; es del +1?
	call z,linea_menos		;a2f1   ; hay una del otro: sigue la linea
	inc d			;a2f4   ; arriba a la derecha
	ld a,e			;a2f5
	add a,d			;a2f6
	ld l,a			;a2f7   ; la de al lado, en esa direccion
	ld a,(hl)			;a2f8
	dec a			;a2f9   ; es del +1?
	call z,linea_menos		;a2fa   ; hay una del otro: sigue la linea
	jp pon_menos_2		;a2fd
come_menos:		; Pone una ficha -1 en la casilla L. Como 0xA118
	ld a,l			;a300
	pop hl			;a301   ; la vuelta, a HL prima
	exx			;a302   ; el otro juego de registros
	ld e,a			;a303
	ld l,a			;a304
	ld c,000h		;a305
	ld h,0e2h		;a307
	ld a,(hl)			;a309
	add a,0b0h		;a30a   ; 0xE2B0: los nueve saltos de poner -1
	ld l,a			;a30c
	jp (hl)			;a30d
pon_menos_0:		; Pone una ficha -1. interior: las ocho direcciones
	ld d,0f6h		;a30e   ; arriba a la izquierda
	ld a,e			;a310
	add a,d			;a311
	ld l,a			;a312   ; la de al lado, en esa direccion
	ld a,(hl)			;a313
	dec a			;a314   ; es del +1?
	call z,linea_menos		;a315   ; hay una del otro: sigue la linea
	inc d			;a318   ; arriba
	ld a,e			;a319
	add a,d			;a31a
	ld l,a			;a31b   ; la de al lado, en esa direccion
	ld a,(hl)			;a31c
	dec a			;a31d   ; es del +1?
	call z,linea_menos		;a31e   ; hay una del otro: sigue la linea
	inc d			;a321   ; arriba a la derecha
	ld a,e			;a322
	add a,d			;a323
	ld l,a			;a324   ; la de al lado, en esa direccion
	ld a,(hl)			;a325
	dec a			;a326   ; es del +1?
	call z,linea_menos		;a327   ; hay una del otro: sigue la linea
pon_menos_1:		; Pone una ficha -1. filas 1 y 2: hacia los lados y abajo
	ld l,e			;a32a   ; desde la casilla jugada
	dec l			;a32b   ; izquierda
	ld a,(hl)			;a32c
	dec a			;a32d   ; es del +1?
	jr nz,L_A343		;a32e
	ld b,a			;a330
	inc a			;a331
L_A332:
	dec l			;a332
	inc b			;a333
	cp (hl)			;a334   ; otra mas del contrario
	jr z,L_A332		;a335
	add a,(hl)			;a337   ; acaba en una propia?
	jr nz,L_A343		;a338
	ld a,c			;a33a
	add a,b			;a33b   ; las de esta linea, a la cuenta
	ld c,a			;a33c
L_A33D:
	inc l			;a33d
	push hl			;a33e   ; su direccion, a la pila: para deshacer
	ld (hl),0ffh		;a33f   ; pasa a ser -1
	djnz L_A33D		;a341   ; todas las de la linea
L_A343:
	ld d,008h		;a343   ; abajo a la izquierda
	ld a,e			;a345
	add a,d			;a346
	ld l,a			;a347   ; la de al lado, en esa direccion
	ld a,(hl)			;a348
	dec a			;a349   ; es del +1?
	call z,linea_menos		;a34a   ; hay una del otro: sigue la linea
pon_menos_2:		; Pone una ficha -1. esquina de arriba a la izquierda y sus vecinas
	ld d,009h		;a34d   ; abajo
	jp L_A378		;a34f
pon_menos_4:		; Pone una ficha -1. filas 7 y 8: hacia los lados y arriba
	ld l,e			;a352   ; desde la casilla jugada
	dec l			;a353   ; izquierda
	ld a,(hl)			;a354
	dec a			;a355   ; es del +1?
	jr nz,L_A36C		;a356
	ld b,000h		;a358
	inc a			;a35a
L_A35B:
	dec l			;a35b
	inc b			;a35c
	cp (hl)			;a35d   ; otra mas del contrario
	jr z,L_A35B		;a35e
	add a,(hl)			;a360   ; acaba en una propia?
	jr nz,L_A36C		;a361
	ld a,c			;a363
	add a,b			;a364   ; las de esta linea, a la cuenta
	ld c,a			;a365
L_A366:
	inc l			;a366
	push hl			;a367   ; su direccion, a la pila: para deshacer
	ld (hl),0ffh		;a368   ; pasa a ser -1
	djnz L_A366		;a36a   ; todas las de la linea
L_A36C:
	ld d,0f6h		;a36c   ; arriba a la izquierda
	ld a,e			;a36e
	add a,d			;a36f
	ld l,a			;a370   ; la de al lado, en esa direccion
	ld a,(hl)			;a371
	dec a			;a372   ; es del +1?
	call z,linea_menos		;a373   ; hay una del otro: sigue la linea
pon_menos_5:		; Pone una ficha -1. esquina de abajo a la izquierda y sus vecinas
	ld d,0f7h		;a376   ; arriba
L_A378:
	ld l,e			;a378   ; desde la casilla jugada
	inc l			;a379   ; derecha
	ld a,(hl)			;a37a
	dec a			;a37b   ; es del +1?
	jr nz,L_A392		;a37c
	ld b,000h		;a37e
	inc a			;a380
L_A381:
	inc l			;a381
	inc b			;a382
	cp (hl)			;a383   ; otra mas del contrario
	jr z,L_A381		;a384
	add a,(hl)			;a386   ; acaba en una propia?
	jr nz,L_A392		;a387
	ld a,c			;a389
	add a,b			;a38a   ; las de esta linea, a la cuenta
	ld c,a			;a38b
L_A38C:
	dec l			;a38c
	push hl			;a38d   ; su direccion, a la pila: para deshacer
	ld (hl),0ffh		;a38e   ; pasa a ser -1
	djnz L_A38C		;a390   ; todas las de la linea
L_A392:
	ld a,e			;a392
	add a,d			;a393
	ld l,a			;a394   ; la de al lado, en esa direccion
	ld a,(hl)			;a395
	dec a			;a396   ; es del +1?
	call z,linea_menos		;a397   ; hay una del otro: sigue la linea
	inc d			;a39a   ; la direccion siguiente: se llega con dos valores de D
	ld a,e			;a39b
	add a,d			;a39c
	ld l,a			;a39d   ; la de al lado, en esa direccion
	ld a,(hl)			;a39e
	dec a			;a39f   ; es del +1?
	call z,linea_menos		;a3a0   ; hay una del otro: sigue la linea
come_menos_fin:
	ld ix,0e080h		;a3a3   ; los pesos y variables del motor
	ld a,c			;a3a7
	and a			;a3a8   ; no ha comido ninguna
	jr z,L_A3BE		;a3a9
	dec (ix+013h)		;a3ab   ; una vacia menos
	ld l,e			;a3ae   ; desde la casilla jugada
	ld (hl),0ffh		;a3af   ; la ficha nueva
	push hl			;a3b1   ; la casilla, a salvo
	ld b,c			;a3b2
	ld a,(0e095h)		;a3b3   ; diferencia de fichas; 0x80, empate
	ld c,a			;a3b6
	push bc			;a3b7
	sub b			;a3b8   ; cada una que cambia resta dos
	sub b			;a3b9
	dec a			;a3ba   ; y la nueva, una
	ld (0e095h),a		;a3bb   ; diferencia de fichas; 0x80, empate
L_A3BE:
	exx			;a3be   ; el otro juego de registros
	jp (hl)			;a3bf
cuenta_menos_8:		; Ultima casilla, juega el -1: solo cuenta. columnas G y H
	ld d,0f6h		;a3c0   ; arriba a la izquierda
	ld a,e			;a3c2
	add a,d			;a3c3
	ld l,a			;a3c4   ; la de al lado, en esa direccion
	ld a,(hl)			;a3c5
	dec a			;a3c6   ; es del +1?
	call z,mide_linea_menos		;a3c7   ; hay una del otro: sigue la linea
	inc d			;a3ca   ; arriba
	ld a,e			;a3cb
	add a,d			;a3cc
	ld l,a			;a3cd   ; la de al lado, en esa direccion
	ld a,(hl)			;a3ce
	dec a			;a3cf   ; es del +1?
	call z,mide_linea_menos		;a3d0   ; hay una del otro: sigue la linea
cuenta_menos_3:		; Ultima casilla, juega el -1: solo cuenta. esquina de arriba a la derecha y sus vecinas
	ld d,008h		;a3d3   ; abajo a la izquierda
	jp L_A3DA		;a3d5
cuenta_menos_6:		; Ultima casilla, juega el -1: solo cuenta. esquina de abajo a la derecha y sus vecinas
	ld d,0f6h		;a3d8   ; arriba a la izquierda
L_A3DA:
	ld a,e			;a3da
	add a,d			;a3db
	ld l,a			;a3dc   ; la de al lado, en esa direccion
	ld a,(hl)			;a3dd
	dec a			;a3de   ; es del +1?
	call z,mide_linea_menos		;a3df   ; hay una del otro: sigue la linea
	inc d			;a3e2   ; la direccion siguiente: se llega con dos valores de D
	ld a,e			;a3e3
	add a,d			;a3e4
	ld l,a			;a3e5   ; la de al lado, en esa direccion
	ld a,(hl)			;a3e6
	dec a			;a3e7   ; es del +1?
	call z,mide_linea_menos		;a3e8   ; hay una del otro: sigue la linea
	ld l,e			;a3eb   ; desde la casilla jugada
	dec l			;a3ec   ; izquierda
	ld a,(hl)			;a3ed
	dec a			;a3ee   ; es del +1?
	call z,mide_izquierda_menos		;a3ef   ; hay una del otro: sigue la linea
	jp L_A45C		;a3f2
ultima_menos:		; Queda una casilla: la diferencia si juega el -1
	ld e,l			;a3f5
L_A3F6:
	ld h,0e2h		;a3f6
	ld c,000h		;a3f8
	ld a,(hl)			;a3fa
	add a,0ddh		;a3fb   ; 0xE2DD: los nueve saltos de contar
	ld l,a			;a3fd
	jp (hl)			;a3fe
cuenta_menos_0:		; Ultima casilla, juega el -1: solo cuenta. interior: las ocho direcciones
	ld d,0f6h		;a3ff   ; arriba a la izquierda
	ld a,e			;a401
	add a,d			;a402
	ld l,a			;a403   ; la de al lado, en esa direccion
	ld a,(hl)			;a404
	dec a			;a405   ; es del +1?
	call z,mide_linea_menos		;a406   ; hay una del otro: sigue la linea
	inc d			;a409   ; arriba
	ld a,e			;a40a
	add a,d			;a40b
	ld l,a			;a40c   ; la de al lado, en esa direccion
	ld a,(hl)			;a40d
	dec a			;a40e   ; es del +1?
	call z,mide_linea_menos		;a40f   ; hay una del otro: sigue la linea
	inc d			;a412   ; arriba a la derecha
	ld a,e			;a413
	add a,d			;a414
	ld l,a			;a415   ; la de al lado, en esa direccion
	ld a,(hl)			;a416
	dec a			;a417   ; es del +1?
	call z,mide_linea_menos		;a418   ; hay una del otro: sigue la linea
cuenta_menos_1:		; Ultima casilla, juega el -1: solo cuenta. filas 1 y 2: hacia los lados y abajo
	ld l,e			;a41b   ; desde la casilla jugada
	dec l			;a41c   ; izquierda
	ld a,(hl)			;a41d
	dec a			;a41e   ; es del +1?
	call z,mide_izquierda_menos		;a41f   ; hay una del otro: sigue la linea
	ld d,008h		;a422   ; abajo a la izquierda
	ld a,e			;a424
	add a,d			;a425
	ld l,a			;a426   ; la de al lado, en esa direccion
	ld a,(hl)			;a427
	dec a			;a428   ; es del +1?
	call z,mide_linea_menos		;a429   ; hay una del otro: sigue la linea
cuenta_menos_2:		; Ultima casilla, juega el -1: solo cuenta. esquina de arriba a la izquierda y sus vecinas
	ld d,009h		;a42c   ; abajo
	jp L_A444		;a42e
cuenta_menos_4:		; Ultima casilla, juega el -1: solo cuenta. filas 7 y 8: hacia los lados y arriba
	ld l,e			;a431   ; desde la casilla jugada
	dec l			;a432   ; izquierda
	ld a,(hl)			;a433
	dec a			;a434   ; es del +1?
	call z,mide_izquierda_menos		;a435   ; hay una del otro: sigue la linea
	ld d,0f6h		;a438   ; arriba a la izquierda
	ld a,e			;a43a
	add a,d			;a43b
	ld l,a			;a43c   ; la de al lado, en esa direccion
	ld a,(hl)			;a43d
	dec a			;a43e   ; es del +1?
	call z,mide_linea_menos		;a43f   ; hay una del otro: sigue la linea
cuenta_menos_5:		; Ultima casilla, juega el -1: solo cuenta. esquina de abajo a la izquierda y sus vecinas
	ld d,0f7h		;a442   ; arriba
L_A444:
	ld a,e			;a444
	add a,d			;a445
	ld l,a			;a446   ; la de al lado, en esa direccion
	ld a,(hl)			;a447
	dec a			;a448   ; es del +1?
	call z,mide_linea_menos		;a449   ; hay una del otro: sigue la linea
	inc d			;a44c   ; la direccion siguiente: se llega con dos valores de D
	ld a,e			;a44d
	add a,d			;a44e
	ld l,a			;a44f   ; la de al lado, en esa direccion
	ld a,(hl)			;a450
	dec a			;a451   ; es del +1?
	call z,mide_linea_menos		;a452   ; hay una del otro: sigue la linea
	ld l,e			;a455   ; desde la casilla jugada
	inc l			;a456   ; derecha
	ld a,(hl)			;a457
	dec a			;a458   ; es del +1?
	call z,mide_derecha_menos		;a459   ; hay una del otro: sigue la linea
L_A45C:
	ld a,c			;a45c
	and a			;a45d
	jr z,L_A467		;a45e
	ld a,(0e095h)		;a460   ; come: la diferencia al final
	sub c			;a463
	sub c			;a464
	dec a			;a465
	ret			;a466
L_A467:
	ld l,e			;a467   ; desde la casilla jugada
	ld (0e092h),a		;a468   ; no come
	add a,(ix+011h)		;a46b   ; el otro ya habia pasado?
	jp nz,L_A223		;a46e
	ld a,(0e095h)		;a471   ; fin: la diferencia, como esta
	ret			;a474
cuenta_menos_7:		; Ultima casilla, juega el -1: solo cuenta. columnas A y B
	ld d,0f7h		;a475   ; arriba
	ld a,e			;a477
	add a,d			;a478
	ld l,a			;a479   ; la de al lado, en esa direccion
	ld a,(hl)			;a47a
	dec a			;a47b   ; es del +1?
	call z,mide_linea_menos		;a47c   ; hay una del otro: sigue la linea
	inc d			;a47f   ; arriba a la derecha
	ld a,e			;a480
	add a,d			;a481
	ld l,a			;a482   ; la de al lado, en esa direccion
	ld a,(hl)			;a483
	dec a			;a484   ; es del +1?
	call z,mide_linea_menos		;a485   ; hay una del otro: sigue la linea
	jp cuenta_menos_2		;a488
linea_mas:		; Sigue una linea de fichas -1 en la direccion D; si acaba en una +1 les da la vuelta y las deja apuntadas en la pila
	ld a,l			;a48b
	add a,d			;a48c
	ld l,a			;a48d   ; un paso mas en esa direccion
	ld a,(hl)			;a48e
	inc a			;a48f   ; sigue siendo del otro?
	jr nz,L_A4B6		;a490
	ld a,l			;a492
	add a,d			;a493
	ld l,a			;a494   ; un paso mas en esa direccion
	ld a,(hl)			;a495
	inc a			;a496   ; sigue siendo del otro?
	jr nz,L_A4BE		;a497
	ld a,l			;a499
	add a,d			;a49a
	ld l,a			;a49b   ; un paso mas en esa direccion
	ld a,(hl)			;a49c
	inc a			;a49d   ; sigue siendo del otro?
	jr nz,L_A4C7		;a49e
	ld a,l			;a4a0
	add a,d			;a4a1
	ld l,a			;a4a2   ; un paso mas en esa direccion
	ld a,(hl)			;a4a3
	inc a			;a4a4   ; sigue siendo del otro?
	jr nz,L_A4D1		;a4a5
	ld a,l			;a4a7
	add a,d			;a4a8
	ld l,a			;a4a9   ; un paso mas en esa direccion
	ld a,(hl)			;a4aa
	inc a			;a4ab   ; sigue siendo del otro?
	jr nz,L_A4DC		;a4ac
	ld a,l			;a4ae
	add a,d			;a4af
	ld l,a			;a4b0   ; un paso mas en esa direccion
	ld a,(hl)			;a4b1
	dec a			;a4b2   ; sigue siendo del otro?
	ret nz			;a4b3   ; no cierra: nada
	jr L_A4E7		;a4b4   ; a darles la vuelta
L_A4B6:
	cp 002h		;a4b6   ; acaba en una +1?
	ret nz			;a4b8   ; no cierra: nada
	inc c			;a4b9   ; una mas
	pop ix		;a4ba   ; la vuelta, a IX: la pila se va a llenar de fichas
	jr L_A50B		;a4bc   ; a darles la vuelta
L_A4BE:
	cp 002h		;a4be   ; acaba en una +1?
	ret nz			;a4c0   ; no cierra: nada
	inc c			;a4c1   ; una mas
	inc c			;a4c2   ; una mas
	pop ix		;a4c3   ; la vuelta, a IX: la pila se va a llenar de fichas
	jr L_A505		;a4c5   ; a darles la vuelta
L_A4C7:
	cp 002h		;a4c7   ; acaba en una +1?
	ret nz			;a4c9   ; no cierra: nada
	inc c			;a4ca   ; una mas
	inc c			;a4cb   ; una mas
	inc c			;a4cc   ; una mas
	pop ix		;a4cd   ; la vuelta, a IX: la pila se va a llenar de fichas
	jr L_A4FF		;a4cf   ; a darles la vuelta
L_A4D1:
	cp 002h		;a4d1   ; acaba en una +1?
	ret nz			;a4d3   ; no cierra: nada
	ld a,c			;a4d4
	add a,004h		;a4d5   ; 4 fichas
	ld c,a			;a4d7
	pop ix		;a4d8   ; la vuelta, a IX: la pila se va a llenar de fichas
	jr L_A4F9		;a4da   ; a darles la vuelta
L_A4DC:
	cp 002h		;a4dc   ; acaba en una +1?
	ret nz			;a4de   ; no cierra: nada
	ld a,c			;a4df
	add a,005h		;a4e0   ; 5 fichas
	ld c,a			;a4e2
	pop ix		;a4e3   ; la vuelta, a IX: la pila se va a llenar de fichas
	jr L_A4F3		;a4e5   ; a darles la vuelta
L_A4E7:
	ld a,c			;a4e7
	add a,006h		;a4e8   ; 6 fichas
	ld c,a			;a4ea
	pop ix		;a4eb   ; la vuelta, a IX: la pila se va a llenar de fichas
	ld a,l			;a4ed
	sub d			;a4ee
	ld l,a			;a4ef   ; un paso atras
	push hl			;a4f0   ; para deshacer
	ld (hl),001h		;a4f1   ; cambia de color
L_A4F3:
	ld a,l			;a4f3
	sub d			;a4f4
	ld l,a			;a4f5   ; un paso atras
	push hl			;a4f6   ; para deshacer
	ld (hl),001h		;a4f7   ; cambia de color
L_A4F9:
	ld a,l			;a4f9
	sub d			;a4fa
	ld l,a			;a4fb   ; un paso atras
	push hl			;a4fc   ; para deshacer
	ld (hl),001h		;a4fd   ; cambia de color
L_A4FF:
	ld a,l			;a4ff
	sub d			;a500
	ld l,a			;a501   ; un paso atras
	push hl			;a502   ; para deshacer
	ld (hl),001h		;a503   ; cambia de color
L_A505:
	ld a,l			;a505
	sub d			;a506
	ld l,a			;a507   ; un paso atras
	push hl			;a508   ; para deshacer
	ld (hl),001h		;a509   ; cambia de color
L_A50B:
	ld a,l			;a50b
	sub d			;a50c
	ld l,a			;a50d   ; un paso atras
	push hl			;a50e   ; para deshacer
	ld (hl),001h		;a50f   ; cambia de color
	jp (ix)		;a511   ; y vuelve
mide_linea_mas:		; Solo cuenta: C aumenta en las que daria la vuelta
	ld a,l			;a513
	add a,d			;a514
	ld l,a			;a515   ; un paso mas en esa direccion
	ld a,(hl)			;a516
	inc a			;a517   ; sigue siendo del otro?
	jr nz,L_A585		;a518
	ld a,l			;a51a
	add a,d			;a51b
	ld l,a			;a51c   ; un paso mas en esa direccion
	ld a,(hl)			;a51d
	inc a			;a51e   ; sigue siendo del otro?
	jr nz,L_A58A		;a51f
	ld a,l			;a521
	add a,d			;a522
	ld l,a			;a523   ; un paso mas en esa direccion
	ld a,(hl)			;a524
	inc a			;a525   ; sigue siendo del otro?
	jr nz,L_A590		;a526
	ld a,l			;a528
	add a,d			;a529
	ld l,a			;a52a   ; un paso mas en esa direccion
	ld a,(hl)			;a52b
	inc a			;a52c   ; sigue siendo del otro?
	jr nz,L_A597		;a52d
	ld a,l			;a52f
	add a,d			;a530
	ld l,a			;a531   ; un paso mas en esa direccion
	ld a,(hl)			;a532
	inc a			;a533   ; sigue siendo del otro?
	jr nz,L_A59F		;a534
	ld a,l			;a536
	add a,d			;a537
	ld l,a			;a538   ; un paso mas en esa direccion
	ld a,(hl)			;a539
	dec a			;a53a   ; sigue siendo del otro?
	ret nz			;a53b   ; no cierra: nada
	ld a,c			;a53c
	add a,006h		;a53d   ; 6 fichas
	ld c,a			;a53f
	ret			;a540
mide_izquierda_mas:		; Hacia la izquierda, con `dec l`
	dec l			;a541   ; una mas a la izquierda
	ld a,(hl)			;a542
	inc a			;a543   ; sigue siendo del otro?
	jr nz,L_A585		;a544
	dec l			;a546   ; una mas a la izquierda
	ld a,(hl)			;a547
	inc a			;a548   ; sigue siendo del otro?
	jr nz,L_A58A		;a549
	dec l			;a54b   ; una mas a la izquierda
	ld a,(hl)			;a54c
	inc a			;a54d   ; sigue siendo del otro?
	jr nz,L_A590		;a54e
	dec l			;a550   ; una mas a la izquierda
	ld a,(hl)			;a551
	inc a			;a552   ; sigue siendo del otro?
	jr nz,L_A597		;a553
	dec l			;a555   ; una mas a la izquierda
	ld a,(hl)			;a556
	inc a			;a557   ; sigue siendo del otro?
	jr nz,L_A59F		;a558
	dec l			;a55a   ; una mas a la izquierda
	ld a,(hl)			;a55b
	dec a			;a55c   ; sigue siendo del otro?
	ret nz			;a55d   ; no cierra: nada
	ld a,c			;a55e
	add a,006h		;a55f   ; 6 fichas
	ld c,a			;a561
	ret			;a562
mide_derecha_mas:		; Hacia la derecha, con `inc l`
	inc l			;a563   ; una mas a la derecha
	ld a,(hl)			;a564
	inc a			;a565   ; sigue siendo del otro?
	jr nz,L_A585		;a566
	inc l			;a568   ; una mas a la derecha
	ld a,(hl)			;a569
	inc a			;a56a   ; sigue siendo del otro?
	jr nz,L_A58A		;a56b
	inc l			;a56d   ; una mas a la derecha
	ld a,(hl)			;a56e
	inc a			;a56f   ; sigue siendo del otro?
	jr nz,L_A590		;a570
	inc l			;a572   ; una mas a la derecha
	ld a,(hl)			;a573
	inc a			;a574   ; sigue siendo del otro?
	jr nz,L_A597		;a575
	inc l			;a577   ; una mas a la derecha
	ld a,(hl)			;a578
	inc a			;a579   ; sigue siendo del otro?
	jr nz,L_A59F		;a57a
	inc l			;a57c   ; una mas a la derecha
	ld a,(hl)			;a57d
	dec a			;a57e   ; sigue siendo del otro?
	ret nz			;a57f   ; no cierra: nada
	ld a,c			;a580
	add a,006h		;a581   ; 6 fichas
	ld c,a			;a583
	ret			;a584
L_A585:
	cp 002h		;a585   ; acaba en una +1?
	ret nz			;a587   ; no cierra: nada
	inc c			;a588   ; una mas
	ret			;a589
L_A58A:
	cp 002h		;a58a   ; acaba en una +1?
	ret nz			;a58c   ; no cierra: nada
	inc c			;a58d   ; una mas
	inc c			;a58e   ; una mas
	ret			;a58f
L_A590:
	cp 002h		;a590   ; acaba en una +1?
	ret nz			;a592   ; no cierra: nada
	inc c			;a593   ; una mas
	inc c			;a594   ; una mas
	inc c			;a595   ; una mas
	ret			;a596
L_A597:
	cp 002h		;a597   ; acaba en una +1?
	ret nz			;a599   ; no cierra: nada
	ld a,c			;a59a
	add a,004h		;a59b   ; 4 fichas
	ld c,a			;a59d
	ret			;a59e
L_A59F:
	cp 002h		;a59f   ; acaba en una +1?
	ret nz			;a5a1   ; no cierra: nada
	ld a,c			;a5a2
	add a,005h		;a5a3   ; 5 fichas
	ld c,a			;a5a5
	ret			;a5a6
linea_menos:		; Lo mismo para el -1: linea de +1 que acaba en un -1
	ld a,l			;a5a7
	add a,d			;a5a8
	ld l,a			;a5a9   ; un paso mas en esa direccion
	ld a,(hl)			;a5aa
	dec a			;a5ab   ; sigue siendo del otro?
	jr nz,L_A5D2		;a5ac
	ld a,l			;a5ae
	add a,d			;a5af
	ld l,a			;a5b0   ; un paso mas en esa direccion
	ld a,(hl)			;a5b1
	dec a			;a5b2   ; sigue siendo del otro?
	jr nz,L_A5DA		;a5b3
	ld a,l			;a5b5
	add a,d			;a5b6
	ld l,a			;a5b7   ; un paso mas en esa direccion
	ld a,(hl)			;a5b8
	dec a			;a5b9   ; sigue siendo del otro?
	jr nz,L_A5E3		;a5ba
	ld a,l			;a5bc
	add a,d			;a5bd
	ld l,a			;a5be   ; un paso mas en esa direccion
	ld a,(hl)			;a5bf
	dec a			;a5c0   ; sigue siendo del otro?
	jr nz,L_A5ED		;a5c1
	ld a,l			;a5c3
	add a,d			;a5c4
	ld l,a			;a5c5   ; un paso mas en esa direccion
	ld a,(hl)			;a5c6
	dec a			;a5c7   ; sigue siendo del otro?
	jr nz,L_A5F8		;a5c8
	ld a,l			;a5ca
	add a,d			;a5cb
	ld l,a			;a5cc   ; un paso mas en esa direccion
	ld a,(hl)			;a5cd
	inc a			;a5ce   ; sigue siendo del otro?
	ret nz			;a5cf   ; no cierra: nada
	jr L_A603		;a5d0   ; a darles la vuelta
L_A5D2:
	add a,002h		;a5d2   ; y si no, del -1?
	ret nz			;a5d4   ; no cierra: nada
	inc c			;a5d5   ; una mas
	pop ix		;a5d6   ; la vuelta, a IX: la pila se va a llenar de fichas
	jr L_A627		;a5d8   ; a darles la vuelta
L_A5DA:
	add a,002h		;a5da   ; y si no, del -1?
	ret nz			;a5dc   ; no cierra: nada
	inc c			;a5dd   ; una mas
	inc c			;a5de   ; una mas
	pop ix		;a5df   ; la vuelta, a IX: la pila se va a llenar de fichas
	jr L_A621		;a5e1   ; a darles la vuelta
L_A5E3:
	add a,002h		;a5e3   ; y si no, del -1?
	ret nz			;a5e5   ; no cierra: nada
	inc c			;a5e6   ; una mas
	inc c			;a5e7   ; una mas
	inc c			;a5e8   ; una mas
	pop ix		;a5e9   ; la vuelta, a IX: la pila se va a llenar de fichas
	jr L_A61B		;a5eb   ; a darles la vuelta
L_A5ED:
	add a,002h		;a5ed   ; y si no, del -1?
	ret nz			;a5ef   ; no cierra: nada
	ld a,c			;a5f0
	add a,004h		;a5f1   ; 4 fichas
	ld c,a			;a5f3
	pop ix		;a5f4   ; la vuelta, a IX: la pila se va a llenar de fichas
	jr L_A615		;a5f6   ; a darles la vuelta
L_A5F8:
	add a,002h		;a5f8   ; y si no, del -1?
	ret nz			;a5fa   ; no cierra: nada
	ld a,c			;a5fb
	add a,005h		;a5fc   ; 5 fichas
	ld c,a			;a5fe
	pop ix		;a5ff   ; la vuelta, a IX: la pila se va a llenar de fichas
	jr L_A60F		;a601   ; a darles la vuelta
L_A603:
	ld a,c			;a603
	add a,006h		;a604   ; 6 fichas
	ld c,a			;a606
	pop ix		;a607   ; la vuelta, a IX: la pila se va a llenar de fichas
	ld a,l			;a609
	sub d			;a60a
	ld l,a			;a60b   ; un paso atras
	push hl			;a60c   ; para deshacer
	ld (hl),0ffh		;a60d   ; cambia de color
L_A60F:
	ld a,l			;a60f
	sub d			;a610
	ld l,a			;a611   ; un paso atras
	push hl			;a612   ; para deshacer
	ld (hl),0ffh		;a613   ; cambia de color
L_A615:
	ld a,l			;a615
	sub d			;a616
	ld l,a			;a617   ; un paso atras
	push hl			;a618   ; para deshacer
	ld (hl),0ffh		;a619   ; cambia de color
L_A61B:
	ld a,l			;a61b
	sub d			;a61c
	ld l,a			;a61d   ; un paso atras
	push hl			;a61e   ; para deshacer
	ld (hl),0ffh		;a61f   ; cambia de color
L_A621:
	ld a,l			;a621
	sub d			;a622
	ld l,a			;a623   ; un paso atras
	push hl			;a624   ; para deshacer
	ld (hl),0ffh		;a625   ; cambia de color
L_A627:
	ld a,l			;a627
	sub d			;a628
	ld l,a			;a629   ; un paso atras
	push hl			;a62a   ; para deshacer
	ld (hl),0ffh		;a62b   ; cambia de color
	jp (ix)		;a62d   ; y vuelve
mide_linea_menos:		; Solo cuenta, para el -1
	ld a,l			;a62f
	add a,d			;a630
	ld l,a			;a631   ; un paso mas en esa direccion
	ld a,(hl)			;a632
	dec a			;a633   ; sigue siendo del otro?
	jr nz,L_A6A1		;a634
	ld a,l			;a636
	add a,d			;a637
	ld l,a			;a638   ; un paso mas en esa direccion
	ld a,(hl)			;a639
	dec a			;a63a   ; sigue siendo del otro?
	jr nz,L_A6A6		;a63b
	ld a,l			;a63d
	add a,d			;a63e
	ld l,a			;a63f   ; un paso mas en esa direccion
	ld a,(hl)			;a640
	dec a			;a641   ; sigue siendo del otro?
	jr nz,L_A6AC		;a642
	ld a,l			;a644
	add a,d			;a645
	ld l,a			;a646   ; un paso mas en esa direccion
	ld a,(hl)			;a647
	dec a			;a648   ; sigue siendo del otro?
	jr nz,L_A6B3		;a649
	ld a,l			;a64b
	add a,d			;a64c
	ld l,a			;a64d   ; un paso mas en esa direccion
	ld a,(hl)			;a64e
	dec a			;a64f   ; sigue siendo del otro?
	jr nz,L_A6BB		;a650
	ld a,l			;a652
	add a,d			;a653
	ld l,a			;a654   ; un paso mas en esa direccion
	ld a,(hl)			;a655
	inc a			;a656   ; sigue siendo del otro?
	ret nz			;a657   ; no cierra: nada
	ld a,c			;a658
	add a,006h		;a659   ; 6 fichas
	ld c,a			;a65b
	ret			;a65c
mide_izquierda_menos:		; Hacia la izquierda
	dec l			;a65d   ; una mas a la izquierda
	ld a,(hl)			;a65e
	dec a			;a65f   ; sigue siendo del otro?
	jr nz,L_A6A1		;a660
	dec l			;a662   ; una mas a la izquierda
	ld a,(hl)			;a663
	dec a			;a664   ; sigue siendo del otro?
	jr nz,L_A6A6		;a665
	dec l			;a667   ; una mas a la izquierda
	ld a,(hl)			;a668
	dec a			;a669   ; sigue siendo del otro?
	jr nz,L_A6AC		;a66a
	dec l			;a66c   ; una mas a la izquierda
	ld a,(hl)			;a66d
	dec a			;a66e   ; sigue siendo del otro?
	jr nz,L_A6B3		;a66f
	dec l			;a671   ; una mas a la izquierda
	ld a,(hl)			;a672
	dec a			;a673   ; sigue siendo del otro?
	jr nz,L_A6BB		;a674
	dec l			;a676   ; una mas a la izquierda
	ld a,(hl)			;a677
	inc a			;a678   ; sigue siendo del otro?
	ret nz			;a679   ; no cierra: nada
	ld a,c			;a67a
	add a,006h		;a67b   ; 6 fichas
	ld c,a			;a67d
	ret			;a67e
mide_derecha_menos:		; Hacia la derecha
	inc l			;a67f   ; una mas a la derecha
	ld a,(hl)			;a680
	dec a			;a681   ; sigue siendo del otro?
	jr nz,L_A6A1		;a682
	inc l			;a684   ; una mas a la derecha
	ld a,(hl)			;a685
	dec a			;a686   ; sigue siendo del otro?
	jr nz,L_A6A6		;a687
	inc l			;a689   ; una mas a la derecha
	ld a,(hl)			;a68a
	dec a			;a68b   ; sigue siendo del otro?
	jr nz,L_A6AC		;a68c
	inc l			;a68e   ; una mas a la derecha
	ld a,(hl)			;a68f
	dec a			;a690   ; sigue siendo del otro?
	jr nz,L_A6B3		;a691
	inc l			;a693   ; una mas a la derecha
	ld a,(hl)			;a694
	dec a			;a695   ; sigue siendo del otro?
	jr nz,L_A6BB		;a696
	inc l			;a698   ; una mas a la derecha
	ld a,(hl)			;a699
	inc a			;a69a   ; sigue siendo del otro?
	ret nz			;a69b   ; no cierra: nada
	ld a,c			;a69c
	add a,006h		;a69d   ; 6 fichas
	ld c,a			;a69f
	ret			;a6a0
L_A6A1:
	add a,002h		;a6a1   ; y si no, del -1?
	ret nz			;a6a3   ; no cierra: nada
	inc c			;a6a4   ; una mas
	ret			;a6a5
L_A6A6:
	add a,002h		;a6a6   ; y si no, del -1?
	ret nz			;a6a8   ; no cierra: nada
	inc c			;a6a9   ; una mas
	inc c			;a6aa   ; una mas
	ret			;a6ab
L_A6AC:
	add a,002h		;a6ac   ; y si no, del -1?
	ret nz			;a6ae   ; no cierra: nada
	inc c			;a6af   ; una mas
	inc c			;a6b0   ; una mas
	inc c			;a6b1   ; una mas
	ret			;a6b2
L_A6B3:
	add a,002h		;a6b3   ; y si no, del -1?
	ret nz			;a6b5   ; no cierra: nada
	ld a,c			;a6b6
	add a,004h		;a6b7   ; 4 fichas
	ld c,a			;a6b9
	ret			;a6ba
L_A6BB:
	add a,002h		;a6bb   ; y si no, del -1?
	ret nz			;a6bd   ; no cierra: nada
	ld a,c			;a6be
	add a,005h		;a6bf   ; 5 fichas
	ld c,a			;a6c1
	ret			;a6c2

; ----------------------------------------------------------------------
; ===== DESHACER, Y QUE JUGADAS HAY =====
; ----------------------------------------------------------------------
deshace_menos:		; Quita la ultima ficha -1: con lo que hay en la pila, las que cambio vuelven a ser +1
	ex af,af'			;a6c3   ; A, a salvo: es el valor de la jugada
	ld a,001h		;a6c4   ; eran del +1
	jr deshace_comun		;a6c6
deshace_mas:		; Quita la ultima ficha +1
	ex af,af'			;a6c8   ; el valor, a salvo mientras tanto
	ld a,0ffh		;a6c9   ; eran del -1
deshace_comun:
	exx			;a6cb   ; el otro juego de registros
	pop de			;a6cc   ; la vuelta
	pop bc			;a6cd   ; B = cuantas, C = la diferencia de antes
	pop hl			;a6ce   ; la casilla de la ficha
	ld (ix+015h),c		;a6cf   ; la diferencia, como estaba
	ld (hl),000h		;a6d2   ; otra vez vacia
deshace_bucle_motor:
	pop hl			;a6d4   ; cada una de las que cambiaron
	ld (hl),a			;a6d5   ; anotado en el mapa
	djnz deshace_bucle_motor		;a6d6   ; otra
	inc (ix+013h)		;a6d8   ; una vacia mas
	push de			;a6db   ; la vuelta, a su sitio
	exx			;a6dc   ; el otro juego de registros
	ex af,af'			;a6dd   ; el valor, a salvo mientras tanto
	ret			;a6de
puede_mas:		; Z si el +1 puede jugar en la casilla HL
	ld a,(hl)			;a6df
	and a			;a6e0   ; ocupada
	ret nz			;a6e1   ; nada mas que mirar
	push bc			;a6e2   ; las cuentas, a salvo
	push de			;a6e3   ; la direccion, a salvo
	push hl			;a6e4   ; E = la casilla
	ld e,l			;a6e5
	ld c,0ffh		;a6e6   ; C = lo que hay que comer
	ld d,c			;a6e8   ; D = FF: a la izquierda
	dec l			;a6e9
	ld a,(hl)			;a6ea
	inc a			;a6eb   ; hay una del otro?
	call z,sigue_linea		;a6ec   ; si la linea cierra, no vuelve aqui
	ld d,001h		;a6ef   ; a la derecha
	ld l,e			;a6f1
	inc l			;a6f2
	ld a,(hl)			;a6f3
	inc a			;a6f4   ; es del -1?
	call z,sigue_linea		;a6f5
	ld d,0f6h		;a6f8   ; arriba a la izquierda
	ld a,e			;a6fa
	add a,d			;a6fb
	ld l,a			;a6fc   ; la de al lado, en esa direccion
	ld b,a			;a6fd
	ld a,(hl)			;a6fe
	inc a			;a6ff   ; es del -1?
	call z,sigue_linea		;a700
	inc d			;a703   ; arriba
	inc b			;a704
	ld l,b			;a705
	ld a,(hl)			;a706
	inc a			;a707   ; es del -1?
	call z,sigue_linea		;a708
	inc d			;a70b   ; arriba a la derecha
	inc b			;a70c
	ld l,b			;a70d
	ld a,(hl)			;a70e
	inc a			;a70f   ; es del -1?
	call z,sigue_linea		;a710
	ld d,008h		;a713   ; abajo a la izquierda
	ld a,e			;a715
	add a,d			;a716
	ld l,a			;a717   ; la de al lado, en esa direccion
	ld b,a			;a718
	ld a,(hl)			;a719
	inc a			;a71a   ; es del -1?
	call z,sigue_linea		;a71b
	inc d			;a71e   ; abajo
	inc b			;a71f
	ld l,b			;a720
	ld a,(hl)			;a721
	inc a			;a722   ; es del -1?
	call z,sigue_linea		;a723
	inc d			;a726   ; abajo a la derecha
	inc b			;a727
	ld l,b			;a728
	ld a,(hl)			;a729
	inc a			;a72a   ; es del -1?
	call z,sigue_linea		;a72b
	pop hl			;a72e   ; la casilla, otra vez
	pop de			;a72f   ; la direccion
	pop bc			;a730   ; las cuentas
	ret			;a731
sigue_linea:		; Avanza mientras haya fichas del otro
	ld a,l			;a732
	add a,d			;a733
	ld l,a			;a734   ; un paso mas en esa direccion
	ld a,(hl)			;a735
	cp c			;a736   ; otra?
	jr z,sigue_linea		;a737
	add a,c			;a739   ; una propia da cero
	ret nz			;a73a   ; nada mas que mirar
	pop hl			;a73b   ; cierra: sale de aqui y de quien la llamo
	pop hl			;a73c   ; la casilla, otra vez
	pop de			;a73d   ; la direccion
	pop bc			;a73e   ; las cuentas
	ret			;a73f
puede_menos:		; Z si el -1 puede jugar en la casilla HL
	ld a,(hl)			;a740
	and a			;a741   ; vacia?
	ret nz			;a742   ; nada mas que mirar
	push bc			;a743   ; las cuentas, a salvo
	push de			;a744   ; la direccion, a salvo
	push hl			;a745   ; la casilla, a salvo
	ld e,l			;a746
	ld c,001h		;a747   ; C = lo que hay que comer
	ld d,0ffh		;a749   ; a la izquierda
	dec l			;a74b
	ld a,(hl)			;a74c
	dec a			;a74d   ; es del +1?
	call z,sigue_linea		;a74e
	ld d,001h		;a751   ; a la derecha
	ld l,e			;a753
	inc l			;a754
	ld a,(hl)			;a755
	dec a			;a756   ; es del +1?
	call z,sigue_linea		;a757
	ld d,0f6h		;a75a   ; arriba a la izquierda
	ld a,e			;a75c
	add a,d			;a75d
	ld l,a			;a75e   ; la de al lado, en esa direccion
	ld b,a			;a75f
	ld a,(hl)			;a760
	dec a			;a761   ; es del +1?
	call z,sigue_linea		;a762
	inc d			;a765   ; arriba
	inc b			;a766
	ld l,b			;a767
	ld a,(hl)			;a768
	dec a			;a769   ; es del +1?
	call z,sigue_linea		;a76a
	inc d			;a76d   ; arriba a la derecha
	inc b			;a76e
	ld l,b			;a76f
	ld a,(hl)			;a770
	dec a			;a771   ; es del +1?
	call z,sigue_linea		;a772
	ld d,008h		;a775   ; abajo a la izquierda
	ld a,e			;a777
	add a,d			;a778
	ld l,a			;a779   ; la de al lado, en esa direccion
	ld b,a			;a77a
	ld a,(hl)			;a77b
	dec a			;a77c   ; es del +1?
	call z,sigue_linea		;a77d
	inc d			;a780   ; abajo
	inc b			;a781
	ld l,b			;a782
	ld a,(hl)			;a783
	dec a			;a784   ; es del +1?
	call z,sigue_linea		;a785
	inc d			;a788   ; abajo a la derecha
	inc b			;a789
	ld l,b			;a78a
	ld a,(hl)			;a78b
	dec a			;a78c   ; es del +1?
	call z,sigue_linea		;a78d
	pop hl			;a790   ; la casilla, otra vez
	pop de			;a791   ; la direccion
	pop bc			;a792   ; las cuentas
	ret			;a793
cuenta_jugadas_mas:		; A = cuantas puede hacer el +1; en 0xE097, la ultima
	ld (ix+017h),000h		;a794   ; la jugada elegida
	ld hl,0e00ah		;a798   ; A-1 en el tablero del motor
	ld bc,04700h		;a79b   ; 71 casillas con los bordes, que no estan vacias
cuenta_jugadas_mas_2:
	call puede_mas		;a79e
	jr nz,cuenta_jugadas_mas_3		;a7a1
	inc c			;a7a3   ; una mas
	ld (ix+017h),l		;a7a4   ; la jugada elegida
cuenta_jugadas_mas_3:
	inc l			;a7a7
	djnz cuenta_jugadas_mas_2		;a7a8   ; otra
	ld a,c			;a7aa
	and a			;a7ab
	ret			;a7ac
cuenta_jugadas_menos:		; Lo mismo para el -1
	ld (ix+017h),000h		;a7ad   ; la jugada elegida
	ld hl,0e00ah		;a7b1   ; A-1 en el tablero del motor
	ld bc,04700h		;a7b4
cuenta_jugadas_menos_2:
	call puede_menos		;a7b7
	jr nz,cuenta_jugadas_menos_3		;a7ba
	inc c			;a7bc   ; una mas
	ld (ix+017h),l		;a7bd   ; la jugada elegida
cuenta_jugadas_menos_3:
	inc l			;a7c0
	djnz cuenta_jugadas_menos_2		;a7c1   ; otra
	ld a,c			;a7c3
	and a			;a7c4
	ret			;a7c5
juega_mas:		; Juega el +1 en 0xE097, de verdad. En 0xE180 deja la lista de las que cambian, acabada en cero
	ld iy,0e180h		;a7c6   ; la lista de casillas
	ld hl,0e00ah		;a7ca   ; A-1 en el tablero del motor
	ld l,(ix+017h)		;a7cd   ; la jugada elegida
	ld e,l			;a7d0
	ld c,000h		;a7d1
	ld a,(hl)			;a7d3
	and a			;a7d4   ; ocupada
	jr nz,juega_mas_fin		;a7d5
	ld d,0f6h		;a7d7   ; las ocho direcciones, una por una
	call juega_mas_linea		;a7d9
	ld d,0f7h		;a7dc
	call juega_mas_linea		;a7de
	ld d,0f8h		;a7e1
	call juega_mas_linea		;a7e3
	ld d,0ffh		;a7e6
	call juega_mas_linea		;a7e8
	ld d,001h		;a7eb
	call juega_mas_linea		;a7ed
	ld d,008h		;a7f0
	call juega_mas_linea		;a7f2
	ld d,009h		;a7f5
	call juega_mas_linea		;a7f7
	ld d,00ah		;a7fa
	call juega_mas_linea		;a7fc
juega_mas_fin:
	ld (iy+000h),000h		;a7ff   ; fin de la lista
	ld a,c			;a803
	and a			;a804   ; no come ninguna: no vale
	ret z			;a805   ; nada mas que mirar
	ld l,e			;a806
	ld (hl),001h		;a807   ; la ficha
	ret			;a809
juega_mas_linea:
	ld b,000h		;a80a
	ld a,e			;a80c
	add a,d			;a80d
	ld l,a			;a80e   ; la de al lado, en esa direccion
	ld a,(hl)			;a80f
	inc a			;a810   ; es del -1?
	ret nz			;a811   ; al lado no hay una del otro
juega_mas_linea_2:
	ld a,l			;a812
	add a,d			;a813
	ld l,a			;a814   ; un paso mas en esa direccion
	inc b			;a815   ; B = largo de la linea
	ld a,(hl)			;a816
	inc a			;a817   ; es del -1?
	jr z,juega_mas_linea_2		;a818
	dec a			;a81a
	ret z			;a81b   ; acaba en un hueco
	dec a			;a81c
	ret nz			;a81d   ; o en el borde
	ld a,c			;a81e
	add a,b			;a81f
	ld c,a			;a820
juega_mas_vuelta:
	ld a,l			;a821   ; hacia atras
	sub d			;a822
	ld l,a			;a823   ; un paso atras
	ld (hl),001h		;a824
	ld (iy+000h),l		;a826   ; a la lista
	inc iy		;a829
	djnz juega_mas_vuelta		;a82b   ; otra
	ret			;a82d
juega_menos:		; Juega el -1 en 0xE097, y avanza por el libro
	ld iy,0e180h		;a82e   ; la lista de casillas
	ld hl,0e00ah		;a832   ; A-1 en el tablero del motor
	ld l,(ix+017h)		;a835   ; la jugada elegida
	ld e,l			;a838
	ld c,000h		;a839
	ld a,(hl)			;a83b
	and a			;a83c   ; vacia?
	jr nz,juega_menos_fin		;a83d
	ld d,0f6h		;a83f   ; las ocho direcciones
	call juega_menos_linea		;a841
	ld d,0f7h		;a844
	call juega_menos_linea		;a846
	ld d,0f8h		;a849
	call juega_menos_linea		;a84b
	ld d,0ffh		;a84e
	call juega_menos_linea		;a850
	ld d,001h		;a853
	call juega_menos_linea		;a855
	ld d,008h		;a858
	call juega_menos_linea		;a85a
	ld d,009h		;a85d
	call juega_menos_linea		;a85f
	ld d,00ah		;a862
	call juega_menos_linea		;a864
juega_menos_fin:
	ld (iy+000h),000h		;a867
	ld a,c			;a86b
	and a			;a86c   ; es cero?
	ret z			;a86d   ; no vale
	ld l,e			;a86e
	ld (hl),0ffh		;a86f
	push af			;a871
	call sigue_el_libro		;a872   ; la jugada del jugador, al libro
	pop af			;a875
	ret			;a876

; ----------------------------------------------------------------------
; ===== EL LIBRO DE APERTURAS =====
; ----------------------------------------------------------------------
sigue_el_libro:		; Busca la jugada del jugador entre las que el libro conoce; si no esta, se acabo el libro
	ld hl,(0e0b2h)		;a877   ; en que punto
	ld a,h			;a87a
	or l			;a87b
	ret z			;a87c   ; ya se habia salido
	ld a,e			;a87d
	call gira_casilla		;a87e   ; la jugada, girada como el libro
	ld e,a			;a881
sigue_el_libro_2:
	ld a,(hl)			;a882
	and a			;a883   ; vacia?
	jr z,sale_del_libro		;a884   ; fin de la lista
	inc hl			;a886
	ld c,(hl)			;a887   ; a donde lleva
	inc hl			;a888
	ld b,(hl)			;a889
	inc hl			;a88a
	cp e			;a88b   ; es esta?
	jr nz,sigue_el_libro_2		;a88c
	ld (0e0b2h),bc		;a88e   ; el punto siguiente
	ret			;a892
sale_del_libro:
	ld hl,00000h		;a893
	ld (0e0b2h),hl		;a896   ; donde va el libro
	ret			;a899
gira_casilla:		; Segun 0xE0B4: bit 0, media vuelta; bit 1, cambiar filas por columnas
	bit 0,(ix+034h)		;a89a   ; giro del libro
	jr z,gira_casilla_2		;a89e
	sub 05ah		;a8a0   ; 5A menos la casilla: media vuelta
	neg		;a8a2
gira_casilla_2:
	bit 1,(ix+034h)		;a8a4   ; giro del libro
	ret z			;a8a8
	exx			;a8a9   ; el otro juego de registros
	ld c,0ffh		;a8aa   ; C = fila
gira_casilla_3:
	inc c			;a8ac   ; una mas
	sub 009h		;a8ad
	jr nc,gira_casilla_3		;a8af
	add a,009h		;a8b1
	ld b,a			;a8b3   ; B = columna
	add a,a			;a8b4   ; columna x 9 + fila
	add a,a			;a8b5
	add a,a			;a8b6
	add a,b			;a8b7
	add a,c			;a8b8
	exx			;a8b9   ; el otro juego de registros
	ret			;a8ba
juega_menos_linea:
	ld b,000h		;a8bb
	ld a,e			;a8bd
	add a,d			;a8be
	ld l,a			;a8bf   ; la de al lado, en esa direccion
	ld a,(hl)			;a8c0
	dec a			;a8c1   ; es del +1?
	ret nz			;a8c2   ; al lado no hay una del otro
juega_menos_linea_2:
	ld a,l			;a8c3
	add a,d			;a8c4
	ld l,a			;a8c5   ; un paso mas en esa direccion
	inc b			;a8c6
	ld a,(hl)			;a8c7
	dec a			;a8c8   ; es del +1?
	jr z,juega_menos_linea_2		;a8c9
	inc a			;a8cb
	ret z			;a8cc   ; acaba en un hueco
	inc a			;a8cd
	ret nz			;a8ce   ; o en el borde
	ld a,c			;a8cf
	add a,b			;a8d0
	ld c,a			;a8d1
juega_menos_vuelta:
	ld a,l			;a8d2
	sub d			;a8d3
	ld l,a			;a8d4   ; un paso atras
	ld (hl),0ffh		;a8d5
	ld (iy+000h),l		;a8d7   ; a la lista
	inc iy		;a8da
	djnz juega_menos_vuelta		;a8dc   ; otra
	ret			;a8de
tablero_vacio:		; 91 bytes a 55, el borde, y dentro las ocho filas a cero
	ld ix,0e080h		;a8df   ; los pesos y variables del motor
	ld hl,0e000h		;a8e3   ; el tablero del motor
	ld de,0e001h		;a8e6
	ld bc,0005bh		;a8e9
	ld (hl),055h		;a8ec   ; el borde
	ldir		;a8ee
	ld hl,0e00ah		;a8f0   ; A-1
	ld c,008h		;a8f3
tablero_vacio_fila:
	ld b,008h		;a8f5
tablero_vacio_casilla:
	ld (hl),000h		;a8f7
	inc l			;a8f9
	djnz tablero_vacio_casilla		;a8fa   ; otra
	inc l			;a8fc   ; nueve bytes por fila: ocho y un borde
	dec c			;a8fd
	jr nz,tablero_vacio_fila		;a8fe
	call libro_al_principio		;a900
	ret			;a903
cambia_signo:		; +1 por -1 en todo el tablero
	ld hl,0e00ah		;a904   ; A-1 en el tablero del motor
	ld c,008h		;a907
cambia_signo_fila:
	ld b,008h		;a909
cambia_signo_casilla:
	ld a,(hl)			;a90b
	neg		;a90c
	ld (hl),a			;a90e   ; anotado en el mapa
	inc l			;a90f
	djnz cambia_signo_casilla		;a910   ; otra
	inc l			;a912
	dec c			;a913
	jr nz,cambia_signo_fila		;a914
	ret			;a916

; ----------------------------------------------------------------------
; ===== ORDENAR LAS JUGADAS =====
; ----------------------------------------------------------------------
ordena_mas:		; Prueba cada jugada del +1 con una busqueda corta y las deja en la pila de mejor a peor, con su nota
	push bc			;a917   ; las cuentas, a salvo
	ld b,(ix+016h)		;a918   ; si se busca el final
	ld c,(ix+013h)		;a91b   ; lo que falta por bajar
	push bc			;a91e   ; las cuentas, a salvo
	push iy		;a91f
	ld (0e0adh),sp		;a921   ; para saber luego cuantas son
	ld a,b			;a925
	and a			;a926
	ld a,001h		;a927   ; en el medio juego, una jugada por delante
	jr z,ordena_mas_3		;a929
	ld a,c			;a92b
	sub 002h		;a92c   ; en el final, dos menos que las que quedan
	bit 0,b		;a92e
	jr nz,ordena_mas_2		;a930
	sub 008h		;a932   ; o diez menos
ordena_mas_2:
	cp 003h		;a934   ; y nunca mas de tres
	jr c,ordena_mas_3		;a936
	ld a,003h		;a938
ordena_mas_3:
	ld (0e093h),a		;a93a   ; lo que falta por mirar
	ld iy,0e0bfh		;a93d   ; la lista de vacias, menos uno
	ld hl,00000h		;a941
	push hl			;a944   ; un cero al fondo de la pila: fin de la lista
ordena_mas_casilla:
	inc iy		;a945
	ld a,(iy+000h)		;a947
	and a			;a94a   ; se acabo la lista?
	jp z,ordena_fin		;a94b
	ld h,0e0h		;a94e   ; de vuelta al tablero
	ld l,a			;a950
	bit 0,(hl)		;a951   ; hay ficha: +1 y -1 son impares
	jr nz,ordena_mas_casilla		;a953
	ld e,l			;a955
	call come_mas		;a956   ; la pone
	jr z,ordena_mas_casilla		;a959
	push de			;a95b   ; la direccion, a salvo
	push iy		;a95c
	ld a,001h		;a95e   ; los dos han movido
	ld (0e091h),a		;a960   ; el +1 ha podido mover
	ld (0e0abh),a		;a963   ; 0 y 2: mirar si hay pocas jugadas
	ld (0e0ach),a		;a966   ; 0xE0AC = 1: sin cortes rapidos
	ld bc,040c0h		;a969   ; ventana: todo
	call nivel_menos_corto		;a96c
	ld (ix+02ch),000h		;a96f   ; cortes rapidos, otra vez
	ld (ix+02bh),000h		;a973   ; bajar mas con dos jugadas?
	pop iy		;a977
	pop hl			;a979   ; la casilla, otra vez
	call deshace_mas		;a97a   ; deshace la jugada
	ld h,a			;a97d   ; H = la nota, L = la casilla
	push hl			;a97e   ; la casilla, a salvo
	call inserta_mas		;a97f   ; a su sitio en la lista
	jp ordena_mas_casilla		;a982
ordena_menos:		; Lo mismo para el -1
	push bc			;a985   ; las cuentas, a salvo
	ld b,(ix+016h)		;a986   ; 1 = medio juego, 2 = quien gana
	ld c,(ix+013h)		;a989   ; lo que falta por mirar
	push bc			;a98c   ; las cuentas, a salvo
	push iy		;a98d
	ld (0e0adh),sp		;a98f   ; la pila, para volver
	ld a,b			;a993
	and a			;a994
	ld a,001h		;a995
	jr z,ordena_menos_3		;a997
	ld a,c			;a999
	sub 002h		;a99a
	bit 0,b		;a99c
	jr nz,ordena_menos_2		;a99e
	sub 008h		;a9a0
ordena_menos_2:
	cp 003h		;a9a2
	jr c,ordena_menos_3		;a9a4
	ld a,003h		;a9a6
ordena_menos_3:
	ld (0e093h),a		;a9a8   ; lo que falta por mirar
	ld iy,0e0bfh		;a9ab   ; la lista de vacias, menos uno
	ld hl,00000h		;a9af
	push hl			;a9b2   ; la casilla, a salvo
ordena_menos_casilla:
	inc iy		;a9b3
	ld a,(iy+000h)		;a9b5
	and a			;a9b8   ; se acabo la lista?
	jr z,ordena_fin		;a9b9
	ld h,0e0h		;a9bb   ; de vuelta al tablero
	ld l,a			;a9bd
	bit 0,(hl)		;a9be   ; hay ficha: +1 y -1 son impares
	jr nz,ordena_menos_casilla		;a9c0
	ld e,l			;a9c2
	call come_menos		;a9c3   ; la pone
	jr z,ordena_menos_casilla		;a9c6
	push de			;a9c8   ; la direccion, a salvo
	push iy		;a9c9
	ld a,001h		;a9cb
	ld (0e092h),a		;a9cd   ; el -1 ha podido mover
	ld (0e0abh),a		;a9d0   ; 0 y 2: mirar si hay pocas jugadas
	ld (0e0ach),a		;a9d3   ; 1 = sin cortes rapidos
	ld bc,040c0h		;a9d6
	call nivel_mas_corto		;a9d9
	ld (ix+02ch),000h		;a9dc   ; 1 = sin cortes rapidos
	ld (ix+02bh),000h		;a9e0   ; bajar mas con dos jugadas?
	pop iy		;a9e4
	pop hl			;a9e6   ; la casilla, otra vez
	call deshace_menos		;a9e7   ; deshace la jugada
	ld h,a			;a9ea
	push hl			;a9eb   ; la casilla, a salvo
	call inserta_menos		;a9ec   ; a su sitio en la lista
	jp ordena_menos_casilla		;a9ef
ordena_fin:
	ld hl,00000h		;a9f2   ; DE = la lista
	add hl,sp			;a9f5
	ex de,hl			;a9f6
	ld hl,(0e0adh)		;a9f7   ; la pila de antes
	ld sp,hl			;a9fa
	and a			;a9fb
	sbc hl,de		;a9fc   ; cuantos bytes ocupa
	ld a,l			;a9fe
	srl a		;a9ff   ; dos por jugada
	dec a			;aa01   ; menos el cero del fondo: A = cuantas hay
	ex de,hl			;aa02
	pop iy		;aa03
	pop bc			;aa05   ; las cuentas
	ld (ix+016h),b		;aa06   ; 1 = medio juego, 2 = quien gana
	ld (ix+013h),c		;aa09   ; lo que falta por mirar
	pop bc			;aa0c   ; las cuentas
	pop de			;aa0d   ; la vuelta
	ld sp,hl			;aa0e   ; y se queda con la lista en la pila
	ex de,hl			;aa0f
	jp (hl)			;aa10
inserta_mas:		; La baja por la pila hasta que tenga por debajo una peor
	ld hl,00000h		;aa11
	add hl,sp			;aa14
	pop de			;aa15   ; la direccion
inserta_mas_2:
	pop de			;aa16   ; la direccion
	pop bc			;aa17   ; las cuentas
	ld a,d			;aa18   ; mejor que la siguiente?
	cp b			;aa19
	jr nc,inserta_fin		;aa1a
	push de			;aa1c   ; si no, se cambian
	push bc			;aa1d   ; las cuentas, a salvo
	pop de			;aa1e   ; la direccion
	jr inserta_mas_2		;aa1f
inserta_menos:		; Lo mismo, de menor a mayor
	ld hl,00000h		;aa21
	add hl,sp			;aa24
	pop de			;aa25   ; la direccion
inserta_menos_2:
	pop de			;aa26   ; la direccion
	pop bc			;aa27   ; las cuentas
	ld a,b			;aa28
	and a			;aa29   ; el fondo
	jr z,inserta_fin		;aa2a
	cp d			;aa2c
	jr nc,inserta_fin		;aa2d
	push de			;aa2f   ; la direccion, a salvo
	push bc			;aa30   ; las cuentas, a salvo
	pop de			;aa31   ; la direccion
	jr inserta_menos_2		;aa32
inserta_fin:
	ld sp,hl			;aa34
	ret			;aa35
mira_jugadas_mas:		; D = cuantas puede hacer el +1 y E = la ultima, mirando solo las vacias
	ld iy,0e0bfh		;aa36   ; la lista de vacias, menos uno
	ld de,00000h		;aa3a
	ld h,0e0h		;aa3d   ; de vuelta al tablero
mira_jugadas_mas_2:
	inc iy		;aa3f
	ld a,(iy+000h)		;aa41
	and a			;aa44   ; se acabo la lista?
	ret z			;aa45   ; nada mas que mirar
	ld l,a			;aa46
	call puede_mas		;aa47
	jr nz,mira_jugadas_mas_2		;aa4a
	inc d			;aa4c
	ld e,l			;aa4d
	jr mira_jugadas_mas_2		;aa4e
mira_jugadas_menos:		; Lo mismo para el -1
	ld iy,0e0bfh		;aa50   ; la lista de vacias, menos uno
	ld de,00000h		;aa54
	ld h,0e0h		;aa57   ; de vuelta al tablero
mira_jugadas_menos_2:
	inc iy		;aa59
	ld a,(iy+000h)		;aa5b
	and a			;aa5e   ; se acabo la lista?
	ret z			;aa5f   ; nada mas que mirar
	ld l,a			;aa60
	call puede_menos		;aa61
	jr nz,mira_jugadas_menos_2		;aa64
	inc d			;aa66
	ld e,l			;aa67
	jr mira_jugadas_menos_2		;aa68

; ----------------------------------------------------------------------
; ===== EL FINAL, HASTA LA ULTIMA CASILLA =====
; ----------------------------------------------------------------------
final_mas:		; Mueve el +1; con 11 vacias o mas, ordenando las jugadas
	ld a,(0e093h)		;aa6a   ; lo que falta por mirar
	cp 00bh		;aa6d   ; con 10 o menos ya no compensa
	jp c,final_corto_mas		;aa6f
	call mira_jugadas_mas		;aa72
	dec d			;aa75   ; una sola jugada
	jr z,final_mas_unica		;aa76
	inc d			;aa78   ; ninguna
	jr z,final_mas_pasa		;aa79
	ld iy,00000h		;aa7b
	add iy,sp		;aa7f
	call ordena_mas		;aa81   ; de mejor a peor
	ld a,(de)			;aa84   ; 0xAA0F ha dejado en DE el principio de la lista
	ld d,a			;aa85
final_mas_prueba:
	pop hl			;aa86   ; la casilla, otra vez
	ld a,h			;aa87
	and a			;aa88   ; es cero?
	jr z,final_mas_fin		;aa89
	ld e,l			;aa8b
	call come_mas		;aa8c   ; la pone
	push bc			;aa8f   ; las cuentas, a salvo
	push de			;aa90   ; la direccion, a salvo
	push iy		;aa91
	ld (ix+011h),001h		;aa93   ; el +1 ha podido mover
	call final_menos		;aa97   ; le toca al -1
	pop iy		;aa9a
	pop de			;aa9c   ; la direccion
	pop bc			;aa9d   ; las cuentas
	call deshace_mas		;aa9e   ; deshace la jugada
	cp b			;aaa1
	jr c,final_mas_prueba		;aaa2
	jr z,final_mas_prueba		;aaa4
	ld b,a			;aaa6
	ld d,e			;aaa7
	cp c			;aaa8   ; corte
	jr c,final_mas_prueba		;aaa9
final_mas_fin:
	ld sp,iy		;aaab
	ld a,b			;aaad
	ret			;aaae
final_mas_unica:
	ld l,e			;aaaf
	call come_mas		;aab0
	call final_menos		;aab3
	call deshace_mas		;aab6
	ret			;aab9
final_mas_pasa:
	ld a,(0e095h)		;aaba   ; diferencia de fichas; 0x80, empate
	bit 0,(ix+012h)		;aabd   ; el otro tambien paso?
	ret z			;aac1   ; fin: la diferencia de fichas
	ld (ix+011h),000h		;aac2   ; el +1 ha podido mover
final_menos:		; Mueve el -1
	ld a,(0e093h)		;aac6   ; lo que falta por mirar
	cp 00bh		;aac9
	jp c,final_corto_menos		;aacb
	call mira_jugadas_menos		;aace
	dec d			;aad1
	jr z,final_menos_unica		;aad2
	inc d			;aad4
	jr z,final_menos_pasa		;aad5
	ld iy,00000h		;aad7
	add iy,sp		;aadb
	call ordena_menos		;aadd   ; de mejor a peor para el -1
final_menos_prueba:
	pop hl			;aae0   ; la casilla, otra vez
	ld a,h			;aae1
	and a			;aae2   ; es cero?
	jr z,final_menos_fin		;aae3
	call come_menos		;aae5   ; la pone
	push bc			;aae8   ; las cuentas, a salvo
	push iy		;aae9
	ld (ix+012h),001h		;aaeb   ; el -1 ha podido mover
	call final_mas		;aaef   ; le toca al +1
	pop iy		;aaf2
	pop bc			;aaf4   ; las cuentas
	call deshace_menos		;aaf5   ; deshace la jugada
	cp c			;aaf8
	jr nc,final_menos_prueba		;aaf9
	ld c,a			;aafb
	cp b			;aafc
	jr z,final_menos_fin		;aafd
	jr nc,final_menos_prueba		;aaff
final_menos_fin:
	ld sp,iy		;ab01
	ld a,c			;ab03
	ret			;ab04
final_menos_unica:
	ld l,e			;ab05
	call come_menos		;ab06
	call final_mas		;ab09
	call deshace_menos		;ab0c
	ret			;ab0f
final_menos_pasa:
	ld a,(ix+015h)		;ab10   ; diferencia de fichas
	bit 0,(ix+011h)		;ab13   ; el +1 ha podido mover
	ret z			;ab17
	ld (ix+012h),000h		;ab18   ; el -1 ha podido mover
	jp final_mas		;ab1c
final_raiz:		; Diez vacias o menos: la primera jugada del calculo exacto
	ld iy,0e0bfh		;ab1f   ; la lista de vacias, menos uno
	ld d,000h		;ab23
final_raiz_casilla:
	inc iy		;ab25
	ld a,(iy+000h)		;ab27
	and a			;ab2a   ; se acabo la lista?
	ret z			;ab2b   ; nada mas que mirar
	ld l,a			;ab2c
	ld h,0e0h		;ab2d   ; de vuelta al tablero
	bit 0,(hl)		;ab2f   ; hay ficha: +1 y -1 son impares
	jr nz,final_raiz_casilla		;ab31
	ld e,l			;ab33
	call come_mas		;ab34   ; la pone
	jr z,final_raiz_casilla		;ab37
	push bc			;ab39   ; las cuentas, a salvo
	push de			;ab3a   ; la direccion, a salvo
	push iy		;ab3b
	ld (ix+011h),001h		;ab3d   ; el +1 ha podido mover
	call final_corto_menos		;ab41   ; le toca al -1
	pop iy		;ab44
	pop de			;ab46   ; la direccion
	pop bc			;ab47   ; las cuentas
	call deshace_mas		;ab48   ; deshace la jugada
	cp b			;ab4b
	jr c,final_raiz_casilla		;ab4c
	jr z,final_raiz_casilla		;ab4e
	ld b,a			;ab50
	ld d,e			;ab51   ; D = la mejor
	cp c			;ab52
	jr c,final_raiz_casilla		;ab53
	ret			;ab55
final_corto_mas:		; Sin ordenar, por la lista de vacias
	ld a,(0e093h)		;ab56   ; lo que falta por mirar
	dec a			;ab59
	jr z,ultima_casilla_mas		;ab5a   ; queda una sola casilla
	ld (ix+011h),000h		;ab5c   ; el +1 ha podido mover
	ld de,0e0bfh		;ab60   ; la lista de vacias, menos uno
final_corto_mas_casilla:
	inc de			;ab63
	ld a,(de)			;ab64
	and a			;ab65   ; vacia?
	jr z,final_corto_mas_pasa		;ab66
	ld l,a			;ab68
	ld h,0e0h		;ab69   ; de vuelta al tablero
	bit 0,(hl)		;ab6b   ; hay ficha: +1 y -1 son impares
	jr nz,final_corto_mas_casilla		;ab6d
	call come_mas		;ab6f   ; la pone
	jr z,final_corto_mas_casilla		;ab72
	push bc			;ab74   ; las cuentas, a salvo
	push de			;ab75   ; la direccion, a salvo
	ld (ix+011h),001h		;ab76   ; el +1 ha podido mover
	call final_corto_menos		;ab7a   ; le toca al -1
	ld (ix+011h),001h		;ab7d   ; el +1 ha podido mover
	pop de			;ab81   ; la direccion
	pop bc			;ab82   ; las cuentas
	call deshace_mas		;ab83   ; deshace la jugada
	cp b			;ab86
	jr c,final_corto_mas_casilla		;ab87
	ld b,a			;ab89
	cp c			;ab8a
	jr c,final_corto_mas_casilla		;ab8b
	ret			;ab8d
final_corto_mas_pasa:
	ld a,b			;ab8e
	bit 0,(ix+011h)		;ab8f   ; el +1 ha podido mover
	ret nz			;ab93
	bit 0,(ix+012h)		;ab94   ; el otro tambien paso?
	jr nz,final_corto_menos		;ab98
	ld a,(0e095h)		;ab9a   ; fin: la diferencia de fichas
	ret			;ab9d
ultima_casilla_mas:		; Busca la unica vacia y cuenta sin ponerla
	ld hl,0e0bfh		;ab9e   ; la lista de vacias, menos uno
	ld d,0e0h		;aba1
ultima_casilla_mas_2:
	inc hl			;aba3
	ld e,(hl)			;aba4
	ld a,(de)			;aba5
	and a			;aba6   ; vacia?
	jr nz,ultima_casilla_mas_2		;aba7
	ex de,hl			;aba9
	jp ultima_mas		;abaa
final_corto_menos:		; Lo mismo para el -1
	ld a,(0e093h)		;abad   ; lo que falta por mirar
	dec a			;abb0
	jr z,ultima_casilla_menos		;abb1
	ld (ix+012h),000h		;abb3   ; el -1 ha podido mover
	ld de,0e0bfh		;abb7   ; la lista de vacias, menos uno
final_corto_menos_casilla:
	inc de			;abba
	ld a,(de)			;abbb
	and a			;abbc   ; vacia?
	jr z,final_corto_menos_pasa		;abbd
	ld l,a			;abbf
	ld h,0e0h		;abc0   ; de vuelta al tablero
	bit 0,(hl)		;abc2   ; hay ficha: +1 y -1 son impares
	jr nz,final_corto_menos_casilla		;abc4
	call come_menos		;abc6   ; la pone
	jr z,final_corto_menos_casilla		;abc9
	push bc			;abcb   ; las cuentas, a salvo
	push de			;abcc   ; la direccion, a salvo
	ld (ix+012h),001h		;abcd   ; el -1 ha podido mover
	call final_corto_mas		;abd1   ; le toca al +1
	ld (ix+012h),001h		;abd4   ; el -1 ha podido mover
	pop de			;abd8   ; la direccion
	pop bc			;abd9   ; las cuentas
	call deshace_menos		;abda   ; deshace la jugada
	cp c			;abdd
	jr nc,final_corto_menos_casilla		;abde
	ld c,a			;abe0
	cp b			;abe1
	ret c			;abe2
	ret z			;abe3
	jp final_corto_menos_casilla		;abe4
final_corto_menos_pasa:
	ld a,c			;abe7
	bit 0,(ix+012h)		;abe8   ; el -1 ha podido mover
	ret nz			;abec
	bit 0,(ix+011h)		;abed   ; el +1 ha podido mover
	jp nz,final_corto_mas		;abf1
	ld a,(0e095h)		;abf4   ; diferencia de fichas; 0x80, empate
	ret			;abf7
ultima_casilla_menos:
	ld hl,0e0bfh		;abf8   ; la lista de vacias, menos uno
	ld d,0e0h		;abfb
ultima_casilla_menos_2:
	inc hl			;abfd
	ld e,(hl)			;abfe
	ld a,(de)			;abff
	and a			;ac00   ; vacia?
	jr nz,ultima_casilla_menos_2		;ac01
	ex de,hl			;ac03
	jp ultima_menos		;ac04

; ----------------------------------------------------------------------
; ===== SE QUEDA ALGUIEN SIN FICHAS? =====
; ----------------------------------------------------------------------
exterminio_mas:		; Una o dos jugadas por delante: puede alguno acabar con todas las del otro? 0x40 pierde el +1, 0xC0 gana, 0x80 ni una cosa ni la otra
	ld a,(0e093h)		;ac07   ; lo que falta por mirar
	and a			;ac0a   ; es cero?
	jr z,exterminio_cuenta		;ac0b
	ld (ix+011h),000h		;ac0d   ; el +1 ha podido mover
	ld de,0e0bfh		;ac11   ; la lista de vacias, menos uno
exterminio_mas_casilla:
	inc de			;ac14
	ld a,(de)			;ac15
	and a			;ac16   ; vacia?
	jr z,exterminio_mas_pasa		;ac17
	ld l,a			;ac19
	ld h,0e0h		;ac1a   ; de vuelta al tablero
	bit 0,(hl)		;ac1c   ; hay ficha: +1 y -1 son impares
	jr nz,exterminio_mas_casilla		;ac1e
	call come_mas		;ac20   ; la pone
	jr z,exterminio_mas_casilla		;ac23
	push bc			;ac25   ; las cuentas, a salvo
	push de			;ac26   ; la direccion, a salvo
	ld (ix+011h),001h		;ac27   ; el +1 ha podido mover
	call exterminio_menos		;ac2b   ; le toca al -1
	ld (ix+011h),001h		;ac2e   ; el +1 ha podido mover
	pop de			;ac32   ; la direccion
	pop bc			;ac33   ; las cuentas
	call deshace_mas		;ac34   ; deshace la jugada
	cp b			;ac37
	jr c,exterminio_mas_casilla		;ac38
	ld b,a			;ac3a
	cp c			;ac3b
	jr c,exterminio_mas_casilla		;ac3c
	ret			;ac3e
exterminio_mas_pasa:
	ld a,b			;ac3f
	bit 0,(ix+011h)		;ac40   ; el +1 ha podido mover
	ret nz			;ac44
	bit 0,(ix+012h)		;ac45   ; el -1 ha podido mover
	jr nz,exterminio_menos		;ac49
	jr exterminio_fin		;ac4b
exterminio_cuenta:
	ld a,(0e0b5h)		;ac4d   ; las fichas que habra en el tablero
	sub (ix+013h)		;ac50   ; lo que falta por mirar
	ld c,a			;ac53
	ld a,(0e095h)		;ac54   ; diferencia de fichas; 0x80, empate
	sub 080h		;ac57   ; la diferencia
	ld b,a			;ac59
	cp c			;ac5a   ; son todas del +1?
	ld a,0c0h		;ac5b
	ret z			;ac5d
	ld a,c			;ac5e
	add a,b			;ac5f   ; o todas del -1?
	ld a,040h		;ac60
	ret z			;ac62
	ld a,080h		;ac63
	ret			;ac65
exterminio_fin:
	ld a,(0e095h)		;ac66   ; nadie puede mover: cuentan las fichas
	cp 080h		;ac69
	ld a,040h		;ac6b
	ret c			;ac6d
	ld a,0c0h		;ac6e
	ret nz			;ac70
	ld a,080h		;ac71   ; empate
	ret			;ac73
exterminio_menos:		; Lo mismo para el -1
	ld a,(0e093h)		;ac74   ; lo que falta por mirar
	and a			;ac77   ; es cero?
	jr z,exterminio_cuenta		;ac78
	ld (ix+012h),000h		;ac7a   ; el -1 ha podido mover
	ld de,0e0bfh		;ac7e   ; la lista de vacias, menos uno
exterminio_menos_casilla:
	inc de			;ac81
	ld a,(de)			;ac82
	and a			;ac83   ; vacia?
	jr z,exterminio_menos_pasa		;ac84
	ld l,a			;ac86
	ld h,0e0h		;ac87   ; de vuelta al tablero
	bit 0,(hl)		;ac89   ; hay ficha: +1 y -1 son impares
	jr nz,exterminio_menos_casilla		;ac8b
	call come_menos		;ac8d   ; la pone
	jr z,exterminio_menos_casilla		;ac90
	push bc			;ac92   ; las cuentas, a salvo
	push de			;ac93   ; la direccion, a salvo
	ld (ix+012h),001h		;ac94   ; el -1 ha podido mover
	call exterminio_mas		;ac98   ; le toca al +1
	ld (ix+012h),001h		;ac9b   ; el -1 ha podido mover
	pop de			;ac9f   ; la direccion
	pop bc			;aca0   ; las cuentas
	call deshace_menos		;aca1   ; deshace la jugada
	cp c			;aca4
	jr nc,exterminio_menos_casilla		;aca5
	ld c,a			;aca7
	cp b			;aca8
	ret c			;aca9
	ret z			;acaa
	jr exterminio_menos_casilla		;acab
exterminio_menos_pasa:
	ld a,c			;acad
	bit 0,(ix+012h)		;acae   ; el -1 ha podido mover
	ret nz			;acb2
	bit 0,(ix+011h)		;acb3   ; el +1 ha podido mover
	jp nz,exterminio_mas		;acb7
	jr exterminio_fin		;acba

; ----------------------------------------------------------------------
; DATOS orden_casillas: Las 60 casillas vacias, en el orden en que se prueban:
;   A-1, H-1, A-8, H-8, las C-1, F-1... y al final B-2, G-2, B-7 y G-7
;   0xacbc..0xacf8  (60 bytes)
DATA_orden_casillas:
	defb 00ah,011h,049h,050h	; acbc
	defb 00ch,00fh,01ch,023h,037h,03eh,04bh,04eh	; acc0  ...#7>KN
	defb 00dh,00eh,025h,02eh,02ch,035h,04ch,04dh	; acc8  ..%.,5LM
	defb 01fh,020h,027h,030h,02ah,033h,03ah,03bh	; acd0  . '0*3:;
	defb 01eh,021h,039h,03ch,016h,017h,026h,02fh	; acd8  .!9<..&/
	defb 02bh,034h,043h,044h,015h,018h,01dh,022h	; ace0  +4CD..."
	defb 038h,03dh,042h,045h,00bh,010h,013h,01ah	; ace8  8=BE....
	defb 040h,047h,04ah,04fh,014h,019h,041h,046h	; acf0  @GJO..AF

; ----------------------------------------------------------------------
; DATOS suelto_acf8: Un cero: la lista acaba aqui, aunque se recorre por
;   cuenta
;   0xacf8..0xacf9  (1 bytes)
DATA_suelto_acf8:
	defb 000h	; acf8

; ----------------------------------------------------------------------
; DATOS clases_y_saltos: 256 bytes que se copian a 0xE200. De 0xE20A a 0xE250,
;   la clase de cada casilla, que es el desplazamiento de su rutina. Desde
;   0xE256, 36 saltos de cinco bytes, `ld h,E0 / jp nn`; los dos ultimos dan
;   la vuelta y caen en 0xE200
;   0xacf9..0xadf9  (256 bytes)
DATA_clases_y_saltos:
	defb 026h,0e0h,0c3h,075h,0a4h	; acf9
	defb 026h,0e0h,0c3h,0c0h,0a3h	; acfe
	defb 00ah,00ah,005h,005h,005h,005h,00fh,00fh,000h	; ad03  .........
	defb 00ah,00ah,005h,005h,005h,005h,00fh,00fh,000h	; ad0c  .........
	defb 023h,023h,000h,000h,000h,000h,028h,028h,000h	; ad15  ##....((.
	defb 023h,023h,000h,000h,000h,000h,028h,028h,000h	; ad1e  ##....((.
	defb 023h,023h,000h,000h,000h,000h,028h,028h,000h	; ad27  ##....((.
	defb 023h,023h,000h,000h,000h,000h,028h,028h,000h	; ad30  ##....((.
	defb 019h,019h,014h,014h,014h,014h,01eh,01eh,000h	; ad39  .........
	defb 019h,019h,014h,014h,014h,014h,01eh,01eh,000h	; ad42  .........
	defb 0eeh,001h,03ah,060h	; ad4b
	defb 026h,0e0h,0c3h,026h,0a1h	; ad4f
	defb 026h,0e0h,0c3h,042h,0a1h	; ad54
	defb 026h,0e0h,0c3h,065h,0a1h	; ad59
	defb 026h,0e0h,0c3h,0cdh,0a0h	; ad5e
	defb 026h,0e0h,0c3h,06ah,0a1h	; ad63
	defb 026h,0e0h,0c3h,08eh,0a1h	; ad68
	defb 026h,0e0h,0c3h,0d2h,0a0h	; ad6d
	defb 026h,0e0h,0c3h,002h,0a1h	; ad72
	defb 026h,0e0h,0c3h,0bah,0a0h	; ad77
	defb 026h,0e0h,0c3h,02ch,0a2h	; ad7c
	defb 026h,0e0h,0c3h,048h,0a2h	; ad81
	defb 026h,0e0h,0c3h,059h,0a2h	; ad86
	defb 026h,0e0h,0c3h,0eah,0a1h	; ad8b
	defb 026h,0e0h,0c3h,05eh,0a2h	; ad90
	defb 026h,0e0h,0c3h,06fh,0a2h	; ad95
	defb 026h,0e0h,0c3h,0efh,0a1h	; ad9a
	defb 026h,0e0h,0c3h,00ch,0a2h	; ad9f
	defb 026h,0e0h,0c3h,0d7h,0a1h	; ada4
	defb 026h,0e0h,0c3h,00eh,0a3h	; ada9
	defb 026h,0e0h,0c3h,02ah,0a3h	; adae
	defb 026h,0e0h,0c3h,04dh,0a3h	; adb3
	defb 026h,0e0h,0c3h,0b5h,0a2h	; adb8
	defb 026h,0e0h,0c3h,052h,0a3h	; adbd
	defb 026h,0e0h,0c3h,076h,0a3h	; adc2
	defb 026h,0e0h,0c3h,0bah,0a2h	; adc7
	defb 026h,0e0h,0c3h,0eah,0a2h	; adcc
	defb 026h,0e0h,0c3h,0a2h,0a2h	; add1
	defb 026h,0e0h,0c3h,0ffh,0a3h	; add6
	defb 026h,0e0h,0c3h,01bh,0a4h	; addb
	defb 026h,0e0h,0c3h,02ch,0a4h	; ade0
	defb 026h,0e0h,0c3h,0d3h,0a3h	; ade5
	defb 026h,0e0h,0c3h,031h,0a4h	; adea
	defb 026h,0e0h,0c3h,042h,0a4h	; adef
	defb 026h,0e0h,0c3h,0d8h,0a3h	; adf4

; ======================================================================
; CODIGO 0xadf9..0xbc35  (3644 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== CUANTO VALE UNA POSICION =====
; ----------------------------------------------------------------------
valora_menos:		; Le toca al -1. A = de 0x41 a 0xBF, 0x80 igualado, mas alto mejor para el +1; 0x40 y 0xC0, perdida y ganada. En 0xE0A8, 1 o 2 si hay que bajar una jugada mas
	ld (ix+018h),0ffh		;adf9   ; 0xE098: a quien le toca
	bit 0,(ix+016h)		;adfd   ; solo en el medio juego
	jp z,valora		;ae01
	ld hl,0e00ah		;ae04   ; cuenta las fichas
	ld b,047h		;ae07
	ld de,00000h		;ae09
	ld c,d			;ae0c
valora_menos_cuenta:
	ld a,(hl)			;ae0d
	dec a			;ae0e   ; es del +1?
	jr nz,valora_menos_cuenta_2		;ae0f
	inc d			;ae11   ; D = del +1
	inc c			;ae12   ; una mas
	jr valora_menos_cuenta_3		;ae13
valora_menos_cuenta_2:
	add a,002h		;ae15   ; y si no, del -1?
	jr nz,valora_menos_cuenta_3		;ae17
	inc e			;ae19   ; E = del -1
	inc c			;ae1a   ; una mas
valora_menos_cuenta_3:
	inc hl			;ae1b
	djnz valora_menos_cuenta		;ae1c   ; otra
	ld a,d			;ae1e
	ld d,c			;ae1f   ; D = en total
	ld l,001h		;ae20
	ld bc,040c0h		;ae22
	cp 007h		;ae25   ; al +1 le quedan menos de siete fichas?
	jr c,valora_menos_peligro		;ae27
	ld a,e			;ae29
	inc l			;ae2a   ; dos jugadas por delante
	ld bc,080c0h		;ae2b
	cp 003h		;ae2e   ; o menos de tres al -1?
	jr nc,valora		;ae30
valora_menos_peligro:
	ld a,(0e093h)		;ae32   ; lo que falta por mirar
	push af			;ae35
	ld a,l			;ae36
	ld (0e093h),a		;ae37   ; lo que falta por mirar
	add a,d			;ae3a
	ld (0e0b5h),a		;ae3b   ; fichas que habra al llegar al fondo
	call exterminio_menos		;ae3e   ; puede alguien quedarse sin ninguna?
	ex af,af'			;ae41   ; el valor, a salvo mientras tanto
	pop af			;ae42
	ld (0e093h),a		;ae43   ; lo que falta por mirar
	ex af,af'			;ae46   ; si: ya esta decidido
	cp 040h		;ae47
	ret z			;ae49
	cp 0c0h		;ae4a
	ret z			;ae4c
	jr valora		;ae4d
valora_mas:		; Le toca al +1
	ld (ix+018h),001h		;ae4f   ; a quien le toca: 01 o FF
	bit 0,(ix+016h)		;ae53   ; 1 = medio juego, 2 = quien gana
	jr z,valora		;ae57
	ld hl,0e00ah		;ae59   ; cuenta las fichas
	ld b,047h		;ae5c
	ld de,00000h		;ae5e
	ld c,d			;ae61
valora_mas_cuenta:
	ld a,(hl)			;ae62
	dec a			;ae63   ; es del +1?
	jr nz,valora_mas_cuenta_2		;ae64
	inc d			;ae66
	inc c			;ae67   ; una mas
	jr valora_mas_cuenta_3		;ae68
valora_mas_cuenta_2:
	add a,002h		;ae6a   ; y si no, del -1?
	jr nz,valora_mas_cuenta_3		;ae6c
	inc e			;ae6e
	inc c			;ae6f   ; una mas
valora_mas_cuenta_3:
	inc hl			;ae70
	djnz valora_mas_cuenta		;ae71   ; otra
	ld a,e			;ae73
	ld e,c			;ae74
	ld l,001h		;ae75
	ld bc,040c0h		;ae77
	cp 007h		;ae7a   ; al -1 le quedan menos de siete?
	jr c,valora_mas_peligro		;ae7c
	ld a,d			;ae7e
	inc l			;ae7f
	ld bc,04080h		;ae80
	cp 003h		;ae83   ; o menos de tres al +1?
	jr nc,valora		;ae85
valora_mas_peligro:
	ld a,(0e093h)		;ae87   ; lo que falta por mirar
	push af			;ae8a
	ld a,l			;ae8b
	ld (0e093h),a		;ae8c   ; lo que falta por mirar
	add a,e			;ae8f
	ld (0e0b5h),a		;ae90   ; fichas que habra al llegar al fondo
	call exterminio_mas		;ae93   ; puede alguien quedarse sin ninguna?
	ex af,af'			;ae96   ; el valor, a salvo mientras tanto
	pop af			;ae97
	ld (0e093h),a		;ae98   ; lo que falta por mirar
	ex af,af'			;ae9b   ; el valor, a salvo mientras tanto
	cp 040h		;ae9c
	ret z			;ae9e
	cp 0c0h		;ae9f
	ret z			;aea1
valora:		; La cuenta larga: jugadas disponibles, fichas al descubierto, bordes, esquinas y fichas seguras
	ld (ix+019h),080h		;aea2   ; 0xE099: bordes y esquinas; 0x80 es igualado
	xor a			;aea6   ; se empieza de cero
	ld (0e0a8h),a		;aea7   ; 0xE0A8 = 0: valorada
	ld h,a			;aeaa
	ld l,a			;aeab
	ld (0e09dh),hl		;aeac   ; sumas del +1
	ld (0e09fh),hl		;aeaf   ; y del -1
	ld (0e0a2h),a		;aeb2   ; casillas en disputa
	ld (0e0a9h),hl		;aeb5   ; jugadas de cada uno
	ld (0e0afh),a		;aeb8   ; bordes seguros
	ld hl,0e300h		;aebb   ; cuatro mapas del tablero, de 128 bytes
	ld de,0e301h		;aebe   ; 0xE300 marcas y 0xE380 lineas; 0xE400 valores del +1 y 0xE480 del -1
	ld bc,00200h		;aec1
	ld (hl),a			;aec4   ; anotado en el mapa
	ldir		;aec5
	ld hl,0e00ah		;aec7   ; primera vuelta: las fichas
	ld c,008h		;aeca
valora_fila:
	ld b,008h		;aecc
valora_casilla:
	ld a,(hl)			;aece
	and a			;aecf   ; vacia?
	jp z,valora_casilla_fin		;aed0   ; vacia
	push bc			;aed3   ; las cuentas, a salvo
	push hl			;aed4   ; la casilla, a salvo
	dec a			;aed5
	jr nz,valora_ficha_menos		;aed6
	ld d,001h		;aed8   ; una del +1
	call cuanto_expuesta		;aeda   ; por cuantos lados se le puede dar la vuelta
	exx			;aedd   ; el otro juego de registros
	pop hl			;aede   ; la casilla, otra vez
	pop bc			;aedf   ; las cuentas
	ld a,e			;aee0
	and a			;aee1   ; por ninguno: no tiene huecos al lado
	jp z,valora_casilla_fin		;aee2
	ld a,b			;aee5
	cp 008h		;aee6   ; columna A
	jr z,valora_en_el_borde		;aee8
	dec a			;aeea
	jr z,valora_en_el_borde		;aeeb   ; columna H
	ld a,c			;aeed
	cp 008h		;aeee   ; fila 1
	jr z,valora_en_el_borde		;aef0
	dec a			;aef2
	jr z,valora_en_el_borde		;aef3   ; fila 8
	ld a,e			;aef5
	add a,d			;aef6
	ld e,a			;aef7
	ld a,(0e0a0h)		;aef8   ; 0xE0A0: lo expuestas que estan las del +1
	add a,e			;aefb
	add a,001h		;aefc
	ld (0e0a0h),a		;aefe   ; fichas del +1 al descubierto
	ld h,0e4h		;af01   ; el mapa de valores
	set 7,l		;af03   ; la otra mitad del mapa
	ld (hl),e			;af05
	res 7,l		;af06   ; la primera mitad
	jr valora_marca_mas		;af08
valora_en_el_borde:
	ld h,0e4h		;af0a   ; el mapa de valores
	set 7,l		;af0c   ; la otra mitad del mapa
	ld (hl),d			;af0e
	res 7,l		;af0f   ; la primera mitad
valora_marca_mas:
	ld h,0e3h		;af11   ; el mapa de marcas
	ld (hl),010h		;af13   ; marca 10: descubierta, pero a salvo por ahora
	ld a,d			;af15
	and a			;af16   ; es cero?
	jr z,valora_casilla_sigue		;af17
	ld (hl),001h		;af19   ; marca 01: se le puede dar la vuelta ya
	set 7,l		;af1b   ; la otra mitad del mapa
	ld (hl),a			;af1d   ; anotado en el mapa
	jr valora_casilla_sigue		;af1e
valora_ficha_menos:		; Lo mismo con una del -1
	ld d,0ffh		;af20
	call cuanto_expuesta		;af22
	exx			;af25   ; el otro juego de registros
	pop hl			;af26   ; la casilla, otra vez
	pop bc			;af27   ; las cuentas
	ld a,e			;af28
	and a			;af29   ; es cero?
	jr z,valora_casilla_fin		;af2a
	ld a,b			;af2c
	cp 008h		;af2d
	jr z,valora_en_el_borde_2		;af2f
	dec a			;af31
	jr z,valora_en_el_borde_2		;af32
	ld a,c			;af34
	cp 008h		;af35
	jr z,valora_en_el_borde_2		;af37
	dec a			;af39
	jr z,valora_en_el_borde_2		;af3a
	ld a,e			;af3c
	add a,d			;af3d
	ld e,a			;af3e
	ld a,(0e09eh)		;af3f   ; 0xE09E: lo expuestas que estan las del -1
	add a,e			;af42
	add a,001h		;af43
	ld (0e09eh),a		;af45   ; fichas del -1 al descubierto
	ld h,0e4h		;af48   ; el mapa de valores
	set 7,l		;af4a   ; la otra mitad del mapa
	ld (hl),e			;af4c
	res 7,l		;af4d   ; la primera mitad
	jr valora_marca_menos		;af4f
valora_en_el_borde_2:
	ld h,0e4h		;af51   ; el mapa de valores
	set 7,l		;af53   ; la otra mitad del mapa
	ld (hl),d			;af55
	res 7,l		;af56   ; la primera mitad
valora_marca_menos:
	ld h,0e3h		;af58   ; el mapa de marcas
	ld (hl),020h		;af5a   ; marca 20
	ld a,d			;af5c
	and a			;af5d   ; es cero?
	jp z,valora_casilla_sigue		;af5e
	ld (hl),004h		;af61   ; marca 04
	set 7,l		;af63   ; la otra mitad del mapa
	ld (hl),a			;af65   ; anotado en el mapa
valora_casilla_sigue:
	ld h,0e0h		;af66   ; de vuelta al tablero
	res 7,l		;af68   ; la primera mitad
valora_casilla_fin:
	inc l			;af6a
	dec b			;af6b
	jp nz,valora_casilla		;af6c
	inc l			;af6f
	dec c			;af70
	jp nz,valora_fila		;af71
	ld hl,0e00ah		;af74   ; segunda vuelta: las casillas vacias
	ld c,008h		;af77
valora_vacias_fila:
	ld b,008h		;af79
valora_vacia:
	ld a,(hl)			;af7b
	and a			;af7c   ; vacia?
	jp nz,valora_vacia_fin		;af7d   ; ocupada
	set 2,h		;af80   ; 0xE400 y 0xE480: alguien puede jugar aqui?
	ld a,(hl)			;af82
	set 7,l		;af83   ; la otra mitad del mapa
	or (hl)			;af85
	res 2,h		;af86
	res 7,l		;af88   ; la primera mitad
	and a			;af8a   ; es cero?
	jp z,valora_vacia_fin		;af8b   ; nadie
	push bc			;af8e   ; las cuentas, a salvo
	push hl			;af8f   ; la casilla, a salvo
	push hl			;af90   ; la casilla, a salvo
	inc (ix+022h)		;af91   ; una casilla en disputa
	call alrededor		;af94   ; que se come desde aqui y cuantos huecos la rodean
	pop hl			;af97   ; la casilla, otra vez
	ld h,0e3h		;af98   ; el mapa de marcas
	ld ix,0e080h		;af9a   ; los pesos y variables del motor
	exx			;af9e   ; el otro juego de registros
	ld a,h			;af9f
	and a			;afa0   ; el +1 no toca nada
	jp z,valora_vacia_menos		;afa1
	and 07fh		;afa4
	ld h,a			;afa6
	jr nz,L_AFAF		;afa7   ; toca, pero no come
	inc (ix+01dh)		;afa9   ; suma de las jugadas del +1
	jp valora_vacia_menos		;afac
L_AFAF:
	inc (ix+029h)		;afaf   ; 0xE0A9: una jugada mas del +1
	exx			;afb2   ; el otro juego de registros
	ld (hl),002h		;afb3   ; marca 02: aqui juega el +1
	exx			;afb5   ; el otro juego de registros
	ld a,b			;afb6   ; los huecos de alrededor
	and 07fh		;afb7
	neg		;afb9
	add a,017h		;afbb   ; 23 menos los huecos y menos lo que destapa
	sub d			;afbd
	sra a		;afbe
	jp p,valora_jugada_mas		;afc0   ; nunca menos de cero
	xor a			;afc3   ; se empieza de cero
valora_jugada_mas:
	push af			;afc4
	add a,006h		;afc5
	ld d,a			;afc7
	bit 7,b		;afc8
	jr nz,valora_jugada_mas_2		;afca   ; todos los huecos son tranquilos: un cuarto mas
	srl a		;afcc   ; a la mitad
	srl a		;afce   ; a la mitad
	add a,d			;afd0
	ld d,a			;afd1
valora_jugada_mas_2:
	pop af			;afd2
	srl a		;afd3   ; a la mitad
	add a,003h		;afd5
	exx			;afd7   ; el otro juego de registros
	inc h			;afd8
	add a,(hl)			;afd9   ; mas lo que ya tenia
	exx			;afda   ; el otro juego de registros
	cp 00eh		;afdb   ; como mucho 14
	jr c,valora_jugada_mas_3		;afdd
	ld a,00eh		;afdf
valora_jugada_mas_3:
	ld b,a			;afe1
	xor a			;afe2   ; D x B / 16, bit a bit
	srl b		;afe3   ; a la mitad
	jr nc,valora_jugada_mas_4		;afe5
	add a,d			;afe7
valora_jugada_mas_4:
	srl a		;afe8   ; a la mitad
	srl b		;afea   ; a la mitad
	jr nc,valora_jugada_mas_5		;afec
	add a,d			;afee
valora_jugada_mas_5:
	srl a		;afef   ; a la mitad
	srl b		;aff1   ; a la mitad
	jr nc,valora_jugada_mas_6		;aff3
	add a,d			;aff5
valora_jugada_mas_6:
	srl a		;aff6   ; a la mitad
	srl b		;aff8   ; a la mitad
	jr nc,valora_jugada_mas_7		;affa
	add a,d			;affc
valora_jugada_mas_7:
	inc a			;affd
	srl a		;affe   ; a la mitad
	exx			;b000   ; el otro juego de registros
	ld (hl),a			;b001   ; lo que vale esta jugada
	exx			;b002   ; el otro juego de registros
	ld d,a			;b003
	add a,(ix+01dh)		;b004   ; y a la suma del +1
	ld (0e09dh),a		;b007   ; suma de las jugadas del +1
	ld a,h			;b00a   ; en cuantas lineas come
	ld b,00ch		;b00b   ; se reparte: 12, 6, 4, 3 o 2 dieciseisavos
	dec a			;b00d
	jr z,valora_reparto_mas		;b00e
	ld b,006h		;b010
	dec a			;b012
	jr z,valora_reparto_mas		;b013
	ld b,004h		;b015
	dec a			;b017
	jr z,valora_reparto_mas		;b018
	dec b			;b01a
	dec a			;b01b
	jr z,valora_reparto_mas		;b01c
	dec a			;b01e
	jr z,valora_reparto_mas		;b01f
	dec b			;b021
valora_reparto_mas:
	xor a			;b022   ; se empieza de cero
	srl b		;b023   ; a la mitad
	jr nc,valora_reparto_mas_2		;b025
	add a,d			;b027
valora_reparto_mas_2:
	srl a		;b028   ; a la mitad
	srl b		;b02a   ; a la mitad
	jr nc,valora_reparto_mas_3		;b02c
	add a,d			;b02e
valora_reparto_mas_3:
	srl a		;b02f   ; a la mitad
	srl b		;b031   ; a la mitad
	jr nc,valora_reparto_mas_4		;b033
	add a,d			;b035
valora_reparto_mas_4:
	srl a		;b036   ; a la mitad
	srl b		;b038   ; a la mitad
	jr nc,valora_reparto_mas_5		;b03a
	add a,d			;b03c
valora_reparto_mas_5:
	ex af,af'			;b03d   ; el valor, a salvo mientras tanto
	ld a,h			;b03e
	exx			;b03f   ; el otro juego de registros
	push hl			;b040   ; la casilla, a salvo
	ld b,a			;b041
	ex af,af'			;b042   ; el valor, a salvo mientras tanto
	ld c,a			;b043
	ld hl,0e060h		;b044   ; las fichas que se comen
	ld d,0e4h		;b047
valora_reparto_mas_6:
	ld e,(hl)			;b049
	ld a,(de)			;b04a
	add a,c			;b04b   ; cada una, un poco mas expuesta
	ld (de),a			;b04c
	inc l			;b04d
	djnz valora_reparto_mas_6		;b04e   ; otra
	pop hl			;b050   ; la casilla, otra vez
	dec h			;b051
	exx			;b052   ; el otro juego de registros
valora_vacia_menos:		; Lo mismo para el -1
	ld a,l			;b053
	and a			;b054   ; es cero?
	jp z,valora_vacia_sigue		;b055
	and 07fh		;b058
	ld l,a			;b05a
	jp nz,L_B064		;b05b
	inc (ix+01fh)		;b05e   ; suma de las jugadas del -1
	jp valora_vacia_sigue		;b061
L_B064:
	inc (ix+02ah)		;b064   ; 0xE0AA: una jugada mas del -1
	exx			;b067   ; el otro juego de registros
	set 3,(hl)		;b068   ; marca 08: aqui juega el -1
	exx			;b06a   ; el otro juego de registros
	ld a,c			;b06b
	and 07fh		;b06c
	neg		;b06e
	add a,017h		;b070
	sub e			;b072
	sra a		;b073
	jp p,valora_jugada_menos		;b075
	xor a			;b078   ; se empieza de cero
valora_jugada_menos:
	push af			;b079
	add a,006h		;b07a
	ld d,a			;b07c
	bit 7,c		;b07d
	jr nz,valora_jugada_menos_2		;b07f
	srl a		;b081   ; a la mitad
	srl a		;b083   ; a la mitad
	add a,d			;b085
	ld d,a			;b086
valora_jugada_menos_2:
	pop af			;b087
	srl a		;b088   ; a la mitad
	add a,003h		;b08a
	exx			;b08c   ; el otro juego de registros
	ld bc,00180h		;b08d   ; 0xE480
	add hl,bc			;b090
	add a,(hl)			;b091   ; mas lo que ya tenia
	exx			;b092   ; el otro juego de registros
	cp 00eh		;b093
	jr c,valora_jugada_menos_3		;b095
	ld a,00eh		;b097
valora_jugada_menos_3:
	ld b,a			;b099
	xor a			;b09a   ; se empieza de cero
	srl b		;b09b   ; a la mitad
	jr nc,valora_jugada_menos_4		;b09d
	add a,d			;b09f
valora_jugada_menos_4:
	srl a		;b0a0   ; a la mitad
	srl b		;b0a2   ; a la mitad
	jr nc,valora_jugada_menos_5		;b0a4
	add a,d			;b0a6
valora_jugada_menos_5:
	srl a		;b0a7   ; a la mitad
	srl b		;b0a9   ; a la mitad
	jr nc,valora_jugada_menos_6		;b0ab
	add a,d			;b0ad
valora_jugada_menos_6:
	srl a		;b0ae   ; a la mitad
	srl b		;b0b0   ; a la mitad
	jr nc,valora_jugada_menos_7		;b0b2
	add a,d			;b0b4
valora_jugada_menos_7:
	inc a			;b0b5
	srl a		;b0b6   ; a la mitad
	exx			;b0b8   ; el otro juego de registros
	ld (hl),a			;b0b9   ; anotado en el mapa
	exx			;b0ba   ; el otro juego de registros
	ld d,a			;b0bb
	add a,(ix+01fh)		;b0bc   ; a la suma del -1
	ld (0e09fh),a		;b0bf   ; suma de las jugadas del -1
	ld a,l			;b0c2
	ld b,00ch		;b0c3
	dec a			;b0c5
	jr z,valora_reparto_menos		;b0c6
	ld b,006h		;b0c8
	dec a			;b0ca
	jr z,valora_reparto_menos		;b0cb
	ld b,004h		;b0cd
	dec a			;b0cf
	jr z,valora_reparto_menos		;b0d0
	dec b			;b0d2
	dec a			;b0d3
	jr z,valora_reparto_menos		;b0d4
	dec a			;b0d6
	jr z,valora_reparto_menos		;b0d7
	dec b			;b0d9
valora_reparto_menos:
	xor a			;b0da   ; se empieza de cero
	srl b		;b0db   ; a la mitad
	jr nc,valora_reparto_menos_2		;b0dd
	add a,d			;b0df
valora_reparto_menos_2:
	srl a		;b0e0   ; a la mitad
	srl b		;b0e2   ; a la mitad
	jr nc,valora_reparto_menos_3		;b0e4
	add a,d			;b0e6
valora_reparto_menos_3:
	srl a		;b0e7   ; a la mitad
	srl b		;b0e9   ; a la mitad
	jr nc,valora_reparto_menos_4		;b0eb
	add a,d			;b0ed
valora_reparto_menos_4:
	srl a		;b0ee   ; a la mitad
	srl b		;b0f0   ; a la mitad
	jr nc,valora_reparto_menos_5		;b0f2
	add a,d			;b0f4
valora_reparto_menos_5:
	ld c,a			;b0f5
	ld b,l			;b0f6
	ld hl,0e070h		;b0f7   ; fichas del +1 junto al hueco
	ld d,0e4h		;b0fa
valora_reparto_menos_6:
	ld e,(hl)			;b0fc
	ld a,(de)			;b0fd
	add a,c			;b0fe
	ld (de),a			;b0ff
	inc l			;b100
	djnz valora_reparto_menos_6		;b101   ; otra
valora_vacia_sigue:
	pop hl			;b103   ; la casilla, otra vez
	pop bc			;b104   ; las cuentas
valora_vacia_fin:
	inc l			;b105
	dec b			;b106
	jp nz,valora_vacia		;b107
	inc l			;b10a
	dec c			;b10b
	jp nz,valora_vacias_fila		;b10c
	ld hl,0e30ah		;b10f   ; tercera vuelta: las fichas a las que se les puede dar la vuelta
	ld c,008h		;b112
	exx			;b114   ; el otro juego de registros
	ld h,000h		;b115
	ld l,(ix+020h)		;b117   ; lo expuesto, a la mitad
	ld d,h			;b11a
	ld e,(ix+01eh)		;b11b   ; fichas del -1 al descubierto
	ld b,h			;b11e
	srl h		;b11f   ; a la mitad
	rr l		;b121
	srl d		;b123
	rr e		;b125
	exx			;b127   ; el otro juego de registros
valora_expuestas_fila:
	ld b,008h		;b128
valora_expuesta:
	ld a,(hl)			;b12a
	and 005h		;b12b   ; marcas 01 y 04
	jr z,valora_expuesta_fin		;b12d
	ld e,a			;b12f
	inc h			;b130   ; lo que ha acumulado
	ld a,(hl)			;b131
	dec h			;b132
	add a,005h		;b133
	cp 01ah		;b135   ; como mucho 26
	jr c,valora_expuesta_2		;b137
	ld a,01ah		;b139
valora_expuesta_2:
	bit 0,e		;b13b
	exx			;b13d   ; el otro juego de registros
	ld c,a			;b13e
	jr z,valora_expuesta_menos		;b13f
	add hl,bc			;b141   ; de las del +1
	jr valora_expuesta_3		;b142
valora_expuesta_menos:
	ex de,hl			;b144
	add hl,bc			;b145
	ex de,hl			;b146
valora_expuesta_3:
	exx			;b147   ; el otro juego de registros
valora_expuesta_fin:
	inc l			;b148
	djnz valora_expuesta		;b149   ; otra
	inc l			;b14b
	dec c			;b14c
	jr nz,valora_expuestas_fila		;b14d
	exx			;b14f   ; el otro juego de registros
	srl h		;b150   ; y otra vez a la mitad
	rr l		;b152
	srl d		;b154
	rr e		;b156
	ld (ix+020h),l		;b158   ; fichas del +1 al descubierto
	ld (ix+01eh),e		;b15b   ; fichas del -1 al descubierto
	ld h,0e0h		;b15e   ; de vuelta al tablero
	ld e,(ix+02bh)		;b160   ; 0xE0AB: 2 = no mires si hay pocas jugadas
	bit 1,e		;b163
	jr nz,valora_sigue		;b165
	bit 7,(ix+018h)		;b167   ; a quien le toca?
	jr z,valora_pocas_mas		;b16b
	ld a,(0e0aah)		;b16d   ; jugadas del -1
	jr valora_pocas		;b170
valora_pocas_mas:
	ld a,(0e0a9h)		;b172   ; jugadas del +1
valora_pocas:
	sub 002h		;b175
	jr nc,valora_pocas_2		;b177
	ld (ix+028h),001h		;b179   ; una o ninguna: no se valora, que se baje una jugada mas
	ret			;b17d
valora_pocas_2:
	or e			;b17e
	jr nz,valora_sigue		;b17f
	ld (ix+028h),002h		;b181   ; dos: tambien, si no se ha hecho ya
	ret			;b185
valora_sigue:
	ld b,000h		;b186
	ld c,(ix+019h)		;b188   ; puntos de bordes y esquinas
	push bc			;b18b   ; las cuentas, a salvo
	call fichas_seguras		;b18c   ; fichas a las que ya no se puede dar la vuelta
	push iy		;b18f   ; IY = 2 por cada segura y 1 por cada casi segura, con su signo
	ld h,0e0h		;b191   ; de vuelta al tablero
	ld (ix+019h),080h		;b193   ; puntos de bordes y esquinas
	ld e,00ah		;b197   ; las cuatro esquinas: casilla y sus dos bordes
	ld bc,00109h		;b199   ; A-1
	call esquina		;b19c
	ld e,011h		;b19f   ; H-1
	ld bc,0ff09h		;b1a1
	call esquina		;b1a4
	ld e,049h		;b1a7   ; A-8
	ld bc,001f7h		;b1a9
	call esquina		;b1ac
	ld e,050h		;b1af   ; H-8
	ld bc,0fff7h		;b1b1
	call esquina		;b1b4
	ld l,(ix+019h)		;b1b7   ; lo de las esquinas
	ld h,000h		;b1ba
	pop bc			;b1bc   ; las cuentas
	add hl,bc			;b1bd   ; mas el 0x80
	pop bc			;b1be   ; las cuentas
	add hl,bc			;b1bf   ; mas las seguras
	push hl			;b1c0   ; la casilla, a salvo
	ld hl,(0e09fh)		;b1c1   ; suma de las jugadas del -1
	ld a,0ffh		;b1c4   ; el -1: sus jugadas y las fichas del otro que tiene a tiro
	call puntos_del_bando		;b1c6
	push hl			;b1c9   ; la casilla, a salvo
	ld hl,(0e09dh)		;b1ca   ; suma de las jugadas del +1
	ld a,001h		;b1cd   ; el +1
	call puntos_del_bando		;b1cf
	pop bc			;b1d2   ; las cuentas
	xor a			;b1d3   ; se empieza de cero
	sbc hl,bc		;b1d4   ; la diferencia, entre 256
	ld l,h			;b1d6
	sbc a,000h		;b1d7
	ld h,a			;b1d9
	pop bc			;b1da   ; las cuentas
	add hl,bc			;b1db
	ld d,0ffh		;b1dc   ; 0xE09C: lo que valia la posicion de partida
	ld e,(ix+01ch)		;b1de   ; el centro de la escala
	add hl,de			;b1e1
	ex de,hl			;b1e2
	ld h,0e0h		;b1e3   ; de vuelta al tablero
	ld a,e			;b1e5   ; por debajo de cero?
	inc d			;b1e6
	jr nz,valora_por_arriba		;b1e7
valora_minimo:
	ld a,041h		;b1e9   ; 0x41: lo peor sin estar perdido
	ret			;b1eb
valora_por_arriba:
	dec d			;b1ec
	jr z,valora_recorta		;b1ed
	ld a,0bfh		;b1ef   ; 0xBF: lo mejor sin estar ganado
	ret			;b1f1
valora_recorta:
	cp 041h		;b1f2
	jr c,valora_minimo		;b1f4
	cp 0c0h		;b1f6
	ret c			;b1f8
	ld a,0bfh		;b1f9
	ret			;b1fb

; ----------------------------------------------------------------------
; ===== LAS ESQUINAS Y LOS BORDES =====
; ----------------------------------------------------------------------
esquina:		; E = la esquina; B y C, hacia donde van sus dos bordes
	ld l,e			;b1fc
	push hl			;b1fd   ; la casilla, a salvo
	push de			;b1fe   ; la direccion, a salvo
	push bc			;b1ff   ; las cuentas, a salvo
	ld d,b			;b200
	call mira_borde		;b201   ; un borde
	pop bc			;b204   ; las cuentas
	pop de			;b205   ; la direccion
	pop hl			;b206   ; la casilla, otra vez
	push hl			;b207   ; la casilla, a salvo
	push de			;b208   ; la direccion, a salvo
	push bc			;b209   ; las cuentas, a salvo
	ld d,c			;b20a
	call mira_borde		;b20b   ; el otro
	pop bc			;b20e   ; las cuentas
	pop de			;b20f   ; la direccion
	pop hl			;b210   ; la casilla, otra vez
	ld a,(hl)			;b211
	and a			;b212   ; vacia
	jp z,esquina_vacia		;b213
	inc a			;b216   ; es del -1?
	ld a,000h		;b217
	jp z,esquina_del_menos		;b219
esquina_del_mas:		; La esquina es del +1, o esta a punto de serlo
	ld (0e0a1h),a		;b21c   ; como esta la esquina
	call borde_desde_esquina_mas		;b21f   ; puntos por los dos bordes
	ld a,(0e0a3h)		;b222   ; puntos de este borde
	and a			;b225   ; es cero?
	ret m			;b226   ; negativo: nada
	push af			;b227
	add a,(ix+02fh)		;b228   ; bordes seguros
	ld (0e0afh),a		;b22b   ; bordes seguros
	pop af			;b22e
	add a,(ix+019h)		;b22f   ; al total
	ld (0e099h),a		;b232   ; puntos de bordes y esquinas
	ret			;b235
borde_desde_esquina_mas:
	ld a,(ix+000h)		;b236   ; se empieza con 4
	ld (0e0a3h),a		;b239   ; puntos de este borde
	ld d,b			;b23c
	push bc			;b23d   ; las cuentas, a salvo
	push de			;b23e   ; la direccion, a salvo
	ld l,e			;b23f
	push hl			;b240   ; la casilla, a salvo
	call borde_mas		;b241
	pop hl			;b244   ; la casilla, otra vez
	pop de			;b245   ; la direccion
	pop bc			;b246   ; las cuentas
	ld d,c			;b247
	ld c,b			;b248
	ld b,d			;b249
borde_mas:		; Recorre un borde desde la esquina, sumando las fichas propias que quedan sujetas
	ld (0e0a6h),bc		;b24a   ; hacia donde van los dos bordes
	ld bc,00600h		;b24e   ; seis casillas entre esquina y esquina
	inc h			;b251
	ld a,(hl)			;b252   ; la esquina ya cuenta como segura?
	cp 0ffh		;b253
	jr nz,borde_mas_2		;b255
borde_mas_seguras:
	ld a,l			;b257
	add a,d			;b258
	ld l,a			;b259   ; un paso mas en esa direccion
	ld a,(hl)			;b25a
	or 0f0h		;b25b
	cp 0ffh		;b25d
	jr nz,borde_mas_seguras_2		;b25f
	djnz borde_mas_seguras		;b261   ; otra
	dec h			;b263
	ret			;b264
borde_mas_seguras_2:
	dec h			;b265
	inc b			;b266
	jr borde_mas_tras		;b267
borde_mas_2:
	dec h			;b269
	ld a,e			;b26a
	add a,d			;b26b
	ld l,a			;b26c   ; la de al lado, en esa direccion
	ld a,(hl)			;b26d
	inc a			;b26e   ; es del -1?
	jr z,borde_mas_del_otro		;b26f   ; al lado hay una del otro
	dec a			;b271
	jp z,borde_mas_pegado		;b272   ; al lado, un hueco
	ld (ix+021h),000h		;b275   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	inc c			;b279   ; una mas en la cuenta
borde_mas_propias:
	ld a,l			;b27a
	add a,d			;b27b
	ld l,a			;b27c   ; un paso mas en esa direccion
	ld a,(hl)			;b27d
	dec a			;b27e   ; es del +1?
	jr nz,borde_mas_fin_propias		;b27f
	inc c			;b281   ; una mas, pegada a la esquina
	djnz borde_mas_propias		;b282   ; otra
	ret			;b284
borde_mas_fin_propias:
	ld a,(0e0a3h)		;b285   ; puntos de este borde
	add a,c			;b288   ; dos puntos cada una
	add a,c			;b289
	ld (0e0a3h),a		;b28a   ; puntos de este borde
	ld c,000h		;b28d
borde_mas_tras:
	ld a,(hl)			;b28f
	and a			;b290   ; vacia?
	jr nz,borde_mas_del_otro_3		;b291
	dec b			;b293   ; quedan casillas del borde?
	ret z			;b294
	jp borde_mas_vacio_3		;b295
borde_mas_del_otro:
	inc c			;b298   ; una mas en la cuenta
borde_mas_del_otro_2:
	ld a,l			;b299
	add a,d			;b29a
	ld l,a			;b29b   ; un paso mas en esa direccion
borde_mas_del_otro_3:
	ld a,(hl)			;b29c
	inc a			;b29d   ; es del -1?
	jr nz,borde_mas_hueco		;b29e
	inc c			;b2a0   ; una mas en la cuenta
	djnz borde_mas_del_otro_2		;b2a1   ; otra
	ret			;b2a3
borde_mas_hueco:
	dec a			;b2a4
	jr nz,borde_mas_propia_lejos		;b2a5
	dec b			;b2a7   ; quedan casillas del borde?
	jp nz,borde_mas_vacio_3		;b2a8
	call quien_puede		;b2ab   ; puede jugar alguien en ese hueco?
	jp nz,borde_mas_suma		;b2ae
	ld a,(0e0a3h)		;b2b1   ; puntos de este borde
	add a,c			;b2b4   ; no: tambien valen dos
	add a,c			;b2b5
	add a,(ix+000h)		;b2b6   ; peso 4: puntos de salida de un borde
	ld (0e0a3h),a		;b2b9   ; puntos de este borde
	ret			;b2bc
borde_mas_propia_lejos:
	bit 1,(ix+021h)		;b2bd   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	ld a,(0e0a3h)		;b2c1   ; puntos de este borde
	jr nz,borde_mas_propia_lejos_2		;b2c4
	sub c			;b2c6
	ld (0e0a3h),a		;b2c7   ; puntos de este borde
	ld c,001h		;b2ca
	jr borde_mas_propia_lejos_4		;b2cc
borde_mas_propia_lejos_2:
	add a,c			;b2ce
	add a,c			;b2cf
	ld (0e0a3h),a		;b2d0   ; puntos de este borde
	ld c,001h		;b2d3
	jr borde_mas_propia_lejos_4		;b2d5
borde_mas_propia_lejos_3:
	ld a,l			;b2d7
	add a,d			;b2d8
	ld l,a			;b2d9   ; un paso mas en esa direccion
	ld a,(hl)			;b2da
	dec a			;b2db   ; es del +1?
	jr nz,borde_mas_propia_lejos_5		;b2dc
	inc c			;b2de   ; una mas en la cuenta
borde_mas_propia_lejos_4:
	djnz borde_mas_propia_lejos_3		;b2df   ; otra
	ret			;b2e1
borde_mas_propia_lejos_5:
	bit 0,(ix+021h)		;b2e2   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	jr nz,borde_mas_propia_lejos_6		;b2e6
	bit 1,(ix+021h)		;b2e8   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	jr nz,borde_mas_propia_lejos_7		;b2ec
	dec b			;b2ee   ; quedan casillas del borde?
	ret z			;b2ef
	ld c,000h		;b2f0
	jp borde_mas_vacio_3		;b2f2
borde_mas_propia_lejos_6:
	ld a,(0e0a3h)		;b2f5   ; puntos de este borde
	add a,c			;b2f8
	add a,c			;b2f9
	ld (0e0a3h),a		;b2fa   ; puntos de este borde
	ld a,b			;b2fd
	and a			;b2fe   ; es cero?
	ret z			;b2ff   ; nada mas que mirar
	ld c,000h		;b300
	jp borde_mas_vacio_3		;b302
borde_mas_propia_lejos_7:
	dec b			;b305   ; quedan casillas del borde?
	ret z			;b306
	jp borde_mas_vacio_3		;b307
borde_mas_pegado:		; La casilla de al lado de la esquina esta vacia
	ld a,l			;b30a
	add a,d			;b30b
	ld l,a			;b30c   ; un paso mas en esa direccion
	ld a,(hl)			;b30d
	and a			;b30e   ; vacia?
	jr z,borde_mas_vacio		;b30f
	dec b			;b311
	ld c,001h		;b312
	inc a			;b314
	jr z,borde_mas_vacio_4		;b315
	jr borde_mas_pegado_3		;b317
borde_mas_pegado_2:
	ld a,l			;b319
	add a,d			;b31a
	ld l,a			;b31b   ; un paso mas en esa direccion
borde_mas_pegado_3:
	ld a,(hl)			;b31c
	dec a			;b31d   ; es del +1?
	jr nz,borde_mas_vacio_3		;b31e
	inc c			;b320   ; una mas en la cuenta
	djnz borde_mas_pegado_2		;b321   ; cinco propias seguidas y un hueco
	bit 1,(ix+021h)		;b323   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	jr z,borde_mas_pegado_5		;b327
	ld a,l			;b329
	add a,d			;b32a
	ld l,a			;b32b   ; un paso mas en esa direccion
	ld a,(hl)			;b32c
	and a			;b32d   ; vacia?
	ret nz			;b32e   ; nada mas que mirar
	call quien_puede		;b32f   ; puede jugar alguien ahi?
	ret nz			;b332
	bit 0,(ix+021h)		;b333   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	jr nz,borde_mas_pegado_4		;b337
	ld bc,(0e0a6h)		;b339   ; hacia donde van los dos bordes
	ld a,e			;b33d
	add a,b			;b33e
	ld l,a			;b33f
	call quien_puede		;b340   ; puede jugar alguien ahi?
	bit 1,a		;b343
	jr z,borde_mas_pegado_4		;b345
	ld b,0ffh		;b347
	call salta_linea		;b349
	ret nz			;b34c
borde_mas_pegado_4:
	ld a,(0e0a3h)		;b34d   ; puntos de este borde
	sub (ix+001h)		;b350   ; diez puntos menos
	ld (0e0a3h),a		;b353   ; puntos de este borde
	ret			;b356
borde_mas_pegado_5:
	ld a,e			;b357
	add a,d			;b358
	ld l,a			;b359   ; la de al lado, en esa direccion
	call quien_puede		;b35a   ; puede jugar alguien ahi?
	bit 1,a		;b35d
	ret z			;b35f
	bit 3,a		;b360
	jr z,borde_mas_pegado_6		;b362
	bit 7,(ix+018h)		;b364   ; a quien le toca: 01 o FF
	ret nz			;b368
borde_mas_pegado_6:
	ld a,(0e0a3h)		;b369   ; puntos de este borde
	add a,007h		;b36c   ; siete puntos
	ld (0e0a3h),a		;b36e   ; puntos de este borde
	ret			;b371
borde_mas_vacio:
	ld bc,00402h		;b372
borde_mas_vacio_2:
	ld a,l			;b375
	add a,d			;b376
	ld l,a			;b377   ; un paso mas en esa direccion
borde_mas_vacio_3:
	ld a,(hl)			;b378
	and a			;b379   ; vacia?
	jr nz,borde_mas_vacio_4		;b37a
	inc c			;b37c   ; cuantos huecos seguidos
	djnz borde_mas_vacio_2		;b37d   ; otra
	jr borde_mas_suma		;b37f
borde_mas_vacio_4:
	ld a,(0e0a3h)		;b381   ; puntos de este borde
	add a,c			;b384   ; un punto por hueco
	ld (0e0a3h),a		;b385   ; puntos de este borde
	ld c,001h		;b388
borde_mas_vacio_5:
	ld a,l			;b38a
	add a,d			;b38b
	ld l,a			;b38c   ; un paso mas en esa direccion
	ld a,(hl)			;b38d
	and a			;b38e   ; vacia?
	jr z,borde_mas_vacio_6		;b38f
	inc c			;b391   ; una mas en la cuenta
	djnz borde_mas_vacio_5		;b392   ; otra
	ret			;b394
borde_mas_vacio_6:
	dec b			;b395   ; quedan casillas del borde?
	jr nz,borde_mas_vacio_3		;b396
borde_mas_suma:
	ld a,(0e0a3h)		;b398   ; puntos de este borde
	add a,c			;b39b
	ld (0e0a3h),a		;b39c   ; puntos de este borde
	ret			;b39f
salta_linea:		; Salta las fichas B seguidas; Z si despues hay una del otro
	ld a,l			;b3a0
	add a,c			;b3a1
	ld l,a			;b3a2
	ld a,(hl)			;b3a3
	cp b			;b3a4
	ret nz			;b3a5
salta_linea_2:
	ld a,l			;b3a6
	add a,c			;b3a7
	ld l,a			;b3a8
	ld a,(hl)			;b3a9
	cp b			;b3aa
	jr z,salta_linea_2		;b3ab
	add a,b			;b3ad
	ret			;b3ae
esquina_del_menos:		; La esquina es del -1, o esta a punto de serlo
	ld (0e0a1h),a		;b3af   ; como esta la esquina
	call borde_desde_esquina_menos		;b3b2
	ld a,(0e0a3h)		;b3b5   ; puntos de este borde
	and a			;b3b8   ; positivo: nada
	ret p			;b3b9
	push af			;b3ba
	add a,(ix+019h)		;b3bb   ; al total
	ld (0e099h),a		;b3be   ; puntos de bordes y esquinas
	pop af			;b3c1
	neg		;b3c2
	add a,(ix+02fh)		;b3c4   ; y al de bordes seguros, sin signo
	ld (0e0afh),a		;b3c7   ; bordes seguros
	ret			;b3ca
borde_desde_esquina_menos:
	xor a			;b3cb   ; se empieza de cero
	sub (ix+000h)		;b3cc   ; se empieza con -4
	ld (0e0a3h),a		;b3cf   ; puntos de este borde
	ld d,b			;b3d2
	push bc			;b3d3   ; las cuentas, a salvo
	push de			;b3d4   ; la direccion, a salvo
	ld l,e			;b3d5
	push hl			;b3d6   ; la casilla, a salvo
	call borde_menos		;b3d7
	pop hl			;b3da   ; la casilla, otra vez
	pop de			;b3db   ; la direccion
	pop bc			;b3dc   ; las cuentas
	ld d,c			;b3dd
borde_menos:		; Como 0xB24A, para el -1
	ld (0e0a6h),bc		;b3de   ; hacia donde van los dos bordes
	ld bc,00600h		;b3e2   ; seis casillas
	inc h			;b3e5
	ld a,(hl)			;b3e6
	cp 0ffh		;b3e7
	jr nz,borde_menos_2		;b3e9
borde_menos_seguras:
	ld a,l			;b3eb
	add a,d			;b3ec
	ld l,a			;b3ed   ; un paso mas en esa direccion
	ld a,(hl)			;b3ee
	or 0f0h		;b3ef
	cp 0ffh		;b3f1
	jr nz,borde_menos_seguras_2		;b3f3
	djnz borde_menos_seguras		;b3f5   ; otra
	dec h			;b3f7
	ret			;b3f8
borde_menos_seguras_2:
	dec h			;b3f9
	inc b			;b3fa
	jr borde_menos_tras		;b3fb
borde_menos_2:
	dec h			;b3fd
	ld a,e			;b3fe
	add a,d			;b3ff
	ld l,a			;b400   ; la de al lado, en esa direccion
	ld a,(hl)			;b401
	dec a			;b402   ; es del +1?
	jr z,borde_menos_del_otro		;b403
	inc a			;b405
	jp z,borde_menos_pegado		;b406
	ld (ix+021h),000h		;b409   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	inc c			;b40d   ; una mas en la cuenta
borde_menos_propias:
	ld a,l			;b40e
	add a,d			;b40f
	ld l,a			;b410   ; un paso mas en esa direccion
	ld a,(hl)			;b411
	inc a			;b412   ; es del -1?
	jr nz,borde_menos_fin_propias		;b413
	inc c			;b415   ; una mas en la cuenta
	djnz borde_menos_propias		;b416   ; otra
	ret			;b418
borde_menos_fin_propias:
	ld a,(0e0a3h)		;b419   ; puntos de este borde
	sub c			;b41c
	sub c			;b41d
	ld (0e0a3h),a		;b41e   ; puntos de este borde
	ld c,000h		;b421
borde_menos_tras:
	ld a,(hl)			;b423
	and a			;b424   ; vacia?
	jr nz,borde_menos_del_otro_3		;b425
	ld c,001h		;b427
	dec b			;b429   ; quedan casillas del borde?
	ret z			;b42a
	jp borde_menos_vacio_3		;b42b
borde_menos_del_otro:
	inc c			;b42e   ; una mas en la cuenta
borde_menos_del_otro_2:
	ld a,l			;b42f
	add a,d			;b430
	ld l,a			;b431   ; un paso mas en esa direccion
borde_menos_del_otro_3:
	ld a,(hl)			;b432
	dec a			;b433   ; es del +1?
	jr nz,borde_menos_hueco		;b434
	inc c			;b436   ; una mas en la cuenta
	djnz borde_menos_del_otro_2		;b437   ; otra
	ret			;b439
borde_menos_hueco:
	inc a			;b43a
	jr nz,borde_menos_propia_lejos		;b43b
	dec b			;b43d   ; quedan casillas del borde?
	jp nz,borde_menos_vacio_3		;b43e
	call quien_puede		;b441   ; puede jugar alguien ahi?
	jp nz,borde_menos_suma		;b444
	ld a,(0e0a3h)		;b447   ; puntos de este borde
	sub c			;b44a
	sub c			;b44b
	sub (ix+000h)		;b44c   ; peso 4: puntos de salida de un borde
	ld (0e0a3h),a		;b44f   ; puntos de este borde
	ret			;b452
borde_menos_propia_lejos:
	bit 1,(ix+021h)		;b453   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	ld a,(0e0a3h)		;b457   ; puntos de este borde
	jr nz,borde_menos_propia_lejos_2		;b45a
	add a,c			;b45c
	ld (0e0a3h),a		;b45d   ; puntos de este borde
	ld c,001h		;b460
	jr borde_menos_propia_lejos_4		;b462
borde_menos_propia_lejos_2:
	sub c			;b464
	sub c			;b465
	ld (0e0a3h),a		;b466   ; puntos de este borde
	ld c,001h		;b469
	jr borde_menos_propia_lejos_4		;b46b
borde_menos_propia_lejos_3:
	ld a,l			;b46d
	add a,d			;b46e
	ld l,a			;b46f   ; un paso mas en esa direccion
	ld a,(hl)			;b470
	inc a			;b471   ; es del -1?
	jr nz,borde_menos_propia_lejos_5		;b472
	inc c			;b474   ; una mas en la cuenta
borde_menos_propia_lejos_4:
	djnz borde_menos_propia_lejos_3		;b475   ; otra
	ret			;b477
borde_menos_propia_lejos_5:
	bit 0,(ix+021h)		;b478   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	jr nz,borde_menos_propia_lejos_6		;b47c
	bit 1,(ix+021h)		;b47e   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	jp nz,borde_menos_propia_lejos_7		;b482
	dec b			;b485   ; quedan casillas del borde?
	ret z			;b486
	ld c,000h		;b487
	jp borde_menos_vacio_3		;b489
borde_menos_propia_lejos_6:
	ld a,(0e0a3h)		;b48c   ; puntos de este borde
	sub c			;b48f
	sub c			;b490
	ld (0e0a3h),a		;b491   ; puntos de este borde
	ld a,b			;b494
	and a			;b495   ; es cero?
	ret z			;b496   ; nada mas que mirar
	ld c,000h		;b497
	jp borde_menos_vacio_3		;b499
borde_menos_propia_lejos_7:
	dec b			;b49c   ; quedan casillas del borde?
	ret z			;b49d
	jp borde_menos_vacio_3		;b49e
borde_menos_pegado:
	ld a,l			;b4a1
	add a,d			;b4a2
	ld l,a			;b4a3   ; un paso mas en esa direccion
	ld a,(hl)			;b4a4
	and a			;b4a5   ; vacia?
	jr z,borde_menos_vacio		;b4a6
	dec b			;b4a8
	ld c,001h		;b4a9
	dec a			;b4ab
	jr z,borde_menos_vacio_4		;b4ac
	jr borde_menos_pegado_3		;b4ae
borde_menos_pegado_2:
	ld a,l			;b4b0
	add a,d			;b4b1
	ld l,a			;b4b2   ; un paso mas en esa direccion
borde_menos_pegado_3:
	ld a,(hl)			;b4b3
	inc a			;b4b4   ; es del -1?
	jr nz,borde_menos_vacio_3		;b4b5
	inc c			;b4b7   ; una mas en la cuenta
	djnz borde_menos_pegado_2		;b4b8   ; otra
	bit 1,(ix+021h)		;b4ba   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	jr z,borde_menos_pegado_5		;b4be
	ld a,l			;b4c0
	add a,d			;b4c1
	ld l,a			;b4c2   ; un paso mas en esa direccion
	ld a,(hl)			;b4c3
	and a			;b4c4   ; vacia?
	ret nz			;b4c5   ; nada mas que mirar
	call quien_puede		;b4c6   ; puede jugar alguien ahi?
	ret nz			;b4c9
	bit 0,(ix+021h)		;b4ca   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	jr nz,borde_menos_pegado_4		;b4ce
	ld bc,(0e0a6h)		;b4d0   ; hacia donde van los dos bordes
	ld a,e			;b4d4
	add a,b			;b4d5
	ld l,a			;b4d6
	call quien_puede		;b4d7   ; puede jugar alguien ahi?
	bit 3,a		;b4da
	jr z,borde_menos_pegado_4		;b4dc
	ld b,001h		;b4de
	call salta_linea		;b4e0
	ret nz			;b4e3
borde_menos_pegado_4:
	ld a,(0e0a3h)		;b4e4   ; puntos de este borde
	add a,(ix+001h)		;b4e7   ; diez puntos menos para el -1
	ld (0e0a3h),a		;b4ea   ; puntos de este borde
	ret			;b4ed
borde_menos_pegado_5:
	ld a,e			;b4ee
	add a,d			;b4ef
	ld l,a			;b4f0   ; la de al lado, en esa direccion
	call quien_puede		;b4f1   ; puede jugar alguien ahi?
	bit 3,a		;b4f4
	ret z			;b4f6
	bit 1,a		;b4f7
	jr z,borde_menos_pegado_6		;b4f9
	bit 7,(ix+018h)		;b4fb   ; a quien le toca: 01 o FF
	ret z			;b4ff
borde_menos_pegado_6:
	ld a,(0e0a3h)		;b500   ; puntos de este borde
	sub 007h		;b503   ; siete puntos
	ld (0e0a3h),a		;b505   ; puntos de este borde
	ret			;b508
borde_menos_vacio:
	ld bc,00402h		;b509
borde_menos_vacio_2:
	ld a,l			;b50c
	add a,d			;b50d
	ld l,a			;b50e   ; un paso mas en esa direccion
borde_menos_vacio_3:
	ld a,(hl)			;b50f
	and a			;b510   ; vacia?
	jr nz,borde_menos_vacio_4		;b511
	inc c			;b513   ; una mas en la cuenta
	djnz borde_menos_vacio_2		;b514   ; otra
	jr borde_menos_suma		;b516
borde_menos_vacio_4:
	ld a,(0e0a3h)		;b518   ; puntos de este borde
	sub c			;b51b
	ld (0e0a3h),a		;b51c   ; puntos de este borde
	ld c,001h		;b51f
borde_menos_vacio_5:
	ld a,l			;b521
	add a,d			;b522
	ld l,a			;b523   ; un paso mas en esa direccion
	ld a,(hl)			;b524
	and a			;b525   ; vacia?
	jr z,borde_menos_vacio_6		;b526
	inc c			;b528   ; una mas en la cuenta
	djnz borde_menos_vacio_5		;b529   ; otra
	ret			;b52b
borde_menos_vacio_6:
	dec b			;b52c   ; quedan casillas del borde?
	jr nz,borde_menos_vacio_3		;b52d
borde_menos_suma:
	ld a,(0e0a3h)		;b52f   ; puntos de este borde
	sub c			;b532
	ld (0e0a3h),a		;b533   ; puntos de este borde
	ret			;b536
esquina_vacia:		; Nadie en la esquina: la puede coger alguien?
	push hl			;b537   ; la casilla, a salvo
	pop iy		;b538
	push de			;b53a   ; la direccion, a salvo
	ld de,00300h		;b53b   ; las marcas de esa casilla
	add iy,de		;b53e
	pop de			;b540   ; la direccion
	bit 1,(ix+018h)		;b541   ; le toca al +1?
	jr z,esquina_vacia_menos		;b545
	bit 3,(iy+000h)		;b547   ; 08: la puede coger el -1
	ld a,003h		;b54b
	jp nz,esquina_del_menos		;b54d   ; como si ya fuera suya
	call alcanza_mas		;b550   ; y el +1, la podra coger?
	ld a,002h		;b553
	jp z,esquina_del_mas		;b555
	jr esquina_de_nadie		;b558
esquina_vacia_menos:
	bit 1,(iy+000h)		;b55a   ; 02: la puede coger el +1
	ld a,003h		;b55e
	jp nz,esquina_del_mas		;b560
	call alcanza_menos		;b563   ; y el -1?
	ld a,002h		;b566
	jp z,esquina_del_menos		;b568
esquina_de_nadie:
	ld a,b			;b56b   ; la casilla en diagonal a la esquina
	add a,c			;b56c
	ld d,a			;b56d
	add a,e			;b56e
	push hl			;b56f   ; la casilla, a salvo
	push de			;b570   ; la direccion, a salvo
	push bc			;b571   ; las cuentas, a salvo
	ld (ix+030h),001h		;b572   ; 1 = casilla en diagonal
	call casilla_diagonal		;b576   ; quien este ahi, la regala
	pop bc			;b579   ; las cuentas
	pop de			;b57a   ; la direccion
	pop hl			;b57b   ; la casilla, otra vez
	ld (ix+030h),000h		;b57c   ; 1 = casilla en diagonal
	ld d,b			;b580
	call casilla_pegada		;b581   ; un borde
	ld d,c			;b584
	ld c,b			;b585
	jp casilla_pegada		;b586   ; y el otro
casilla_diagonal:
	ld l,a			;b589
	ld a,(hl)			;b58a
	and a			;b58b   ; vacia
	jr z,casilla_pegada_vacia		;b58c
	ld (ix+021h),002h		;b58e   ; como esta la esquina: 0 y 3 cogida, 2 a tiro
	inc a			;b592
	jr z,casilla_diagonal_menos		;b593   ; es del -1?
	call borde_desde_esquina_menos		;b595   ; es del +1: lo que ganaria el -1 con la esquina
	ld a,(0e0a3h)		;b598   ; puntos de este borde
	and a			;b59b   ; es cero?
	ret p			;b59c
	neg		;b59d
	ld h,a			;b59f
	ld l,(ix+00bh)		;b5a0   ; 0xE08B: 96, de 256
	call multiplica		;b5a3   ; el producto; H es la parte entera
	ld a,(0e099h)		;b5a6   ; puntos de bordes y esquinas
	sub h			;b5a9   ; en contra del +1
	ld (0e099h),a		;b5aa   ; puntos de bordes y esquinas
	ld a,(0e0afh)		;b5ad   ; bordes seguros
	add a,h			;b5b0
	ld (0e0afh),a		;b5b1   ; bordes seguros
	ret			;b5b4
casilla_diagonal_menos:
	call borde_desde_esquina_mas		;b5b5
	ld a,(0e0a3h)		;b5b8   ; puntos de este borde
	and a			;b5bb   ; es cero?
	ret m			;b5bc
	ld h,a			;b5bd
	ld l,(ix+00bh)		;b5be   ; peso 150 de 256
	call multiplica		;b5c1   ; H x L
	ld a,(0e099h)		;b5c4   ; puntos de bordes y esquinas
	add a,h			;b5c7   ; a favor del +1
	ld (0e099h),a		;b5c8   ; puntos de bordes y esquinas
	ld a,(0e0afh)		;b5cb   ; bordes seguros
	add a,h			;b5ce
	ld (0e0afh),a		;b5cf   ; bordes seguros
	ret			;b5d2
casilla_pegada_vacia:		; Una casilla junto a la esquina, vacia: jugar ahi vale la mitad
	push hl			;b5d3   ; la casilla, a salvo
	call quien_puede		;b5d4   ; puede jugar alguien ahi?
	push hl			;b5d7   ; la casilla, a salvo
	ld h,0e4h		;b5d8   ; su valor en 0xE480 y 0xE400
	set 7,l		;b5da   ; la otra mitad del mapa
	push hl			;b5dc   ; la casilla, a salvo
	pop iy		;b5dd
	pop hl			;b5df   ; la casilla, otra vez
	bit 1,a		;b5e0   ; puede jugar el +1?
	jr z,casilla_pegada_vacia_4		;b5e2
	bit 0,(ix+030h)		;b5e4   ; 1 = casilla en diagonal
	jr nz,casilla_pegada_vacia_3		;b5e8
casilla_pegada_vacia_2:
	ld a,l			;b5ea
	add a,d			;b5eb
	ld l,a			;b5ec   ; un paso mas en esa direccion
	ld a,(hl)			;b5ed
	dec a			;b5ee   ; es del +1?
	jr z,casilla_pegada_vacia_2		;b5ef
	add a,002h		;b5f1   ; y si no, del -1?
	jr nz,casilla_pegada_vacia_4		;b5f3
casilla_pegada_vacia_3:
	push bc			;b5f5   ; las cuentas, a salvo
	ld a,(iy-080h)		;b5f6
	ld b,a			;b5f9
	srl b		;b5fa   ; la mitad
	sub b			;b5fc
	ld (iy-080h),a		;b5fd
	ld a,(0e09dh)		;b600   ; suma de las jugadas del +1
	sub b			;b603   ; fuera de la suma del +1
	ld (0e09dh),a		;b604   ; suma de las jugadas del +1
	pop bc			;b607   ; las cuentas
casilla_pegada_vacia_4:
	pop hl			;b608   ; la casilla, otra vez
	call quien_puede		;b609   ; puede jugar alguien ahi?
	bit 3,a		;b60c   ; y el -1?
	ret z			;b60e
	bit 0,(ix+030h)		;b60f   ; 1 = casilla en diagonal
	jr nz,casilla_pegada_vacia_6		;b613
casilla_pegada_vacia_5:
	ld a,l			;b615
	add a,d			;b616
	ld l,a			;b617   ; un paso mas en esa direccion
	ld a,(hl)			;b618
	inc a			;b619   ; es del -1?
	jr z,casilla_pegada_vacia_5		;b61a
	cp 002h		;b61c
	ret nz			;b61e
casilla_pegada_vacia_6:
	push bc			;b61f   ; las cuentas, a salvo
	ld a,(iy+000h)		;b620
	ld b,a			;b623
	srl b		;b624   ; la mitad
	sub b			;b626
	ld (iy+000h),a		;b627
	ld a,(0e09fh)		;b62a   ; suma de las jugadas del -1
	sub b			;b62d   ; fuera de la suma del -1
	ld (0e09fh),a		;b62e   ; suma de las jugadas del -1
	pop bc			;b631   ; las cuentas
	ret			;b632
casilla_pegada:		; La casilla del borde junto a una esquina vacia
	ld a,e			;b633
	add a,d			;b634
	ld l,a			;b635   ; la de al lado, en esa direccion
	ld a,(hl)			;b636
	and a			;b637   ; vacia
	jp z,casilla_pegada_vacia		;b638
	push bc			;b63b   ; las cuentas, a salvo
	ld b,005h		;b63c   ; cinco hasta la otra esquina
	ld c,a			;b63e
casilla_pegada_2:
	ld a,l			;b63f
	add a,d			;b640
	ld l,a			;b641   ; un paso mas en esa direccion
	ld a,(hl)			;b642   ; siguen siendo del mismo?
	cp c			;b643   ; del mismo color?
	jr nz,casilla_pegada_3		;b644
	djnz casilla_pegada_2		;b646   ; otra
	ld a,l			;b648
	add a,d			;b649
	ld l,a			;b64a   ; un paso mas en esa direccion
	ld a,(hl)			;b64b   ; la otra esquina, tambien vacia?
	and a			;b64c   ; vacia?
	jr z,casilla_pegada_seis		;b64d
	pop bc			;b64f   ; las cuentas
	ret			;b650
casilla_pegada_seis:
	inc c			;b651   ; seis seguidas: un punto
	pop bc			;b652   ; las cuentas
	jr z,casilla_pegada_seis_menos		;b653
	inc (ix+019h)		;b655   ; puntos de bordes y esquinas
	ret			;b658
casilla_pegada_seis_menos:
	dec (ix+019h)		;b659   ; puntos de bordes y esquinas
	ret			;b65c
casilla_pegada_3:
	ld a,l			;b65d
	add a,d			;b65e
	ld l,a			;b65f   ; un paso mas en esa direccion
	ld a,(hl)			;b660
	cp c			;b661   ; del mismo color?
	jr z,casilla_pegada_con_hueco		;b662
	ld a,l			;b664
	sub d			;b665
	ld l,a			;b666   ; un paso atras
	push bc			;b667   ; las cuentas, a salvo
	ld a,005h		;b668
	sub c			;b66a
	sub c			;b66b
	sub c			;b66c
	ld b,a			;b66d
	call quien_puede		;b66e   ; puede jugar alguien ahi?
	cp b			;b671
	pop bc			;b672   ; las cuentas
	jr z,casilla_pegada_4		;b673
	and a			;b675   ; es cero?
	jr z,casilla_pegada_4		;b676
	cp 00ah		;b678
	jr nz,casilla_pegada_cinco		;b67a
	dec b			;b67c
	jr nz,casilla_pegada_cinco		;b67d
casilla_pegada_4:
	ld a,l			;b67f
	ex (sp),hl			;b680
	add a,l			;b681
	ex (sp),hl			;b682
	ld l,a			;b683
	ld a,(hl)			;b684
	cp c			;b685   ; del mismo color?
	jr z,casilla_pegada_media		;b686
	ld a,l			;b688
	sub d			;b689
	ld l,a			;b68a   ; un paso atras
	ld a,(hl)			;b68b
	cp c			;b68c   ; del mismo color?
	jr z,casilla_pegada_media		;b68d
	dec b			;b68f
	jr z,casilla_pegada_nada		;b690
	ld a,l			;b692
	add a,d			;b693
	add a,d			;b694
	ld l,a			;b695
	ld a,(hl)			;b696
	cp c			;b697   ; del mismo color?
	jr z,casilla_pegada_media		;b698
casilla_pegada_nada:
	pop bc			;b69a   ; las cuentas
	ret			;b69b
casilla_pegada_media:
	ld d,(ix+002h)		;b69c   ; dos puntos
	srl d		;b69f
	jr casilla_pegada_resta		;b6a1
casilla_pegada_cinco:
	ld d,(ix+002h)		;b6a3   ; cinco
	jr casilla_pegada_resta		;b6a6
casilla_pegada_diez:
	ld d,(ix+001h)		;b6a8   ; diez
casilla_pegada_resta:
	inc c			;b6ab   ; una mas
	pop bc			;b6ac   ; las cuentas
	ld a,(0e099h)		;b6ad   ; puntos de bordes y esquinas
	jr z,casilla_pegada_suma		;b6b0
	sub d			;b6b2   ; en contra del +1
	ld (0e099h),a		;b6b3   ; puntos de bordes y esquinas
	ret			;b6b6
casilla_pegada_suma:
	add a,d			;b6b7   ; en contra del -1
	ld (0e099h),a		;b6b8   ; puntos de bordes y esquinas
	ret			;b6bb
casilla_pegada_con_hueco:		; Un hueco y luego otra del mismo
	ld a,l			;b6bc
	sub d			;b6bd
	ld l,a			;b6be   ; un paso atras
	push hl			;b6bf   ; la casilla, a salvo
casilla_pegada_con_hueco_2:
	ld a,l			;b6c0
	add a,d			;b6c1
	ld l,a			;b6c2   ; un paso mas en esa direccion
	ld a,(hl)			;b6c3
	cp c			;b6c4   ; del mismo color?
	jr z,casilla_pegada_con_hueco_2		;b6c5
	add a,c			;b6c7   ; del otro color?
	jr nz,casilla_pegada_con_hueco_5		;b6c8
casilla_pegada_con_hueco_3:
	ld a,l			;b6ca
	add a,d			;b6cb
	ld l,a			;b6cc   ; un paso mas en esa direccion
	ld a,(hl)			;b6cd
	add a,c			;b6ce   ; del otro color?
	jr z,casilla_pegada_con_hueco_3		;b6cf
	cp c			;b6d1
	jr nz,casilla_pegada_con_hueco_4		;b6d2
	pop hl			;b6d4   ; la casilla, otra vez
	ld d,(ix+002h)		;b6d5   ; peso 5
	jr casilla_pegada_resta		;b6d8
casilla_pegada_con_hueco_4:
	pop hl			;b6da   ; la casilla, otra vez
	bit 7,c		;b6db
	jr z,casilla_pegada_en_contra		;b6dd
	jr casilla_pegada_a_favor		;b6df
casilla_pegada_con_hueco_5:
	pop hl			;b6e1   ; la casilla, otra vez
	call quien_puede		;b6e2   ; puede jugar alguien en el hueco?
	jr z,casilla_pegada_diez		;b6e5   ; nadie
	bit 7,c		;b6e7
	jr z,casilla_pegada_al_mas		;b6e9
	bit 3,a		;b6eb
	jr z,casilla_pegada_a_favor		;b6ed
	bit 1,a		;b6ef
	jr z,casilla_pegada_a_favor_2		;b6f1
	bit 7,(ix+018h)		;b6f3   ; a quien le toca: 01 o FF
	jr nz,casilla_pegada_a_favor_2		;b6f7
casilla_pegada_a_favor:
	ld a,006h		;b6f9   ; dos puntos por casilla, y cuatro
	sub b			;b6fb
	add a,a			;b6fc
	add a,(ix+019h)		;b6fd   ; puntos de bordes y esquinas
	add a,(ix+000h)		;b700   ; peso 4: puntos de salida de un borde
	ld (0e099h),a		;b703   ; puntos de bordes y esquinas
	pop bc			;b706   ; las cuentas
	ret			;b707
casilla_pegada_a_favor_2:
	ld a,b			;b708
	pop bc			;b709   ; las cuentas
	and a			;b70a   ; es cero?
	ret z			;b70b   ; nada mas que mirar
	dec a			;b70c
	jr z,casilla_pegada_a_favor_3		;b70d
	ld a,(0e099h)		;b70f   ; puntos de bordes y esquinas
	add a,(ix+002h)		;b712   ; peso 5
	ld (0e099h),a		;b715   ; puntos de bordes y esquinas
	ret			;b718
casilla_pegada_a_favor_3:
	inc (ix+019h)		;b719   ; puntos de bordes y esquinas
	ret			;b71c
casilla_pegada_al_mas:
	bit 1,a		;b71d
	jr z,casilla_pegada_en_contra		;b71f
	bit 3,a		;b721
	jr z,casilla_pegada_en_contra_2		;b723
	bit 7,(ix+018h)		;b725   ; a quien le toca: 01 o FF
	jr z,casilla_pegada_en_contra_2		;b729
casilla_pegada_en_contra:
	ld a,006h		;b72b
	sub b			;b72d
	add a,a			;b72e
	neg		;b72f
	add a,(ix+019h)		;b731   ; puntos de bordes y esquinas
	sub (ix+000h)		;b734   ; peso 4: puntos de salida de un borde
	ld (0e099h),a		;b737   ; puntos de bordes y esquinas
	pop bc			;b73a   ; las cuentas
	ret			;b73b
casilla_pegada_en_contra_2:
	ld a,b			;b73c
	pop bc			;b73d   ; las cuentas
	and a			;b73e   ; es cero?
	ret z			;b73f   ; nada mas que mirar
	dec a			;b740
	jr z,casilla_pegada_en_contra_3		;b741
	ld a,(0e099h)		;b743   ; puntos de bordes y esquinas
	sub (ix+002h)		;b746   ; peso 5
	ld (0e099h),a		;b749   ; puntos de bordes y esquinas
	ret			;b74c
casilla_pegada_en_contra_3:
	dec (ix+019h)		;b74d   ; puntos de bordes y esquinas
	ret			;b750
mira_borde:		; Los huecos de un borde: los que quedan entre dos del mismo color, y los que estan solos
	ld a,d			;b751
	and a			;b752   ; es cero?
	ret m			;b753   ; solo hacia delante: cada borde, una vez
	ld b,007h		;b754
	ld a,(hl)			;b756
	and a			;b757   ; vacia?
	jr z,mira_borde_vacio		;b758
	ld c,a			;b75a
mira_borde_2:
	ld a,l			;b75b
	add a,d			;b75c
	ld l,a			;b75d   ; un paso mas en esa direccion
	ld a,(hl)			;b75e
	and a			;b75f   ; vacia?
	jr z,mira_borde_hueco		;b760
	djnz mira_borde_2		;b762   ; otra
	ret			;b764
mira_borde_hueco:
	dec b			;b765
	ret z			;b766
	ld a,l			;b767
	add a,d			;b768
	ld l,a			;b769   ; un paso mas en esa direccion
	ld a,(hl)			;b76a
	and a			;b76b   ; vacia?
	jr z,mira_borde_doble		;b76c
	cp c			;b76e   ; el mismo color a los dos lados?
	jr nz,mira_borde_otro		;b76f
	ld a,c			;b771
	inc a			;b772
	jr z,mira_borde_menos		;b773
	dec (ix+019h)		;b775   ; del +1: un punto menos
	djnz mira_borde_2		;b778   ; otra
	ret			;b77a
mira_borde_menos:
	inc (ix+019h)		;b77b   ; del -1: un punto mas
	djnz mira_borde_2		;b77e   ; otra
	ret			;b780
mira_borde_otro:
	ld c,a			;b781
	djnz mira_borde_2		;b782   ; otra
	ret			;b784
mira_borde_doble:
	ld a,l			;b785
	sub d			;b786
	ld l,a			;b787   ; un paso atras
	call junto_a_ficha		;b788
	ld c,001h		;b78b
	jr mira_borde_vacio_2		;b78d
mira_borde_vacio:
	ld c,000h		;b78f
mira_borde_vacio_2:
	ld a,l			;b791
	add a,d			;b792
	ld l,a			;b793   ; un paso mas en esa direccion
	ld a,(hl)			;b794
	and a			;b795   ; vacia?
	jr nz,mira_borde_ficha		;b796
	dec c			;b798
	jr nz,mira_borde_vacio_5		;b799
	push hl			;b79b   ; tres huecos seguidos: jugar en el de en medio vale mas
	ld a,l			;b79c
	sub d			;b79d
	ld l,a			;b79e   ; un paso atras
	ld h,0e3h		;b79f   ; el mapa de marcas
	ld c,(hl)			;b7a1
	inc h			;b7a2
	bit 1,c		;b7a3   ; puede el +1?
	jr z,mira_borde_vacio_3		;b7a5
	ld a,(hl)			;b7a7
	srl a		;b7a8   ; cinco dieciseisavos mas
	srl a		;b7aa   ; a la mitad
	add a,(hl)			;b7ac   ; mas lo que ya tenia
	srl a		;b7ad   ; a la mitad
	srl a		;b7af   ; a la mitad
	ld e,a			;b7b1
	add a,(hl)			;b7b2   ; mas lo que ya tenia
	ld (hl),a			;b7b3   ; anotado en el mapa
	ld a,(0e09dh)		;b7b4   ; suma de las jugadas del +1
	add a,e			;b7b7   ; a la suma del +1
	ld (0e09dh),a		;b7b8   ; suma de las jugadas del +1
mira_borde_vacio_3:
	bit 3,c		;b7bb   ; puede el -1?
	jr z,mira_borde_vacio_4		;b7bd
	set 7,l		;b7bf   ; la otra mitad del mapa
	ld a,(hl)			;b7c1
	srl a		;b7c2   ; a la mitad
	srl a		;b7c4   ; a la mitad
	add a,(hl)			;b7c6   ; mas lo que ya tenia
	srl a		;b7c7   ; a la mitad
	srl a		;b7c9   ; a la mitad
	ld e,a			;b7cb
	add a,(hl)			;b7cc   ; mas lo que ya tenia
	ld (hl),a			;b7cd   ; anotado en el mapa
	ld a,(0e09fh)		;b7ce   ; suma de las jugadas del -1
	add a,e			;b7d1   ; a la suma del -1
	ld (0e09fh),a		;b7d2   ; suma de las jugadas del -1
mira_borde_vacio_4:
	pop hl			;b7d5   ; la casilla, otra vez
mira_borde_vacio_5:
	ld c,001h		;b7d6
	djnz mira_borde_vacio_2		;b7d8   ; otra
	ret			;b7da
mira_borde_ficha:
	ld c,a			;b7db
	ld a,b			;b7dc
	cp 007h		;b7dd
	jp z,mira_borde_2		;b7df
	ld a,c			;b7e2
	push af			;b7e3
	ld a,l			;b7e4
	sub d			;b7e5
	ld l,a			;b7e6   ; un paso atras
	push hl			;b7e7   ; la casilla, a salvo
mira_borde_ficha_2:
	ld a,l			;b7e8
	add a,d			;b7e9
	ld l,a			;b7ea   ; un paso mas en esa direccion
	ld a,(hl)			;b7eb
	and a			;b7ec   ; vacia?
	jr z,mira_borde_ficha_3		;b7ed
	ld c,a			;b7ef
	djnz mira_borde_ficha_2		;b7f0   ; otra
mira_borde_ficha_3:
	ex (sp),hl			;b7f2
	push bc			;b7f3   ; las cuentas, a salvo
	call junto_a_ficha		;b7f4
	pop bc			;b7f7   ; las cuentas
	pop hl			;b7f8   ; la casilla, otra vez
	pop af			;b7f9
	ld c,a			;b7fa
	ld a,b			;b7fb
	and a			;b7fc   ; es cero?
	ret z			;b7fd   ; nada mas que mirar
	jp mira_borde_hueco		;b7fe
junto_a_ficha:		; Un hueco junto a una ficha del borde: vale mas para el contrario y menos para el dueno
	ld h,0e3h		;b801   ; el mapa de marcas
	ld a,(hl)			;b803
	inc h			;b804
	inc c			;b805   ; una mas
	jr z,junto_a_ficha_menos		;b806   ; la ficha es del -1
	cp 002h		;b808   ; solo puede el +1?
	jr nz,junto_a_ficha_2		;b80a
	ld a,(hl)			;b80c
	srl a		;b80d   ; la mitad mas
	ld c,a			;b80f
	add a,(hl)			;b810   ; mas lo que ya tenia
	ld (hl),a			;b811   ; anotado en el mapa
	ld a,(0e09dh)		;b812   ; suma de las jugadas del +1
	add a,c			;b815
	ld (0e09dh),a		;b816   ; suma de las jugadas del +1
	ld h,0e0h		;b819   ; de vuelta al tablero
	ret			;b81b
junto_a_ficha_2:
	bit 3,a		;b81c   ; puede el -1?
	jr z,junto_a_ficha_fin		;b81e
	set 7,l		;b820   ; la otra mitad del mapa
	ld a,(hl)			;b822
	srl a		;b823   ; a la mitad
	srl a		;b825   ; a la mitad
	add a,(hl)			;b827   ; mas lo que ya tenia
	srl a		;b828   ; a la mitad
	ld c,a			;b82a
	ld a,(hl)			;b82b   ; cinco octavos menos
	sub c			;b82c
	ld (hl),a			;b82d   ; anotado en el mapa
	ld a,(0e09fh)		;b82e   ; suma de las jugadas del -1
	sub c			;b831
	ld (0e09fh),a		;b832   ; suma de las jugadas del -1
junto_a_ficha_fin:
	ld h,0e0h		;b835   ; de vuelta al tablero
	res 7,l		;b837   ; la primera mitad
	ret			;b839
junto_a_ficha_menos:
	bit 1,a		;b83a   ; puede el +1?
	jr z,junto_a_ficha_menos_2		;b83c
	ld a,(hl)			;b83e
	srl a		;b83f   ; a la mitad
	srl a		;b841   ; a la mitad
	add a,(hl)			;b843   ; mas lo que ya tenia
	srl a		;b844   ; a la mitad
	ld c,a			;b846
	ld a,(hl)			;b847   ; cinco octavos menos
	sub c			;b848
	ld (hl),a			;b849   ; anotado en el mapa
	ld a,(0e09dh)		;b84a   ; suma de las jugadas del +1
	sub c			;b84d
	ld (0e09dh),a		;b84e   ; suma de las jugadas del +1
	ld h,0e0h		;b851   ; de vuelta al tablero
	ret			;b853
junto_a_ficha_menos_2:
	cp 008h		;b854   ; solo puede el -1?
	jr nz,junto_a_ficha_menos_fin		;b856
	set 7,l		;b858   ; la otra mitad del mapa
	ld a,(hl)			;b85a
	srl a		;b85b   ; a la mitad
	ld c,a			;b85d   ; la mitad mas
	add a,(hl)			;b85e   ; mas lo que ya tenia
	ld (hl),a			;b85f   ; anotado en el mapa
	ld a,(0e09fh)		;b860   ; suma de las jugadas del -1
	add a,c			;b863
	ld (0e09fh),a		;b864   ; suma de las jugadas del -1
junto_a_ficha_menos_fin:
	ld h,0e0h		;b867   ; de vuelta al tablero
	res 7,l		;b869   ; la primera mitad
	ret			;b86b

; ----------------------------------------------------------------------
; ===== LINEAS =====
; ----------------------------------------------------------------------
alcanza_mas:		; Z si el +1 llegara a esa esquina: hay una linea de fichas del otro que la une con una suya, aunque falte una casilla
	ld d,b			;b86c   ; por un borde
	ld a,e			;b86d
	add a,d			;b86e
	ld l,a			;b86f   ; la de al lado, en esa direccion
	ld a,(hl)			;b870
	inc a			;b871   ; es del -1?
	call z,alcanza_mas_linea		;b872
	ret z			;b875
	ld d,c			;b876   ; por el otro
	ld a,e			;b877
	add a,d			;b878
	ld l,a			;b879   ; la de al lado, en esa direccion
	ld a,(hl)			;b87a
	inc a			;b87b   ; es del -1?
	call z,alcanza_mas_linea		;b87c
	ret z			;b87f
	ld a,b			;b880   ; por la diagonal
	add a,c			;b881
	ld d,a			;b882
	add a,e			;b883
	ld l,a			;b884
	ld a,(hl)			;b885
	inc a			;b886   ; es del -1?
	ret nz			;b887   ; nada mas que mirar
alcanza_mas_linea:
	ld a,l			;b888
	add a,d			;b889
	ld l,a			;b88a   ; un paso mas en esa direccion
	ld a,(hl)			;b88b   ; sigue siendo del otro?
	inc a			;b88c   ; es del -1?
	jr z,alcanza_mas_linea		;b88d
	sub 002h		;b88f   ; y si no, del +1?
	ret nz			;b891   ; hueco o borde: no
alcanza_mas_linea_2:
	ld a,l			;b892
	add a,d			;b893
	ld l,a			;b894   ; un paso mas en esa direccion
	ld a,(hl)			;b895
	dec a			;b896   ; las suyas de detras
	jr z,alcanza_mas_linea_2		;b897
	bit 0,a		;b899
	ret z			;b89b   ; un hueco despues: se puede deshacer
	ld a,l			;b89c
	add a,d			;b89d
	ld l,a			;b89e   ; un paso mas en esa direccion
	ld a,(hl)			;b89f
	dec a			;b8a0
	ret			;b8a1
alcanza_menos:		; Lo mismo para el -1
	ld d,b			;b8a2
	ld a,e			;b8a3
	add a,d			;b8a4
	ld l,a			;b8a5   ; la de al lado, en esa direccion
	ld a,(hl)			;b8a6
	dec a			;b8a7   ; es del +1?
	call z,alcanza_menos_linea		;b8a8
	ret z			;b8ab
	ld d,c			;b8ac
	ld a,e			;b8ad
	add a,d			;b8ae
	ld l,a			;b8af   ; la de al lado, en esa direccion
	ld a,(hl)			;b8b0
	dec a			;b8b1   ; es del +1?
	call z,alcanza_menos_linea		;b8b2
	ret z			;b8b5
	ld a,b			;b8b6
	add a,c			;b8b7
	ld d,a			;b8b8
	add a,e			;b8b9
	ld l,a			;b8ba
	ld a,(hl)			;b8bb
	dec a			;b8bc   ; es del +1?
	ret nz			;b8bd   ; nada mas que mirar
alcanza_menos_linea:
	ld a,l			;b8be
	add a,d			;b8bf
	ld l,a			;b8c0   ; un paso mas en esa direccion
	ld a,(hl)			;b8c1
	dec a			;b8c2   ; es del +1?
	jr z,alcanza_menos_linea		;b8c3
	add a,002h		;b8c5   ; y si no, del -1?
	ret nz			;b8c7   ; nada mas que mirar
alcanza_menos_linea_2:
	ld a,l			;b8c8
	add a,d			;b8c9
	ld l,a			;b8ca   ; un paso mas en esa direccion
	ld a,(hl)			;b8cb
	inc a			;b8cc   ; es del -1?
	jr z,alcanza_menos_linea_2		;b8cd
	bit 0,a		;b8cf
	ret z			;b8d1
	ld a,l			;b8d2
	add a,d			;b8d3
	ld l,a			;b8d4   ; un paso mas en esa direccion
	ld a,(hl)			;b8d5
	inc a			;b8d6
	ret			;b8d7
cuanto_expuesta:		; Una ficha del color D: E prima = en cuantas direcciones tiene un hueco; D prima = por cuantas le pueden dar la vuelta
	exx			;b8d8   ; el otro juego de registros
	ld de,00000h		;b8d9   ; las dos cuentas, a cero
	exx			;b8dc   ; el otro juego de registros
	ld e,l			;b8dd
	dec l			;b8de
	ld a,(hl)			;b8df   ; la de la izquierda
	ld l,e			;b8e0
	inc l			;b8e1
	and (hl)			;b8e2   ; y la de la derecha: hay algun hueco?
	jr nz,expuesta_vertical		;b8e3
	exx			;b8e5   ; el otro juego de registros
	inc e			;b8e6
	exx			;b8e7   ; el otro juego de registros
	add a,(hl)			;b8e8   ; mas lo que ya tenia
	jr nz,expuesta_derecha_2		;b8e9   ; el hueco esta a la izquierda
	ld l,e			;b8eb
expuesta_izquierda:
	dec l			;b8ec
	ld a,(hl)			;b8ed   ; sigue siendo de su color?
	cp d			;b8ee   ; del mismo color?
	jr z,expuesta_izquierda		;b8ef
	add a,d			;b8f1   ; del otro color?
	jr nz,expuesta_vertical		;b8f2   ; acaba en el borde o en un hueco
	exx			;b8f4   ; el otro juego de registros
	inc d			;b8f5   ; en una del otro: se le puede dar la vuelta
	exx			;b8f6   ; el otro juego de registros
	ld l,e			;b8f7
	inc l			;b8f8
	push hl			;b8f9   ; desde ese hueco: se apunta
	jr expuesta_vertical		;b8fa
expuesta_derecha:
	inc l			;b8fc
	ld a,(hl)			;b8fd
expuesta_derecha_2:
	cp d			;b8fe   ; del mismo color?
	jr z,expuesta_derecha		;b8ff
	add a,d			;b901   ; del otro color?
	jr nz,expuesta_vertical		;b902
	exx			;b904   ; el otro juego de registros
	inc d			;b905   ; se le puede dar la vuelta
	exx			;b906   ; el otro juego de registros
	ld l,e			;b907
	dec l			;b908
	push hl			;b909   ; la casilla, a salvo
expuesta_vertical:
	bit 3,c		;b90a   ; en las filas 1 y 8 solo cuenta la horizontal
	jr nz,expuesta_en_el_borde		;b90c
	dec c			;b90e
	jr z,expuesta_en_el_borde		;b90f
	ld c,d			;b911
	ld d,008h		;b912   ; diagonal, vertical y la otra diagonal
	ld a,e			;b914
	add a,d			;b915
	ld b,a			;b916
	ld a,e			;b917
	sub d			;b918
	ld l,a			;b919   ; la de al lado, por el otro lado
	ld a,(hl)			;b91a
	ld l,b			;b91b
	and (hl)			;b91c
	call z,expuesta_linea		;b91d   ; hay un hueco en una de las dos puntas
	inc d			;b920
	inc b			;b921
	ld a,e			;b922
	sub d			;b923
	ld l,a			;b924   ; la de al lado, por el otro lado
	ld a,(hl)			;b925
	ld l,b			;b926
	and (hl)			;b927
	call z,expuesta_linea		;b928
	inc d			;b92b
	inc b			;b92c
	ld a,e			;b92d
	sub d			;b92e
	ld l,a			;b92f   ; la de al lado, por el otro lado
	ld a,(hl)			;b930
	ld l,b			;b931
	and (hl)			;b932
	call z,expuesta_linea		;b933
expuesta_reparte:
	exx			;b936   ; el otro juego de registros
	ld a,d			;b937
	exx			;b938   ; el otro juego de registros
	and a			;b939   ; no hay por donde
	ret z			;b93a   ; nada mas que mirar
	ld de,00480h		;b93b   ; 0xE480 si es del +1: la come el -1
	dec c			;b93e
	jr z,expuesta_reparte_2		;b93f
	ld e,000h		;b941   ; 0xE400 si es del -1
expuesta_reparte_2:
	ld b,a			;b943
	ld c,00ch		;b944   ; 12 puntos por una linea, 6 por dos, 4 por tres y 3 por cuatro
	dec a			;b946
	jr z,expuesta_reparte_3		;b947
	ld c,006h		;b949
	dec a			;b94b
	jr z,expuesta_reparte_3		;b94c
	ld c,004h		;b94e
	dec a			;b950
	jr z,expuesta_reparte_3		;b951
	dec c			;b953
expuesta_reparte_3:
	pop hl			;b954   ; el hueco
	add hl,de			;b955
	ld a,(hl)			;b956
	add a,c			;b957   ; comer ahi vale eso mas
	ld (hl),a			;b958   ; anotado en el mapa
	djnz expuesta_reparte_3		;b959   ; otra
	ret			;b95b
expuesta_en_el_borde:
	ld c,d			;b95c
	jr expuesta_reparte		;b95d
expuesta_linea:		; Una direccion D: hacia el lado que no tiene hueco
	exx			;b95f   ; el otro juego de registros
	inc e			;b960
	exx			;b961   ; el otro juego de registros
	add a,(hl)			;b962   ; mas lo que ya tenia
	jr nz,expuesta_linea_delante_2		;b963
	ld l,e			;b965
expuesta_linea_atras:
	ld a,l			;b966
	sub d			;b967
	ld l,a			;b968   ; un paso atras
	ld a,(hl)			;b969
	cp c			;b96a   ; del mismo color?
	jr z,expuesta_linea_atras		;b96b
	add a,c			;b96d   ; del otro color?
	ret nz			;b96e   ; no acaba en una del otro
	ld a,e			;b96f
	add a,d			;b970
	ld l,a			;b971   ; la de al lado, en esa direccion
	pop iy		;b972   ; la vuelta, a IY, para dejar el hueco en la pila
	push hl			;b974   ; la casilla, a salvo
	exx			;b975   ; el otro juego de registros
	inc d			;b976
	exx			;b977   ; el otro juego de registros
	jp (iy)		;b978
expuesta_linea_delante:
	ld a,l			;b97a
	add a,d			;b97b
	ld l,a			;b97c   ; un paso mas en esa direccion
	ld a,(hl)			;b97d
expuesta_linea_delante_2:
	cp c			;b97e   ; del mismo color?
	jr z,expuesta_linea_delante		;b97f
	add a,c			;b981   ; del otro color?
	ret nz			;b982   ; nada mas que mirar
	ld a,e			;b983
	sub d			;b984
	ld l,a			;b985   ; la de al lado, por el otro lado
	pop iy		;b986
	push hl			;b988   ; la casilla, a salvo
	exx			;b989   ; el otro juego de registros
	inc d			;b98a
	exx			;b98b   ; el otro juego de registros
	jp (iy)		;b98c
alrededor:		; Mira los ocho vecinos de un hueco. H y L prima = lineas que come cada uno; B y C, huecos vecinos; D y E, lo que valen sus fichas
	exx			;b98e   ; el otro juego de registros
	ld ix,0e060h		;b98f   ; las primeras fichas de cada linea del -1
	ld (ix+000h),000h		;b993
	ld iy,0e070h		;b997   ; y las del +1
	ld (iy+000h),000h		;b99b
	ld hl,00000h		;b99f
	ld b,h			;b9a2
	ld c,h			;b9a3
	ld d,h			;b9a4
	ld e,h			;b9a5
	exx			;b9a6   ; el otro juego de registros
	ld e,l			;b9a7
	dec l			;b9a8
	ld a,(hl)			;b9a9
	cp 055h		;b9aa   ; columna A: nada a la izquierda
	jr z,alrededor_arriba		;b9ac
	ld d,0ffh		;b9ae   ; izquierda
	call vecino		;b9b0
	ld a,e			;b9b3
	ld d,0f6h		;b9b4   ; arriba a la izquierda
	add a,d			;b9b6
	ld l,a			;b9b7
	ld a,(hl)			;b9b8
	cp 055h		;b9b9   ; el borde del tablero?
	jr z,alrededor_derecha		;b9bb
	call vecino		;b9bd
alrededor_arriba:
	ld a,e			;b9c0
	ld d,0f7h		;b9c1   ; arriba
	add a,d			;b9c3
	ld b,a			;b9c4
	ld l,a			;b9c5
	ld a,(hl)			;b9c6
	cp 055h		;b9c7   ; el borde del tablero?
	jr z,alrededor_derecha		;b9c9
	call vecino		;b9cb
	inc b			;b9ce   ; arriba a la derecha
	inc d			;b9cf
	ld l,b			;b9d0
	ld a,(hl)			;b9d1
	cp 055h		;b9d2   ; el borde del tablero?
	jr z,alrededor_abajo		;b9d4
	call vecino		;b9d6
alrededor_derecha:
	ld l,e			;b9d9
	inc l			;b9da
	ld a,(hl)			;b9db
	cp 055h		;b9dc   ; columna H
	jr z,alrededor_abajo		;b9de
	ld d,001h		;b9e0   ; derecha
	call vecino		;b9e2
	ld a,e			;b9e5
	ld d,00ah		;b9e6   ; abajo a la derecha
	add a,d			;b9e8
	ld l,a			;b9e9
	ld a,(hl)			;b9ea
	cp 055h		;b9eb   ; el borde del tablero?
	ret z			;b9ed   ; nada mas que mirar
	call vecino		;b9ee
alrededor_abajo:
	ld d,009h		;b9f1   ; abajo
	ld a,e			;b9f3
	add a,d			;b9f4
	ld l,a			;b9f5   ; la de al lado, en esa direccion
	ld b,a			;b9f6
	ld a,(hl)			;b9f7
	cp 055h		;b9f8   ; el borde del tablero?
	ret z			;b9fa   ; nada mas que mirar
	call vecino		;b9fb
	dec b			;b9fe   ; abajo a la izquierda
	ld l,b			;b9ff
	ld a,(hl)			;ba00
	cp 055h		;ba01   ; el borde del tablero?
	ret z			;ba03   ; nada mas que mirar
	dec d			;ba04
vecino:
	and a			;ba05   ; es cero?
	jr nz,vecino_ficha		;ba06   ; hay ficha
	exx			;ba08   ; el otro juego de registros
	inc b			;ba09   ; un hueco mas
	inc c			;ba0a   ; una mas
	exx			;ba0b   ; el otro juego de registros
	ld h,0e4h		;ba0c   ; puede jugar alguien en el?
	ld a,(hl)			;ba0e
	and a			;ba0f
	set 7,l		;ba10   ; la otra mitad del mapa
	ld a,(hl)			;ba12
	ld h,0e0h		;ba13   ; de vuelta al tablero
	res 7,l		;ba15   ; la primera mitad
	exx			;ba17   ; el otro juego de registros
	jr z,vecino_hueco		;ba18
	inc b			;ba1a   ; el +1: cuenta doble
	set 7,b		;ba1b   ; y se marca
vecino_hueco:
	and a			;ba1d   ; es cero?
	jr z,vecino_hueco_2		;ba1e
	inc c			;ba20   ; el -1
	set 7,c		;ba21
vecino_hueco_2:
	exx			;ba23   ; el otro juego de registros
	ret			;ba24
vecino_ficha:
	ld c,000h		;ba25
	dec a			;ba27
	jr z,vecino_mas		;ba28   ; es del +1
	exx			;ba2a   ; el otro juego de registros
	set 7,h		;ba2b   ; bit 7: hay fichas del otro al lado
	exx			;ba2d   ; el otro juego de registros
	ld h,0e3h		;ba2e   ; el mapa de marcas
	set 7,l		;ba30   ; 0xE380: se le puede dar la vuelta?
	ld a,(hl)			;ba32
	ld h,0e0h		;ba33   ; de vuelta al tablero
	res 7,l		;ba35   ; la primera mitad
	and a			;ba37   ; es cero?
	ret z			;ba38   ; nada mas que mirar
	ld h,0e4h		;ba39   ; el mapa de valores
	set 7,l		;ba3b   ; la otra mitad del mapa
	ld c,(hl)			;ba3d
	res 7,l		;ba3e   ; la primera mitad
	ld h,0e0h		;ba40   ; de vuelta al tablero
	ld (ix+000h),l		;ba42   ; a la lista
	jr vecino_linea_menos_3		;ba45
vecino_linea_menos:
	ld h,0e3h		;ba47   ; el mapa de marcas
	ld a,(hl)			;ba49
	and 024h		;ba4a   ; marcas 04 y 20: esta descubierta
	jr z,vecino_linea_menos_2		;ba4c
	ld h,0e4h		;ba4e   ; el mapa de valores
	set 7,l		;ba50   ; la otra mitad del mapa
	ld a,c			;ba52
	add a,(hl)			;ba53   ; suma lo que vale
	ld c,a			;ba54
	res 7,l		;ba55   ; la primera mitad
vecino_linea_menos_2:
	ld h,0e0h		;ba57   ; de vuelta al tablero
vecino_linea_menos_3:
	ld a,l			;ba59
	add a,d			;ba5a
	ld l,a			;ba5b   ; un paso mas en esa direccion
	ld a,(hl)			;ba5c
	inc a			;ba5d   ; es del -1?
	jr z,vecino_linea_menos		;ba5e
	sub 002h		;ba60   ; y si no, del +1?
	ret nz			;ba62   ; no acaba en una propia
	ld a,c			;ba63
	exx			;ba64   ; el otro juego de registros
	add a,d			;ba65
	ld d,a			;ba66
	inc h			;ba67   ; una linea que come el +1
	exx			;ba68   ; el otro juego de registros
	inc ix		;ba69
	ret			;ba6b
vecino_mas:
	exx			;ba6c   ; el otro juego de registros
	set 7,l		;ba6d   ; la otra mitad del mapa
	exx			;ba6f   ; el otro juego de registros
	ld h,0e3h		;ba70   ; el mapa de marcas
	set 7,l		;ba72   ; la otra mitad del mapa
	ld a,(hl)			;ba74
	ld h,0e0h		;ba75   ; de vuelta al tablero
	res 7,l		;ba77   ; la primera mitad
	and a			;ba79   ; es cero?
	ret z			;ba7a   ; nada mas que mirar
	ld h,0e4h		;ba7b   ; el mapa de valores
	set 7,l		;ba7d   ; la otra mitad del mapa
	ld c,(hl)			;ba7f
	res 7,l		;ba80   ; la primera mitad
	ld h,0e0h		;ba82   ; de vuelta al tablero
	ld (iy+000h),l		;ba84
	jr vecino_linea_mas_3		;ba87
vecino_linea_mas:
	ld h,0e3h		;ba89   ; el mapa de marcas
	ld a,(hl)			;ba8b
	and 011h		;ba8c   ; marcas 01 y 10
	jr z,vecino_linea_mas_2		;ba8e
	ld h,0e4h		;ba90   ; el mapa de valores
	set 7,l		;ba92   ; la otra mitad del mapa
	ld a,c			;ba94
	add a,(hl)			;ba95   ; mas lo que ya tenia
	ld c,a			;ba96
	res 7,l		;ba97   ; la primera mitad
vecino_linea_mas_2:
	ld h,0e0h		;ba99   ; de vuelta al tablero
vecino_linea_mas_3:
	ld a,l			;ba9b
	add a,d			;ba9c
	ld l,a			;ba9d   ; un paso mas en esa direccion
	ld a,(hl)			;ba9e
	dec a			;ba9f   ; es del +1?
	jr z,vecino_linea_mas		;baa0
	add a,002h		;baa2   ; y si no, del -1?
	ret nz			;baa4   ; nada mas que mirar
	ld a,c			;baa5
	exx			;baa6   ; el otro juego de registros
	add a,e			;baa7
	ld e,a			;baa8
	inc l			;baa9   ; una linea que come el -1
	exx			;baaa   ; el otro juego de registros
	inc iy		;baab
	ret			;baad
quien_puede:		; Bit 1: el +1 puede jugar en L; bit 3: el -1. Z si nadie
	ld h,0e3h		;baae   ; el mapa de marcas
	ld a,(hl)			;bab0
	ld h,0e0h		;bab1   ; de vuelta al tablero
	and 00ah		;bab3
	ret			;bab5

; ----------------------------------------------------------------------
; ===== CUENTAS =====
; ----------------------------------------------------------------------
multiplica:		; HL = H x L
	ld e,l			;bab6
	ld l,000h		;bab7
	ld d,l			;bab9
	ld b,008h		;baba
multiplica_bucle:
	add hl,hl			;babc
	jr nc,multiplica_sigue		;babd   ; el bit que sale manda sumar
	add hl,de			;babf
multiplica_sigue:
	djnz multiplica_bucle		;bac0   ; otra
	ret			;bac2
puntos_del_bando:		; L = la suma de sus jugadas; H = lo expuesto del otro. HL = los puntos, por 256. A = a que bando pertenecen
	push af			;bac3
	push hl			;bac4   ; la casilla, a salvo
	push hl			;bac5   ; la casilla, a salvo
	ld h,030h		;bac6   ; 48
	call multiplica		;bac8   ; 48 x jugadas
	ex (sp),hl			;bacb
	ld l,030h		;bacc
	call multiplica		;bace   ; 48 x expuestas
	pop de			;bad1   ; la direccion
	add hl,de			;bad2   ; la suma
	ex (sp),hl			;bad3
	call multiplica		;bad4   ; jugadas x expuestas
	ld a,00fh		;bad7   ; quince cifras
	call raiz		;bad9   ; la raiz cuadrada
	pop hl			;badc   ; la casilla, otra vez
	add hl,bc			;badd   ; y las tres cosas juntas
	pop af			;bade
	ld bc,(0e08ch)		;badf   ; 0xE08C: 350
	add a,(ix+018h)		;bae3   ; le toca a este bando?
	jr z,puntos_le_toca		;bae6
	and a			;bae8
	sbc hl,bc		;bae9   ; no: 350 menos
	jr puntos_minimo		;baeb
puntos_le_toca:
	add hl,bc			;baed   ; si: 350 mas
puntos_minimo:
	ld a,h			;baee
	cp 0f0h		;baef   ; se ha pasado por debajo de cero?
	jr nc,puntos_256		;baf1
	and a			;baf3   ; es cero?
	jr nz,puntos_curva		;baf4
puntos_256:
	ld hl,00100h		;baf6   ; como minimo, 256
puntos_curva:
	push hl			;baf9   ; la casilla, a salvo
	ld l,(ix+00fh)		;bafa   ; 0xE08F: 64
	call multiplica		;bafd   ; 64 x la parte alta... el producto de H y 64
	ex (sp),hl			;bb00
	ld a,008h		;bb01   ; ocho cifras
	call raiz		;bb03   ; la raiz de todo
	ld h,c			;bb06
	ld l,(ix+00eh)		;bb07   ; 0xE08E: 48
	call multiplica		;bb0a   ; 48 x la raiz
	pop de			;bb0d   ; la direccion
	add hl,de			;bb0e
	ld a,(0e0afh)		;bb0f   ; los bordes seguros de las esquinas
	add a,a			;bb12
	ret z			;bb13   ; no hay
	neg		;bb14   ; con ellos, los puntos menguan
	ld l,a			;bb16
	call multiplica		;bb17   ; HL x (256 - 2 x bordes) / 256: solo cuenta H
	ret			;bb1a
raiz:		; BC = la raiz cuadrada de HL, con A cifras binarias
	push hl			;bb1b   ; la casilla, a salvo
	pop iy		;bb1c
	ld hl,00000h		;bb1e   ; el resto
	ld bc,00000h		;bb21   ; el resultado
raiz_bucle:
	add iy,iy		;bb24   ; dos bits mas del numero
	adc hl,hl		;bb26
	add iy,iy		;bb28
	adc hl,hl		;bb2a
	sla c		;bb2c   ; el resultado, por dos
	rl b		;bb2e
	ld e,c			;bb30
	ld d,b			;bb31
	scf			;bb32   ; prueba con el doble mas uno
	rl e		;bb33
	rl d		;bb35
	inc bc			;bb37
	and a			;bb38
	sbc hl,de		;bb39   ; cabe?
	jr nc,raiz_sigue		;bb3b
	dec bc			;bb3d   ; no: ese bit es cero
	add hl,de			;bb3e
raiz_sigue:
	dec a			;bb3f
	jr nz,raiz_bucle		;bb40
	ret			;bb42

; ----------------------------------------------------------------------
; ===== FICHAS SEGURAS =====
; ----------------------------------------------------------------------
marca_a_medias:
	ld a,e			;bb43
	and 00fh		;bb44   ; solo la marca baja: segura mientras no se llene la linea
	ld b,a			;bb46
	jr marca_linea_2		;bb47
marca_linea:		; Enciende B en el mapa 0xE100 a todas las C seguidas
	ld b,e			;bb49
marca_linea_2:
	ld a,(hl)			;bb4a
	cp c			;bb4b   ; del mismo color?
	ret nz			;bb4c   ; se acabaron
	inc h			;bb4d
	ld a,(hl)			;bb4e   ; una marca por direccion
	or b			;bb4f
	ld (hl),a			;bb50   ; anotado en el mapa
	dec h			;bb51
	ld a,l			;bb52
	add a,d			;bb53
	ld l,a			;bb54   ; un paso mas en esa direccion
	jr marca_linea_2		;bb55
recorre_linea:		; Una linea entera en la direccion D: que fichas no se pueden comer por ahi. E = la marca, en los dos medios bytes
	ld a,(hl)			;bb57
	and a			;bb58   ; vacia?
	jr z,recorre_linea_hueco		;bb59   ; empieza en un hueco
	ld c,a			;bb5b
	call marca_linea		;bb5c   ; las que tocan el borde, seguras
	cp 055h		;bb5f   ; toda la linea es de un color
	ret z			;bb61   ; nada mas que mirar
	and a			;bb62   ; es cero?
	jr z,recorre_linea_hueco		;bb63   ; un hueco detras
	ld b,l			;bb65
recorre_linea_2:
	ld a,l			;bb66
	add a,d			;bb67
	ld l,a			;bb68   ; un paso mas en esa direccion
	ld a,(hl)			;bb69
	and a			;bb6a   ; vacia?
	jr z,recorre_linea_abierta		;bb6b   ; hay algun hueco mas alla?
	cp 055h		;bb6d   ; el borde del tablero?
	jr nz,recorre_linea_2		;bb6f
	ld l,b			;bb71   ; ninguno: la linea esta llena, todas seguras
recorre_linea_llena:
	ld c,(hl)			;bb72
	call marca_linea		;bb73
	cp 055h		;bb76   ; el borde del tablero?
	jr nz,recorre_linea_llena		;bb78
	ret			;bb7a
recorre_linea_abierta:
	ld l,b			;bb7b
	ld a,(hl)			;bb7c
recorre_linea_3:
	cp 055h		;bb7d   ; el borde del tablero?
	ret z			;bb7f   ; nada mas que mirar
	and a			;bb80   ; es cero?
	jr z,recorre_linea_hueco		;bb81
	ld c,a			;bb83
	ld b,l			;bb84
recorre_linea_4:
	ld a,l			;bb85
	add a,d			;bb86
	ld l,a			;bb87   ; un paso mas en esa direccion
	ld a,(hl)			;bb88
	cp c			;bb89   ; del mismo color?
	jr z,recorre_linea_4		;bb8a
	and a			;bb8c   ; es cero?
	jr z,recorre_linea_hueco		;bb8d   ; detras hay un hueco
	ld l,b			;bb8f
	cp 055h		;bb90   ; llega al otro borde
	jr z,marca_linea		;bb92
	call marca_a_medias		;bb94   ; entre dos del contrario: a medias
	jr recorre_linea_3		;bb97
recorre_linea_hueco:
	ld a,l			;bb99
	add a,d			;bb9a
	ld l,a			;bb9b   ; un paso mas en esa direccion
	ld a,(hl)			;bb9c
	and a			;bb9d   ; vacia?
	jr z,recorre_linea_hueco		;bb9e   ; mas huecos
	cp 055h		;bba0   ; el borde del tablero?
	ret z			;bba2   ; nada mas que mirar
	ld c,a			;bba3
	ld b,l			;bba4
recorre_linea_5:
	ld a,l			;bba5
	add a,d			;bba6
	ld l,a			;bba7   ; un paso mas en esa direccion
	ld a,(hl)			;bba8
	cp c			;bba9   ; del mismo color?
	jr z,recorre_linea_5		;bbaa
	and a			;bbac   ; un grupo con hueco a los dos lados: nada
	jr z,recorre_linea_hueco		;bbad
	cp 055h		;bbaf   ; el borde del tablero?
	jr nz,recorre_linea_3		;bbb1
	ld l,b			;bbb3
	jr marca_linea		;bbb4
lineas_por_filas:		; Las lineas que salen de cada fila
	ld c,009h		;bbb6
	jr lineas_desde_a1		;bbb8
lineas_por_columnas:		; Las lineas que salen de cada columna
	ld c,001h		;bbba
lineas_desde_a1:
	ld hl,0e00ah		;bbbc   ; A-1 en el tablero del motor
	push hl			;bbbf   ; la casilla, a salvo
	push bc			;bbc0   ; las cuentas, a salvo
	call recorre_linea		;bbc1
	pop bc			;bbc4   ; las cuentas
	pop hl			;bbc5   ; la casilla, otra vez
lineas_siete:
	ld b,007h		;bbc6   ; siete mas
lineas_siguiente:
	ld a,l			;bbc8
	add a,c			;bbc9
	ld l,a			;bbca
	push hl			;bbcb   ; la casilla, a salvo
	push bc			;bbcc   ; las cuentas, a salvo
	call recorre_linea		;bbcd
	pop bc			;bbd0   ; las cuentas
	pop hl			;bbd1   ; la casilla, otra vez
	djnz lineas_siguiente		;bbd2   ; otra
	ret			;bbd4
fichas_seguras:		; Marca cada ficha por las cuatro direcciones y suma: 2 si es segura en todas, 1 si lo es a medias. En IY, con el signo de quien la tiene
	ld hl,0e10ah		;bbd5   ; el mapa de marcas, a cero
	ld de,0e10bh		;bbd8
	ld bc,00048h		;bbdb
	ld (hl),000h		;bbde
	ldir		;bbe0
	ld de,00111h		;bbe2   ; filas: hacia la derecha, marca 1
	call lineas_por_filas		;bbe5
	ld de,00922h		;bbe8   ; columnas: hacia abajo, marca 2
	call lineas_por_columnas		;bbeb
	ld de,00a44h		;bbee   ; diagonal a la derecha, marca 4
	call lineas_por_columnas		;bbf1
	ld hl,0e00ah		;bbf4   ; y las que salen de la columna A
	ld c,009h		;bbf7
	call lineas_siete		;bbf9
	ld de,00888h		;bbfc   ; diagonal a la izquierda, marca 8
	call lineas_por_columnas		;bbff
	ld c,009h		;bc02
	call lineas_siete		;bc04   ; desde la A-1; el borde derecho hace de columna
	ld hl,0e109h		;bc07
	ld b,048h		;bc0a
	ld iy,00000h		;bc0c
fichas_seguras_cuenta:
	inc l			;bc10
	ld a,(hl)			;bc11
	cp 0ffh		;bc12   ; las ocho marcas?
	jr nz,fichas_seguras_medias		;bc14
	dec h			;bc16   ; de quien es
	ld a,(hl)			;bc17
	inc h			;bc18
	ld d,a			;bc19
	ld e,a			;bc1a
	sra d		;bc1b   ; extiende el signo
	add iy,de		;bc1d   ; dos veces: vale 2
	add iy,de		;bc1f
	jr fichas_seguras_sigue		;bc21
fichas_seguras_medias:
	or 0f0h		;bc23   ; solo las cuatro bajas
	cp 0ffh		;bc25
	jr nz,fichas_seguras_sigue		;bc27
	dec h			;bc29
	ld a,(hl)			;bc2a
	inc h			;bc2b
	ld d,a			;bc2c
	ld e,a			;bc2d
	sra d		;bc2e
	add iy,de		;bc30   ; vale 1
fichas_seguras_sigue:
	djnz fichas_seguras_cuenta		;bc32   ; otra
	ret			;bc34

; ----------------------------------------------------------------------
; DATOS libro: El libro de aperturas: 135 puntos. Cada uno, jugada y a donde
;   lleva; si mueve el jugador puede haber varias y un 00 al final. 81 y 82 no
;   son jugadas: dicen como girar el tablero a partir de ahi
;   0xbc35..0xbea7  (626 bytes)
DATA_libro:
	defb 01fh,042h,0bch	; bc35
	defb 027h,08dh,0beh	; bc38
	defb 033h,094h,0beh	; bc3b
	defb 03bh,09fh,0beh	; bc3e
	defb 000h,01eh,04ch	; bc41
	defb 0bch,030h,001h	; bc44
	defb 0beh,020h,07ch	; bc47
	defb 0beh,000h,027h	; bc4a
	defb 061h,0bch,033h	; bc4d
	defb 056h,0bch,03bh	; bc50
	defb 056h,0bch,000h	; bc53
	defb 016h,05ah,0bch	; bc56
	defb 000h,027h,05eh	; bc59
	defb 0bch,000h,02fh	; bc5c
	defb 000h,000h,020h	; bc5f
	defb 06bh,0bch,030h	; bc62
	defb 068h,0bch,000h	; bc65
	defb 082h,06bh,0bch	; bc68
	defb 02ah,075h,0bch	; bc6b
	defb 016h,082h,0bdh	; bc6e
	defb 03ch,0e8h,0bdh	; bc71
	defb 000h,03ah,07ch	; bc74
	defb 0bch,030h,069h	; bc77
	defb 0bdh,000h,03bh	; bc7a
	defb 097h,0bch,039h	; bc7d
	defb 083h,0bch,000h	; bc80
	defb 033h,087h,0bch	; bc83
	defb 000h,021h,08bh	; bc86
	defb 0bch,000h,026h	; bc89
	defb 08fh,0bch,000h	; bc8c
	defb 03ch,093h,0bch	; bc8f
	defb 000h,030h,000h	; bc92
	defb 000h,000h,026h	; bc95
	defb 0a1h,0bch,033h	; bc98
	defb 02ch,0bdh,030h	; bc9b
	defb 04dh,0bdh,000h	; bc9e
	defb 043h,0abh,0bch	; bca1
	defb 039h,0efh,0bch	; bca4
	defb 017h,029h,0bdh	; bca7
	defb 000h,02bh,0afh	; bcaa
	defb 0bch,000h,022h	; bcad
	defb 0b9h,0bch,021h	; bcb0
	defb 0b6h,0bch,000h	; bcb3
	defb 022h,000h,000h	; bcb6
	defb 034h,0bdh,0bch	; bcb9
	defb 000h,021h,0c1h	; bcbc
	defb 0bch,000h,017h	; bcbf
	defb 0c8h,0bch,033h	; bcc2
	defb 0cbh,0bch,000h	; bcc5
	defb 016h,000h,000h	; bcc8
	defb 03ch,0cfh,0bch	; bccb
	defb 000h,03dh,0d3h	; bcce
	defb 0bch,000h,023h	; bcd1
	defb 0d7h,0bch,000h	; bcd4
	defb 02ch,0dbh,0bch	; bcd7
	defb 000h,03eh,0dfh	; bcda
	defb 0bch,000h,01ah	; bcdd
	defb 0e3h,0bch,000h	; bce0
	defb 017h,0e7h,0bch	; bce3
	defb 000h,016h,0ebh	; bce6
	defb 0bch,000h,00ch	; bce9
	defb 000h,000h,000h	; bcec
	defb 02bh,0f3h,0bch	; bcef
	defb 000h,022h,01dh	; bcf2
	defb 0bdh,021h,0fah	; bcf5
	defb 0bch,000h,033h	; bcf8
	defb 0feh,0bch,000h	; bcfb
	defb 03ch,005h,0bdh	; bcfe
	defb 017h,011h,0bdh	; bd01
	defb 000h,034h,009h	; bd04
	defb 0bdh,000h,015h	; bd07
	defb 00dh,0bdh,000h	; bd0a
	defb 016h,000h,000h	; bd0d
	defb 000h,016h,015h	; bd10
	defb 0bdh,000h,03dh	; bd13
	defb 019h,0bdh,000h	; bd16
	defb 00eh,000h,000h	; bd19
	defb 000h,034h,021h	; bd1c
	defb 0bdh,000h,021h	; bd1f
	defb 025h,0bdh,000h	; bd22
	defb 017h,000h,000h	; bd25
	defb 000h,018h,000h	; bd28
	defb 000h,021h,030h	; bd2b
	defb 0bdh,000h,02bh	; bd2e
	defb 03ah,0bdh,044h	; bd31
	defb 037h,0bdh,000h	; bd34
	defb 03ch,000h,000h	; bd37
	defb 022h,03eh,0bdh	; bd3a
	defb 000h,044h,049h	; bd3d
	defb 0bdh,034h,045h	; bd40
	defb 0bdh,000h,03ch	; bd43
	defb 000h,000h,000h	; bd46
	defb 03ch,000h,000h	; bd49
	defb 000h,042h,051h	; bd4c
	defb 0bdh,000h,033h	; bd4f
	defb 055h,0bdh,000h	; bd52
	defb 03ch,059h,0bdh	; bd55
	defb 000h,043h,05dh	; bd58
	defb 0bdh,000h,04bh	; bd5b
	defb 061h,0bdh,000h	; bd5e
	defb 045h,065h,0bdh	; bd61
	defb 000h,04eh,000h	; bd64
	defb 000h,000h,017h	; bd67
	defb 06dh,0bdh,000h	; bd6a
	defb 033h,071h,0bdh	; bd6d
	defb 000h,03bh,074h	; bd70
	defb 0bdh,02bh,078h	; bd73
	defb 0bdh,000h,034h	; bd76
	defb 07bh,0bdh,021h	; bd79
	defb 07fh,0bdh,000h	; bd7c
	defb 018h,000h,000h	; bd7f
	defb 026h,086h,0bdh	; bd82
	defb 000h,01dh,0bch	; bd85
	defb 0bdh,02ah,090h	; bd88
	defb 0bdh,02fh,0abh	; bd8b
	defb 0bdh,000h,017h	; bd8e
	defb 094h,0bdh,000h	; bd91
	defb 033h,098h,0bdh	; bd94
	defb 000h,03ah,09ch	; bd97
	defb 0bdh,000h,015h	; bd9a
	defb 0a3h,0bdh,042h	; bd9d
	defb 0a7h,0bdh,000h	; bda0
	defb 021h,000h,000h	; bda3
	defb 000h,03bh,000h	; bda6
	defb 000h,000h,030h	; bda9
	defb 0afh,0bdh,000h	; bdac
	defb 03ah,0b6h,0bdh	; bdaf
	defb 021h,0b9h,0bdh	; bdb2
	defb 000h,039h,000h	; bdb5
	defb 000h,015h,000h	; bdb8
	defb 000h,03ah,0c0h	; bdbb
	defb 0bdh,000h,021h	; bdbe
	defb 0c4h,0bdh,000h	; bdc1
	defb 018h,0c8h,0bdh	; bdc4
	defb 000h,00fh,0cch	; bdc7
	defb 0bdh,000h,015h	; bdca
	defb 0d0h,0bdh,000h	; bdcd
	defb 00ch,0d4h,0bdh	; bdd0
	defb 000h,02fh,0d8h	; bdd3
	defb 0bdh,000h,02ah	; bdd6
	defb 0dch,0bdh,000h	; bdd9
	defb 01ch,0e0h,0bdh	; bddc
	defb 000h,033h,0e4h	; bddf
	defb 0bdh,000h,017h	; bde2
	defb 000h,000h,000h	; bde5
	defb 026h,0ech,0bdh	; bde8
	defb 000h,021h,0f6h	; bdeb
	defb 0bdh,016h,0f3h	; bdee
	defb 0bdh,000h,017h	; bdf1
	defb 000h,000h,02ah	; bdf4
	defb 0fah,0bdh,000h	; bdf7
	defb 033h,0feh,0bdh	; bdfa
	defb 000h,02bh,000h	; bdfd
	defb 000h,03ah,005h	; be00
	defb 0beh,000h,020h	; be03
	defb 009h,0beh,000h	; be06
	defb 02ah,00dh,0beh	; be09
	defb 000h,039h,020h	; be0c
	defb 0beh,033h,05ch	; be0f
	defb 0beh,016h,068h	; be12
	defb 0beh,03bh,01dh	; be15
	defb 0beh,03ch,01dh	; be18
	defb 0beh,000h,027h	; be1b
	defb 000h,000h,027h	; be1e
	defb 024h,0beh,000h	; be21
	defb 016h,031h,0beh	; be24
	defb 01eh,045h,0beh	; be27
	defb 021h,059h,0beh	; be2a
	defb 033h,059h,0beh	; be2d
	defb 000h,01eh,035h	; be30
	defb 0beh,000h,021h	; be33
	defb 039h,0beh,000h	; be36
	defb 03bh,03dh,0beh	; be39
	defb 000h,02bh,041h	; be3c
	defb 0beh,000h,02fh	; be3f
	defb 000h,000h,000h	; be42
	defb 018h,049h,0beh	; be45
	defb 000h,043h,04dh	; be48
	defb 0beh,000h,016h	; be4b
	defb 051h,0beh,000h	; be4e
	defb 03ch,055h,0beh	; be51
	defb 000h,01dh,000h	; be54
	defb 000h,000h,03bh	; be57
	defb 000h,000h,027h	; be5a
	defb 060h,0beh,000h	; be5d
	defb 016h,064h,0beh	; be60
	defb 000h,03bh,000h	; be63
	defb 000h,000h,021h	; be66
	defb 06ch,0beh,000h	; be69
	defb 03bh,070h,0beh	; be6c
	defb 000h,033h,074h	; be6f
	defb 0beh,000h,03ch	; be72
	defb 078h,0beh,000h	; be75
	defb 027h,000h,000h	; be78
	defb 000h,02ah,080h	; be7b
	defb 0beh,000h,01eh	; be7e
	defb 087h,0beh,030h	; be81
	defb 08ah,0beh,000h	; be84
	defb 033h,000h,000h	; be87
	defb 021h,000h,000h	; be8a
	defb 01eh,091h,0beh	; be8d
	defb 000h,01fh,061h	; be90
	defb 0bch,03ch,098h	; be93
	defb 0beh,000h,03bh	; be96
	defb 09ch,0beh,000h	; be99
	defb 081h,061h,0bch	; be9c
	defb 03ch,0a3h,0beh	; be9f
	defb 000h,033h,09ch	; bea2
	defb 0beh,000h	; bea5

; ----------------------------------------------------------------------
; DATOS relleno_6: Relleno; en la otra version son FF
;   0xbea7..0xbf90  (233 bytes)
DATA_relleno_6:
	defb 0ffh,000h,0ffh,000h,0feh,000h,0ffh,000h,0feh,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0dfh,000h,0ffh,000h,0ffh,000h,0c0h,0ddh,0c1h,0fdh,0c0h,0dfh,0c0h	; bea7  ................................
	defb 0cfh,0c0h,0dfh,0c0h,0ddh,0c0h,0dfh,0c0h,0dfh,0dfh,040h,0dfh,0c0h,0dfh,040h,0ddh,0c0h,0dfh,0c0h,0ddh,0c0h,0dfh,0c0h,0dfh,0c1h,000h,0ffh,000h,0dfh,000h,0ffh,000h	; bec7  ..........@...@.................
	defb 0ffh,000h,0ffh,080h,0feh,000h,0ffh,000h,0fch,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,080h,0dfh,000h,0ffh,080h,0ffh,000h,084h,0feh,0a4h,0ffh,0a0h,0ffh,0e4h	; bee7  ................................
	defb 0efh,0e4h,0ffh,0e0h,0feh,0a0h,0efh,0e4h,0eeh,0ffh,0c4h,0ffh,0e4h,0ffh,0c4h,0ffh,0a4h,0feh,080h,0f7h,0a4h,0f6h,0e4h,0ffh,0c4h,000h,0feh,000h,0ffh,000h,0ffh,000h	; bf07  ................................
	defb 0fdh,020h,0ffh,000h,0fch,000h,0f7h,001h,0feh,0ffh,000h,0ffh,000h,0ffh,000h,0feh,020h,0ffh,000h,0feh,000h,0fdh,020h,0ffh,020h,084h,0dch,084h,0deh,084h,0dfh,084h	; bf27  . .............. ..... . .......
	defb 0deh,084h,0deh,084h,0dch,084h,0deh,084h,0ddh,0deh,084h,0feh,080h,0dfh,084h,0deh,084h,0dfh,080h,0dch,004h,0ffh,084h,0deh,080h,000h,0ffh,020h,0f4h,000h,0feh,020h	; bf47  ........................... ... 
	defb 0ffh,000h,0ffh,000h,0feh,020h,0ffh,000h,0fch,0ffh,000h,0ffh,020h,0feh,000h,0ffh,020h,0ffh,020h,0ffh,020h,0ffh,020h,0ffh,000h,000h,0ffh,080h,0dfh,080h,0ffh,080h	; bf67  ..... ...... ... . . . .........
	defb 0deh,000h,09fh,080h,0dfh,080h,0dfh,080h,09fh	; bf87  .........

; ======================================================================
; CODIGO 0xbf90..0xbfba  (42 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL PARCHE DEL PRESUPUESTO =====
; ----------------------------------------------------------------------
gasta_posicion:		; Viene de 0x9F68, con las banderas de `cp b`. Descuenta una posicion; al llegar a cero saca de la busqueda con lo que haya
	push af			;bf90   ; las banderas, a salvo
	push hl			;bf91
	ld hl,(0e176h)		;bf92   ; lo que queda
	dec hl			;bf95
	ld (0e176h),hl		;bf96   ; posiciones que quedan por mirar
	ld a,h			;bf99   ; cero?
	or l			;bf9a
	jr nz,gasta_posicion_sigue		;bf9b
	ld hl,00001h		;bf9d   ; se queda en 1: la siguiente tambien corta
	ld (0e176h),hl		;bfa0   ; posiciones que quedan por mirar
	pop hl			;bfa3
	pop af			;bfa4   ; A, otra vez
	ret			;bfa5   ; sale del bucle de casillas, no a 0x9F6B
gasta_posicion_sigue:
	pop hl			;bfa6
	pop af			;bfa7   ; A, otra vez
	jp c,nivel_mas_corto_casilla		;bfa8   ; los dos saltos que habia en 0x9F68: no mejora
	jp z,nivel_mas_corto_casilla		;bfab
	jp nivel_mas_corto_mejor		;bfae   ; mejora: se apunta
apaga_pista:
	ld hl,0e160h		;bfb1   ; estado de la partida
	res 7,(hl)		;bfb4   ; bit 7
	ld a,(0e172h)		;bfb6   ; su casilla
	ret			;bfb9

; ----------------------------------------------------------------------
; DATOS relleno_7: Relleno; en la otra version son FF, salvo dos bytes
;   0xbfba..0xc000  (70 bytes)
DATA_relleno_7:
	defb 0feh,0cdh,027h,006h,0fbh,0c9h,094h,0dfh,094h,0dfh,014h,0dfh,094h,0deh,094h,0dfh,094h,0beh,084h,0dfh,094h,0dfh,0dfh,084h,0dfh,094h,0deh,004h,0deh,094h,0dfh,094h	; bfba  ..'.............................
	defb 09fh,094h,0ffh,080h,0dfh,094h,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0feh,000h,0ffh,000h,0ffh,000h,0ffh,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h,0ffh,000h	; bfda  ................................
	defb 0ffh,000h,0dfh,000h,0feh,000h	; bffa
