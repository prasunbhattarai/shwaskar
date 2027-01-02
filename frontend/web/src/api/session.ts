import type { Tokens } from './types'

const KEY = 'shwaskar.session'

export type Session = Pick<Tokens, 'accessToken' | 'refreshToken'>

function read(): Session | null {
  try {
    const s = JSON.parse(sessionStorage.getItem(KEY) ?? 'null') as Session | null
    return s?.accessToken && s.refreshToken ? s : null
  } catch {
    return null
  }
}

let current = read()

const channel = 'BroadcastChannel' in globalThis ? new BroadcastChannel('shwaskar.tokens') : null
channel?.addEventListener('message', (e: MessageEvent<{ used: string; next: Session }>) => {
  if (current?.refreshToken === e.data.used) store(e.data.next)
})

function store(s: Session | null) {
  current = s
  if (s) sessionStorage.setItem(KEY, JSON.stringify({ accessToken: s.accessToken, refreshToken: s.refreshToken }))
  else sessionStorage.removeItem(KEY)
}

export const session = {
  get: () => current,
  set: store,
  clear: () => store(null),
  rotate(used: string, next: Session) {
    store(next)
    channel?.postMessage({ used, next: { accessToken: next.accessToken, refreshToken: next.refreshToken } })
  },
}
