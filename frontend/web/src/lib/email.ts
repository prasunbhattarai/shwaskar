export function isEmail(text: string): boolean {
  const s = text.trim()
  return s.length <= 254 && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(s)
}
