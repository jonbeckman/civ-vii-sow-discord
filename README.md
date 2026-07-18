# Sabotage Foreign Relations

Sabotage Foreign Relations v0.4.0 is a local-test beta for Sid Meier's Civilization VII. It adds an Espionage Action that secretly damages the relationship between two foreign leaders. Repeated operations can push a relationship from friendly to neutral, unfriendly, or hostile; an Alliance ends when the relationship falls far enough.

## How it works

Open diplomacy with any living major leader you have met. Under **Espionage Actions**, a single **Sabotage Foreign Relations** row appears with a **Target** button. Select **Target** to open a leader picker modeled on Civilization VII's Incite Raid dialog. Each eligible leader is listed with a relationship icon and the exact Influence cost.

The leader whose diplomacy screen is open is the action's first target. The leader selected in the picker is the relationship partner. Confirming the selection spends Influence immediately; when the timer expires, the first target's relationship with the chosen partner is reduced by the configured amount.

The operation is unavailable if either leader is you, the leaders have not met, they are already at war, or another Sabotage Foreign Relations operation is already active against the same pair. Reversing the pair does not bypass that active-operation limit.

## Dynamic Influence cost

The cost is determined solely by the target leader's relationship with the named leader:

| Their current relationship | Influence cost |
| --- | ---: |
| Hostile | 90 |
| Unfriendly | 120 |
| Neutral | 150 |
| Friendly | 210 |
| Helpful | 280 |
| Alliance | 390 |

An active Alliance always uses the 390 cost, even if its underlying relationship has already slipped into the Friendly band. Your own relationship with either leader does not affect the cost. The requirement that you have met both leaders is only a knowledge check.

The tier is selected when the action is started and is not repriced while agents are in the field.

## New-game settings

| Setting | Options | Default |
| --- | --- | --- |
| Action Duration | 5, 10, 15, 20 turns | 10 turns |
| Relationship Hit | 30, 40, 50, 60 | 60 |

The settings appear under **Sabotage Foreign Relations** in advanced game setup. They cannot be changed after the game starts.

The default 60-point hit is enough to end even a maximum-strength Alliance in one operation: a maximally Helpful relationship is 90, and reducing it to Neutral at 30 causes Civilization VII to end the Alliance. Lower settings support a slower campaign of repeated operations.

Reaching Hostile does not force a declaration of war. It creates a diplomatic climate in which an AI leader may choose war, but war remains a separate AI decision.

## Installation

Copy or extract the complete `sabotage-foreign-relations` folder into the Civilization VII `Mods` folder:

- macOS: `~/Library/Application Support/Civilization VII/Mods/`
- Windows: `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VII\Mods\`

Create the `Mods` folder if it does not exist. The resulting layout must include:

```text
Mods/
  sabotage-foreign-relations/
    sabotage-foreign-relations.modinfo
```

Restart Civilization VII and confirm **Sabotage Foreign Relations** appears and is enabled under **Add-Ons**, then start a new game. Existing saves and operations from earlier development versions are not supported because this release uses the renamed package and database identifiers.

## Compatibility and test status

The package contains XML, SQL, localization, and JavaScript UI files only. It has no native executable code, so the same package is intended for macOS and Windows.

The complete target-picker flow was tested locally on macOS with Civilization VII 1.4.1.30 (build 1272917) before the current cost rebalance:

- 34 loaded major-leader types generated 6,732 priced actions and 13,464 stages with no type-hash collisions.
- A major leader's diplomacy screen showed exactly one Sabotage Foreign Relations row with a Target button.
- The target picker showed each eligible leader's relationship icon and engine-authoritative cost.
- Confirming a target selected the matching relationship-tier backing action and deducted the displayed Influence exactly once.
- The operation's cost stayed independent of the player's relationship with either foreign leader.
- Two consecutive uses of the same Neutral-tier action each completed in 5 turns and each produced a separate exact -30 relationship event.
- The UI refreshed to the matching cost tier as the foreign relationship changed.
- Completing the Unfriendly operation moved the pair to Hostile without automatically declaring war.
- An open diplomacy-project query took approximately 268-332 ms with the full 34-leader action matrix.
- Gameplay database foreign keys, localization, ModInfo, and UI-script loading completed without Sabotage Foreign Relations errors.

The updated 90/120/150/210/280/390 schedule has automated SQL/UI validation but still needs a fresh live pricing smoke test. The existing-save default-effect fallback and post-action My Actions refresh still need a clean live save-load smoke test.

A clean Windows smoke test is still recommended before public release.

## Current limitations

- Sabotage Foreign Relations is deterministic in v0.4.0: it completes successfully and cannot be revealed or stopped by Counter Spy.
- There is no discovery chance yet. The operation therefore cannot damage your relationship with either leader.
- Hostility can influence AI behavior but does not guarantee or directly trigger war.
- Availability filtering uses Civilization VII's current diplomacy UI implementation. A future game update may require a compatibility patch.
- Games containing duplicate living instances of either encoded leader type fail closed and hide the affected action.
- Multiplayer and AI use have not been validated. This release is single-player-first.
- English (`en_US`) text only.
- Uses an existing base-game espionage icon.

The generated implementation is an engine workaround. Custom diplomacy action IDs do not retain arbitrary target-player data through the native espionage-operation path, and native cost columns price the player's relationship with the selected leader. Sabotage Foreign Relations therefore keeps fixed-price action variants for every ordered pair of major leader types. Its UI combines the currently valid variants into one row and maps the leader chosen in the target dialog back to the correct engine-authoritative action.

## Troubleshooting

If the action does not appear:

1. Confirm you have met both foreign leaders.
2. Confirm the two foreign leaders have met each other.
3. Confirm neither leader is you and neither has been eliminated.
4. Confirm the two leaders are not already at war.
5. Confirm no Sabotage Foreign Relations operation is already active between the same pair.
6. Confirm the mod was enabled before starting the game.
7. Confirm the folder is not accidentally nested as `sabotage-foreign-relations/sabotage-foreign-relations/`.

Logs are available in:

- macOS: `~/Library/Application Support/Civilization VII/Logs/`
- Windows: `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VII\Logs\`

Check `Database.log`, `Modding.log`, and `UI.log` for `sabotage-foreign-relations` or `SABOTAGE_FOREIGN_RELATIONS` identifiers.

## Publishing

Civilization VII supports Steam Workshop publishing through its Modding SDK and Workshop Uploader. The current Development Tools package is Windows-only, so official Workshop upload requires access to Windows even though the mod package itself is platform-neutral.

Before publishing v0.4.0:

- Complete a clean Windows smoke test.
- Decide whether multiplayer should be supported or explicitly excluded.
- Add a Workshop preview image and release notes.

## License

Sabotage Foreign Relations is released under the GNU Affero General Public License v3.0. See `LICENSE` for the full terms.

## Source layout

```text
sabotage-foreign-relations/
  LICENSE
  README.md
  sabotage-foreign-relations.modinfo
  config/setupparameters.sql
  data/sabotage-foreign-relations.sql
  data/effects/relationship-{30,40,50,60,default}.xml
  data/settings/duration-{5,10,15,20}.sql
  text/en_us/sabotage-foreign-relations-text.xml
  ui/sabotage-foreign-relations-availability.js
  ui/screen-sabotage-foreign-relations-target-select.js
```
