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

        let scene = GameScene(size: WKInterfaceDevice.current().screenBounds.size)
        scene.scaleMode = .aspectFill
        scene.onEvent = { event in
            let haptic: WKHapticType?
            switch event {
            case .kill: haptic = nil
            case .hit: haptic = .directionDown
            case .powerUp: haptic = .directionUp
            case .bomb: haptic = .notification
            case .wave: haptic = .start
            case .bossDown: haptic = .success
            case .gameOver(let score):
                haptic = .failure
                GameCenter.submit(score)
            }
            if let haptic = haptic { WKInterfaceDevice.current().play(haptic) }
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
