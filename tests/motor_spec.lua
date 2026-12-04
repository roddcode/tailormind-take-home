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
local function conGraficos(cuerpo, entrada)
  local real, archivos, teclado, mouse = love.graphics, love.filesystem, love.keyboard, love.mouse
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
  local fuente = {
    getWidth = function (_, texto) return #texto * 7 end,
    getHeight = function () return 14 end,
  }
  function g.getFont() return fuente end
  function g.print(texto, x, y, _, sx)
    local escala = g.escala * (sx or 1)
    g.textos[#g.textos + 1] = {
      texto = texto, x = x * g.escala + g.tx, y = y * g.escala + g.ty,
      w = fuente:getWidth(texto) * escala, h = fuente:getHeight() * escala,
      escala = escala,
    }
  end
  love.graphics = g
  love.filesystem = {
    read = function () return entrada and entrada.archivo end,
    append = function (_, datos)
      entrada.archivo = (entrada.archivo or "") .. datos
      return true
    end,
  }
  love.keyboard = { isDown = function (tecla)
    if tecla == "m" then return teclado.isDown(tecla) end
    return entrada and entrada[tecla] == true or false
  end }
  love.mouse = {
    getPosition = function () return entrada.x, entrada.y end,
    isDown = function (boton) return entrada[boton] == true end,
  }
  local ok, err = pcall(cuerpo, g)
  love.graphics, love.filesystem, love.keyboard, love.mouse = real, archivos, teclado, mouse
  if not ok then error(err, 0) end
end

-- Con medio píxel de margen: la escala deja decimales y no es un fallo.
local function dentroDe(r, ancho, alto)
  return r.x >= -0.5 and r.y >= -0.5 and
    r.x + r.w <= ancho + 0.5 and r.y + r.h <= alto + 0.5
end

