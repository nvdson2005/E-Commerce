# SePay sandbox checkout

The demo checkout offers COD and **Thanh toán qua SePay (thử nghiệm)** when SePay is configured. SePay hosts the simulated checkout and sends an IPN that confirms the order. The order page shows the server's current status and refreshes briefly after checkout. Existing VNPAY orders retain their labels, retry flow, and callback handling.

SePay as the only online option for new demo orders gives the team one checkout to configure and rehearse. Showing both providers would retain a second buyer choice and require rehearsing both paths. The approved approach uses SePay for new online demo purchases.

Use sandbox-only credentials, a separate IPN secret, and a public HTTPS callback for the shared demo. Keep the merchant signing secret on the backend. Validate the paid notification against a recorded invoice and VND amount under the existing order lock. Duplicate notifications are harmless, an expired order stays cancelled, and a late payment goes to refund review. The browser return displays backend state. Include cart and auction checkout in verification.
