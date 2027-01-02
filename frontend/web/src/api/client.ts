import { session } from './session'
import type { Tokens } from './types'

const BASE = '/api/v1'

export interface FieldIssue {
  field: string
  issue: string
}

export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
    readonly details: FieldIssue[] = [],
    readonly requestId = '',
    readonly retryAfterMinutes = 0,
  ) {
    super(message)
  }
}

export type SessionEnd = 'expired' | 'deactivated' | 'elsewhere'
let onSessionEnd: (why: SessionEnd) => void = () => {}
export function setSessionEndHandler(fn: (why: SessionEnd) => void) {
  onSessionEnd = fn
}

interface Options {
  method?: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE'
  body?: unknown
  signal?: AbortSignal
}

async function send(path: string, { method = 'GET', body, signal }: Options, token?: string): Promise<Response> {
  const headers: Record<string, string> = { 'X-Client-Platform': 'web' }
  if (body !== undefined) headers['Content-Type'] = 'application/json'
  if (token) headers.Authorization = `Bearer ${token}`
  let res: Response
  try {
    res = await fetch(BASE + path, {
      method,
      headers,
      signal,
      body: body === undefined ? undefined : JSON.stringify(body),
    })
  } catch (e) {
    if (signal?.aborted) throw e
    throw new ApiError(0, 'NETWORK', 'Cannot reach the server. Check the internet connection.')
  }
  if (!res.ok) throw await toError(res)
  return res
}

async function toError(res: Response): Promise<ApiError> {
  try {
    const { error } = (await res.json()) as {
      error: { code: string; message: string; details?: FieldIssue[]; requestId?: string; retryAfterMinutes?: number }
    }
    return new ApiError(res.status, error.code, error.message, error.details, error.requestId, error.retryAfterMinutes)
  } catch {
    return new ApiError(res.status, 'BAD_RESPONSE', `The server did not answer properly (HTTP ${res.status}).`)
  }
}

async function unwrap<T>(res: Response): Promise<T> {
  try {
    return ((await res.json()) as { data: T }).data
  } catch {
    throw new ApiError(res.status, 'BAD_RESPONSE', 'The server sent an answer that could not be read.')
  }
}

let refreshing: Promise<string> | null = null

function refresh(): Promise<string> {
  refreshing ??= (async () => {
    const used = session.get()?.refreshToken
    if (!used) throw new ApiError(401, 'INVALID_REFRESH_TOKEN', 'Please sign in again.')
    const { tokens } = await unwrap<{ tokens: Tokens }>(
      await send('/auth/refresh', { method: 'POST', body: { refreshToken: used } }),
    )
    if (session.get()?.refreshToken === used) session.rotate(used, tokens)
    return tokens.accessToken
  })().finally(() => {
    refreshing = null
  })
  return refreshing
}

function endIfOver(e: unknown) {
  if (!(e instanceof ApiError)) return
  if (e.code === 'ACCOUNT_DEACTIVATED') onSessionEnd('deactivated')
  else if (e.code === 'SIGNED_IN_ELSEWHERE') onSessionEnd('elsewhere')
  else if (e.status === 401) onSessionEnd('expired')
}

async function authorised(path: string, options: Options): Promise<Response> {
  const token = session.get()?.accessToken
  try {
    return await send(path, options, token)
  } catch (e) {
    if (!(e instanceof ApiError) || e.status !== 401) {
      endIfOver(e)
      throw e
    }
  }
  try {
    const now = session.get()?.accessToken
    return await send(path, options, now && now !== token ? now : await refresh())
  } catch (e) {
    endIfOver(e)
    throw e
  }
}

export async function api<T>(path: string, options: Options = {}): Promise<T> {
  return unwrap<T>(await authorised(path, options))
}

export async function apiPublic<T>(path: string, body: unknown): Promise<T> {
  return unwrap<T>(await send(path, { method: 'POST', body }))
}
