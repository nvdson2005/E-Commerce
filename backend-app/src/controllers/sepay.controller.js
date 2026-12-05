const { createHmac, randomUUID, timingSafeEqual } = require('node:crypto');
const config = require('../config/env');
const orders = require('../services/order.service');
const { success, error } = require('../utils/response');

const create = async (req, res, next) => {
  const { merchantId, secretKey, ipnSecret } = config.sepay;
  if (!merchantId || !secretKey || !ipnSecret) return error(res, 'SePay is unavailable', 503);

  const orderId = Number(req.body?.orderId);
  if (!Number.isInteger(orderId) || orderId < 1 || orderId > 2147483647) {
    return error(res, 'Invalid orderId', 400);
  }

  try {
    const order = await orders.reserveSePayInvoice(orderId, req.user.id, `BT-${orderId}-${randomUUID()}`);
    if (!order) return error(res, 'Order is not eligible for SePay checkout', 409);
    const amount = Number(order.Total);
    if (!Number.isSafeInteger(amount) || amount <= 0) return error(res, 'Invalid payment amount', 409);

    const returnUrl = `${config.clientUrl}/don-hang/${orderId}`;
    const fields = {
      order_amount: String(amount),
      merchant: merchantId,
      currency: 'VND',
      operation: 'PURCHASE',
      order_description: `Thanh toan don hang ${orderId}`,
      order_invoice_number: order.SePayInvoice,
      success_url: `${returnUrl}?ket-qua=sepay`,
      error_url: returnUrl,
      cancel_url: returnUrl,
    };
    const signed = Object.entries(fields).map(([key, value]) => `${key}=${value}`).join(',');
    fields.signature = createHmac('sha256', secretKey).update(signed).digest('base64');
    return success(res, { action: 'https://pay-sandbox.sepay.vn/v1/checkout/init', fields });
  } catch (err) {
    return next(err);
  }
};

const ipn = async (req, res, next) => {
  const expected = Buffer.from(config.sepay.ipnSecret);
  const provided = Buffer.from(req.get('X-Secret-Key') || '');
  if (!expected.length || expected.length !== provided.length || !timingSafeEqual(expected, provided)) {
    return error(res, 'Invalid IPN credentials', 401);
  }

  const { notification_type: type, order, transaction } = req.body || {};
  if (type !== 'ORDER_PAID') return res.sendStatus(200);

  const invoice = order?.order_invoice_number;
  const match = typeof invoice === 'string' && /^BT-([1-9]\d{0,9})-[a-f0-9-]{36}$/.exec(invoice);
  const orderId = match ? Number(match[1]) : 0;
  const amount = Number(transaction?.transaction_amount);
  if (!match || orderId > 2147483647 || !Number.isSafeInteger(amount) || amount <= 0
      || transaction.transaction_currency !== 'VND' || transaction.transaction_status !== 'APPROVED'
      || order.order_currency !== 'VND' || Number(order.order_amount) !== amount) {
    return error(res, 'Invalid SePay payment', 400);
  }

  try {
    const applied = await orders.applySePayPayment({ orderId, invoice, amount });
    return applied ? res.sendStatus(200) : error(res, 'Payment does not match an order', 422);
  } catch (err) {
    return next(err);
  }
};

module.exports = { create, ipn };
