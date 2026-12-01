// Where the server's inventory keeps its pictures (client/nui.lua sends it, from kq_link).
export interface ImageSource { path: string; ext: string; items: Record<string, string> }

let source: ImageSource = { path: '', ext: 'png', items: {} }
const listeners = new Set<() => void>()

if (typeof window !== 'undefined') {
  window.addEventListener('message', ({ data }) => {
    if (data?.action !== 'images' || !data.data) return
    const d = data.data
    source = { path: String(d.path ?? ''), ext: String(d.ext || 'png'), items: d.items && !Array.isArray(d.items) ? d.items : {} }
    listeners.forEach((l) => l())
  })
}

export const imageSource = () => source
export function subscribeImages(fn: () => void) {
  listeners.add(fn)
  return () => { listeners.delete(fn) }
}

function urls(s: ImageSource, name: string): string[] {
  const own = s.items[name]
  const out: string[] = []
  if (own) out.push(/^[\w-]+:\/\//.test(own) || own.startsWith('data:') ? own : s.path ? s.path + own : '')
  if (s.path) out.push(`${s.path}${name}.${s.ext}`)
  return out.filter(Boolean)
}

/** Every address worth trying, best first. */
export function candidates(s: ImageSource, item: string | undefined, type: string): string[] {
  if (type === 'nothing' || type === 'event') return []
  const names = type === 'money' ? [item ?? '', 'money', 'cash'] : [item ?? '']
  return [...new Set(names.filter(Boolean).flatMap((n) => urls(s, n)))]
}
