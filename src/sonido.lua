local sonido = {}

local silenciado, mAntes = false, false
local fuentes = {}
local tonos = { salto = { 480, 760, 0.11 }, muerte = { 320, 90, 0.24 } }

local function generar(desde, hasta, duracion)
  local tasa = 22050
  local total = math.floor(tasa * duracion)
  local datos = love.sound.newSoundData(total, tasa, 16, 1)
  local fase = 0
  for i = 0, total - 1 do
    local t = i / total
    fase = fase + 2 * math.pi * (desde + (hasta - desde) * t) / tasa
    datos:setSample(i, math.sin(fase) * (1 - t) * 0.25)
  end
  return love.audio.newSource(datos)
end

function sonido.actualizar(m)
  local pulsada = love.keyboard.isDown("m")
  if pulsada and not mAntes then
    silenciado = not silenciado
    if silenciado then
      for _, fuente in pairs(fuentes) do fuente:stop() end
    end
  end
  mAntes = pulsada

  local evento = m.eventoSonido
  m.eventoSonido = nil
  if not evento or silenciado then return end
  if not fuentes[evento] then fuentes[evento] = generar(unpack(tonos[evento])) end
  local fuente = fuentes[evento]
  fuente:stop()
  fuente:play()
end

return sonido
