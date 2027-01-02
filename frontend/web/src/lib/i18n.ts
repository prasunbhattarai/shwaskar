import { ne } from './ne'

export type Lang = 'en' | 'ne'
const KEY = 'shwaskar.language'

function read(): Lang {
  try {
    return localStorage.getItem(KEY) === 'ne' ? 'ne' : 'en'
  } catch {
    return 'en'
  }
}

export const lang = read()

export function switchLanguage(to: Lang) {
  localStorage.setItem(KEY, to)
  location.reload()
}

type Values = Record<string, string | number>

export function fill(text: string, values?: Values): string {
  return values ? text.replace(/\{(\w+)\}/g, (all, k: string) => String(values[k] ?? all)) : text
}

export const t = (text: string, values?: Values) => fill(lang === 'ne' ? (ne[text] ?? text) : text, values)
