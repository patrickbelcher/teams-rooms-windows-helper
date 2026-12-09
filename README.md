# MTR Helper: a helper tool for Microsoft Teams Rooms on Windows

*Unofficial. Not affiliated with or endorsed by Microsoft.*

A small helper tool for provisioning and troubleshooting Microsoft Teams Rooms on Windows. A simple cmd line driven Menu with useful commands. This is a workflow that I found saved time for multi-room deployments. At time of writing custom backgrounds for Teams Rooms on Windows are still not configurable from Pro Management Portal.

## USB layout

```
Setup.cmd                    <- run this from the USB (once per device). Copies contents to Skype Admin user desktop.
MTR Helper\
  Run-MTR-Helper.cmd         <- the launcher: use this on the desktop afterwards
  MTR-Helper-Menu.ps1        <- the menu itself; started by the launcher, do not run it directly
MTR Backgrounds\
  Single\Display\   one image for the single room's display
  Single\Console\   one image for the touch console (optional)
  Dual\Left\        one image, left half of the artwork
  Dual\Right\       one image, right half of the artwork
  Dual\Console\     one image for the touch console (optional)
```

Images can be any name, `.jpg`, `.jpeg` or `.png`. Put one in each folder (if there are several, the
first is used). The script writes the SkypeSettings.XML from the folders: the image names don't matter, they are copied as `Main-FoR`, `Extended-FoR` and `Console`.

Single and dual rooms have separate folders, so they can use different images, resolutions and console images.
(If a single room should reuse the dual rooms' left image, put a copy in `Single\Display`.)
The script asks "single or dual?" and maps the folders to Teams Rooms' display slots:

| Room       | Folder           | Goes in the                                                   |
| ---------- | ---------------- | ------------------------------------------------------------- |
| **Single** | `Single\Display` | **main display slot** (a single room has no extended display) |
| **Single** | `Single\Console` | touch console slot                                            |
| **Dual**   | `Dual\Right`     | **main display slot** (the right display)                     |
| **Dual**   | `Dual\Left`      | **extended display slot** (the left display)                  |
| **Dual**   | `Dual\Console`   | touch console slot                                            |

## Use

**From the USB root**: double-click `Setup.cmd`. It copies the `MTR Helper` and `MTR Backgrounds` folders to the desktop (overwriting any earlier copy), then starts the helper, which asks for admin rights.

**From the Desktop**: run `Desktop\MTR Helper\Run-MTR-Helper.cmd`

## Menu

| Option | What it does                                                                                                                                                                                                                                             |
| ------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1      | Asks single or dual, checks the images, copies them to the Teams Rooms `LocalState` folder as `Main-FoR` (main display slot), `Extended-FoR` (extended display slot) and `Console` (keeping the extension), writes `SkypeSettings.xml`, offers a restart |
| 2      | Collects logs (`CollectSrsV2Logs.ps1`), zip goes to `C:\rigel`                                                                                                                                                                                           |
| 3      | Clears the Teams Rooms cache, offers a restart                                                                                                                                                                                                           |
| 4      | Applies current region and language (`ApplyCurrentRegionAndLanguage.ps1`), then offers to clear the cache and restart                                                                                                                                    |

For option 4, run after installing and setting the language in Windows settings [manually](https://learn.microsoft.com/en-us/microsoftteams/rooms/rooms-operations#teams-rooms-on-windows-language-settings).

## Image checks (option 1)

- **Size:** an image below Microsoft's minimum (1920x1080 for front-of-room images, 1280x800 for the console) puts
  **all** displays on "No Theme", so the script stops and asks before copying (default No).
- **Recommended sizes:** 1920x1080 or 3840x2160 (16:9), or 2560x1080 or 3840x1645 (21:9). Any other size at or above
  the minimum is copied with a warning that it will be scaled or cropped. 
- **File size:** over 2 MB gives a warning: "if backgrounds aren't applied, try compressing the files".
  Microsoft gives no maximum for Teams Rooms on Windows, but from experience, not all images consistently apply. 
- **Missing images:** a dual room needs both `Left` and `Right`, a single room needs `Single\Display`. Otherwise
  the script stops. Folders for the other room type are ignored.

## XML file

Dual room example. A single room has only the main display slot line, holding the `Single\Display` image, plus Console if there is one:

```xml
<SkypeSettings>
  <Theming>
    <ThemeName>Custom</ThemeName>
    <CustomBackgroundMainFoRDisplay>Main-FoR.jpg</CustomBackgroundMainFoRDisplay>
    <CustomBackgroundExtendedFoRDisplay>Extended-FoR.jpg</CustomBackgroundExtendedFoRDisplay>
    <CustomBackgroundConsole>Console.jpg</CustomBackgroundConsole>
  </Theming>
</SkypeSettings>
```

The app reads `SkypeSettings.xml` at startup and then deletes it. Elements left out stay unchanged, this only
touches the theme.

It does not set dual mode, set mode via MTR console UI.

Microsoft recommends the Pro Management Portal over XML for settings generally, but for Teams Rooms on Windows custom backgrounds, the documented method is the `<Theming>` element in the XML file. The portal's custom-background upload is for Teams Rooms on Android.

MTR: main display is typically on
the right and the extended display on the left. See [XML configuration file](https://learn.microsoft.com/microsoftteams/rooms/xml-config-file) and [Custom backgrounds](https://learn.microsoft.com/en-us/microsoftteams/rooms/custom-backgrounds?tabs=Enhanced).

## Commands

Elevated prompt, Admin mode. From [Teams Rooms operations](https://learn.microsoft.com/en-us/microsoftteams/rooms/rooms-operations).

```
powershell -ExecutionPolicy Unrestricted C:\rigel\x64\scripts\provisioning\ScriptLaunch.ps1 CollectSrsV2Logs.ps1
powershell -ExecutionPolicy Unrestricted C:\rigel\x64\scripts\provisioning\ScriptLaunch.ps1 ApplyCurrentRegionAndLanguage.ps1
```

Cache (delete the contents):

```
C:\Users\Skype\AppData\Local\Packages\MSTeamsRooms_8wekyb3d8bbwe\LocalCache\Microsoft\MSTeams
```

Backgrounds go to `C:\Users\Skype\AppData\Local\Packages\Microsoft.SkypeRoomSystem_8wekyb3d8bbwe\LocalState`
(a different package name from the cache, as Microsoft documents).

## Sources

- [Teams Rooms operations](https://learn.microsoft.com/en-us/microsoftteams/rooms/rooms-operations): logs, region and language, cache
- [Custom backgrounds](https://learn.microsoft.com/en-us/microsoftteams/rooms/custom-backgrounds?tabs=Enhanced): folder, resolutions, image count, theme elements
- [XML configuration file](https://learn.microsoft.com/microsoftteams/rooms/xml-config-file): `SkypeSettings.xml`

## Licence

MIT. See [LICENSE](LICENSE).
