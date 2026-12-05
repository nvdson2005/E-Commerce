# SePay Sandbox Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans to implement this plan task by task.

**Goal** — Confirm a simulated BinhTinhStore purchase automatically through SePay Sandbox.

**Architecture** — Express signs the hosted checkout form and verifies the IPN. SQL Server owns the order transition. React submits the form and refreshes the order after redirect.

**Tech stack** — Express, SQL Server, React, Docker Compose, SePay Payment Gateway Sandbox.

**Spec** — [SePay sandbox checkout](../specs/2026-12-02-sepay-sandbox-design.md)

## Constraints

- Work in the existing `p0/demo-readiness` worktree and preserve its in-progress demo configuration.
- Offer COD and SePay for new demo purchases. Preserve historical VNPAY labels, retry and callback behavior.
- Use integer VND amounts. Keep signing and IPN secrets server-side. Expose SePay only when configured.

## 1. Create a SePay checkout session

- [ ] Add SePay configuration to `backend-app/src/config/env.js`, `.env.docker.example`, and `docker-compose.yml` using `SEPAY_MERCHANT_ID`, `SEPAY_SECRET_KEY`, and `SEPAY_IPN_SECRET`. Pin the checkout host to Sandbox.
- [ ] In the next SQL migration, store a unique nullable SePay invoice reference separately from `VNPayTxnRef`. Ensure existing databases retain their data.
- [ ] Extend `backend-app/src/services/order.service.js` so SePay orders take the online pending-payment path and use the existing expiry sweep. Check the shared auction order path.
- [ ] Add authenticated `POST /api/v1/payments/sepay/create` in `backend-app/src/routes/payment.route.js` and its controller. Accept `{ orderId }`, enforce ownership and the payment window, persist the invoice, and return `{ action, fields }` for the signed form. Reuse the invoice for repeated creation requests for the same order.
- [ ] Verify that an eligible order returns a signed form with its DB total, and that a different user, expired order, or missing configuration cannot create a form.

## 2. Settle signed-invoice payments through IPN

- [ ] Add `POST /api/v1/payments/sepay/ipn` and authenticate `X-Secret-Key` against the IPN secret. Process approved `ORDER_PAID` events with the expected currency and exact amount.
- [ ] Add `applySePayPayment({ invoice, amount, currency })` to `backend-app/src/services/order.service.js`. Under the existing order lock, match the invoice and provider, reuse the paid order transition and status history, and route late payments to `refund_required`. Acknowledge duplicates after confirming the payment is already recorded.
- [ ] Verify rejected secrets and wrong amounts leave the order pending, one valid event confirms it, and duplicate events create one history entry. Verify payment arriving after expiry leaves the order cancelled and flags refund review. Verify VNPAY callback behavior still passes.

## 3. Wire buyer checkout and rehearse

- [ ] Update `frontend-app/src/api/client.js`, `frontend-app/src/pages/CheckoutPage.jsx`, and `frontend-app/src/pages/OrderDetailPage.jsx`. Offer the configured SePay sandbox option, submit the signed form, and show pending until the order API returns a terminal payment state. Reuse the checkout flow for auctions and preserve VNPAY behavior on existing orders.
- [ ] Update `DEMO_CHECKLIST.md` with gateway sandbox activation, credential names, and the public HTTPS IPN path. Document SePay CLI forwarding for local rehearsal.
- [ ] Run backend payment tests and the frontend build. Rehearse one cart purchase and one auction purchase with sandbox credentials. Observe the order page update after the IPN, then check COD and an existing VNPAY order.

[Sandbox setup](https://developer.sepay.vn/vi/cong-thanh-toan/sandbox) · [IPN contract](https://developer.sepay.vn/en/cong-thanh-toan/IPN)
