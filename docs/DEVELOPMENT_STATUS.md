# KAMPUNG LIFE — Development Status

This is an expanded playable foundation, not a finished commercial game.

## Implemented in this build
- Firebase email/password registration and login via Identity Toolkit REST API.
- Local save/load.
- Firestore cloud save/load scaffold.
- Isometric village map rendered procedurally.
- Character movement using keyboard (touch UI is still a development task).
- Day/night clock progression, hunger, thirst, energy and health.
- NPC data and daily routine resolver.
- Job applications and paid work shifts.
- Supplier catalog and basic buying/selling.
- Starter warung construction and daily customer/revenue simulation.
- Property and vehicle purchase logic.
- Separate Firestore collection names for Kampung Life.
- Leaderboard client contract; secure writes intentionally deferred to Cloudflare Worker.

## Still required before public release
- Replace procedural placeholders with proper art/animation and collision/navigation.
- Add touch joystick and responsive mobile layout.
- Add NPCs as visible moving characters and actual interaction dialogue UI.
- Add robust job minigames, business inventory UI and real supplier/customer simulation.
- Implement secure Cloudflare Worker leaderboard endpoint.
- Implement refresh-token persistence, account recovery, email verification and cloud conflict resolution.
- Add automated tests, Android export presets, performance profiling and device testing.
- Review Firestore rules after merging with existing FTTR City rules.
