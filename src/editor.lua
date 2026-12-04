local editor = {}
local ARCHIVO = "nivel-editor.txt"

-- Cada guardado es un registro completo. Si una escritura se interrumpe,
-- el registro anterior sigue disponible y nunca se aplica un mapa a medias.
local function leer(m, base, linea)
  local cuerpo = linea:match("^%[(.*)%]$")
  if not cuerpo then return end
  local plataformas = {}
  for i = 1, base do plataformas[i] = m.plataformas[i] end
  if cuerpo == "" then return plataformas end
  for campo in (cuerpo .. ";"):gmatch("([^;]*);") do
    local x, y, w, h = campo:match("^(%d+),(%d+),(%d+),(%d+)$")
    if not x then return end
    local p = { x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h) }
    if not m:admitePlataforma(p, plataformas) then return end
    plataformas[#plataformas + 1] = p
  end
  return plataformas
end

local function iniciar(m)
  local base = #m.plataformas
  local datos = love.filesystem.read(ARCHIVO)
  if datos then
    for linea in datos:gmatch("([^\n]+)\n") do
      m.plataformas = leer(m, base, linea) or m.plataformas
    end
  end
  m.editor = { base = base, activo = false }
  return m.editor
end

local function guardar(m, e)
  local filas = {}
  for i = e.base + 1, #m.plataformas do
    local p = m.plataformas[i]
    filas[#filas + 1] = ("%d,%d,%d,%d"):format(p.x, p.y, p.w, p.h)
  end
  local ok = love.filesystem.append(ARCHIVO, "\n[" .. table.concat(filas, ";") .. "]\n")
  e.aviso = ok and "Nivel guardado" or "No se pudo guardar el nivel"
end

function editor.actualizar(m, escala, ox, oy, bloqueado)
  local e = m.editor or iniciar(m)
  local f2, f3 = love.keyboard.isDown("f2"), love.keyboard.isDown("f3")
  local alternar, guardarAhora = f2 and not e.f2, f3 and not e.f3
  e.f2, e.f3 = f2, f3
  if bloqueado then e.inicio, e.borrador = nil, nil; return end
  if alternar then
    e.activo = not e.activo
    e.inicio, e.borrador, e.aviso = nil, nil, nil
  end
  if not e.activo or escala <= 0 then return end

  local px, py = love.mouse.getPosition()
  local x, y = math.floor((px - ox) / escala + 0.5), math.floor((py - oy) / escala + 0.5)
  local izq, der = love.mouse.isDown(1), love.mouse.isDown(2)
  if izq and not e.izq then e.inicio = { x = x, y = y } end
  if e.inicio then
    local a = e.inicio
    local p = { x = math.min(x, a.x), y = math.min(y, a.y), w = math.abs(x - a.x), h = math.abs(y - a.y) }
    e.borrador = p
    if not izq then
      if m:admitePlataforma(p) then
        m.plataformas[#m.plataformas + 1] = p
        e.aviso = nil
      else
        e.aviso = "No se puede dibujar ahí"
      end
      e.inicio, e.borrador = nil, nil
    end
  end
  if der and not e.der then
    for i = #m.plataformas, e.base + 1, -1 do
      local p = m.plataformas[i]
      if x >= p.x and y >= p.y and x < p.x + p.w and y < p.y + p.h then
        table.remove(m.plataformas, i)
        e.aviso = nil
        break
      end
    end
  end
  e.izq, e.der = izq, der
  if guardarAhora then guardar(m, e) end
end

return editor
