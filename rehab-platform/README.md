# 远程康复 / Remote Rehabilitation / 원격 재활

This is a standalone, mobile-first course and local pose-observation prototype. GitHub Pages serves it from:

`https://runzewang62-lgtm.github.io/anxun-industrial-safety/rehab-platform/`

The page has no account, analytics, backend, API key, third-party AI report, or remote video signaling. Camera access is opt-in. Media frames and pose values are processed in the browser; session notes are held in memory and disappear on refresh. The pose runtime and model are fetched on demand from the public MediaPipe CDN/model host, but camera frames and derived movement data are not sent there.

Remote clinician video, wearable connections, and equipment control are not configured. The device cards describe general categories only; they do not imply a live integration.

The service worker caches only this route's static app shell. Camera access requires HTTPS or localhost and explicit browser permission. On Android, use the browser's install/add-to-home-screen menu when offered; on iPhone, use Safari's Share → Add to Home Screen.
