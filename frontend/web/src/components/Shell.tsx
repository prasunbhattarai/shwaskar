import { NavLink, Outlet } from 'react-router'
import { useUser } from '../api/queries'
import { useAuth } from '../auth/context'
import { areasFor, roleName } from '../lib/roles'
import { Avatar } from './Avatar'
import { Icon } from './Icon'
import { LanguageSwitch } from './LanguageSwitch'
import { t } from '../lib/i18n'

export function Shell() {
  const { signOut } = useAuth()
  const user = useUser()
  return (
    <div className="shell">
      <a className="skip" href="#main">
        {t('Skip to content')}
      </a>
      <header className="rail">
        <span className="wordmark">
          <img src="/logo.png" alt="" width="40" height="40" />
          Shwaskar
        </span>
        <nav aria-label={t('Main')}>
          {areasFor(user.role).map((a) => (
            <NavLink key={a.path} to={a.path}>
              <span className="pill">
                <Icon name={a.icon} />
              </span>
              {a.label}
            </NavLink>
          ))}
        </nav>
        <div className="rail-foot">
          <LanguageSwitch />
          <div className="who">
            <NavLink to="/account" aria-label={`${user.displayName}, ${t('Account')}`}>
              <Avatar name={user.displayName} />
              <span className="who-name">
                {user.displayName}
                <span className="sub">{roleName[user.role]}</span>
              </span>
            </NavLink>
            <button
              type="button"
              className="icon-btn"
              aria-label={t('Sign out')}
              title={t('Sign out')}
              onClick={signOut}
            >
              <Icon name="signOut" />
            </button>
          </div>
        </div>
      </header>
      <main id="main" tabIndex={-1}>
        <Outlet />
      </main>
    </div>
  )
}
