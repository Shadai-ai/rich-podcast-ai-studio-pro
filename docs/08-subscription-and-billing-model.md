# 08. Subscription and Billing Model

Pricing is a proposal for validation, not a live offer or verified market comparison. Amounts AED, excluding any tax determination. Never promise unlimited AI or bandwidth.

| Plan | Monthly / annual proposal | Seats | Shows | Stored GB | Delivery GB/month | AI draft tokens/month | Processing minutes/month |
|---|---|---|---|---|---|---|---|
| Trial (14 days, no card) | 0 | 1 | 1 | 1 | 2 | 20,000 | 30 |
| Starter | 79 / 790 | 1 | 1 | 10 | 25 | 100,000 | 120 |
| Creator Pro | 199 / 1,990 | 3 | 3 | 50 | 150 | 400,000 | 600 |
| Studio Business | 599 / 5,990 | 10 | 10 | 250 | 750 | 1,500,000 | 2,000 |

Annual plan credits reset monthly, not a year of credits on day one. Storage is a live gauge; delivery is CDN measured egress; processing charged once per unique completed job; tokens record input/output/model/provider/cost in integer microcurrency. Quotas have atomic reserve→consume/release transitions in one tenant transaction. Reserve estimated maximum before job; reconcile actual costs and never double charge retries. Track raw and billable usage separately. Warn at 80/95%; default no overages without opt-in; pause new work at limit while maintaining paid existing public feeds according to contract.

Margin model per tenant: net collected revenue − AI input/output + transcription usage − worker compute − storage GB-month − egress GB − payment fees − support allocation. Populate actual provider rate cards and observed workload before final pricing; target margin is a business decision. Price snapshots and usage ledger immutable. No billing or quota enforcement is active in the supplied core; do not put paying customers on it.

Provider-neutral Billing adapter; Stripe is an example only, merchant onboarding/availability/settlement must be checked. Checkout creates subscription using server-owned price IDs; browser success URL does not grant entitlements. Verify raw webhook signature and timestamp, deduplicate event ID, durably enqueue before 2xx; reconcile current subscription on out-of-order events. invoice.paid, invoice.payment_failed and subscription changes update ledger/invoice/access. Trial end reminders and 7-day payment grace proposed; after grace read/export only, no new AI jobs. Cancellation at period end by default, immediate cancel explicitly selected. Downgrades at renewal after seat/storage remediation; upgrades prorated via provider, preview charges first. Customer portal for invoices, payment method, cancellation; no card data stored locally.
