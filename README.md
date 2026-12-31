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

### Put your Roku in developer mode

Do this one time for each Roku.

1. Turn on the Roku and the TV.
2. Make sure the Roku is on your home network (Wi-Fi or wired).
3. From the Roku home screen, press the Home button on the remote 5 times. Wait about one second between presses.
4. Press Up once. Wait about one second.
5. Press Right once. Wait about one second.
6. Press Down once. Wait about one second.
7. Press Left once. Wait about one second.
8. Press Up once. Wait about one second.
9. A hidden menu opens. This is not the Developer Settings screen yet.
10. The top line is often "Cycle Trick Play". Do not press OK on it.
11. Press Down until "Developer settings" or "Development settings" is highlighted.
12. Press OK.
13. The Developer Settings screen opens.

If you do not see "Developer settings", press Home and repeat the button presses more slowly. Some Roku models use this alternative sequence: Home 3 times, then Up 2 times. After that, scroll to "Developer settings" and press OK.
14. Read the IP address on that screen. Write it down. This is your Roku IP address.
15. Choose "Enable installer and restart" (or the similar option on your screen).
16. The Roku asks you to set a web server password. Type a password you can remember.
17. Write that password down.
18. Confirm the password.
19. The Roku restarts. Wait until the home screen comes back.

If a different screen opens, press Home and try again. Press the buttons slowly.

Notes:

- The user name is always `rokudev`. You do not create it.
- The password is the one you just set.
- If the hidden screen does not open, press the buttons again. Try faster or slower.
- If you forget the password, you must factory reset the Roku to set a new one.

## Find your Roku IP address later

If you need the IP address again:

1. On the Roku, open Settings.
2. Open Network.
3. Open About.
4. Read the IP address.
5. Write it down.

## Create the app zip file

1. Download or clone this repository.
2. Open the `roku-ha` folder.
3. Make sure the `manifest` file is inside that folder.
4. Select all files and folders inside `roku-ha`.
5. Create a zip file from them.
6. Name it `roku-ha.zip`.
7. Check that `manifest` is at the root of the zip, not inside another folder.

On Windows:

1. Open the `roku-ha` folder.
2. Select all items in that folder.
3. Right-click and choose Send to > Compressed (zipped) folder.
4. Rename the zip to `roku-ha.zip`.

## Upload the app to the Roku

### Using a web browser

1. Make sure your computer and the Roku are on the same network.
2. Open a web browser on your computer.
3. Type `http://ROKU_IP` in the address bar. Replace ROKU_IP with your Roku IP address.
4. Press Enter.
5. A login page opens.
6. User name: `rokudev`
7. Password: the password you set in developer mode.
8. Click Sign in or Log in.
9. The Roku developer page opens.
10. Find the "Upload" section.
11. Click "Choose File" or "Browse".
12. Select your `roku-ha.zip` file.
13. Click "Install" or "Upload".
14. Wait for the message "Application Installed".
15. If you see an error, check that `manifest` is at the root of the zip.
16. On the Roku, find and open the "Home Assistant" channel.

### Using the command line

1. Open a terminal or command prompt.
2. Go to the folder that contains `roku-ha.zip`.
3. Run this command:

```
curl -s --digest -u rokudev:YOUR_PASSWORD -F mysubmit=Install -F archive=@roku-ha.zip http://ROKU_IP/plugin_install
```

4. Replace YOUR_PASSWORD with your developer password.
5. Replace ROKU_IP with your Roku IP address.
6. Wait for "Application Installed".
7. Open the "Home Assistant" channel on the Roku.

## Update the app later

1. Make your changes to the files.
2. Create a new zip file.
3. Upload it the same way.
4. The new version replaces the old one.

## Common problems

- "Invalid credentials": Check the password. The user name must be `rokudev`.
- "Application not installed": Check that `manifest` is at the root of the zip.
- "Connection refused": Check the IP address. Make sure the Roku is on.
- "No video": Use an `http://` address for Home Assistant.
- "Channel not found": Open the channel from the Roku home screen.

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

See `SETUP.md` for address and token steps.
