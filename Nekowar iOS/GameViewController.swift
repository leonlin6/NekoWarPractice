//
//  GameViewController.swift
//  Nekowar iOS
//
//  Created by Leon on 2026/6/13.
//

import UIKit
import SpriteKit
import GameplayKit

class GameViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        
        let scene = StartScene(size: view.bounds.size)
        scene.scaleMode = SKSceneScaleMode.aspectFill

        // Present the scene
        let skView = self.view as! SKView
        skView.presentScene(scene)
        
        skView.ignoresSiblingOrder = true
        skView.showsFPS = true
        skView.showsNodeCount = true
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let skView = self.view as? SKView {
            if let scene = skView.scene as? GameScene {
                scene.resizeViewport(to: skView.bounds.size, safeAreaInsets: skView.safeAreaInsets)
            } else if let scene = skView.scene as? StartScene {
                scene.resizeViewport(to: skView.bounds.size, safeAreaInsets: skView.safeAreaInsets)
            } else if let scene = skView.scene as? LevelSelectScene {
                scene.resizeViewport(to: skView.bounds.size, safeAreaInsets: skView.safeAreaInsets)
            } else if let scene = skView.scene as? UnitGuideScene {
                scene.resizeViewport(to: skView.bounds.size, safeAreaInsets: skView.safeAreaInsets)
            }
        }
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .landscape
    }
    
    override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
        return .landscapeRight
    }

    override var prefersStatusBarHidden: Bool {
        return true
    }
}
