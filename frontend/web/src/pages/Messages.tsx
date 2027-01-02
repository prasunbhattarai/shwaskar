import { Link } from 'react-router'
import { useAuth } from '../auth/context'
import { usePageTitle } from '../components/states'
import { t } from '../lib/i18n'

export function MobileOnly() {
  usePageTitle(t('Use the mobile app'))
  const { user, signOut } = useAuth()
  return (
    <main>
      <div className="card stack narrow">
        <h1>{t('Use the mobile app')}</h1>
        <p>
          {t(
            '{name}, your account is for health workers. Screenings, recordings and referrals are done in the Shwaskar app on your phone. Sign in there with the same email and password.',
            { name: user?.displayName ?? '' },
          )}
        </p>
        <p>{t('This website is for specialists and administrators.')}</p>
        <button type="button" className="btn" onClick={signOut}>
          {t('Sign out')}
        </button>
      </div>
    </main>
  )
}

export function NoAccess() {
  usePageTitle(t('No access'))
  return (
    <div className="card stack narrow">
      <h1>{t('You do not have access to this page')}</h1>
      <p>{t('Your role does not include it. Ask your administrator if you think it should.')}</p>
      <p>
        <Link to="/">{t('Go to your start page')}</Link>
      </p>
    </div>
  )
}

export function NotFound() {
  usePageTitle(t('Page not found'))
  return (
    <div className="card stack narrow">
      <h1>{t('Page not found')}</h1>
      <p>{t('The address may be wrong, or the page may have moved.')}</p>
      <p>
        <Link to="/">{t('Go to your start page')}</Link>
      </p>
    </div>
  )
}
