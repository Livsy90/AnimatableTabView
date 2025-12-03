# AnimatableTabView

## Overview

`AnimatableTabView` is a customizable tab bar component for SwiftUI that enables animated and stylized tabs using SF Symbols. The component allows you to customize tab icons and selection animations.

## Usage

```swift
import SwiftUI

struct TabDemoView: View {
    @State private var selection: DemoTab = .home

    var body: some View {
        AnimatableTabView(selection: $selection) {
            Tab(
                DemoTab.home.title,
                systemImage: DemoTab.home.symbolImage,
                value: .home
            ) {
                Color.blue.ignoresSafeArea()
            }

            Tab(
                DemoTab.notifications.title,
                systemImage: DemoTab.notifications.symbolImage,
                value: .notifications
            ) {
                Color.purple.ignoresSafeArea()
            }

            Tab(
                DemoTab.settings.title,
                systemImage: DemoTab.settings.symbolImage,
                value: .settings
            ) {
                Color.pink.ignoresSafeArea()
            }

        } symbolEffects: { tab in
            switch tab {
            case .home: [.bounce.up]
            case .notifications: [.wiggle]
            case .settings: [.rotate]
            }
        }
    }
}

enum DemoTab: AnimatableTab {
    case home
    case notifications
    case settings

    var symbolImage: String {
        switch self {
        case .home: "waveform"
        case .notifications: "bell.and.waves.left.and.right.fill"
        case .settings: "gear"
        }
    }

    var title: String {
        switch self {
        case .home: "Home"
        case .notifications: "Notifications"
        case .settings: "Settings"
        }
    }
}
```
