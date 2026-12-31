# Home Assistant for Roku

A small, local-only Home Assistant client for Roku devices.

## Disclaimer

This project is provided without warranty. It is for developers who want to
learn how to connect a Roku device to Home Assistant. Use it at your own risk.

This app runs on your own network. It talks to your Home Assistant server
directly. It does not use any cloud service.

## Features

- Home page with thermostat, weather, people, and system status.
- Lights page with on/off toggles.
- Climate page.
- Cameras page with live video.
- Settings page for address, token, and page choices.
- 12 or 24 hour clock.
- Dark, Blue, and Light themes.

## Requirements

- A Roku device in developer mode.
- A Home Assistant server on your local network.
- A long-lived access token from Home Assistant.

## Install on a Roku

See `docs/SETUP.md` for full developer mode and upload steps.

Short version:

1. Put your Roku in developer mode.
2. Zip the contents of this folder. The `manifest` file must be at the root
   of the zip.
3. Open `http://ROKU_IP` in your browser.
4. Sign in as `rokudev`.
5. Upload the zip and click Install.
6. Launch the "Home Assistant" channel.

## First setup

1. Open the Settings tab.
2. Enter your Home Assistant address. Use an `http://` address.
3. Enter your long-lived access token.
4. Choose Test connection. It should show Connected.

Live video needs an `http://` address. Still pictures and controls work with
`http://` or `https://`.

## Support

If this app helps you, you can buy me a coffee:
https://buymeacoffee.com/rwperkinsj4

## Documentation

See `docs/SETUP.md` for address and token steps.
