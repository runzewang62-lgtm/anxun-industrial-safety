# AI Rehab standalone site

The site is self-contained under `rehab-site/` and uses relative asset, manifest, and service-worker URLs. It is prepared to be served from a repository subpath such as `/anxun-industrial-safety/rehab-site/`.

## GitHub Pages deployment

This repository's Pages configuration must publish the repository root from the intended production branch for the nested directory to be available. Once the owner enables/configures Pages and explicitly approves publishing the branch containing these files, the expected project-site path is:

`https://runzewang62-lgtm.github.io/anxun-industrial-safety/rehab-site/`

Confirm the actual Pages URL and HTTPS status in the repository's **Settings → Pages** before sharing it; a custom domain or organization policy may change the URL. No deployment has been triggered by this change.

After deployment, test the URL on Xiaomi/MIUI and Huawei/EMUI or HarmonyOS browsers. Use the browser menu's **Install app** / **Add to Home screen** action. On iOS, open the URL in Safari and use **Share → Add to Home Screen**. Browser labels and install support vary by OS version.

## Offline and camera behavior

The service worker caches only the rehabilitation page shell and local icons. The MediaPipe runtime and pose model are downloaded from their pinned public origins only after a user explicitly starts local camera guidance; they are not part of the offline cache. Camera access requires HTTPS (or localhost during development) and a separate browser permission grant. Frames are processed in the browser and are not uploaded.

The optional reach interaction counts wrist landmarks passing the same-side shoulder line after the user starts it. Its goal is user-selected for interaction only, not an exercise prescription or measure of movement quality, ability, or recovery. Occlusion and camera angle can cause uncertain or incorrect counts. Session records exist only in page memory and clear on refresh; no third-party report service, API key, browser storage, or action-data upload is included.

Remote clinician video is not configured in this prototype. It does not open a camera for remote use, establish signaling, transmit video, or record sessions.
