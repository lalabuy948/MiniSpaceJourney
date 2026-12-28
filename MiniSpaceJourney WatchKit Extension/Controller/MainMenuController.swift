//
//  GameMenuController.swift
//  MiniSpaceJourneyApp
//
//  Created by Daniil Popov on 6/17/19.
//  Copyright © 2019 Daniil Popov. All rights reserved.
//

import WatchKit


class MainMenuController: WKInterfaceController {
    
    @IBOutlet weak var highestScoreLabel: WKInterfaceLabel!

    override func willActivate() {
        super.willActivate()
        let highestScore = UserDefaults.standard.integer(forKey: GameScene.highScoreKey)
        highestScoreLabel.setText("Highest score: \(highestScore)")
    }

    override func didDeactivate() {
        // This method is called when watch view controller is no longer visible
        super.didDeactivate()
    }

}
