# PowerShell script to create GK Circle files, commit, and push to remote repo.
# Save as create_gkcircle_files.ps1 and run in the repo root.
$ErrorActionPreference = "Stop"

# Helper to create directory if not exists (skip empty)
function Ensure-Dir($path) {
    if ([string]::IsNullOrWhiteSpace($path)) { return }
    if (-not (Test-Path $path)) {
        New-Item -ItemType Directory -Path $path -Force | Out-Null
    }
}

# Write file helper
function Write-File($path, $content) {
    $dir = Split-Path $path
    Ensure-Dir $dir
    $content | Out-File -FilePath $path -Encoding UTF8 -Force
    Write-Host "Wrote $path"
}

Write-Host "Creating files..."

# PROJECT_RULES.md
$projectRules = @'
# GK Circle - Project Rules (Expanded & Mandatory)

These rules are **compulsory** for every developer and AI assistant contributing to GK Circle.
They are enforced via automated checks (CI), code reviews, and monitoring tools.

## Core Mandatory Rules

1. Design & Reusable Components (MUST)
   - All UI must follow the global design system (colors, spacing, typography, animations).
   - Implement UI elements as reusable components (Card, Button, Select, Textbox, Avatar, Modal, etc.).
   - No duplicated UI logic. Reuse existing components; extend them if necessary.
   - Global styles live in `tailwind.config.js` or `ThemeProvider`.
   - Accessibility (a11y) is mandatory — color contrast, ARIA labels, and keyboard navigation.

2. Global Error System (MUST)
   - Centralized error logging: every error (frontend/backend) must be recorded in `error_logs` and structured logs.
   - Backend: use `errorHandler` middleware to capture, log, and persist errors.
   - Frontend: use `ErrorBoundary` and `sendClientError` to report client errors.
   - Show user-friendly messages in the UI; never expose stack traces to end users.
   - Console logs must still contain full error details in development.

3. No Placeholder or Fake Data (MUST)
   - Never use fake/hardcoded defaults (e.g., `test@example.com`, `PLACEHOLDER`, `TODO`) in production code.
   - Required DB values must be validated with `assertPresent(value, message)`.
   - If a required value is missing, the code must throw an error and log context — do not silently fallback.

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
'@

Write-File -path "PROJECT_RULES.md" -content $projectRules

# Backend helpers
Write-File -path "backend/src/utils/assert.js" -content @'
function assertPresent(value, message) {
  if (value === undefined || value === null) {
    const err = new Error(message || "Required value missing");
    err.name = "AssertionError";
    throw err;
  }
  return value;
}
module.exports = { assertPresent };
'@

Write-File -path "backend/src/utils/logger.js" -content @'
const { createLogger, transports, format } = require("winston");
const path = require("path");
const logsDir = path.join(process.cwd(), "logs");
const fs = require("fs");
if (!fs.existsSync(logsDir)) fs.mkdirSync(logsDir);
const logger = createLogger({
  level: process.env.LOG_LEVEL || "info",
  format: format.combine(format.timestamp(), format.json()),
  transports: [
    new transports.Console(),
    new transports.File({ filename: path.join(logsDir, "combined.log") })
  ]
});
module.exports = logger;
'@

Write-File -path "backend/src/middlewares/errorHandler.js" -content @'
const logger = require("../utils/logger");
const pool = require("../../db/pool"); // expects a pg Pool exported

module.exports = async function errorHandler(err, req, res, next) {
  try {
    const userId = req.userId || null;
    const payload = {
      service: "backend",
      level: "error",
      user_id: userId,
      endpoint: req.originalUrl,
      method: req.method,
      request_body: req.body || null,
      message: err.message,
      stack_trace: err.stack
    };
    logger.error(payload);

    if (pool && pool.query) {
      pool.query(
        `INSERT INTO error_logs (service, level, endpoint, method, payload, error_message, stack_trace, user_id, occurred_at)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,NOW())`,
        [payload.service, payload.level, payload.endpoint, payload.method, JSON.stringify(payload.request_body), payload.message, payload.stack_trace, payload.user_id]
      ).catch(e => logger.error({ service: "logger", message: "Failed to write error_log", error: e.message }));
    }
  } catch (internal) {
    console.error("Error in errorHandler:", internal);
  }

  res.status(500).json({ error: "An unexpected error occurred. The issue has been reported." });
};
'@

