# KAMPUNG LIFE — Game Design Document
Version 1.0 | 1 December 2026

## High concept
A single-player open-world life and business simulation inspired by Indonesian rural and urban life. Players start in a village, choose a career, build businesses, buy homes and vehicles, and develop wealth. Online accounts and leaderboards provide social competition without real-time multiplayer.

## Design pillars
1. Freedom: no mandatory single career path.
2. Living economy: supply, demand, inventory, and operating costs interact.
3. Local identity: recognizable Indonesian village and town environments.
4. Long-term progression: start modestly and grow into an established entrepreneur.
5. Fair competition: online rankings are validated server-side.

## Target platform and technical direction
- Android first.
- Godot 4, GDScript, isometric 2.5D presentation.
- Firebase Authentication and Firestore in the existing FTTR City Firebase project.
- Separate collection namespace for Kampung Life.
- Local-first save with later cloud synchronization.
- No real-time multiplayer.

## World regions
### Desa Sukamaju
Starter village: player home, warung, traditional market, rice fields, river, farms, village roads.
### Kota Mandiri
Small town: shops, offices, restaurants, workshop, supermarket, terminal, housing.
### Kota Metropolitan
Large city: commercial district, factory zone, apartments, mall, corporate offices, premium property.

World streaming and region unlocking should be added after the starter region is stable.

## Player lifecycle
1. Create account or play guest.
2. Create character and choose a name.
3. Start in a modest village home with limited cash.
4. Find a job or earn through local activities.
5. Manage food, energy, time, money, and inventory.
6. Open a business or pursue a career.
7. Buy property and vehicles.
8. Expand into town and city opportunities.
9. Compete in net-worth, business, property, and level leaderboards.

## Careers
Farmer, courier, mechanic, shop employee, restaurant employee, driver, fisherman, construction worker, factory worker, entrepreneur.
Each career needs requirements, shift duration, activity loop, wage, experience, fatigue, and promotion tiers.

## Business simulation
Initial businesses: warung, grocery shop, clothing shop, restaurant, cafe, workshop, minimarket, delivery company.
Each business tracks capital, rent, stock, suppliers, retail prices, customer demand, wages, operating costs, revenue, profit, reputation, and upgrades.
NPC businesses act as competition and price references.

## Economic simulation
Example supply chain: farmer → wholesaler/distributor → grocery shop → restaurant → customer.
Prices vary within controlled ranges based on stock, demand, season, transport cost, and events.
No unlimited passive income. Businesses need inventory, staff, operating costs, and customer demand.
Economy tick should be deterministic and server-independent for the offline single-player simulation; cloud leaderboard values must be validated separately.

## Property
Buy, rent, renovate, decorate, maintain, and use homes, apartments, land, and commercial buildings.
Property valuation and liabilities contribute to net worth.

## Vehicles
Bicycle, motorcycle, scooter, pickup, car, delivery vehicle.
Ownership, fuel, condition, repair, parking, and garage.

## NPCs
Residents, customers, business owners, workers, suppliers, recruiters, and drivers.
NPCs use schedules, home/work destinations, needs, and contextual interactions.
Customer demand depends on location, time, stock, price, and reputation.

## Daily life
Day/night, weather, hunger, thirst, energy, health, sleep, calendar, shop hours, and NPC schedules.
Needs should add meaningful decisions without creating tedious micromanagement.

## Virtual phone
Profile, map, contacts, messages, jobs, bank, business manager, property listings, vehicle market, calendar, notifications, leaderboard.

## Leaderboards
Categories: net worth, business performance, property ownership, level, achievements.
Use server-validated records. Do not trust client-submitted money or asset values.
No pay-to-win ranking boosts.

## Monetization
Optional cosmetics, clothing, accessories, house decoration, and cosmetic bundles.
No paid currency or purchase that directly improves competitive ranking.

## MVP acceptance criteria
- Player can move around a small village.
- Four points of interest can be approached and interacted with.
- A basic job activity awards money and consumes energy.
- Shopping changes money and inventory.
- Rest restores energy.
- Local save survives app restart.
- Project imports and runs in Godot 4.
- Mobile touch movement works on Android.
- No Firebase secrets are included in the repository.

## Release strategy
Prototype → vertical slice → content alpha → closed Android test → performance and save testing → Play Store release.
