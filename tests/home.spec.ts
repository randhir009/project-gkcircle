import { test, expect } from "@playwright/test";
test("home page renders GK Circle header and sample card", async ({ page }) => {
  await page.goto("/");
  await expect(page.locator("text=GK Circle Home")).toBeVisible();
  await expect(page.locator("text=Welcome")).toBeVisible();
  await page.fill("input[placeholder=\"Enter name\"]", "Alice");
  await page.click("text=Submit");
});
