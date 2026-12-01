// Sound effects. Volume and pan come from the client, which knows where things are.
let ctx: AudioContext | null = null
const buffers = new Map<string, Promise<AudioBuffer | null>>()

function context() {
  ctx = ctx ?? new AudioContext()
  if (ctx.state === 'suspended') void ctx.resume()
  return ctx
}

function load(name: string) {
  if (!buffers.has(name)) {
    buffers.set(name, fetch(`./sounds/${name}.ogg`).then((r) => r.arrayBuffer()).then((b) => context().decodeAudioData(b)).catch(() => {
      buffers.delete(name)
      return null
    }))
  }
  return buffers.get(name)!
}

// The bang has to land on the frame it happens, so it's decoded up front.
export function preload() {
  for (const n of ['snap1', 'snap2', 'snap3', 'strain', 'tear', 'rustle', 'grab', 'place', 'win', 'jackpot', 'joke', 'punchline', 'blower', 'dud', 'crown', 'tick', 'door', 'doorhover', 'doorlocked', 'doorprize']) void load(n)
}

export async function play(name: string, volume = 0.5, pan = 0) {
  if (!(volume > 0.002)) return
  const buffer = await load(name)
  if (!buffer) return
  const c = context()
  const src = c.createBufferSource()
  const gain = c.createGain()
  const panner = c.createStereoPanner()
  src.buffer = buffer
  gain.gain.value = Math.min(1, volume)
  panner.pan.value = pan
  src.connect(gain).connect(panner).connect(c.destination)
  src.start()
}

// ---------- the creaking loop while a cracker is being pulled, one per pull ----------

const loops = new Map<number, { gain: GainNode; src: AudioBufferSourceNode; seen: number }>()
const wanted = new Map<number, number>()

export async function strain(id: number, volume: number, rate = 1) {
  wanted.set(id, volume)
  const l = loops.get(id)
  if (!volume) {
    if (l) {
      l.gain.gain.linearRampToValueAtTime(0, context().currentTime + 0.04)
      l.src.stop(context().currentTime + 0.06)
      loops.delete(id)
    }
    return
  }
  if (l) {
    l.seen = Date.now()
    l.gain.gain.linearRampToValueAtTime(Math.min(1, volume), context().currentTime + 0.15)
    l.src.playbackRate.value = rate
    return
  }
  const buffer = await load('strain')
  if (!buffer || loops.has(id) || !wanted.get(id)) return
  const c = context()
  const src = c.createBufferSource()
  const gain = c.createGain()
  src.buffer = buffer
  src.loop = true
  gain.gain.value = 0
  src.connect(gain).connect(c.destination)
  gain.gain.linearRampToValueAtTime(Math.min(1, volume), c.currentTime + 0.2)
  src.start()
  loops.set(id, { gain, src, seen: Date.now() })
}

// A loop nobody is refreshing any more (the client lost sight of it) stops on its own.
if (typeof window !== 'undefined') {
  window.setInterval(() => {
    for (const [id, l] of loops) if (Date.now() - l.seen > 1500) void strain(id, 0)
  }, 500)
}
