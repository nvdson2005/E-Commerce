const assert = require('node:assert/strict');
const { mkdir, mkdtemp } = require('node:fs/promises');
const path = require('node:path');
const os = require('node:os');
const { chromium } = require('playwright');

const baseURL = process.env.DEMO_URL || 'http://localhost:8080';
const artifactDir = process.env.PLAYWRIGHT_ARTIFACTS;
const sandbox = 'https://pay-sandbox.sepay.vn';

async function data(response, step) {
  const body = await response.json();
  assert.ok(response.ok(), `${step}: HTTP ${response.status()} ${body.message || ''}`);
  return body.data;
}

async function run() {
  assert.ok(['localhost', '127.0.0.1'].includes(new URL(baseURL).hostname), 'Use a local demo');
  const artifacts = artifactDir ? path.resolve(artifactDir) : await mkdtemp(path.join(os.tmpdir(), 'btstore-sepay-'));
  await mkdir(artifacts, { recursive: true });
  const browser = await chromium.launch({ channel: process.env.PLAYWRIGHT_CHANNEL || 'chrome' });
  const context = await browser.newContext({ baseURL, viewport: { width: 1100, height: 850 }, recordVideo: { dir: artifacts } });
  try {
    const store = await data(await context.request.get('/api/v1/store/info'), 'Store configuration');
    assert.ok(store.payment.methods.includes('sepay'), 'SePay must be enabled');
    const session = await data(await context.request.post('/api/v1/auth/login', {
      data: { email: process.env.DEMO_EMAIL || 'customer@btstore.local', password: process.env.DEMO_PASSWORD || 'password' },
    }), 'Demo login');
    const headers = { Authorization: `Bearer ${session.accessToken}` };
    const order = await data(await context.request.post('/api/v1/orders', {
      headers,
      data: {
        items: [{ productId: Number(process.env.DEMO_PRODUCT_ID || 2), quantity: 1 }],
        paymentMethod: 'sepay',
        shippingAddress: {
          recipientName: 'Nguyễn Văn A', phone: '0901234567', province: 'TP. Hồ Chí Minh',
          ward: 'Phường Diên Hồng', street: '268 Lý Thường Kiệt',
        },
        acceptTerms: true,
      },
    }), 'Create SePay order');

    const page = await context.newPage();
    await page.addInitScript(({ origin, token, user }) => {
      if (location.origin === origin) {
        localStorage.setItem('bt_access_token', token);
        localStorage.setItem('bt_user', JSON.stringify(user));
      }
    }, { origin: new URL(baseURL).origin, token: session.accessToken, user: session.user });
    await page.goto(`/don-hang/${order.orderId}`);
    await page.getByRole('button', { name: /Thanh toán SePay/i }).click();
    await page.waitForURL((url) => url.origin === sandbox);
    await page.getByText('Chuyển khoản ngân hàng qua VietQR', { exact: true }).click();
    const downloadButton = page.getByText('Tải mã QR', { exact: true });
    await downloadButton.waitFor({ state: 'visible' });
    await page.screenshot({ path: path.join(artifacts, 'sepay-checkout.png'), fullPage: true });
    const [download] = await Promise.all([
      page.waitForEvent('download', { timeout: 10000 }),
      downloadButton.click(),
    ]);
    await download.saveAs(path.join(artifacts, 'sepay-qr.png'));
    console.log(`Sandbox QR captured for order ${order.orderId} in ${artifacts}`);
  } finally {
    await context.close();
    await browser.close();
  }
}

run().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
