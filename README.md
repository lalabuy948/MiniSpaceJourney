<br>

<h1 align="center">Mini Space Journey 🚀</h1>

<p align="center">
  <a href="https://developer.apple.com/swift/"><img src="https://badgen.net/badge/Swift/5.2/orange"/></a>
  <a href="https://github.com/lalabuy948/MiniSpaceJourney/releases"><img src="https://badgen.net/github/release/lalabuy948/MiniSpaceJourney"/></a>
  <a href="/LICENCE"><img src="https://img.shields.io/badge/licence-ccpl-green"/></a>
</p>

<p align="center">
  Arcade space shooter for Apple Watch, steered with the Digital Crown.<br>
  Written in <code>swift 5</code> using <code>spriteKit</code> for watchOS 9+.
</p>

<br><br>

![preview](/github/2.0.0/preview.png)

<hr>
<br>

<p align="center">
  <img src="/github/2.0.0/record-2.0.0.gif" alt="Gameplay" width="205">
  <img src="/Assets/AppStore/Screenshots/410x502/02-boss.png" alt="Boss fight" width="205">
  <img src="/Assets/AppStore/Screenshots/410x502/03-power-ups.png" alt="Power-ups" width="205">
  <img src="/Assets/AppStore/Screenshots/410x502/06-game-over.png" alt="Game over" width="205">
</p>

## Features

- Waves that get faster, with a boss every 5th wave
- Three enemies: homing asteroids, weaving saucers that shoot back, armoured satellites
- Power-ups: double and triple shot, rapid fire, shield, bombs, extra lives
- Three lives and a combo multiplier up to x5
- Game Center leaderboard for everyone or friends only
- Settings for Digital Crown sensitivity and sound
- Hangar with ship skins (in-app purchases)
- Score card to share after each run
- Haptics, sound effects and a pause when you lower your wrist

## How to play

- Turn the Digital Crown to fly. The ship fires on its own.
- Tap to detonate a bomb. It clears the screen and hurts the boss.
- Chain kills to raise the score multiplier (up to x5).
- Catch capsules: `W` weapon upgrade, `R` rapid fire, `S` shield, `B` bomb, ship icon extra life.
- A boss arrives every 5th wave.

## Game Center

The leaderboard needs a one-time setup in App Store Connect:

1. Enable Game Center for the app.
2. Add a classic leaderboard with the ID `si.popov.daniil.MiniSpaceJourney.highscore` (integer, high to low, best score).

The ID lives in `Helper/GameCenter.swift`.

## Ship skins

Skins are non-consumable in-app purchases. They change only the look of the ship.

To add a skin:

1. Add an image set to `MiniSpaceJourney WatchKit App/Assets.xcassets`. Keep the proportions of `shuttle` (square, nose up).
2. Add a line to `Skins.all` in `Helper/Store.swift` with a name, the image set name and a product ID.
3. Create a non-consumable with the same product ID in App Store Connect, and add it to `Skins.storekit` for local tests.

There are twelve paid skins: three colourways of the classic ship, and the Falcon, Titan and Void models with three colourways each. Each skin has its own engine flame colour in `Skins.all`.

To test purchases without App Store Connect, set `Skins.storekit` as the StoreKit configuration of the run scheme in Xcode.

## Art credits

The game changes its alien set and background every three waves. The `retro` and `warp` image sets come from three free packs by Luis Zuno (ansimuz) on OpenGameArt: [Space Ship Shooter Pixel Art Assets](https://opengameart.org/content/space-ship-shooter-pixel-art-assets), [Warped Space Shooter](https://opengameart.org/content/warped-space-shooter) and [Space Background](https://opengameart.org/content/space-background-3).

## Promo assets

- `Assets/AppStore/metadata.md`: App Store name, subtitle, description, keywords and release notes
- `Assets/AppStore/Screenshots/`: screenshot sets for each Apple Watch display size
- `Assets/Promo/promo.html`: source of the cover and promo cards. Open it in a browser, add `?card=1` to `?card=6` for the cards, and take a 1500x800 (cover) or 1080x1350 (card) screenshot to re-render

Tech used: 
- https://www.midjourney.com
- https://www.remove.bg
- https://www.appicon.co/#image-sets
- https://www.figma.com
