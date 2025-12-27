import SwiftUI
import UIKit

/// Helper function to present share sheet directly, bypassing document preview
func presentShareSheet(items: [Any]) {
    guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
          let rootViewController = windowScene.windows.first?.rootViewController else {
        return
    }
    
    // Find the topmost presented view controller
    var topController = rootViewController
    while let presented = topController.presentedViewController {
        topController = presented
    }
    
    let activityController = UIActivityViewController(
        activityItems: items,
        applicationActivities: nil
    )
    
    // Configure for iPad
    if let popover = activityController.popoverPresentationController {
        popover.sourceView = topController.view
        popover.sourceRect = CGRect(x: topController.view.bounds.midX, y: topController.view.bounds.midY, width: 0, height: 0)
        popover.permittedArrowDirections = []
    }
    
    topController.present(activityController, animated: true)
}

