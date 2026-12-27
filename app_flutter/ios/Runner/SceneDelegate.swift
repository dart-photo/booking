import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  /// Whether an internal screen is showing. Written on the main thread by the
  /// `photobooking/secure_screen` channel. iOS has no public way to block a
  /// screenshot, so the content is covered while the app is not active: that
  /// is the picture the app switcher keeps.
  static var isSecure = false

  private var cover: UIView?

  override func sceneWillResignActive(_ scene: UIScene) {
    showCover()
    super.sceneWillResignActive(scene)
  }

  /// Also here: the content may have become internal while already inactive.
  override func sceneDidEnterBackground(_ scene: UIScene) {
    showCover()
    super.sceneDidEnterBackground(scene)
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    cover?.removeFromSuperview()
    cover = nil
  }

  private func showCover() {
    guard SceneDelegate.isSecure, cover == nil, let window = window else { return }
    let view = UIView(frame: window.bounds)
    view.backgroundColor = .systemBackground
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    window.addSubview(view)
    cover = view
  }
}
