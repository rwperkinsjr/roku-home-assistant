# Setup Guide

## Home Assistant address

Use the address of your Home Assistant server on your local network.

- Example: `http://homeassistant.local:8123`
- Example: `http://192.168.1.10:8123`

Use `http://` for live video. Still pictures and controls also work with
`https://`.

If you use a trusted certificate and `https://`, live video will not work.

## Long-lived access token

1. Open Home Assistant in your browser.
2. Click your user name at the bottom left.
3. Open the Security tab.
4. Scroll to Long-Lived Access Tokens.
5. Create a token and copy it.
6. Paste it into the app on the Access token row.

Keep this token secret. Do not share it.

## Network notes

- The Roku and the Home Assistant server must be on the same local network.
- If the address uses `https://` with a self-signed certificate, the app may
  not connect. Use `http://` when possible.
- Live video streams need an `http://` address.
