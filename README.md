GK Circle - Rules & Enforcement Package

Files added:
- PROJECT_RULES.md
- docs/runbooks.md (not included here, add if required)
- backend/src/utils/assert.js
- backend/src/utils/logger.js
- backend/src/middlewares/errorHandler.js
- backend/db/init_extended.sql
- frontend/src/components/ErrorBoundary.js
- frontend/src/services/errorService.js
- playwright.config.ts
- tests/home.spec.ts
- .github/workflows/ci.yml

Next steps:
1. Review files and adapt paths in your codebase.
2. Add backend/db/pool.js (pg Pool) and wire errorHandler into Express app.
3. Wrap frontend root with ErrorBoundary and set NEXT_PUBLIC_API_URL.
4. Install Playwright and run tests locally: npx playwright test
