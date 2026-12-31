# Shwaskar API

REST backend in Go: a modular monolith with Clean Architecture. Sprint 1 covers sign-in, accounts, clinics and patients.

## Run

Needs Go 1.27.5 (an older Go 1.21+ downloads it by itself) and PostgreSQL 14 or later.

```sh
cd backend
cp .env.example .env      # set DATABASE_URL and JWT_SECRET (32 or more characters)
createdb shwaskar
go run ./cmd/seed         # demo clinics and accounts; refuses to run in production
go run ./cmd/api          # applies the migrations and listens on :8000
```

Demo accounts, all with the password `demo1234`:

| Email | Role | Clinic |
|---|---|---|
| `sita@shwaskar.local` | health worker | Ghandruk Health Post |
| `ghandruk.admin@shwaskar.local` | clinic admin | Ghandruk Health Post |
| `dr.sharma@shwaskar.local` | specialist | Western Regional Hospital |
| `inactive@shwaskar.local` | deactivated health worker | Ghandruk Health Post |

For a super admin, set `BOOTSTRAP_ADMIN_EMAIL` and `BOOTSTRAP_ADMIN_PASSWORD` before starting the API.

## Structure

```text
cmd/api, cmd/seed          start the server; demo data
migrations/                SQL schema for the whole project, applied at startup
internal/
  presentation/http/       controller, dto, middleware, response, router
  application/             identity, patient; common (role checks, audit log)
  domain/                  identity, patient; shared (Actor, roles, errors, validation)
  infrastructure/          postgres, security, config, database
  app/                     connects everything
```

- `domain` imports only the standard library and other `domain` packages.
- `application` imports only `domain` and other application modules.
- `presentation` and `infrastructure` do not import each other. Only `app` and `cmd` create infrastructure.
- A module uses another module through its service, never through its repository.
- Controllers contain no SQL, medical rules or permission checks. Only DTOs have `json` tags.

Never edit a migration that was applied; add a new file.

## API

Base path `/api/v1`. Send `Authorization: Bearer <accessToken>` except to the public endpoints.

| Method | Path | Who |
|---|---|---|
| GET | `/health` | public |
| POST | `/auth/login`, `/auth/refresh`, `/auth/logout` | public |
| GET, PATCH | `/auth/me` | any role |
| POST | `/auth/change-password` | any role |
| GET, POST | `/patients` | clinic staff |
| GET, PUT, DELETE | `/patients/{id}` | clinic staff |
| GET | `/admin/clinics` | admins |
| POST | `/admin/clinics` | super admin |
| GET, POST | `/admin/users` | admins |
| POST | `/admin/users/{id}/activate`, `/deactivate`, `/reset-password`, `/revoke-tokens` | admins |

- Access tokens last 15 minutes, refresh tokens 30 days. Each refresh returns a new refresh token.
- An account is signed in on one device at a time. Five wrong passwords lock it for 5 minutes.
- Clients make patient IDs (UUIDs), so sending the same patient again is safe. An edit of an older version gets 409
  `VERSION_CONFLICT`.
- Sign-ins, views and changes are written to `audit_logs`.
