# Sow Discord

Sow Discord v0.2.0 is a local-test beta for Sid Meier's Civilization VII. It adds an Espionage Action that secretly damages the relationship between two foreign leaders. Repeated operations can push a relationship from friendly to neutral, unfriendly, or hostile; an Alliance ends when the relationship falls far enough.

## How it works

Open diplomacy with any living major leader you have met. Under **Espionage Actions**, Sow Discord appears once for each other eligible foreign leader known to both of you, for example:

- `Sow Discord: Augustus`
- `Sow Discord: Amina`

The leader whose diplomacy screen is open is the action's target. The named leader is the relationship partner. Starting the action spends Influence immediately; when the timer expires, the target's relationship with the named leader is reduced by the configured amount.

The operation is unavailable if either leader is you, the leaders have not met, they are already at war, or another Sow Discord operation is already active against the same pair. Reversing the pair does not bypass that active-operation limit.

## Dynamic Influence cost

The cost is determined solely by the target leader's relationship with the named leader:

| Their current relationship | Influence cost |
| --- | ---: |
| Hostile | 60 |
| Unfriendly | 90 |
| Neutral | 120 |
| Friendly | 180 |
| Helpful | 240 |
| Alliance | 360 |

An active Alliance always uses the 360 cost, even if its underlying relationship has already slipped into the Friendly band. Your own relationship with either leader does not affect the cost. The requirement that you have met both leaders is only a knowledge check.

The tier is selected when the action is started and is not repriced while agents are in the field.

## New-game settings

| Setting | Options | Default |
| --- | --- | --- |
| Action Duration | 5, 10, 15, 20 turns | 10 turns |
| Relationship Hit | 30, 40, 50, 60 | 60 |

The settings appear under **Sow Discord** in advanced game setup. They cannot be changed after the game starts.

The default 60-point hit is enough to end even a maximum-strength Alliance in one operation: a maximally Helpful relationship is 90, and reducing it to Neutral at 30 causes Civilization VII to end the Alliance. Lower settings support a slower campaign of repeated operations.

Reaching Hostile does not force a declaration of war. It creates a diplomatic climate in which an AI leader may choose war, but war remains a separate AI decision.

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

Restart Civilization VII, confirm **Sow Discord** appears and is enabled under **Add-Ons**, then start a new game. Sow Discord v0.2.0 changes generated action IDs and does not support migrating an in-progress v0.1 operation. Finish the old game before updating, or begin a new game with v0.2.0.

## Compatibility and test status

The package contains XML, SQL, localization, and JavaScript UI files only. It has no native executable code, so the same package is intended for macOS and Windows.

Tested locally on macOS with Civilization VII 1.4.1.30 (build 1272917):

- 34 loaded major-leader types generated 6,732 priced actions and 13,464 stages with no type-hash collisions.
- A Neutral Augustus-Amina operation cost exactly 120 Influence even while the player was Helpful with Augustus.
- Two consecutive uses of the same Neutral-tier action each completed in 5 turns and each produced a separate exact -30 relationship event.
- The UI moved from Neutral at 120 to Unfriendly at 90 and then Hostile at 60 as the foreign relationship changed.
- Completing the Unfriendly operation moved the pair to Hostile without automatically declaring war.
- An open diplomacy-project query took approximately 268-332 ms with the full 34-leader action matrix.
- Gameplay database foreign keys, localization, ModInfo, and UI-script loading completed without Sow Discord errors.

A clean Windows smoke test is still recommended before public release.

## Current limitations

- Sow Discord is deterministic in v0.2.0: it completes successfully and cannot be revealed or stopped by Counter Spy.
- There is no discovery chance yet. The operation therefore cannot damage your relationship with either leader.
- Hostility can influence AI behavior but does not guarantee or directly trigger war.
- v0.1 saves with an operation in progress are not supported by v0.2.0.
- Availability filtering uses Civilization VII's current diplomacy UI implementation. A future game update may require a compatibility patch.
- Games containing duplicate living instances of either encoded leader type fail closed and hide the affected action.
- Multiplayer and AI use have not been validated. This release is single-player-first.
- English (`en_US`) text only.
- Uses an existing base-game espionage icon.

The generated implementation is an engine workaround. Custom diplomacy action IDs do not retain arbitrary target-player data through the native espionage-operation path, and native cost columns price the player's relationship with the selected leader. Sow Discord generates fixed-price action variants for every ordered pair of major leader types, then exposes only the variant matching the two foreign leaders' actual relationship.

## Troubleshooting

If the action does not appear:

1. Confirm you have met both foreign leaders.
2. Confirm the two foreign leaders have met each other.
3. Confirm neither leader is you and neither has been eliminated.
4. Confirm the two leaders are not already at war.
5. Confirm no Sow Discord operation is already active between the same pair.
6. Confirm the mod was enabled before starting the game.
7. Confirm the folder is not accidentally nested as `sow-discord/sow-discord/`.

Logs are available in:

- macOS: `~/Library/Application Support/Civilization VII/Logs/`
- Windows: `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VII\Logs\`

Check `Database.log`, `Modding.log`, and `UI.log` for `sow-discord` or `SOW_DISCORD`.

## Publishing

Civilization VII supports Steam Workshop publishing through its Modding SDK and Workshop Uploader. The current Development Tools package is Windows-only, so official Workshop upload requires access to Windows even though the mod package itself is platform-neutral.

Before publishing v0.2.0:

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
  data/settings/duration-{5,10,15,20}.sql
  text/en_us/sow-discord-text.xml
  ui/sow-discord-availability.js
```
