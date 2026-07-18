# Sabotage Foreign Relations

Tired of dragging a friend into war against you because they're allied with your enemy?

Sabotage Foreign Relations adds an Espionage Action that secretly damages the relationship between two foreign leaders. Repeated operations can push a relationship from friendly to neutral, unfriendly, or hostile; an Alliance ends when the relationship falls far enough.

## How it works

Open diplomacy with any living major leader you have met. Under **Espionage Actions**, a single **Sabotage Foreign Relations** row appears with a **Target** button. Select **Target** to open a leader picker modeled on Civilization VII's Incite Raid dialog. Each eligible leader is listed with a relationship icon and the exact Influence cost.

The leader whose diplomacy screen is open is the action's first target. The leader selected in the picker is the relationship partner. Confirming the selection spends Influence immediately; when the timer expires, the first target's relationship with the chosen partner is reduced by the configured amount.

While the operation is active, it appears under **My Actions** on the first target's diplomacy screen. The native action card shows its timer, and its tooltip names the relationship partner.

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

Existing saves are supported. When a save predates the mod and therefore has no Sabotage Foreign Relations settings, the action uses the defaults: 10 turns and a 60-point relationship hit.

The default 60-point hit is enough to end even a maximum-strength Alliance in one operation: a maximally Helpful relationship is 90, and reducing it to Neutral at 30 causes Civilization VII to end the Alliance. Lower settings support a slower campaign of repeated operations.

Reaching Hostile does not force a declaration of war. It creates a diplomatic climate in which an AI leader may choose war, but war remains a separate AI decision.

## Current limitations

- Sabotage Foreign Relations is deterministic in v0.5.0: it completes successfully and cannot be revealed or stopped by Counter Spy.
- There is no discovery chance yet. The operation therefore cannot damage your relationship with either leader.
- Hostility can influence AI behavior but does not guarantee or directly trigger war.
- Multiplayer and AI use have not been validated. This is for single-player use only.
- English (`en_US`) text only.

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

Before publishing v0.5.0:

- Complete a clean Windows smoke test.
- Add a Workshop preview image and release notes.

## License

Sabotage Foreign Relations is released under the GNU Affero General Public License v3.0. See `LICENSE` for the full terms.
