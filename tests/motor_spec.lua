--[[
  Los casos de demo. Son de verdad y pasan: sirven para ver cómo se prueba esto
  y para que tengas una red desde el minuto uno.

  Añade los tuyos aquí mismo. Se corren con `love . --test`, sin instalar nada.
]]
--[[
  Un doble de `love.graphics` para mirar dónde acaban los rectángulos sin
  abrir una ventana. Solo entiende lo que usa `pintar.mundo` y apunta, además
  de la transformación, el tamaño lógico de cada rectángulo para poder
  reconocer el jugador y las plataformas.
]]
local function conGraficos(cuerpo)
  local real = love.graphics
  local g = { escala = 1, tx = 0, ty = 0, pila = {}, rects = {}, textos = {} }
  function g.clear() end
  function g.setColor() end
  function g.push()
    g.pila[#g.pila + 1] = { escala = g.escala, tx = g.tx, ty = g.ty }
  end
  function g.pop()
    local cima = table.remove(g.pila)
    if cima then g.escala, g.tx, g.ty = cima.escala, cima.tx, cima.ty end
  end
  function g.translate(x, y)
    g.tx, g.ty = g.tx + x * g.escala, g.ty + y * g.escala
  end
  function g.scale(k) g.escala = g.escala * k end
  function g.rectangle(_, x, y, w, h)
    g.rects[#g.rects + 1] = {
      lx = x, ly = y, lw = w, lh = h,
      x = x * g.escala + g.tx, y = y * g.escala + g.ty,
      w = w * g.escala, h = h * g.escala, escala = g.escala,
    }
  end
  function g.print(texto, x, y)
    g.textos[#g.textos + 1] = {
      texto = texto, x = x * g.escala + g.tx, y = y * g.escala + g.ty,
      escala = g.escala,
    }
  end
  love.graphics = g
  local ok, err = pcall(cuerpo, g)
  love.graphics = real
  if not ok then error(err, 0) end
end

-- Con medio píxel de margen: la escala deja decimales y no es un fallo.
local function dentroDe(r, ancho, alto)
  return r.x >= -0.5 and r.y >= -0.5 and
    r.x + r.w <= ancho + 0.5 and r.y + r.h <= alto + 0.5
end

return function (t)
  local motor = require("src.motor")
  local pintar = require("src.pintar")

  t("el jugador cae con la gravedad", function (esperar)
    local m = motor.nuevo()
    local y0 = m.jugador.y
    m:actualizar(0.1, {})
    esperar(m.jugador.y > y0, "debería haber bajado")
  end)

  t("el suelo lo para", function (esperar)
    local m = motor.nuevo()
    for _ = 1, 200 do m:actualizar(1 / 60, {}) end
    esperar(m.jugador.enSuelo, "tendría que estar en el suelo")
    esperar(m.jugador.y + m.jugador.h <= m.alto - 40 + 0.5, "no atraviesa el suelo")
  end)

  t("solo salta si está apoyado", function (esperar)
    local m = motor.nuevo()
    for _ = 1, 200 do m:actualizar(1 / 60, {}) end
    m:actualizar(1 / 60, { saltar = true })
    esperar(m.jugador.vy < 0, "el salto le da impulso hacia arriba")
    local vy = m.jugador.vy
    m:actualizar(1 / 60, { saltar = true })
    esperar(m.jugador.vy > vy, "en el aire, saltar otra vez no hace nada")
  end)

  t("no se sale por los lados", function (esperar)
    local m = motor.nuevo()
    for _ = 1, 600 do m:actualizar(1 / 60, { izquierda = true }) end
    esperar(m.jugador.x >= 0, "se quedó dentro por la izquierda")
  end)

  t("caerse del mundo devuelve al inicio", function (esperar)
    local m = motor.nuevo()
    m.jugador.y = m.alto + 400
    m:actualizar(1 / 60, {})
    esperar(m.jugador.y == m.inicio.y, "vuelve donde empezó")
  end)

  -- Apoyado encima de la plataforma `p`, no solo a su altura.
  local function sobre(m, p)
    local j = m.jugador
    return j.enSuelo and j.y + j.h == p.y and j.x + j.w > p.x and j.x < p.x + p.w
  end

  t("desde el suelo se sube a la primera plataforma", function (esperar)
    local m = motor.nuevo()
    local p1 = m.plataformas[2]
    for _ = 1, 200 do m:actualizar(1 / 60, {}) end
    local llego = false
    for _ = 1, 600 do
      m:actualizar(1 / 60, { derecha = true, saltar = true })
      if sobre(m, p1) then llego = true; break end
    end
    esperar(llego, "saltando hacia la derecha tendría que acabar encima")
  end)

  t("desde la primera plataforma se sube a la segunda", function (esperar)
    local m = motor.nuevo()
    local p1, p2 = m.plataformas[2], m.plataformas[3]
    local j = m.jugador
    -- Colocado en el borde derecho de la primera, ya apoyado.
    j.x, j.y, j.vy = p1.x + p1.w - j.w, p1.y - j.h, 0
    m:actualizar(1 / 60, {})
    esperar(sobre(m, p1), "empieza apoyado en la primera")
    local llego = false
    m:actualizar(1 / 60, { derecha = true, saltar = true })
    for _ = 1, 120 do
      m:actualizar(1 / 60, { derecha = true })
      if sobre(m, p2) then llego = true; break end
    end
    esperar(llego, "un salto hacia la derecha tendría que dejarlo encima")
  end)

  -- El fallo observado: al encoger la ventana a 350 px, el suelo seguía en
  -- y=500 y el jugador, apoyado en y=464, se quedaba fuera de la pantalla.
  t("al encoger la ventana, el mundo entero sigue dentro de la pantalla", function (esperar)
    local m = motor.nuevo(960, 540)
    for _ = 1, 200 do m:actualizar(1 / 60, {}) end
    esperar(m.jugador.enSuelo, "empieza apoyado en el suelo")

    -- Así se ve a 960x540, que es como estaba antes de redimensionar.
    conGraficos(function (g)
      pintar.mundo(m)
      esperar(#g.rects == 4, "se pintan suelo, dos plataformas y jugador")
      for _, r in ipairs(g.rects) do
        esperar(dentroDe(r, 960, 540),
          ("a 960x540 algo se sale: x=%.1f y=%.1f"):format(r.x, r.y))
      end
    end)

    -- `main.lua` solo cambia estas dos medidas al redimensionar.
    m.ancho, m.alto = 350, 350
    m:actualizar(1 / 60, {})
    conGraficos(function (g)
      pintar.mundo(m)
      local jugador
      for _, r in ipairs(g.rects) do
        esperar(dentroDe(r, 350, 350),
          ("a 350x350 algo se sale: x=%.1f y=%.1f w=%.1f h=%.1f"):format(
            r.x, r.y, r.w, r.h))
        if r.lw == m.jugador.w and r.lh == m.jugador.h then jugador = r end
      end
      esperar(jugador ~= nil, "se pintó el jugador")
      if jugador then
        esperar(dentroDe(jugador, 350, 350),
          ("el jugador quedó fuera: x=%.1f y=%.1f"):format(jugador.x, jugador.y))
      end
    end)
  end)

  -- Redimensionar no puede mover el mundo: los límites siguen siendo los del
  -- mapa de 960x540, no los de la ventana.
  t("cambiar la ventana no empuja ni reinicia al jugador", function (esperar)
    local m = motor.nuevo(960, 540)
    local j = m.jugador
    j.x, j.y, j.vx, j.vy = 900, 500 - j.h, 0, 0
    m:actualizar(1 / 60, {})
    esperar(j.enSuelo and j.x == 900, "empieza apoyado junto al borde derecho")

    m.ancho, m.alto = 350, 200
    m:actualizar(1 / 60, {})
    esperar(j.x == 900, ("la ventana no lo empuja: x=%.1f"):format(j.x))
    esperar(j.enSuelo, "la ventana no lo hace caer ni lo reinicia")
    esperar(m.plataformas[1].y == 500, "el suelo sigue en el mundo de 960x540")
  end)

  -- Abrir el juego ya con una ventana pequeña no puede recortar el mapa.
  t("una ventana pequeña nace con el mapa de siempre", function (esperar)
    local m = motor.nuevo(350, 250)
    local suelo, p1, p2 = m.plataformas[1], m.plataformas[2], m.plataformas[3]
    esperar(m.ancho == 350 and m.alto == 250, "la ventana conserva su tamaño físico")
    esperar(suelo.x == 0 and suelo.y == 500 and suelo.w == 960,
      "el suelo mide el mundo, no la ventana")
    esperar(p1.x == 220 and p1.y == 410, "la primera plataforma no se mueve")
    esperar(p2.x == 480 and p2.y == 320 and p2.x + p2.w <= 960,
      "la segunda plataforma no se sale del mundo")
    for _ = 1, 200 do m:actualizar(1 / 60, {}) end
    esperar(m.jugador.enSuelo and m.jugador.y + m.jugador.h == 500,
      "el jugador acaba en el suelo del mundo")
  end)

  -- El encaje se recoge antes de pintar la ayuda: ni la ayuda ni el panel del
  -- reto (que se dibuja después) pueden heredar la escala del mundo.
  t("el encaje no se queda pegado a la ayuda ni al panel", function (esperar)
    local m = motor.nuevo(960, 540)
    for _ = 1, 200 do m:actualizar(1 / 60, {}) end
    m.ancho, m.alto = 350, 350
    conGraficos(function (g)
      pintar.mundo(m)
      esperar(#g.pila == 0, "la transformación se recoge al terminar")
      local ayuda = g.textos[1]
      esperar(ayuda ~= nil, "se pinta la ayuda")
      if ayuda then
        esperar(ayuda.escala == 1, "la ayuda se pinta sin escalar")
        esperar(ayuda.x == 14 and ayuda.y == 12, "la ayuda sigue en píxeles de pantalla")
      end
      esperar(g.rects[1] and g.rects[1].escala < 1,
        "el mundo sí se encoge para caber en la ventana")
    end)
  end)
end
