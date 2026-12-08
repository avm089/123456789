# GPT-AI Android backend

This Node.js service exposes the 15 upstream adapters at `/chat/v1` through `/chat/v15`.

## Run
- Node.js 18+
- From this directory: `npm install`, then `npm start`
- Set the hosting platform's port automatically via `PORT`.

## Optional secrets
Configure keys as server-side environment variables only (never in the APK or public client):
- `POLLINATIONS_API_KEY` (or `V10_API_KEY`) for v1
- `OPENROUTER_API_KEY` for v2
- `FREEDOMGPT_API_KEY` (or `FGPT_API_KEY`) for v7
- `AIRFORCE_API_KEY` for v12

Some adapters in the upstream project use public/third-party web endpoints without a configurable key. Those endpoints may change, impose limits, require cookies/session tokens, or become unavailable. Successful compilation does not prove that all providers are online. Test each route after deployment.

## Android
In the app's backend address field, enter this service's HTTPS base URL (no trailing slash and no `/chat/vN` suffix).
