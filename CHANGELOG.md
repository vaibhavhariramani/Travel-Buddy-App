# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/) and the project uses [Semantic Versioning](https://semver.org/).

## [1.0.0] – 2026-12-10

First public release: a complete rewrite of the earlier prototype.

### Added
- Trips with destination, dates, travellers, currency, budget, emoji and colour.
- Day-by-day itinerary timeline with times, places, notes and done ticks.
- Shared expenses with categories, payer, equal splits among chosen travellers, search and filters.
- Balances and minimal "settle up" payments, copyable for group chats.
- Budget tab with remaining budget, daily allowance, per-day / per-person stats and category chart.
- Packing lists with categories, progress and five ready-made templates.
- Currency converter (ECB rates via Frankfurter, offline cache) and bill & tip splitter.
- Light, dark and system themes; adaptive layout for phones, tablets and desktop.
- Local-only storage with text backup and restore; sample trip for first-time users.
- CI, multi-platform release builds, GitHub Pages web demo and a Docker image on GitHub Packages.

### Removed
- Unfinished prototype screens, unused ML models and leftover ecommerce/admin code.
- Firebase dependency and committed Firebase configuration.

[1.0.0]: https://github.com/vaibhavhariramani/Travel-Buddy-App/releases/tag/v1.0.0
