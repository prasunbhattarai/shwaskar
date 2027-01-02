export function Avatar({ name }: { name: string }) {
  const words = name
    .replace(/^Dr\.?\s+/i, '')
    .trim()
    .split(/\s+/)
  const parts = words.length > 1 ? [words[0]!, words[words.length - 1]!] : words
  const letters = parts.map((w) => new Intl.Segmenter('ne').segment(w)[Symbol.iterator]().next().value?.segment ?? '')
  return (
    <span className="avatar" aria-hidden="true">
      {letters.join('').toLocaleUpperCase()}
    </span>
  )
}
