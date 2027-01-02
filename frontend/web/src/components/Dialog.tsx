import { useEffect, useId, useRef, type ReactNode } from 'react'

interface Props {
  title: string
  onClose: (() => void) | null
  children: ReactNode
}

export function Dialog({ title, onClose, children }: Props) {
  const ref = useRef<HTMLDialogElement>(null)
  const id = useId()

  useEffect(() => {
    const el = ref.current
    if (el && !el.open) {
      el.showModal()
      if (document.activeElement?.matches('[readonly]')) el.querySelector<HTMLElement>('input:not([readonly])')?.focus()
    }
    return () => el?.close()
  }, [])

  return (
    <dialog
      ref={ref}
      aria-labelledby={id}
      onCancel={(e) => {
        e.preventDefault()
        onClose?.()
      }}
      onKeyDown={(e) => {
        if (e.key === 'Escape') {
          e.preventDefault()
          onClose?.()
        }
      }}
    >
      <h2 id={id}>{title}</h2>
      {children}
    </dialog>
  )
}
