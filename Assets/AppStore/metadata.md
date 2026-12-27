# App Store metadata, version 2.0.0

Copy for App Store Connect. Character limits are in brackets.

## Name [30]

Mini Space Journey

## Subtitle [30]

Crown-controlled space shooter

## Promotional text [170]

Version 2.0 is a whole new game: waves, bosses, power-ups, shields, bombs, combos and Game Center leaderboards. All of it on your wrist, steered with the Digital Crown.

## Description [4000]

Mini Space Journey is an arcade space shooter made only for Apple Watch.

Turn the Digital Crown to fly. Your ship fires on its own, so one finger is all you need. A run takes a minute or two, which makes it a good fit for a queue, a commute or a coffee break.

WHAT IS IN YOUR WAY
• Asteroids that tumble down and sometimes aim at you
• Saucers that weave from side to side and shoot back
• Armoured satellites that take several hits
• A boss every fifth wave

WHAT HELPS YOU
• Weapon upgrades: double and triple shot
• Rapid fire
• A shield that absorbs one hit
• Bombs: tap the screen to clear everything around you
• Extra lives

HOW TO SCORE BIG
Chain your kills to build a multiplier of up to x5. Let an enemy slip past and the combo is gone.

COMPETE
Sign in to Game Center to post your best score and see how you rank against everyone or only your friends.

MADE FOR THE WATCH
• Digital Crown steering with adjustable sensitivity
• Haptic feedback for hits, power-ups and bosses
• Sound effects that you can turn off
• The game pauses when you lower your wrist

SHOW OFF
• Pick a ship skin in the Hangar
• Share a score card with your name, score and ship after each run

No ads. No accounts. Ship skins are optional one-time purchases and change only the look of your ship.

## Keywords [100]

space,shooter,arcade,crown,watch,game,aliens,retro,pixel,boss,leaderboard,asteroids,ufo,highscore

## What's New in This Version [4000]

Mini Space Journey 2.0 is a full rebuild.

• Waves that get faster, with a boss every fifth wave
• Three enemy types with their own behaviour
• Power-ups: weapon upgrades, rapid fire, shield, bombs and extra lives
• Three lives and a x5 combo multiplier
• Game Center leaderboards for everyone and for friends
• Settings: Digital Crown sensitivity and sound on/off
• Hangar: optional ship skins
• Share a score card after each run
• Sound effects, new explosions, screen shake and smoother steering
• Now requires watchOS 9 or later

## Screenshots

`Screenshots/<width>x<height>/` holds one set per Apple Watch display size:

| Folder | Display |
| --- | --- |
| 410x502 | Ultra (49mm) |
| 416x496 | Series 10 and later (46mm) |
| 396x484 | Series 7 to 9 (45mm) |
| 368x448 | Series 4 to 6 and SE (44mm) |

The 410x502 set is rendered from the game scene at native resolution. The other sizes are scaled and cropped from it. The clock in the corner is added to match how the game looks on a watch.

## In-app purchases

Create each one as a non-consumable. The product IDs are in `Helper/Store.swift`.

| Reference name | Product ID | Suggested price |
| --- | --- | --- |
| Comet skin | `si.popov.daniil.MiniSpaceJourney.skin.comet` | 0.99 |
| Nebula skin | `si.popov.daniil.MiniSpaceJourney.skin.nebula` | 0.99 |
| Solar skin | `si.popov.daniil.MiniSpaceJourney.skin.solar` | 0.99 |
| Falcon skin | `si.popov.daniil.MiniSpaceJourney.skin.falcon` | 1.99 |
| Falcon Azure skin | `si.popov.daniil.MiniSpaceJourney.skin.falconazure` | 1.99 |
| Falcon Viper skin | `si.popov.daniil.MiniSpaceJourney.skin.falconviper` | 1.99 |
| Titan skin | `si.popov.daniil.MiniSpaceJourney.skin.titan` | 2.99 |
| Titan Crimson skin | `si.popov.daniil.MiniSpaceJourney.skin.titancrimson` | 2.99 |
| Titan Arctic skin | `si.popov.daniil.MiniSpaceJourney.skin.titanarctic` | 2.99 |
| Void skin | `si.popov.daniil.MiniSpaceJourney.skin.void` | 3.99 |
| Void Ember skin | `si.popov.daniil.MiniSpaceJourney.skin.voidember` | 3.99 |
| Void Aurora skin | `si.popov.daniil.MiniSpaceJourney.skin.voidaurora` | 3.99 |

Comet, Nebula and Solar are colourways of the classic ship. Falcon, Titan and Void are new ship models, each with two colourways.

## Game Center

Leaderboard ID: `si.popov.daniil.MiniSpaceJourney.highscore`
Display name: High Score
Score format: integer, high to low, best score
