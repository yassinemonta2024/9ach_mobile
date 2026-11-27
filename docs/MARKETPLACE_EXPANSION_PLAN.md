# Marketplace expansion plan

The original cahier des charges remains the minimum scope. This plan delivers
the expanded local demonstration in independently verifiable slices; Firebase
remains behind repository boundaries.

## Phase 1 — Connected core (current)

1. Expand the marketplace domain and seeded listings.
   - Listings carry status, condition, pricing, seller and discovery metadata.
   - Offers and transactions have explicit local states.
   - Verification: unit tests for state guards and deterministic ranking.
2. Make discovery functional.
   - Search, category, price and availability filtering operate on shared
     Provider state.
   - Favorites and product views update the same state everywhere.
   - Verification: unit tests plus emulator interaction.
3. Complete the product decision flow.
   - Detail pages show seller context, status, recommendations and actions.
   - Buyers can submit offers; unavailable or self-owned listings are guarded.
   - Verification: widget and controller tests.

## Phase 2 — Student exchange flow

4. Replace the generic publish form with a staged draft flow.
5. Add negotiation cards and reservation/pickup state to conversations.
6. Add buyer and seller dashboards, reviews and notification actions.

## Phase 3 — Deeper discovery

7. Add saved searches, comparison for compatible items and recommendation
   controls.
8. Add university discovery, moderation data and Firebase repository contracts.

## Checkpoints

- Every phase keeps `flutter analyze` and `flutter test` green.
- The emulator is used to inspect changed compact-width screens before a phase
  is marked complete.
- Firebase integration is explicitly deferred until credentials, security rules
  and an authorized backend environment are provided.
