// === p5: esfera que cambia de color según graves/medios/agudos ===
// Conecta al bridge en el mismo host; ajusta si estás en otra IP
const BRIDGE_HOST = location.hostname || '127.0.0.1'
const BRIDGE_PORT = 8081
let socket

// Niveles (0..1) suavizados en Processing
let bass = 0,
  mid = 0,
  tre = 0
let dominant = 0,
  domVal = 0

function setup() {
  createCanvas(windowWidth, windowHeight)
  noStroke()

  socket = io(`http://${BRIDGE_HOST}:${BRIDGE_PORT}`)
  socket.on('connect', () => console.log('✅ Connected to bridge'))
  socket.on('osc', onOsc)
}

function onOsc(pkt) {
  // pkt: { address: "/uv/eq" | "/uv/dominant", args: [...] }
  if (!pkt || !pkt.address) return
  if (pkt.address === '/uv/eq' && pkt.args?.length >= 3) {
    bass = pkt.args[0]
    mid = pkt.args[1]
    tre = pkt.args[2]
  } else if (pkt.address === '/uv/dominant' && pkt.args?.length >= 2) {
    dominant = pkt.args[0] | 0
    domVal = pkt.args[1]
  }
}

function draw() {
  background(0)

  // Elige color según dominante:
  // 0 = graves (morado), 1 = medios (azul), 2 = agudos (amarillo)
  let c
  if (dominant === 0) c = color(180, 80, 255) // lila/morado
  else if (dominant === 1) c = color(80, 150, 255) // azul
  else c = color(255, 230, 80) // amarillo

  // Radio reacciona levemente a la energía total
  const e = constrain(bass + mid + tre, 0, 3) / 3
  const R = lerp(80, min(width, height) * 0.35, e)

  fill(c)
  ellipse(width / 2, height / 2, R * 2, R * 2)

  // HUD de depuración
  fill(255)
  textSize(14)
  text(
    `bass: ${nf(bass, 1, 3)}   mid: ${nf(mid, 1, 3)}   tre: ${nf(
      tre,
      1,
      3
    )}   dom: ${dominant}`,
    12,
    22
  )
}

function windowResized() {
  resizeCanvas(windowWidth, windowHeight)
}
