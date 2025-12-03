import SwiftUI
import UIKit

/// A SwiftUI container that wraps `TabView` and triggers SF Symbol effects
/// on the selected tab bar item when the selection changes.
///
/// `AnimatableTabView` works with any selection type that conforms to `AnimatableTab`
/// (i.e. is `CaseIterable` and `Hashable` and provides a `title` and `symbolImage`).
/// You provide the tab content using a `@TabContentBuilder`, and a closure that maps
/// a selected tab to a list of symbol effects to play.
///
/// - Important: This view relies on extracting `UIImageView` instances from the
///   underlying `UITabBar` to apply symbol effects. Ensure your tab items use SF Symbols.
///
/// ## Generics
/// - `Selection`: The selection model conforming to `AnimatableTab`.
/// - `Content`: The `TabContent` built for the given `Selection`.
///
/// ## Parameters
/// - selection: A binding to the current selection.
/// - content: A builder that provides the tabs for the `TabView`.
/// - symbolEffects: A closure that returns the symbol effects to play for the new selection.
///
/// ## Example
/// The snippet below shows a minimal setup using `DemoTab`:
///
/// ```swift
/// enum DemoTab: AnimatableTab {
///     case home, notifications, settings
///
///     var symbolImage: String {
///         switch self {
///         case .home: "waveform"
///         case .notifications: "bell.and.waves.left.and.right.fill"
///         case .settings: "gear"
///         }
///     }
///
///     var title: String {
///         switch self {
///         case .home: "Home"
///         case .notifications: "Notifications"
///         case .settings: "Settings"
///         }
///     }
/// }
///
/// struct TabDemoView: View {
///     @State private var selection: DemoTab = .home
///
///     var body: some View {
///         AnimatableTabView(selection: $selection) {
///             Tab(DemoTab.home.title, systemImage: DemoTab.home.symbolImage, value: .home) {
///                 Color.blue.ignoresSafeArea()
///             }
///             Tab(DemoTab.notifications.title, systemImage: DemoTab.notifications.symbolImage, value: .notifications) {
///                 Color.purple.ignoresSafeArea()
///             }
///             Tab(DemoTab.settings.title, systemImage: DemoTab.settings.symbolImage, value: .settings) {
///                 Color.pink.ignoresSafeArea()
///             }
///         } symbolEffects: { tab in
///             switch tab {
///             case .home: [.bounce.up]
///             case .notifications: [.wiggle]
///             case .settings: [.rotate]
///             }
///         }
///     }
/// }
/// ```
public struct AnimatableTabView<
    Selection: AnimatableTab,
    Content: TabContent<Selection>
>: View {
    @Binding private var selection: Selection
    @TabContentBuilder<Selection> private var content: () -> Content
    private var symbolEffects: (Selection) -> [any DiscreteSymbolEffect & SymbolEffect]

    @State private var views: [Selection: UIImageView] = [:]

    public init(
        selection: Binding<Selection>,
        @TabContentBuilder<Selection> content: @escaping () -> Content,
        symbolEffects: @escaping (Selection) -> [any DiscreteSymbolEffect & SymbolEffect]
    ) {
        _selection = selection
        self.content = content
        self.symbolEffects = symbolEffects
    }

    public var body: some View {
        TabView(selection: $selection) {
            content()
        }
        .tabViewStyle(.tabBarOnly)
        .background(ImageViewExtractor { views = $0 })
        .compositingGroup()
        .onChange(of: selection) { _, newValue in
            let symbolEffects = symbolEffects(newValue)
            guard let imageView = views[newValue] else { return }

            for effect in symbolEffects {
                imageView.addSymbolEffect(effect, options: .nonRepeating)
            }
        }
    }
}

public protocol AnimatableTab: CaseIterable, Hashable {
    var title: String { get }
    var symbolImage: String { get }
}

@MainActor
private struct ImageViewExtractor<T: AnimatableTab>: UIViewRepresentable {
    let handler: ([T: UIImageView]) -> ()
    
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        
        DispatchQueue.main.async {
            guard
                let compositingGroup = view.superview?.superview,
                let tabHostingController = compositingGroup.subviews.last,
                let tabController = tabHostingController.subviews.first?.next as? UITabBarController
            else { return }
            
            extract(from: tabController.tabBar)
        }
        
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {}
    
    private func extract(from tabBar: UITabBar) {
        let imageViews = tabBar
            .allSubviews(of: UIImageView.self)
            .filter { $0.image?.isSymbolImage ?? false }
            .filter { .iOS26 ? ($0.tintColor == tabBar.tintColor) : true }

        var dict: [T: UIImageView] = .init()

        for tab in T.allCases {
            let symbol = tab.symbolImage
            if let imageView = imageViews.first(where: { $0.description.contains(symbol) }) {
                dict[tab] = imageView
            }
        }

        handler(dict)
    }
}

private extension Bool {
    static var iOS26: Bool {
        if #available(iOS 26.0, *) {
            return true
        } else {
            return false
        }
    }
}

private extension UIView {
    func allSubviews<T: UIView>(of type: T.Type) -> [T] {
        subviews.compactMap { $0 as? T } + subviews.flatMap { $0.allSubviews(of: type) }
    }
}
