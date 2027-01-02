import { createBrowserRouter, Navigate, Outlet, useLocation, useRouteError, type RouteObject } from 'react-router'
import { RouterProvider } from 'react-router/dom'
import { useAuth } from './auth/context'
import { Shell } from './components/Shell'
import { ErrorNote, Loading } from './components/states'
import { canOpen, homeFor } from './lib/roles'
import { Account } from './pages/Account'
import { Clinics } from './pages/Clinics'
import { Login } from './pages/Login'
import { MobileOnly, NoAccess, NotFound } from './pages/Messages'
import { Users } from './pages/Users'
import { t } from './lib/i18n'

function Guard() {
  const { status, user, retry } = useAuth()
  const { pathname } = useLocation()
  if (status === 'loading')
    return (
      <main>
        <Loading />
      </main>
    )
  if (status === 'unreachable')
    return (
      <main>
        <h1>Shwaskar</h1>
        <div className="problem" role="alert">
          <p>{t('Cannot reach the server. Check the internet connection.')}</p>
          <button type="button" className="btn plain" onClick={retry}>
            {t('Try again')}
          </button>
        </div>
      </main>
    )
  if (!user) return <Navigate to="/login" replace state={{ from: pathname }} />
  if (!homeFor(user.role)) return <MobileOnly />
  return <Shell key={user.id} />
}

function RoleArea() {
  const { user } = useAuth()
  const { pathname } = useLocation()
  return user && canOpen(user.role, pathname) ? <Outlet /> : <NoAccess />
}

function Home() {
  const { user } = useAuth()
  return <Navigate to={(user && homeFor(user.role)) ?? '/login'} replace />
}

function Crash() {
  return (
    <main>
      <h1>{t('This page stopped working')}</h1>
      <ErrorNote error={useRouteError()} onRetry={() => location.reload()} />
    </main>
  )
}

const routes: RouteObject[] = [
  {
    errorElement: <Crash />,
    children: [
      { path: '/login', element: <Login /> },
      {
        element: <Guard />,
        children: [
          { index: true, element: <Home /> },
          {
            element: <RoleArea />,
            children: [
              { path: '/account', element: <Account /> },
              { path: '/users', element: <Users /> },
              { path: '/clinics', element: <Clinics /> },
            ],
          },
          { path: '*', element: <NotFound /> },
        ],
      },
    ],
  },
]

const router = createBrowserRouter(routes)

export const App = () => <RouterProvider router={router} />
