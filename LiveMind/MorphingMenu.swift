//
//  MorphingMenu.swift
//  MMenu
//
//  Created by Balaji Venkatesh on 25/11/26.
//

import SwiftUI

/// Passing Namespace from Main Menu to the Menu Content via ENV Values!
extension EnvironmentValues {
    @Entry fileprivate var namespace: Namespace.ID?
}

/// Menu Content View With Label and Expanded Content
struct MenuContent<Label: View, Content: View>: View {
    @ContentBuilder var label: Label
    @ContentBuilder var content: Content
    /// View Properties
    @State private var showContent: Bool = false
    @Environment(\.namespace) private var namespace
    var body: some View {
        if let namespace {
            Button {
                showContent.toggle()
            } label: {
                label
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            /// OPTIONAL: USE SHEET!
            .fullScreenCover(isPresented: $showContent) {
                content
                    .navigationTransition(.zoom(sourceID: "MENUVIEW", in: namespace))
            }
        }
    }
}

/// Creating A Custom Builder to only Accept MenuContent!
@resultBuilder
struct MorphingMenuBuilder {
    static func buildPartialBlock<C, D>(first: MenuContent<C, D>) -> MenuContent<C, D> {
        first
    }

    static func buildPartialBlock<A: View, C, D>(
        accumulated: A, next: MenuContent<C, D>
    ) -> TupleView<(A, MenuContent<C, D>)> {
        TupleView((accumulated, next))
    }
}

struct MorphingMenu<ButtonLabel: View, Contents: View>: View {
    var spacing: CGFloat = 25
    var padding: CGFloat = 25
    @ContentBuilder var label: ButtonLabel
    @MorphingMenuBuilder var contents: Contents
    /// View Properties
    @State private var showMenu: Bool = false
    @Namespace private var namespace
    var body: some View {
        Button {
            showMenu.toggle()
        } label: {
            label
                .contentShape(.rect)
                .matchedTransitionSource(id: "MENUSOURCE", in: namespace)
        }
        .buttonStyle(.glass)
        .popover(isPresented: $showMenu) {
            MenuView()
                .matchedTransitionSource(id: "MENUVIEW", in: namespace)
                .navigationTransition(.zoom(sourceID: "MENUSOURCE", in: namespace))
                .presentationCompactAdaptation(.popover)
                .environment(\.namespace, namespace)
        }
    }
    
    @ContentBuilder
    private func MenuView() -> some View {
        VStack(spacing: spacing) {
            ForEach(subviews: contents) { subview in
                subview
            }
        }
        .padding(padding)
    }
}

#Preview {
    ContentView()
}
