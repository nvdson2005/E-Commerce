# P1 Storefront Improvements Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans for implementation. Steps use checkboxes for tracking.

**Goal:** Make it easier to start a PC build and narrow the catalog to relevant parts.

**Architecture:** Reuse the existing Build PC advisor and customer navigation. Extend catalog search with filters backed by typed component specs, then polish the products used in the demo.

**Tech stack:** React, Vite, Express, SQL Server.

**Source requirements:** The agreed P1 scope in the conversation and the [P0 plan](2026-12-02-p0-demo-readiness.md).

**Estimate:** 10–16 hours with a short review. Start after P0 routing integration and reuse its demo fixture list.

## Global constraints

- Keep existing search, price and stock filters, sorting, and pagination.
- Limit catalog cleanup to the demo assortment. Accessibility work, responsive redesign, and production conveniences are outside this implementation.
- Use the integrated storefront routing helper for links and query updates.

## 1. Make PC buying easier to start

**Files:** `frontend-app/src/pages/CustomerSite.jsx` and `frontend-app/src/pages/BuildPcPage.jsx`.

- [ ] Place **Build a PC** and **Check my machine** prominently on the homepage, using the existing Vietnamese UI labels and routes.
- [ ] Add a small set of workload and budget starting points from the existing advisor options. Carry the selected preset and budget to `/build-pc/nhu-cau` through `preset` and `budget` query parameters. Use the advisor's existing preset identifier and a positive integer VND budget. Let customers review or change the choices in the advisor before applying the result.
- [ ] Verify a starting point opens the correct workload and budget, produces a compatible build with its total, and allows the customer to continue to checkout. Verify a direct visit without parameters and a link with an unknown preset or invalid budget open the ordinary advisor without errors. Verify **Check my machine** opens the existing checker.

## 2. Add hardware filters to catalog search

**Files:** `backend-app/src/controllers/product.controller.js`, `backend-app/src/services/product.service.js`, `frontend-app/src/pages/SearchPage.jsx`, `frontend-app/src/pages/CustomerSite.jsx`, and `backend-app/test/integration/product-filters.test.js`. Use `database/migrations/007_build_pc.sql` as the schema reference.

- [ ] Add a focused integration test using a CPU and motherboard with a shared socket, GPUs above and below a VRAM threshold, a case with supported motherboard formats, and a product without component specs. Assert exact matching, interaction with existing filters, and consistent pagination totals.
- [ ] Extend `GET /api/v1/products` with optional `socket`, `minVramGb`, and `formFactor`. Match socket exactly for CPUs and motherboards, apply the minimum to GPU `VramGB`, and match an exact supported motherboard-form-factor token for cases. Use `ComponentSpecs` and parameterized predicates for both count and result queries. Return 400 for unsupported socket or form-factor values and for invalid VRAM values. Keep products with missing specs in unfiltered results.
- [ ] Add part-type choices to search so users see only the applicable filter. Persist the selection in the URL, reset pagination on change, and clear incompatible filter values when switching part types. Verify a shared link and browser back restore the selections. Verify clearing filters restores the original results.
- [ ] Run `npm --prefix backend-app run test:db` against the seeded test database. Run frontend lint and build.

## 3. Polish the demo assortment

**Areas:** Demo fixture list, `database/seeds/`, existing product image import tool, product cards and details.

- [ ] Check the images, stock, and displayed specs for products used in the Build PC, filtered search, comparison, and auction walkthroughs. Trace discrepancies back to the seed or image source.
- [ ] Use the existing image import workflow or existing seed conventions to correct the demo products. Keep the source data consistent between catalog filters, product details, and the builder.
- [ ] Reset the demo environment and verify that the corrected products appear with their intended photos and specs in search, product detail, and Build PC.

## Short review

- [ ] Open the homepage, follow one workload and budget path, use and clear each hardware filter, and open a product from the results. Review the diff and record test, build, and walkthrough outcomes.
