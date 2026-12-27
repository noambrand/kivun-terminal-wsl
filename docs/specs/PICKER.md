# The folder picker: what it asks, and how its window fits

*`payload/folder-picker.hta` (and the generated `.html`), `payload/webview-shim.js` (and its copy in `picker-app`),
`picker-app/Program.cs`. Checks: `tools/test-picker.js`, `tools/test-picker-view.js` (the real page in a hidden Chrome).*

Noam, 2026-12-27, on Launchpad AI's window: "what would look most natural for a user so a new user will understand exactly what
is needed from him and why it exists"; "it is preferable that when the advanced is not open the user will see the launch button
and not need to scroll down"; then: "also Kivun can have the similar improvement". The window opened with "Profile", which means
nothing before something is saved, and hid the model and the conversation choice under Advanced options.

1. The window asks two things, each with one line that says why: **1 Choose your project folder** ("Claude works on the files in
   this folder.") and **2 Choose how Claude works** ("Ready for most work. Change only what you want."): the model and the
   conversation. Advanced options holds the rest: 3 quick options and custom flags, 4 startup slash commands, 5 environment
   variables, 6 sound alerts, 7 terminal color, 8 WSL memory limit, and the Open config.txt button.
2. A profile is called a **saved project** in everything the person reads. The saved ones stand in step 1 as tags, with Rename and
   Remove at the right edge, and the row shows only once something besides Default is saved. **Save as a project...** stands beside
   Launch and offers the folder's own name. Remove says that the folder and its files stay. `profiles.json` keeps its fields.
3. Advanced options starts closed.
4. With Advanced options closed the whole window fits a 1536x864 screen with nine saved projects and the update notice, with no
   scroll bar, and is only as tall as its page. Cancel, Launch and an error message stay at the bottom of the window on smaller
   screens and with Advanced options open. The window with its title bar never goes behind the taskbar.
5. The same holds at 125% and 150% display scaling.
6. The window's title is "Kivun Terminal".
7. Opening the window never waits for Ubuntu: it is woken in the background, and its sound settings are read when Advanced options
   opens for the first time. The update check starts once the window has its size.
8. What a launch hands over is unchanged, file for file.