-- Las monedas también son rectángulos. Para juzgar el encaje se eligen el
-- suelo, las dos plataformas y el jugador por su tamaño lógico; las monedas se
-- miran aparte.
local function objetosDelMundo(g, m)
  local suelo, plataformas, jugador = nil, {}, nil
  for _, r in ipairs(g.rects) do
    local esPlataforma = false
    for _, p in ipairs(m.plataformas) do
      if r.lx == p.x and r.ly == p.y and r.lw == p.w and r.lh == p.h then
        esPlataforma = true
        if p == m.plataformas[1] then suelo = r else plataformas[#plataformas + 1] = r end
        break
      end
    end
    if not esPlataforma and r.lw == m.jugador.w and r.lh == m.jugador.h then
      jugador = r
    end
  end
  return suelo, plataformas, jugador
end

-- Las monedas que `pintar.mundo` ha dibujado de verdad, buscadas por su sitio
-- lógico. Una recogida no debe aparecer.
local function monedasDibujadas(g, m)
  local dibujadas = {}
  for _, c in ipairs(m.monedas) do
    for _, r in ipairs(g.rects) do
      if r.lx == c.x and r.ly == c.y and r.lw == c.w and r.lh == c.h then
        dibujadas[#dibujadas + 1] = c
        break
      end
    end
  end
  return dibujadas
end

-- La moneda que descansa encima de la plataforma `p`, si la hay.
local function monedaEncima(m, p)
  for _, c in ipairs(m.monedas) do
    if c.y + c.h == p.y and c.x >= p.x and c.x + c.w <= p.x + p.w then return c end
  end
end

-- El texto del marcador, tal y como lo pinta `pintar.mundo`.
local function marcador(g)
  for _, t in ipairs(g.textos) do
    if t.texto:match("^Vidas: %d+") then return t end
  end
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

  t("R-71: dibujar, guardar, recuperar, jugar y borrar una plataforma", function (esperar)
    local m = motor.nuevo(480, 360)
    local entrada = { x = 80, y = 189 }
    conGraficos(function ()
      local function tecla(mundo, nombre)
        entrada[nombre] = true
        pintar.mundo(mundo)
        entrada[nombre] = false
        pintar.mundo(mundo)
      end
      local function arrastrar(x, y, x2, y2)
        entrada.x, entrada.y, entrada[1] = x, y, true
        pintar.mundo(m)
        entrada.x, entrada.y, entrada[1] = x2, y2, false
        pintar.mundo(m)
      end
      tecla(m, "f2")
      local x, y = m.jugador.x, m.jugador.y
      m:actualizar(1 / 60, { derecha = true })
      esperar(m.jugador.x == x and m.jugador.y == y, "editar pausa solo al personaje")
      arrastrar(25, 95, 60, 115)
      esperar(#m.plataformas == 3, "no se puede tapar la aparición")
      arrastrar(80, 189, 120, 197)
      local p = m.plataformas[4]
      esperar(p and p.x == 160 and p.y == 288 and p.w == 80 and p.h == 16,
        "dibuja un rectángulo lógico incluso con la ventana redimensionada")
      esperar(entrada.archivo == nil, "dibujar no guarda todavía")
      tecla(m, "f3")
      esperar(entrada.archivo and #entrada.archivo > 0, "F3 guarda el mapa local")
      entrada.archivo = (entrada.archivo or "") .. "\n[100,100"

      local nuevo = motor.nuevo(480, 360)
      pintar.mundo(nuevo)
      local guardada = nuevo.plataformas[4]
      esperar(guardada and guardada.x == 160 and guardada.y == 288 and guardada.w == 80 and guardada.h == 16,
        "un mundo nuevo recupera el último mapa completo")
      nuevo.jugador.x = 170
      for _ = 1, 120 do nuevo:actualizar(1 / 60, {}) end
      esperar(nuevo.jugador.enSuelo and nuevo.jugador.y + nuevo.jugador.h == 288,
        "se puede aterrizar sobre la plataforma recuperada")

      tecla(nuevo, "f2")
      entrada.x, entrada.y, entrada[2] = 90, 192, true
      pintar.mundo(nuevo)
      entrada[2] = false
      pintar.mundo(nuevo)
      esperar(#nuevo.plataformas == 3, "clic derecho borra lo editado y no el escenario base")
      tecla(nuevo, "f3")
      tecla(nuevo, "f2")
      local otro = motor.nuevo(480, 360)
      pintar.mundo(otro)
      esperar(#otro.plataformas == 3, "guardar después de borrar actualiza el mapa recuperado")
    end, entrada)
  end)

  t("R-51: salto y muerte suenan distinto; M silencia hasta volver a pulsarla", function (esperar)
    local audioReal, tecladoReal = love.audio, love.keyboard
    local tocados, activas, pulsada = {}, {}, false
    love.audio = { newSource = function (datos)
      local fuente = {}
      function fuente:play()
        tocados[#tocados + 1] = datos:getSampleCount()
        activas[self] = true
      end
      function fuente:stop() activas[self] = nil end
      return fuente
    end }
    love.keyboard = { isDown = function (tecla) return tecla == "m" and pulsada end }

    local ok, err = pcall(function ()
      conGraficos(function ()
        local m = motor.nuevo()
        local function morir()
          m.jugador.y, m.jugador.vy = m.altoLogico + 201, 0
          m:actualizar(1 / 60, {})
          pintar.mundo(m)
        end
        for _ = 1, 120 do m:actualizar(1 / 60, {}) end
        pintar.mundo(m)
        esperar(#tocados == 0, "no suena antes de saltar")
        m:actualizar(1 / 60, { saltar = true })
        pintar.mundo(m)
        pintar.mundo(m)
        esperar(#tocados == 1, "el salto suena una vez, no en cada dibujo")
        m:actualizar(1 / 60, { saltar = true })
        pintar.mundo(m)
        esperar(#tocados == 1, "el intento de saltar en el aire no suena")
        morir()
        esperar(#tocados == 2 and tocados[2] ~= tocados[1], "morir suena distinto al salto")

        pulsada = true
        pintar.mundo(m)
        esperar(next(activas) == nil, "M también corta los sonidos en curso")
        morir()
        pulsada = false
        pintar.mundo(m)
        esperar(#tocados == 2, "mantener M no reactiva ni encola el sonido de muerte")
        pulsada = true
        pintar.mundo(m)
        pulsada = false
        for _ = 1, 120 do m:actualizar(1 / 60, {}) end
        m:actualizar(1 / 60, { saltar = true })
        pintar.mundo(m)
        esperar(#tocados == 3 and tocados[3] == tocados[1], "una segunda pulsación habilita el salto")
        m:reiniciar()
        pintar.mundo(m)
        esperar(#tocados == 3, "reiniciar con R no cuenta como morir")
      end)
    end)
    love.audio, love.keyboard = audioReal, tecladoReal
    if not ok then error(err, 0) end
  end)

  t("R-23: al salir caminando de una plataforma, saltar no cambia la caída", function (esperar)
    local function caida(saltar)
      local dt = 1 / 60
      local m = motor.nuevo()
      local p, j = m.plataformas[2], m.jugador
      j.x, j.y = p.x + p.w - j.w, p.y - j.h
      m:actualizar(dt, {})
      esperar(j.enSuelo, "el jugador empieza sobre la plataforma")
      for _ = 1, 30 do
        m:actualizar(dt, { derecha = true })
        if not j.enSuelo then break end
      end
      esperar(j.x >= p.x + p.w and not j.enSuelo and j.vy > 0,
        "salió caminando y está cayendo sin haber saltado")
      m:actualizar(dt, { saltar = saltar })
      return j.y, j.vy
    end

    local yControl, vyControl = caida(false)
    local y, vy = caida(true)
    esperar(y == yControl and vy == vyControl, "pulsar salto en el aire no da impulso")
  end)

  t("R-17: el salto responde al primer paso y vuelve al suelo en 0,60 s", function (esperar)
    for _, dt in ipairs({ 1 / 60, 1 / 30 }) do
      local m = motor.nuevo()
      for _ = 1, 120 do m:actualizar(dt, {}) end
      local j = m.jugador
      local suelo = j.y
      m:actualizar(dt, { saltar = true })
      esperar(j.y < suelo, "sube en el mismo paso en que se pide el salto")
      local cima, pasos = j.y, 1
      while not j.enSuelo and pasos * dt < 1 do
        m:actualizar(dt, {})
        cima, pasos = math.min(cima, j.y), pasos + 1
      end
      esperar(j.enSuelo and pasos * dt <= 0.60,
        ("duración con dt=%.4f: %.3f s"):format(dt, pasos * dt))
      esperar(suelo - cima >= 90 and suelo - cima <= 108,
        ("conserva la altura útil con dt=%.4f: %.1f px"):format(dt, suelo - cima))
    end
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
    for _, dt in ipairs({ 1 / 60, 1 / 30 }) do
      local m = motor.nuevo()
      local p1, p2 = m.plataformas[2], m.plataformas[3]
      local j = m.jugador
      -- Colocado en el borde derecho de la primera, ya apoyado.
      j.x, j.y, j.vy = p1.x + p1.w - j.w, p1.y - j.h, 0
      m:actualizar(dt, {})
      esperar(sobre(m, p1), "empieza apoyado en la primera")
      local llego = false
      m:actualizar(dt, { derecha = true, saltar = true })
      for _ = 1, 120 do
        m:actualizar(dt, { derecha = true })
        if sobre(m, p2) then llego = true; break end
      end
      esperar(llego, ("el salto a la derecha llega a la segunda con dt=%.4f"):format(dt))
    end
  end)

  -- Se conserva el reparto de R-10; R-81 cambia qué suma cada moneda.
  t("R-81: el nivel reparte tres monedas y empieza con tres vidas", function (esperar)
    local m = motor.nuevo()
    esperar(#m.monedas == 3, ("se reparten tres monedas: %d"):format(#m.monedas))
    esperar(m.vidas == 3, "el marcador empieza con tres vidas")
    for _, c in ipairs(m.monedas) do
      esperar(not c.recogida, "ninguna empieza recogida")
    end
    for _, p in ipairs(m.plataformas) do
      local n = 0
      for _, c in ipairs(m.monedas) do
        if c.y + c.h == p.y and c.x >= p.x and c.x + c.w <= p.x + p.w then n = n + 1 end
      end
      esperar(n == 1, ("la plataforma de y=%d tiene %d moneda(s)"):format(p.y, n))
    end
    -- El jugador cae donde empieza: no hay ninguna debajo ni encima de él.
    for _ = 1, 200 do m:actualizar(1 / 60, {}) end
    esperar(m.vidas == 3, "aterrizar no gasta ni suma vidas")
    for _, c in ipairs(m.monedas) do
      esperar(not c.recogida, "ninguna se recoge sola")
    end
  end)

  t("R-81: tocar una moneda suma una vida, la quita y no vuelve a sumar", function (esperar)
    local m = motor.nuevo()
    local suelo = m.plataformas[1]
    local c
    for _, moneda in ipairs(m.monedas) do
      if moneda.y + moneda.h == suelo.y then c = moneda end
    end
    esperar(c ~= nil, "hay una moneda en el suelo")
    if not c then return end

    for _ = 1, 200 do m:actualizar(1 / 60, {}) end
    conGraficos(function (g)
      pintar.mundo(m)
      esperar(#monedasDibujadas(g, m) == #m.monedas, "se pintan las tres monedas")
    end)

    local hacia = c.x > m.jugador.x and { derecha = true } or { izquierda = true }
    local recogida = false
    for _ = 1, 600 do
      m:actualizar(1 / 60, hacia)
      if c.recogida then recogida = true; break end
    end
    esperar(recogida, "andando por el suelo se toca la moneda")
    esperar(m.vidas == 4, "recogerla suma una vida")

    conGraficos(function (g)
      pintar.mundo(m)
      local dibujadas = monedasDibujadas(g, m)
      esperar(#dibujadas == #m.monedas - 1, "la recogida deja de pintarse")
      for _, d in ipairs(dibujadas) do
        esperar(d ~= c, "la que se recogió no se vuelve a pintar")
      end
    end)

    -- Volver a pasar por encima no la resucita ni suma otra vez.
    local vuelta = hacia.derecha and { izquierda = true } or { derecha = true }
    for _ = 1, 60 do m:actualizar(1 / 60, vuelta) end
    for _ = 1, 60 do m:actualizar(1 / 60, hacia) end
    esperar(m.vidas == 4, "seguir tocándola no suma otra vida")
    esperar(c.recogida, "sigue recogida")
  end)

  t("R-81: andar por cada plataforma permite recoger su vida extra", function (esperar)
    local m = motor.nuevo()
    local j = m.jugador
    for i = 2, 3 do
      local p = m.plataformas[i]
      local c = monedaEncima(m, p)
      esperar(c ~= nil, ("la plataforma %d tiene moneda"):format(i - 1))
      if not c then return end
      j.x, j.y, j.vx, j.vy = p.x, p.y - j.h, 0, 0
      m:actualizar(1 / 60, {})
      esperar(j.enSuelo, ("empieza de pie en la plataforma %d"):format(i - 1))
      local antes = m.vidas
      local recogida = false
      for _ = 1, 120 do
        m:actualizar(1 / 60, { derecha = true })
        if c.recogida then recogida = true; break end
      end
      esperar(recogida, ("andando por la plataforma %d se toca su moneda"):format(i - 1))
      esperar(antes and m.vidas == antes + 1, "su moneda suma una vida")
    end
  end)

  t("R-81: caer gasta una vida, pero solo R repone las monedas", function (esperar)
    local m = motor.nuevo()
    for _ = 1, 200 do m:actualizar(1 / 60, {}) end
    local c = m.monedas[1]
    local hacia = c.x > m.jugador.x and { derecha = true } or { izquierda = true }
    for _ = 1, 600 do
      m:actualizar(1 / 60, hacia)
      if c.recogida then break end
    end
    esperar(c.recogida and m.vidas == 4, "se recogió una vida extra antes de caer")

    local antes = {}
    for i, moneda in ipairs(m.monedas) do antes[i] = moneda.recogida end
    m.jugador.y = m.altoLogico + 300
    m:actualizar(1 / 60, {})
    esperar(m.jugador.y == m.inicio.y, "caerse devuelve al inicio")
    esperar(m.vidas == 3, "caerse descuenta una vida")
    for i, moneda in ipairs(m.monedas) do
      esperar(moneda.recogida == antes[i], "caerse no devuelve las monedas al nivel")
    end

    m:actualizar(1 / 60, hacia)
    m:reiniciar()
    esperar(m.jugador.x == m.inicio.x and m.jugador.y == m.inicio.y, "R devuelve al inicio")
    conGraficos(function (g)
      pintar.mundo(m)
      local hud = marcador(g)
      esperar(hud and hud.texto == "Vidas: 3", "R devuelve el marcador a las tres iniciales")
      esperar(#monedasDibujadas(g, m) == 3, "R vuelve a mostrar las tres monedas")
    end)
    -- Repetir el recorrido por el suelo, sin caer sobre otra plataforma.
    for _ = 1, 200 do m:actualizar(1 / 60, {}) end
    for _ = 1, 600 do
      m:actualizar(1 / 60, hacia)
      if c.recogida then break end
    end
    esperar(c.recogida and m.vidas == 4, "la moneda repuesta vuelve a sumar una vida")
  end)

  t("R-81: ambos bordes permiten caer y al agotar las vidas hay que pulsar R", function (esperar)
    for _, entrada in ipairs({ { izquierda = true }, { derecha = true } }) do
      local m = motor.nuevo()
      local j, suelo = m.jugador, m.plataformas[1]
      for restantes = 2, 0, -1 do
        j.x = entrada.derecha and suelo.x + suelo.w - j.w or suelo.x
        for _ = 1, 120 do m:actualizar(1 / 60, {}) end
        esperar(j.enSuelo, "el jugador empieza junto al borde del suelo")
        local sinRecorte = true
        for _ = 1, 300 do
          m:actualizar(1 / 60, entrada)
          sinRecorte = sinRecorte and j.y + j.h <= m.altoLogico
          if m.vidas == restantes then break end
        end
        esperar(sinRecorte, "la caída termina antes de recortar al personaje")
        esperar(m.vidas == restantes and j.x == m.inicio.x and j.y == m.inicio.y,
          "caer por el hueco quita una sola vida y devuelve al inicio")
      end
      m:actualizar(1 / 60, { derecha = true, saltar = true })
      esperar(m.vidas == 0 and j.x == m.inicio.x and j.y == m.inicio.y,
        "con cero vidas no se juega ni se baja a números negativos")
      conGraficos(function (g)
        pintar.mundo(m)
        local hud = marcador(g)
        esperar(hud and hud.texto == "Vidas: 0 · R reinicia", "el cero indica cómo volver a jugar")
      end)
      m:reiniciar()
      m:actualizar(1 / 60, { derecha = true })
      esperar(m.vidas == 3 and j.x > m.inicio.x, "R recupera las vidas y permite volver a moverse")
    end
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
      local suelo, plataformas, jugador = objetosDelMundo(g, m)
      esperar(suelo ~= nil, "se pinta el suelo")
      esperar(#plataformas == 2, "se pintan las dos plataformas")
      esperar(jugador ~= nil, "se pinta el jugador")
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
    esperar(suelo.x == 48 and suelo.y == 500 and suelo.w == 864,
      "el suelo y los huecos del mundo no dependen de la ventana")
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

  -- El marcador va en píxeles de pantalla, por encima del panel (que
  -- empieza en y=50) y fuera del aviso de recarga (que va en x=14, y=34).
  t("R-81: el marcador de vidas se ve desde el principio y al redimensionar", function (esperar)
    local m = motor.nuevo(960, 540)
    local x, y
    conGraficos(function (g)
      pintar.mundo(m)
      local hud = marcador(g)
      esperar(hud ~= nil, "desde el principio se pinta el marcador")
      if not hud then return end
      esperar(hud.texto == "Vidas: 3", ("empieza en tres vidas: %s"):format(hud.texto))
      esperar(hud.escala == 1, "sin la escala del mundo")
      esperar(hud.y > 24 and hud.y < 50, "en el carril de arriba, antes del panel")
      esperar(hud.x > 14, "fuera del aviso de recarga, que se pinta en x=14")
      x, y = hud.x, hud.y
    end)

    -- `main.lua` solo cambia estas dos medidas al redimensionar, y TAB solo
    -- esconde el panel: el marcador no depende de ninguna de las dos cosas.
    m.ancho, m.alto = 350, 350
    conGraficos(function (g)
      pintar.mundo(m)
      local hud = marcador(g)
      esperar(hud ~= nil, "sigue pintándose en una ventana pequeña")
      if not hud then return end
      esperar(hud.x == x and hud.y == y, "no se mueve ni se encoge al redimensionar")
      esperar(hud.escala == 1, "sigue en píxeles de pantalla")
      esperar(dentroDe(hud, 350, 350), "el texto completo cabe en la ventana pequeña")
    end)

    for _, vista in ipairs({ { 120, 350 }, { 60, 40 } }) do
      m.ancho, m.alto = vista[1], vista[2]
      conGraficos(function (g)
        pintar.mundo(m)
        local hud = marcador(g)
        esperar(hud and dentroDe(hud, m.ancho, m.alto),
          ("el marcador completo cabe a %dx%d"):format(m.ancho, m.alto))
        esperar(hud and hud.y + hud.h <= g.textos[1].y,
          "el marcador de la ventana angosta no pisa la ayuda")
      end)
    end
    m.ancho, m.alto = 350, 350

    -- Recoger una moneda cambia el número, no la posición.
    for _ = 1, 200 do m:actualizar(1 / 60, {}) end
    for _ = 1, 600 do
      m:actualizar(1 / 60, { derecha = true })
      if m.vidas == 4 then break end
    end
    conGraficos(function (g)
      pintar.mundo(m)
      local hud = marcador(g)
      esperar(hud ~= nil, "el marcador sigue ahí después de recoger")
      if not hud then return end
      esperar(hud.texto == "Vidas: 4", ("suma una vida en el marcador: %s"):format(hud.texto))
      esperar(hud.x == x and hud.y == y and hud.escala == 1, "no se mueve al sumar")
    end)
  end)
end
