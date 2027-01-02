import { lang, switchLanguage } from '../lib/i18n'

const names = { en: 'English', ne: 'नेपाली' } as const

export function LanguageSwitch() {
  return (
    <div className="lang" role="group" aria-label="Language / भाषा">
      {(['en', 'ne'] as const).map((l) => (
        <button
          key={l}
          type="button"
          lang={l}
          aria-pressed={lang === l}
          onClick={() => l !== lang && switchLanguage(l)}
        >
          {names[l]}
        </button>
      ))}
    </div>
  )
}
