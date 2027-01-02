import type { ReactNode } from 'react'

export function Banner({ title, lead, children }: { title: string; lead?: ReactNode; children?: ReactNode }) {
  return (
    <header className="banner">
      <div className="banner-text">
        <h1>{title}</h1>
        {lead && <p>{lead}</p>}
        {children && <div className="banner-action">{children}</div>}
      </div>
      <Lungs />
    </header>
  )
}

const RINGS = Array.from({ length: 8 }, (_, i) => {
  const d = i * 1.9
  return `M${8 + d} ${35 + d}C${18 + d} ${5 + d} ${43 - d} ${35 + d} ${52 - d} 78C${62 - d} ${118 - d} ${43 - d} ${101 - d} ${21 + d / 3} ${95 - d}C${5 + d} ${91 - d} ${4 + d} 71 ${8 + d} ${35 + d}`
}).join('')

export const Lungs = () => (
  <svg className="lungs" viewBox="0 0 160 120" aria-hidden="true">
    {['translate(80 2) scale(-1 1)', 'translate(80 2)'].map((side) => (
      <g key={side} transform={side}>
        <path className="rings" d={RINGS} />
        <path className="airway" d="M2 10V41Q3 49 25 65" />
      </g>
    ))}
  </svg>
)