Write-File -path "backend/db/init_extended.sql" -content @'
-- Extended error_logs table
CREATE TABLE IF NOT EXISTS error_logs (
  id SERIAL PRIMARY KEY,
  service VARCHAR(100),
  level VARCHAR(20),
  endpoint TEXT,
  method VARCHAR(10),
  payload JSONB,
  error_message TEXT,
  stack_trace TEXT,
  user_id INTEGER,
  tags JSONB,
  occurred_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
'@

# Frontend helpers
Write-File -path "frontend/src/components/ErrorBoundary.js" -content @'
import React from "react";
import { sendClientError } from "../services/errorService";

export default class ErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false };
  }
  componentDidCatch(error, info) {
    this.setState({ hasError: true });
    console.error("Component error:", error, info);
    sendClientError({ error: error.message, stack: error.stack, info });
  }
  render() {
    if (this.state.hasError) {
      return (
        <div className="p-6 bg-red-50 rounded">
          <h3 className="text-lg font-bold">Something went wrong</h3>
          <p>We've logged the problem. Please try again later.</p>
        </div>
      );
    }
    return this.props.children;
  }
}
'@

Write-File -path "frontend/src/services/errorService.js" -content @'
export async function sendClientError(details) {
  console.error("client-error", details);
  try {
    await fetch(`${process.env.NEXT_PUBLIC_API_URL}/api/admin/log-client-error`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(details)
    });
  } catch (e) {
    console.error("Failed to send client error:", e);
  }
}
'@

# Playwright config and tests
Write-File -path "playwright.config.ts" -content @'
import { defineConfig } from "@playwright/test";
export default defineConfig({
  testDir: "./tests",
  timeout: 30 * 1000,
  use: {
    headless: true,
    baseURL: process.env.PLAYWRIGHT_BASE_URL || "http://localhost:3000"
  }
});
'@

Write-File -path "tests/home.spec.ts" -content @'
import { test, expect } from "@playwright/test";
test("home page renders GK Circle header and sample card", async ({ page }) => {
  await page.goto("/");
  await expect(page.locator("text=GK Circle Home")).toBeVisible();
  await expect(page.locator("text=Welcome")).toBeVisible();
  await page.fill("input[placeholder=\"Enter name\"]", "Alice");
  await page.click("text=Submit");
});
'@

# CI workflow
Ensure-Dir ".github/workflows"
Write-File -path ".github/workflows/ci.yml" -content @'
name: CI
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Setup Node
        uses: actions/setup-node@v4
        with:
          node-version: 18
      - name: Install dependencies
        run: npm ci
      - name: Run lint
        run: npm run lint --if-present
      - name: Run unit tests
        run: npm test --if-present
      - name: Install Playwright browsers
        run: npx playwright install --with-deps
      - name: Run Playwright tests
        run: npx playwright test
'@

# README
Write-File -path "README.md" -content @'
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
'@

# Optionally add and commit files to git
if ((Get-Command git -ErrorAction SilentlyContinue) -ne $null) {
    Write-Host "Staging and committing files..."
    git add .
    git commit -m "chore: add project rules, enforcement code, Playwright tests, CI config"
    try {
        git push origin main
        Write-Host "Pushed to origin main"
    } catch {
        Write-Host "Push failed. Please check remote and branch name. You can push manually:"
        Write-Host "git push origin main"
    }
} else {
    Write-Host "git not found. Files created but not committed. Please run git add/commit/push manually."
}

Write-Host "Script finished."
