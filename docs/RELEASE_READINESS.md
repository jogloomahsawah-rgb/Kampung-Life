# KAMPUNG LIFE — Release Readiness

Playable start to finish; the checks below still need a person or a live service.

## Automated checks
- [ ] GitHub Actions project validation succeeds.
- [ ] Headless startup smoke test succeeds.
- [ ] Web export and Pages deployment succeed.
- [ ] Browser console has no blocking JavaScript or WebAssembly errors.

## Android and browser checks
- [ ] Test the deployed URL in Android Chrome on a real device.
- [ ] Verify registration, login, local save and cloud save/load.
- [ ] Verify two test accounts cannot access each other's save data.
- [ ] Check portrait and landscape layouts for clipped controls.
- [ ] Test movement, jobs, shop, farming, livestock and business systems.
- [ ] Check performance after at least 20 minutes of play.

## Firebase and safety
- [ ] Review Firestore rules together with existing FTTR City rules; do not replace unrelated rules wholesale.
- [ ] Ensure each player can access only their own kampungLifeSaves/{uid} document.
- [x] Password reset by email.
- [ ] Email verification.
- [ ] Publish the updated rules: the in-game "Hapus data cloud" button needs `allow delete`.
- [ ] Keep privileged credentials off the client.

## Before monetization
- [ ] Implement payment verification on a trusted server.
- [x] Privacy policy (`web/privasi.html`), support through GitHub Issues.
- [ ] Terms of service.
- [ ] Implement consent and test rewarded ads only after core gameplay works.
- [ ] Test purchases and refunds in provider sandbox.

## Known gaps
See `docs/DEVELOPMENT_STATUS.md`. Ads and payment integration are not implemented.
