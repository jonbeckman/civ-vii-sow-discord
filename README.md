# Sow Discord

Sow Discord v0.1.0 is a local-test beta for Sid Meier's Civilization VII. It adds a configurable Espionage Action that damages the relationship between another leader and one of their allies. When that relationship reaches Neutral, Civilization VII ends the Alliance.

## How it works

Open diplomacy with a leader who is allied with another living major leader you have met. Under Espionage Actions, Sow Discord appears once for each eligible ally, for example:

- `Sow Discord: Augustus`
- `Sow Discord: Amina`

Starting the action spends the configured Influence immediately. When its timer expires, the selected leader's relationship with the named ally is reduced by the configured amount.

The default 60-point hit is designed to break an Alliance in one operation: a maximally Helpful relationship is 90, and reducing it to Neutral at 30 causes the game to end the Alliance. Lower settings let you weaken the relationship without necessarily breaking it immediately.

## New-game settings

| Setting | Options | Default |
| --- | --- | --- |
| Influence Cost | 60, 120, 180, 240 | 120 |
| Action Duration | 5, 10, 15, 20 turns | 10 turns |
| Relationship Hit | 30, 40, 50, 60 | 60 |

The settings appear under **Sow Discord** in advanced game setup. They cannot be changed after the game starts.

## Installation

Copy or extract the complete `sow-discord` folder into the Civilization VII `Mods` folder:

- macOS: `~/Library/Application Support/Civilization VII/Mods/`
- Windows: `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VII\Mods\`

Create the `Mods` folder if it does not exist. The resulting layout must include:

```text
Mods/
  sow-discord/
    sow-discord.modinfo
```

Restart Civilization VII, confirm **Sow Discord** appears and is enabled under **Add-Ons**, then start a new game. Because the mod changes gameplay data and game-setup settings, do not add it to an existing save.

## Compatibility and test status

The package contains XML, SQL, localization, and JavaScript UI files only. It has no native executable code, so the same package is intended for macOS and Windows.

Tested locally on:

- macOS on Apple Silicon
- Civilization VII 1.4.1.30 (build 1272917)
- 34 loaded major-leader types, producing 1,122 ordered leader-pair actions
- 60 Influence / 5 turns / 60 relationship: exact 60-point up-front spend and exact one-time 60-point relationship reduction
- End-to-end Alliance break: the relationship moved from Helpful to Neutral when the action completed, and the game ended the Alliance immediately
- Database, localization, ModInfo, and UI-script loading without Sow Discord errors

A clean Windows smoke test is still recommended before public release.

## Current limitations

- Sow Discord is deterministic in v0.1.0: it completes successfully and cannot be revealed or stopped by Counter Spy.
- A 30-, 40-, or 50-point hit may leave a very strong Alliance above Neutral. Use 60 for the one-operation break behavior.
- Eligibility is checked when the action is shown and started. The operation does not revalidate the Alliance if diplomacy changes while it is running.
- Availability filtering uses Civilization VII's current diplomacy UI implementation. A future game update may require a compatibility patch.
- Games containing duplicate living instances of an encoded leader type fail closed and hide the affected action.
- Multiplayer and AI use have not been validated. This release is single-player-first.
- English (`en_US`) text only.
- Uses an existing base-game espionage icon.

The deterministic implementation is an engine workaround. Custom diplomacy action IDs do not retain arbitrary target-player data through the native espionage-operation path. Sow Discord instead generates an action for each ordered pair of major leader types and filters those actions to the currently valid Alliance.

## Troubleshooting

If the action does not appear:

1. Confirm the selected leader has an Alliance with another living major leader.
2. Confirm you have met that ally.
3. Confirm the ally is neither you nor the selected leader.
4. Confirm the mod was enabled before starting the game.
5. Confirm the folder is not accidentally nested as `sow-discord/sow-discord/`.

Logs are available in:

- macOS: `~/Library/Application Support/Civilization VII/Logs/`
- Windows: `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VII\Logs\`

Check `Database.log`, `Modding.log`, and `UI.log` for `sow-discord` or `SOW_DISCORD`.

## Publishing

Civilization VII supports Steam Workshop publishing through its Modding SDK and Workshop Uploader. The current Development Tools package is Windows-only, so official Workshop upload requires access to Windows even though the mod package itself is platform-neutral.

Before publishing v0.1.0:

- Complete a clean Windows smoke test.
- Decide whether multiplayer should be supported or explicitly excluded.
- Add a Workshop preview image and release notes.

## License

Sow Discord is released under the GNU Affero General Public License v3.0. See `LICENSE` for the full terms.

## Source layout

```text
sow-discord/
  LICENSE
  README.md
  sow-discord.modinfo
  config/setupparameters.sql
  data/sow-discord.sql
  data/effects/relationship-{30,40,50,60}.xml
  data/settings/cost-{60,120,180,240}.sql
  data/settings/duration-{5,10,15,20}.sql
  text/en_us/sow-discord-text.xml
  ui/sow-discord-availability.js
```
