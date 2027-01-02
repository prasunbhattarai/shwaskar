import { useEffect, type ReactNode } from 'react'
import { ApiError } from '../api/client'
import { t } from '../lib/i18n'

export function usePageTitle(title: string) {
  useEffect(() => {
    document.title = `${title} | Shwaskar`
  }, [title])
}

export const Loading = () => (
  <p className="loading" role="status">
    {t('Loading…')}
  </p>
)

export function ErrorNote({ error, onRetry }: { error: unknown; onRetry?: () => void }) {
  const known = error instanceof ApiError
  return (
    <div className="problem" role="alert">
      <p>{known ? t(error.message) : t('Something went wrong on this page.')}</p>
      {known &&
        error.details.map((d) => (
          <p key={d.field + d.issue}>
            {d.field}: {d.issue}
          </p>
        ))}
      {onRetry && (
        <button type="button" className="btn plain" onClick={onRetry}>
          {t('Try again')}
        </button>
      )}
      {known && error.requestId && <p className="small">{t('Reference for support: {id}', { id: error.requestId })}</p>}
    </div>
  )
}

export function Loaded<T>({
  query,
  children,
}: {
  query: { data: T | undefined; error: unknown; refetch: () => unknown }
  children: (data: T) => ReactNode
}) {
  if (query.data === undefined) {
    if (query.error) return <ErrorNote error={query.error} onRetry={() => query.refetch()} />
    return <Loading />
  }
  return (
    <>
      {query.error ? (
        <p className="stale" role="status">
          {t('Could not refresh. This may be out of date.')}{' '}
          <button type="button" className="link" onClick={() => query.refetch()}>
            {t('Try again')}
          </button>
        </p>
      ) : null}
      {children(query.data)}
    </>
  )
}
