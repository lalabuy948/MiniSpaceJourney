//
//  SettingsMenuController.swift
//  MiniSpaceJourney Extension
//
//  Created by Daniil Popov on 6/18/19.
//  Copyright © 2019 Daniil Popov. All rights reserved.
//

import WatchKit


class SettingsMenuController: WKInterfaceController {

    static let sensitivityKey = "MiniSpaceJourneyCrownSensitivity"

    static var crownSensitivity: Double {
        let stored = UserDefaults.standard.double(forKey: sensitivityKey)
        return stored > 0 ? stored : 1
    }

    @IBOutlet var valueLabel: WKInterfaceLabel!
    @IBOutlet var slider: WKInterfaceSlider!

    override func awake(withContext context: Any?) {
        super.awake(withContext: context)
        let value = SettingsMenuController.crownSensitivity
        slider.setValue(Float(value))
        show(value)
    }

    @IBAction func sensitivityChanged(_ value: Float) {
        UserDefaults.standard.set(Double(value), forKey: SettingsMenuController.sensitivityKey)
        show(Double(value))
    }

    private func show(_ value: Double) {
        valueLabel.setText(String(format: "%.2fx", value))
    }
}
