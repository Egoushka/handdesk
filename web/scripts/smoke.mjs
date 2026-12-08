// npm run e2e: the page smoke checks, driven through scripts/cdp.mjs against the built page (vite preview) in system Chromium.
import assert from "node:assert/strict";
import { preview } from "vite";
import { launch } from "./cdp.mjs";

// A stand-in for the Quest's WebXR: it records what the page asks for, then refuses so no session is needed.
const EMULATOR = `
  window.__xrRequests = [];
  const xr = {
    isSessionSupported: async () => true,
    requestSession: async (mode, init) => {
      window.__xrRequests.push({ mode, init: JSON.parse(JSON.stringify(init || {})) });
      throw new DOMException("emulated headset", "NotSupportedError");
    },
    addEventListener() {},
    removeEventListener() {},
  };
  Object.defineProperty(navigator, "xr", { value: xr, configurable: true });
`;
const NO_XR = "Object.defineProperty(navigator, 'xr', { value: undefined, configurable: true });";

const server = await preview({ preview: { host: "127.0.0.1", port: 4173, strictPort: true }, logLevel: "error" });
const base = "http://127.0.0.1:4173/";
const browser = await launch();
const tests = [];
const test = (name, fn) => tests.push([name, fn]);
const text = (page, sel) => page.evaluate(`document.querySelector(${JSON.stringify(sel)})?.textContent ?? ""`);
const disabled = (page, sel) => page.evaluate(`document.querySelector(${JSON.stringify(sel)}).disabled`);
const xrRequest = async (page) => {
  await page.waitFor("window.__xrRequests.length === 1", "one requestSession call");
  return page.evaluate("window.__xrRequests[0]");
};

test("the page loads and offers both modes when WebXR is present", async (page) => {
  await page.addInitScript(EMULATOR);
  await page.goto(base);
  assert.equal(await page.evaluate("document.title"), "handdesk");
  assert.equal(await disabled(page, "#enter-ar"), false);
  assert.equal(await disabled(page, "#enter-vr"), false);
  assert.deepEqual(page.errors, []);
});

test("Enter AR requests immersive-ar with hand-tracking", async (page) => {
  await page.addInitScript(EMULATOR);
  await page.goto(base);
  await page.click("#enter-ar");
  const req = await xrRequest(page);
  assert.equal(req.mode, "immersive-ar");
  const features = [...(req.init.requiredFeatures ?? []), ...(req.init.optionalFeatures ?? [])];
  assert.ok(features.includes("hand-tracking"));
  assert.ok(features.includes("local-floor"));
  await page.waitFor(`document.querySelector("#status").textContent.includes("Could not start immersive-ar")`, "status to report the refusal");
});

test("Enter VR requests immersive-vr with hand-tracking", async (page) => {
  await page.addInitScript(EMULATOR);
  await page.goto(base);
  await page.click("#enter-vr");
  const req = await xrRequest(page);
  assert.equal(req.mode, "immersive-vr");
  assert.ok((req.init.optionalFeatures ?? []).includes("hand-tracking"));
});

test("without WebXR the buttons are disabled and the page says why", async (page) => {
  await page.addInitScript(EMULATOR);
  await page.addInitScript(NO_XR);
  await page.goto(base);
  assert.equal(await disabled(page, "#enter-ar"), true);
  assert.match(await text(page, "#status"), /WebXR is not available/);
});

test("without a pairing token the page tells the user which URL to open", async (page) => {
  await page.addInitScript(EMULATOR);
  await page.goto(base);
  assert.match(await text(page, "#link"), /pairing token/);
});

test("offers a session through offerSession when the browser has it", async (page) => {
  await page.addInitScript(EMULATOR);
  await page.addInitScript(`
    window.__offers = [];
    navigator.xr.offerSession = (mode, init) => { window.__offers.push({ mode, init: JSON.parse(JSON.stringify(init || {})) }); return new Promise(() => {}); };
  `);
  await page.goto(base);
  await page.waitFor("window.__offers.length === 1", "one offerSession call");
  const o = await page.evaluate("window.__offers[0]");
  assert.equal(o.mode, "immersive-ar");
  assert.ok(o.init.optionalFeatures.includes("hand-tracking"));
});

test("without offerSession the page shows how to enter", async (page) => {
  await page.addInitScript(EMULATOR);
  await page.goto(base);
  await page.waitFor(`document.querySelector("#status").textContent.includes("Press Enter AR")`, "the enter hint");
});

let failed = 0;
try {
  for (const [name, fn] of tests) {
    const page = await browser.newPage({ width: 1280, height: 800 });
    try {
      await fn(page);
      console.log(`ok   ${name}`);
    } catch (e) {
      failed++;
      console.log(`FAIL ${name}\n     ${e.message}`);
    } finally {
      page.close();
    }
  }
} finally {
  await browser.close();
  await server.close();
}
console.log(`${tests.length - failed}/${tests.length} passed`);
process.exit(failed ? 1 : 0);
