# Supuestos y recortes

Este archivo es parte de la entrega, no un anexo. Escríbelo mientras trabajas,
no al final: al final no te va a dar tiempo.

## Lo que asumí

Una línea por decisión que tuviste que tomar porque el requisito no la definía.
Formato libre; el contenido importa más que la forma.

- (ejemplo) *R-30 pide respetar el "modo silencioso" y eso no existe en ninguna
  parte. Asumo que se refiere a no reproducir sonidos, lo implemento así y lo
  dejo dicho aquí.*

- *R-10 no fija cuántas monedas ni dónde van. Pongo tres, quietas y alcanzables
  al andar o al aterrizar: una en el suelo y una encima de cada plataforma.
  Tocarlas las recoge, las quita del dibujo y suma exactamente una; seguir en
  contacto no vuelve a sumar.*
- *R-10 pide que el marcador se vea siempre. Antes de R-81 bastaba con `Monedas: N`
  en píxeles de pantalla (fuera del panel y del escalado del mundo), visible
  desde el arranque y al redimensionar o esconder el panel con TAB.*
- *Antes de R-81, caerse solo recolocaba al jugador, y R y F5 reponían las
  monedas y volvían el marcador a cero.*
- *R-17 no fija una duración: tomo hasta 0,60 s para un salto desde suelo
  llano. Mantengo el impulso inmediato y aumento la gravedad al caer, sin
  cambiar el mapa ni la velocidad horizontal.*
- *R-23 es condicional: como el juego no tiene doble salto, no agrego esa
  mecánica. Compruebo que salir caminando de una plataforma y pulsar salto en
  el aire no altera la caída.*
- *R-51 no fija la tecla ni los sonidos: uso M para silenciar y reactivar los
  dos tonos. Solo suenan un salto efectivo y una muerte por caída; R no es
  una muerte.*
- *R-81: se empieza con tres vidas. Cada moneda da una sola vida adicional.
  Un hueco de 48 px en cada borde permite perder una vida al caer sin que el
  personaje salga de pantalla. Las monedas recogidas no reaparecen al morir.*
- *R-81: con cero vidas se detiene solo el personaje; R repone las tres vidas
  y las monedas. F5 también reinicia el nivel al crear un mundo nuevo.*
- *R-71: F2 alterna entre editar y jugar. Se dibujan plataformas rectangulares
  arrastrando y se borran con clic derecho. Se conservan el suelo, los huecos,
  las plataformas originales, las monedas y la aparición; el reloj y el panel
  siguen funcionando mientras el personaje está pausado.*
- *R-71: F3 guarda un solo mapa local en `nivel-editor.txt`, bajo la carpeta
  de guardado de LÖVE. Se carga el último guardado completo al crear un mundo;
  F5 descarta lo que no se guardó.*

## Lo que dejé fuera, y por qué

Lo mismo, para lo que no hiciste. Dejar algo fuera con el motivo escrito puntúa
más que entregarlo a medias.

- (ejemplo) *R-70, multijugador a pantalla partida: no cabe en el tiempo que
  queda y tocaría el bucle entero. Prefiero entregar lo demás funcionando.*
- *R-93 queda fuera: 1–9 ya copia las consignas del panel oficial y el juego
  tiene un solo nivel. Mantengo los atajos del reto en vez de cambiarlos o
  agregar nueve niveles solo para habilitar el selector.*

## Lo que me dio la IA y no verifiqué

Si algo salió del modelo y no lo comprobaste, dilo aquí. **No resta.** Lo que no
sobrevive es entregarlo como propio sin haberlo mirado.
