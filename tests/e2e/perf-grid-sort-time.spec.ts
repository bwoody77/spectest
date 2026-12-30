/**
 * Grid 10K (perf-grid.spec): the SORT TIME card shows how long the page took to
 * sort every row (Vector #1309).
 *
 * The grid draws only the rows in view and asks the page for them (`source`),
 * so the page sorts all 10,000 and times it. A scroll asks again with the same
 * sort, which must not be timed as a new one.
 *
 * The bulk endpoint returns random prices, so these tests serve their own
 * 10,000 rows with a known price permutation. That makes the Price ↑ order
 * exact. The second test moves performance.now() a fixed step per read (the
 * page reads it before and after the sort), so "the card shows the new time"
 * cannot pass because two real timings happened to round to the same tenth of
 * a millisecond.
 */
import { test, expect, type Page } from '@playwright/test';

const COUNT = 10_000;

// 7919 is prime and coprime with 10,000, so k takes every value 0..9999 once:
// every price is distinct and the sorted order is known in advance.
const ROWS = Array.from({ length: COUNT }, (_, i) => {
  const k = (i * 7919 + 1234) % COUNT;
  return {
    id: i + 1,
    name: `Product ${i + 1}`,
    category: 'Audio',
    price: +(5 + k * 0.05).toFixed(2),
    stock: (i * 31) % 500,
    status: 'active',
    rating: 4,
    sku: `BLK-${String(i + 1).padStart(5, '0')}`,
  };
});
const IDS_BY_PRICE = [...ROWS].sort((a, b) => a.price - b.price).map((r) => r.id);

async function openGrid10K(page: Page) {
  await page.route('**/api/products/bulk*', (route) =>
    route.fulfill({
      status: 200,
      contentType: 'application/json',
      headers: { 'access-control-allow-origin': '*' },
      body: JSON.stringify(ROWS),
    }),
  );
  await page.goto('/');
  await expect(page.locator('text=Spec Admin')).toBeVisible({ timeout: 15_000 });
  await page.evaluate(() => {
    location.hash = 'perfgrid';
  });
  await expect(page.getByText(`${COUNT} rows`, { exact: true })).toBeVisible();
  await expect(bodyRows(page).first()).toBeVisible();
}

/** The value under the "Sort Time" caption. */
function sortTimeCard(page: Page) {
  return page
    .getByText('Sort Time', { exact: true })
    .locator('xpath=following-sibling::*[1]');
}

/** Every row the grid has drawn and shows; a row still on its way is hidden. */
function bodyRows(page: Page) {
  return page.locator('[data-grid-row="body"]:visible');
}

/** The heading of a column. */
function heading(page: Page, key: string) {
  return page.locator(`[data-grid-row="header"] [data-grid-col="${key}"]`);
}

/** The ID column of every row the window has rendered, top to bottom. */
function renderedIds(page: Page) {
  return bodyRows(page).evaluateAll((rows) =>
    rows.map((r) => Number(r.querySelector('[data-grid-col="id"]')?.textContent?.trim())),
  );
}

/** Scrolls the grid to its last row. */
async function scrollToEnd(page: Page) {
  await page.locator('[role="grid"] *').evaluateAll((els) => {
    const box = els.find((e) => e.scrollHeight > e.clientHeight + 1000 && getComputedStyle(e).overflowY !== 'visible');
    if (!box) throw new Error('no scrolling box in the grid');
    box.scrollTop = box.scrollHeight;
  });
}

/** Sorts by a column with performance.now() moving `step` ms per read. */
async function sortWithPinnedClock(page: Page, key: string, step: number) {
  await page.evaluate((s) => {
    let reads = 0;
    performance.now = () => 1000 + s * reads++;
  }, step);
  await heading(page, key).click();
  await expect(heading(page, key)).toContainText('↑');
  await expect(sortTimeCard(page)).toHaveText(`${step.toFixed(1)} ms`);
  await page.evaluate(() => {
    delete (performance as { now?: unknown }).now;
  });
}

test.describe('Grid 10K — Sort Time card', () => {
  test('sorting by Price ascending shows a time and reorders all 10,000 rows', async ({ page }) => {
    await openGrid10K(page);
    await expect(sortTimeCard(page)).toHaveText('—');

    await heading(page, 'price').click();

    await expect(heading(page, 'price')).toContainText('↑');
    await expect(sortTimeCard(page)).toHaveText(/^\d+\.\d ms$/);

    // Top of the list: the cheapest rows, in order.
    await expect.poll(async () => (await renderedIds(page))[0]).toBe(IDS_BY_PRICE[0]);
    const top = await renderedIds(page);
    expect(top.length).toBeGreaterThan(5);
    expect(top).toEqual(IDS_BY_PRICE.slice(0, top.length));
    await expect(bodyRows(page).first().locator('[data-grid-col="price"]')).toHaveText('$5.00');

    // Bottom of the list: the dearest rows, in order, ending at row 10,000.
    // Getting there asks the page for more rows, which is not a sort.
    const timed = await sortTimeCard(page).textContent();
    await scrollToEnd(page);
    await expect.poll(async () => (await renderedIds(page)).at(-1)).toBe(IDS_BY_PRICE[COUNT - 1]);
    const bottom = await renderedIds(page);
    expect(bottom).toEqual(IDS_BY_PRICE.slice(COUNT - bottom.length));
    expect(await sortTimeCard(page).textContent()).toBe(timed);
  });

  test('a second sort, by another column, replaces the time with the new one', async ({ page }) => {
    await openGrid10K(page);
    await sortWithPinnedClock(page, 'price', 12.5);
    await sortWithPinnedClock(page, 'stock', 37.5);
  });
});
