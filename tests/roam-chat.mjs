// Opens Pi Roam with a sign-in link, asks for a command to be run, and waits for the answer.
//   node roam-chat.mjs <link> <screenshot.png>      needs playwright-core, uses Edge (or CHROME=<path>)
import { chromium } from 'playwright-core';
const [, , link, shot] = process.argv;
const browser = await chromium.launch(process.env.CHROME ? { executablePath: process.env.CHROME } : { channel: 'msedge' });
const page = await browser.newPage({ viewport: { width: 1200, height: 800 } });
let failed = true;
try {
  await page.goto(link);
  await page.getByRole('button', { name: 'Coding', exact: true }).click({ timeout: 60000 });
  await page.getByRole('textbox', { name: 'Message' }).fill('Use your shell tool to run this command, then tell me what it printed: pwd');
  await page.getByRole('button', { name: 'Send', exact: true }).click();
  const answer = page.getByRole('region', { name: 'Conversation' }).getByRole('article').nth(1);
  await answer.waitFor({ timeout: 300000 });
  await page.getByRole('button', { name: /^Stop/ }).first().waitFor({ state: 'hidden', timeout: 300000 });
  failed = !(await answer.innerText()).trim();
} finally {
  await page.screenshot({ path: shot });
  console.log((await page.locator('main').last().ariaSnapshot()).slice(-3000));
  await browser.close();
}
if (failed) { console.error('No answer in Pi Roam'); process.exit(1); }
