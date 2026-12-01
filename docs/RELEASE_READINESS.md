# KAMPUNG LIFE — Release Readiness

This is a playable development foundation, not a finished commercial game.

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
- [ ] Implement account recovery, email verification and refresh-token renewal.
- [ ] Define cloud-save conflict handling.
- [ ] Keep privileged credentials off the client.

## Before monetization
- [ ] Implement payment verification on a trusted server.
- [ ] Publish privacy policy, terms and support contact.
- [ ] Implement consent and test rewarded ads only after core gameplay works.
- [ ] Test purchases and refunds in provider sandbox.

## Known gaps
Touch controls and responsive UI need real-device validation. Visible animated NPCs, navigation/collision, account recovery and robust cloud-save conflict handling remain incomplete. Ads and payment integration are not implemented.
