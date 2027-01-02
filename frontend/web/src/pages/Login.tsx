import { Navigate, useLocation } from 'react-router'
import { useAuth } from '../auth/context'
import { SignInForm } from '../auth/SignInForm'
import { usePageTitle } from '../components/states'
import { canOpen, homeFor } from '../lib/roles'
import { Lungs } from '../components/Banner'
import { LanguageSwitch } from '../components/LanguageSwitch'
import { t } from '../lib/i18n'

export function Login() {
  usePageTitle(t('Sign in'))
  const { user, notice } = useAuth()
  const from = (useLocation().state as { from?: string } | null)?.from
  if (user) {
    const back = from && from !== '/' && canOpen(user.role, from) ? from : (homeFor(user.role) ?? '/')
    return <Navigate to={back} replace />
  }
  return (
    <main className="login">
      <div className="login-hero">
        <span className="wordmark">
          <img src="/logo.png" alt="" width="40" height="40" />
          Shwaskar
        </span>
        <Lungs />
        <div>
          <h1>{t('Lung-sound screening and referral')}</h1>
          <p>{t('For specialists who answer referrals and administrators who run the clinics.')}</p>
        </div>
      </div>
      <div className="login-form">
        <LanguageSwitch />
        <h2>{t('Sign in')}</h2>
        {notice && (
          <p className="problem" role="status">
            {notice}
          </p>
        )}
        <SignInForm />
        <p className="small">
          {t(
            'Accounts are made by your clinic administrator, who can also reset a forgotten password. Health workers use the mobile app.',
          )}
        </p>
      </div>
    </main>
  )
}
