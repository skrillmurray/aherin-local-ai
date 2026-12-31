// Opens Pi Roam with a sign-in link, asks for a command to be run, or for the colour of a picture, and waits for the answer.
//   node roam-chat.mjs <link> <screenshot.png> <text the answer must have> [picture.png]      needs playwright-core, uses Edge (or CHROME=<path>)
import { chromium } from 'playwright-core';
const [, , link, shot, want, picture] = process.argv;
const question = picture ? 'What colour is this picture? Answer with one word.' : 'Use your shell tool to run this command, then tell me what it printed: pwd';
const browser = await chromium.launch(process.env.CHROME ? { executablePath: process.env.CHROME } : { channel: 'msedge' });
const page = await browser.newPage({ viewport: { width: 1200, height: 800 } });
let failed = true;
try {
  await page.goto(link);
  await page.getByRole('button', { name: 'Coding', exact: true }).click({ timeout: 60000 });
  const articles = page.getByRole('region', { name: 'Conversation' }).getByRole('article');
  // The test model is tiny, so it gets three tries.
  for (let n = 0; n < 3 && failed; n++) {
    const before = await articles.count();
    await page.getByRole('textbox', { name: 'Message' }).fill(question);
    if (picture) {
      await page.locator('input[type=file]').first().setInputFiles(picture);
      await page.waitForTimeout(3000);
    }
    await page.getByRole('button', { name: 'Send', exact: true }).click();
    await articles.nth(before + 1).waitFor({ timeout: 120000 });
    await page.getByRole('button', { name: /^Stop/ }).first().waitFor({ state: 'hidden', timeout: 120000 });
    failed = !(await articles.last().innerText()).toLowerCase().includes(want.toLowerCase());
  }
} finally {
  await page.screenshot({ path: shot });
  console.log((await page.locator('main').last().ariaSnapshot()).slice(-3000));
  await browser.close();
}
if (failed) { console.error(`No answer with ${want} in Pi Roam`); process.exit(1); }
