# GK Circle - Project Rules (Expanded & Mandatory)

These rules are **compulsory** for every developer and AI assistant contributing to GK Circle.
They are enforced via automated checks (CI), code reviews, and monitoring tools.

## Core Mandatory Rules

1. Design & Reusable Components (MUST)
   - All UI must follow the global design system (colors, spacing, typography, animations).
   - Implement UI elements as reusable components (Card, Button, Select, Textbox, Avatar, Modal, etc.).
   - No duplicated UI logic. Reuse existing components; extend them if necessary.
   - Global styles live in `tailwind.config.js` or `ThemeProvider`.
   - Accessibility (a11y) is mandatory â€” color contrast, ARIA labels, and keyboard navigation.

2. Global Error System (MUST)
   - Centralized error logging: every error (frontend/backend) must be recorded in `error_logs` and structured logs.
   - Backend: use `errorHandler` middleware to capture, log, and persist errors.
   - Frontend: use `ErrorBoundary` and `sendClientError` to report client errors.
   - Show user-friendly messages in the UI; never expose stack traces to end users.
   - Console logs must still contain full error details in development.

3. No Placeholder or Fake Data (MUST)
   - Never use fake/hardcoded defaults (e.g., `test@example.com`, `PLACEHOLDER`, `TODO`) in production code.
   - Required DB values must be validated with `assertPresent(value, message)`.
   - If a required value is missing, the code must throw an error and log context â€” do not silently fallback.

4. Root-Cause First, No Suppression (MUST)
   - Developers must investigate the root cause of errors before applying fixes.
   - Error handling should include input validation, context logging, and actionable messages.
   - Suppressing errors by commenting out code, inserting fake values, or hiding stack traces is forbidden.
   - If an error cannot be resolved, tag it, log detailed context, and escalate.

5. Automated Testing with Playwright (MUST)
   - Critical user flows and UI components must have Playwright E2E tests.
   - Playwright tests run in CI; failure blocks merges to `main`.
   - Use snapshots to detect unintended UI changes.

6. Security & Privacy (MUST)
   - Passwords stored only with strong hashing (bcrypt or argon2).
   - JWT secrets and other secrets stored in environment variables, never in code.
   - Sanitize inputs to prevent SQL injection and XSS.
   - Logs must redact sensitive information (passwords, tokens).
   - Implement GDPR features (data export/deletion) where applicable.

7. Code Quality & Style (MUST)
   - ESLint + Prettier config enforced in CI.
   - Meaningful commit messages and PR descriptions required.
   - Unit tests for business logic; coverage thresholds enforced (recommended 80%+).

8. CI/CD Enforcement (MUST)
   - CI pipeline runs lint, unit tests, and Playwright tests.
   - No direct pushes to `main`; PR with approvals required.
   - Staging environment must mirror production for integration tests.

9. Documentation (MUST)
   - Each module/component must include a README or Storybook entry.
   - API endpoints documented with request/response examples.
   - Database migrations documented and committed.

10. Monitoring & Observability (MUST)
   - Structured logging via `winston` or `pino`.
   - Expose `/healthz` and basic metrics (uptime, request rate, error rate).
   - Admin dashboard must display errors, response times, and active sessions.

## Additional Recommended Rules (Should follow unless exceptional)

- Performance: index DB columns used in queries; use Redis for hot data; keep API latencies < 500ms where possible.
- Scalability: design services to be stateless; use Redis Pub/Sub for Socket.IO scaling.
- Feature Flags: use config-managed feature flags for safe rollouts.
- Branching: `main` (stable), `dev` (integration), feature branches for work. PR reviews required.
- Runbooks: create remediation runbooks for common errors (DB down, cache miss storms, memory leaks).

## Enforcement & Automation

- Add `PROJECT_RULES.md` to the repo root and require team acknowledgment for access to `main` merges.
- CI checks: ESLint, unit tests, Playwright tests, "no-placeholder" scan (script scanning for suspicious patterns).
- Monitoring: critical errors trigger alerts (Slack/email) and create high-priority tickets.

## Developer Responsibility

- When fixing bugs: document root cause, steps taken, and add regression tests.
- Keep dependencies up to date; apply security patches promptly.
- Respect privacy and do not log PII in plaintext.

## Contact & Escalation

- Critical issues must be reported to the on-call engineer and super admin via configured alert channels.
- Non-critical issues should be logged and assigned in the issue tracker.

---
End of rules.
