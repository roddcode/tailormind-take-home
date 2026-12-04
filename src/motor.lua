--[[
  El motor del juego: física, colisiones y estado. **Lua puro**.

  Aquí no se llama a `love.*` a propósito. Todo lo que decide qué pasa vive en
  este fichero, y por eso se puede probar sin abrir una ventana: `love . --test`
  corre los tests contra este módulo en medio segundo.

  Lo que pinta está en `pintar.lua`. Si te ves llamando a love.graphics desde
  aquí, casi seguro que la lógica se está mezclando con el dibujo.
]]

local motor = {}
motor.__index = motor

local GRAVEDAD_SUBIDA = 1800  -- px/s²
local GRAVEDAD_CAIDA = 3000   -- px/s²
local VELOCIDAD = 260        -- px/s en horizontal
local IMPULSO = 620          -- px/s al saltar

-- El mundo mide siempre lo mismo; la ventana no. `m.ancho` y `m.alto` son el
-- tamaño físico de la ventana, y `m.anchoLogico` y `m.altoLogico` el del mapa.
-- El dibujo encaja el mapa en la ventana, así que encogerla no recorta nada.
local ANCHO_MUNDO = 960
local ALTO_MUNDO = 540
local HUECO_BORDE = 48
local LADO_MONEDA = 16
local VIDAS_INICIALES = 3

--- Un mundo nuevo, con su suelo y sus plataformas.
function motor.nuevo(ancho, alto)
  local m = setmetatable({}, motor)
  m.ancho, m.alto = ancho or ANCHO_MUNDO, alto or ALTO_MUNDO
  m.anchoLogico, m.altoLogico = ANCHO_MUNDO, ALTO_MUNDO
  m.jugador = { x = 80, y = 100, vx = 0, vy = 0, w = 28, h = 36, enSuelo = false }
  m.plataformas = {
    { x = HUECO_BORDE, y = m.altoLogico - 40, w = m.anchoLogico - 2 * HUECO_BORDE, h = 40 },
    -- Cada escalón sube 90 px: el salto llega a unos 107 (IMPULSO² / 2·GRAVEDAD_SUBIDA),
    -- así que con más de eso la plataforma se ve pero no se alcanza.
    { x = 220, y = m.altoLogico - 130, w = 180, h = 18 },
    { x = 480, y = m.altoLogico - 220, w = 200, h = 18 },
  }
  m.inicio = { x = m.jugador.x, y = m.jugador.y }

  -- Tres monedas quietas: una en el suelo y una encima de cada plataforma.
  m.monedas = {
    { x = 700, y = m.plataformas[1].y - LADO_MONEDA, w = LADO_MONEDA, h = LADO_MONEDA, recogida = false },
    { x = 300, y = m.plataformas[2].y - LADO_MONEDA, w = LADO_MONEDA, h = LADO_MONEDA, recogida = false },
    { x = 570, y = m.plataformas[3].y - LADO_MONEDA, w = LADO_MONEDA, h = LADO_MONEDA, recogida = false },
  }
  m.vidas = VIDAS_INICIALES
  return m
end

local function solapan(a, b)
  return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

--- El editor no cambia las piezas originales ni puede tapar la aparición.
function motor:admitePlataforma(p, guardadas)
  local suelo = self.plataformas[1]
  if p.w < 16 or p.h < 16 or p.x < suelo.x or p.x + p.w > suelo.x + suelo.w
    or p.y < 0 or p.y + p.h > suelo.y then return false end
  local j, inicio = self.jugador, self.inicio
  if solapan(p, { x = inicio.x, y = inicio.y, w = j.w, h = j.h }) then return false end
  if not guardadas and solapan(p, j) then return false end
  for _, otra in ipairs(guardadas or self.plataformas) do
    if solapan(p, otra) then return false end
  end
  for _, c in ipairs(self.monedas) do
    if solapan(p, c) then return false end
  end
  return true
end

local function recolocar(m)
  local j = m.jugador
  j.x, j.y, j.vx, j.vy, j.enSuelo = m.inicio.x, m.inicio.y, 0, 0, false
end

--- Un paso de simulación. `entrada` es { izquierda, derecha, saltar }.
function motor:actualizar(dt, entrada)
  local j = self.jugador
  entrada = entrada or {}
  self.eventoSonido = nil
  if self.vidas == 0 or (self.editor and self.editor.activo) then return self end

  j.vx = 0
  if entrada.izquierda then j.vx = -VELOCIDAD end
  if entrada.derecha then j.vx = VELOCIDAD end
  if entrada.saltar and j.enSuelo then
    j.vy = -IMPULSO
    j.enSuelo = false
    self.eventoSonido = "salto"
  end

  local gravedad = j.vy < 0 and GRAVEDAD_SUBIDA or GRAVEDAD_CAIDA
  j.vy = j.vy + gravedad * dt

  -- Se mueve un eje cada vez: así una colisión en X no se come la de Y, que es
  -- de donde salen los bugs de atravesar esquinas.
  j.x = j.x + j.vx * dt
  for _, p in ipairs(self.plataformas) do
    if solapan(j, p) then
      if j.vx > 0 then j.x = p.x - j.w elseif j.vx < 0 then j.x = p.x + p.w end
    end
  end

  j.y = j.y + j.vy * dt
  j.enSuelo = false
  for _, p in ipairs(self.plataformas) do
    if solapan(j, p) then
      if j.vy > 0 then
        j.y = p.y - j.h
        j.vy = 0
        j.enSuelo = true
      elseif j.vy < 0 then
        j.y = p.y + p.h
        j.vy = 0
      end
    end
  end

  -- No se sale por los lados del mundo, aunque la ventana sea más pequeña.
  if j.x < 0 then j.x = 0 end
  if j.x + j.w > self.anchoLogico then j.x = self.anchoLogico - j.w end

  -- Cada moneda se recoge una vez y da una vida extra.
  for _, c in ipairs(self.monedas) do
    if not c.recogida and solapan(j, c) then
      c.recogida = true
      self.vidas = self.vidas + 1
    end
  end

  -- La caída cuesta una vida antes de que el personaje salga de la pantalla.
  if j.y + j.h >= self.altoLogico then
    self.vidas = self.vidas - 1
    recolocar(self)
    self.eventoSonido = "muerte"
  end

  return self
end

function motor:reiniciar()
  recolocar(self)
  self.eventoSonido = nil
  for _, c in ipairs(self.monedas) do c.recogida = false end
  self.vidas = VIDAS_INICIALES
end

return motor
