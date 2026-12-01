# KAMPUNG LIFE Web Build

Engine: Godot 4.3  
Export: WebAssembly / WebGL 2  
Renderer: Compatibility  
Thread support: Disabled

## Deployment

GitHub Actions validates the project, runs a short headless startup smoke test,
exports the Web preset, and deploys the artifact to GitHub Pages on every push
to `main`.

Enable GitHub Pages:
Repository Settings > Pages > Build and deployment > GitHub Actions.

Target URL:
https://jogloomahsawah-rgb.github.io/Kampung-Life/

## Release status

A successful export confirms that the project can be packaged for the Web; it
does not prove that the game works correctly on every browser or Android device.
Complete `docs/RELEASE_READINESS.md` before announcing a public release.

Firebase configuration, mobile controls, account recovery, cloud conflict
handling, rewarded ads and payment verification still require further work
and testing. Do not collect payments or promise paid features until the
server-side payment flow has been implemented and verified.
