# Shwaskar website

The web portal for admins and specialists, in React and TypeScript with Vite. It was moved over from the earlier prototype and cut down to Sprint 1.

| Page | Who sees it |
|---|---|
| Sign in | Everyone |
| Users: list, create, reset password, sign out everywhere, deactivate and activate | System admin, clinic admin |
| Clinics: list, create | System admin |
| Account: details and password | Everyone who is signed in |

Health workers use the phone app. If they sign in here, the site tells them so. The site is in English and Nepali.

## Run it

You need Node.js 24 and the [backend](../../backend/README.md) running on port 8000.

```
npm install
npm run dev
```

Open http://localhost:5173. Vite passes `/api` to `http://127.0.0.1:8000`. To use another address, put `SHWASKAR_API=http://host:port` in `.env.local`.

## Check and build

```
npm run lint
npm run build
```

The finished site is written to `dist/`. Serve it from the same address as the API, as in `nginx.example.conf`. The `Dockerfile` builds an nginx image that does this; inside Docker the API must be reachable as `api:8000`.

## Folders

| Folder | What is in it |
|---|---|
| `src/api` | API client, session and queries |
| `src/auth` | Sign-in state and form |
| `src/components` | Shared parts such as the page shell and dialogs |
| `src/lib` | Roles, formatting and Nepali text |
| `src/pages` | One file for each page |
