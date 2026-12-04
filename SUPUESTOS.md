# Supuestos y recortes

Este archivo es parte de la entrega, no un anexo. Escríbelo mientras trabajas,
no al final: al final no te va a dar tiempo.

## Lo que asumí

Una línea por decisión que tuviste que tomar porque el requisito no la definía.
Formato libre; el contenido importa más que la forma.

- (ejemplo) *R-30 pide respetar el "modo silencioso" y eso no existe en ninguna
  parte. Asumo que se refiere a no reproducir sonidos, lo implemento así y lo
  dejo dicho aquí.*

- *R-10 no dice cuántas monedas ni dónde van. Asumo tres, quietas y alcanzables
  al andar o al aterrizar: una en el suelo y una encima de cada plataforma.
  Tocarlas las recoge, las quita del dibujo y suma exactamente una; seguir en
  contacto no vuelve a sumar.*
- *R-10 pide que el marcador se vea siempre. Asumo que basta con `Monedas: N`
  en píxeles de pantalla (fuera del panel y del escalado del mundo), visible
  desde el arranque y al redimensionar o esconder el panel con TAB.*
- *Para R-10, caerse solo recoloca al jugador y conserva lo recogido. R repone
  todas las monedas y pone el marcador a cero. F5 también repone las monedas y
  el marcador porque vuelve a crear el mundo con `motor.nuevo`.*
- *R-17 no fija una duración: tomo hasta 0,60 s para un salto desde suelo
  llano. Mantengo el impulso inmediato y aumento la gravedad al caer, sin
  cambiar el mapa ni la velocidad horizontal.*
- *R-23 es condicional: como el juego no tiene doble salto, no agrego esa
  mecánica. Compruebo que salir caminando de una plataforma y pulsar salto en
  el aire no altera la caída.*
- *R-51 no fija la tecla ni los sonidos: uso M para silenciar y reactivar los
  dos tonos. Solo suenan un salto efectivo y una muerte por caída; R no es
  una muerte.*

## Lo que dejé fuera, y por qué

Lo mismo, para lo que no hiciste. Dejar algo fuera con el motivo escrito puntúa
más que entregarlo a medias.

- (ejemplo) *R-70, multijugador a pantalla partida: no cabe en el tiempo que
  queda y tocaría el bucle entero. Prefiero entregar lo demás funcionando.*

## Lo que me dio la IA y no verifiqué

Si algo salió del modelo y no lo comprobaste, dilo aquí. **No resta.** Lo que no
sobrevive es entregarlo como propio sin haberlo mirado.
