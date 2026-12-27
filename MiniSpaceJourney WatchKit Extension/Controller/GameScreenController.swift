//
//  InterfaceController.swift
//  MiniSpaceJourney Extension
//
//  Created by Daniil Popov on 6/15/19.
//  Copyright © 2019 Daniil Popov. All rights reserved.
//

import WatchKit
import Foundation


class GameScreenController: WKInterfaceController, WKCrownDelegate {

    @IBOutlet var skInterface: WKInterfaceSKScene!

    var gameScene: GameScene!
    private var crownSensitivity = 1.0

    override func awake(withContext context: Any?) {
        super.awake(withContext: context)

        crownSequencer.delegate = self
        crownSensitivity = SettingsMenuController.crownSensitivity

        let skin = Skins.selected
        let scene = GameScene(size: WKInterfaceDevice.current().screenBounds.size, shipImage: skin.image,
                              flameColor: UIColor(red: skin.flame.red, green: skin.flame.green, blue: skin.flame.blue, alpha: 1))
        scene.scaleMode = .aspectFill
        let isSoundOn = SettingsMenuController.isSoundOn
        scene.onEvent = { [unowned scene] event in
            let haptic: WKHapticType?
            let sound: String
            switch event {
            case .kill: (haptic, sound) = (nil, "kill")
            case .hit: (haptic, sound) = (.directionDown, "hit")
            case .powerUp: (haptic, sound) = (.directionUp, "powerup")
            case .bomb: (haptic, sound) = (.notification, "bomb")
            case .wave: (haptic, sound) = (.start, "wave")
            case .bossDown: (haptic, sound) = (.success, "boss")
            case .gameOver(let score):
                (haptic, sound) = (.failure, "gameover")
                GameCenter.submit(score)
            }
            if let haptic = haptic { WKInterfaceDevice.current().play(haptic) }
            if isSoundOn {
                scene.run(.playSoundFileNamed(sound + ".wav", waitForCompletion: false))
            }
        }
        gameScene = scene

        skInterface.presentScene(scene)
        scene.start()

        NotificationCenter.default.addObserver(self, selector: #selector(pauseGame), name: WKExtension.applicationWillResignActiveNotification, object: nil)
        skInterface.preferredFramesPerSecond = 60
    }

    func crownDidRotate(_ crownSequencer: WKCrownSequencer?, rotationalDelta: Double) {
        gameScene.steer(by: CGFloat(rotationalDelta * crownSensitivity))
    }

    @IBAction func tapped(_ sender: Any) {
        gameScene.tap()
    }

    @IBAction func swipedRight(_ sender: Any) {
        pop()
    }

    @objc private func pauseGame() {
        gameScene.pause()
    }

    override func willActivate() {
        super.willActivate()
        crownSequencer.focus()
    }

    override func didAppear() {
        super.didAppear()
        crownSequencer.focus()
    }

    override func didDeactivate() {
        super.didDeactivate()
        pauseGame()
    }

}
