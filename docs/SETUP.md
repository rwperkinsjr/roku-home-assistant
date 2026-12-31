# Setup Guide

## Disclaimer

This project is provided without warranty. It is for developers who want to
learn how to connect a Roku device to Home Assistant. Use it at your own risk.

## Put your Roku in developer mode

1. On the Roku remote, press the Home button five times.
2. Press Up, Right, Down, Left, Up.
3. The developer settings screen appears. Write down the IP address.
4. Set a web server password. Use a password you can remember.
5. Choose Enable installer and restart.
6. Wait for the Roku to restart.

The user name is always `rokudev`.

## Upload the app to the Roku

1. On your computer, zip the contents of this folder. The `manifest` file must be
   at the root of the zip.
2. Find the Roku IP address. Use Settings > Network > About, or the developer
   settings screen.
3. Open a web browser to `http://ROKU_IP`.
4. Sign in with user `rokudev` and the password you set.
5. In the Upload section, choose the zip file.
6. Click Install.
7. Wait for "Application Installed".
8. Open the "Home Assistant" channel on the Roku.

You can also install from the command line:

```
curl -s --digest -u rokudev:YOUR_PASSWORD -F mysubmit=Install -F archive=@roku-ha.zip http://ROKU_IP/plugin_install
```

## Support

If this app helps you, you can buy me a coffee:
https://buymeacoffee.com/rwperkinsj4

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
