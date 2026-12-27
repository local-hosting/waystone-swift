#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

import SwiftUI

/// Zoom and location controls for a map connected through ``View/waystoneMapController(_:)``.
public struct WaystoneMapControls: View {
    @ObservedObject private var controller: WaystoneMapController

    public init(controller: WaystoneMapController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            navigationControls
            if controller.canSaveCamera {
                Button {
                    Task {
                        do {
                            try await controller.saveCamera()
                        } catch {
                            controller.saveError = error.localizedDescription
                        }
                    }
                } label: {
                    Label("Save map position", systemImage: "bookmark")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(WaystoneMapTheme.ink)
                        .padding(.horizontal, 10)
                        .frame(height: 36)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 10))
                        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 10)
                }
                .buttonStyle(.plain)
                .fixedSize()
                .accessibilityLabel("Save map position")
            }
        }
        .alert(
            "Could not save map position",
            isPresented: Binding(
                get: { controller.saveError != nil },
                set: { if !$0 { controller.saveError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {
                controller.saveError = nil
            }
        } message: {
            Text(controller.saveError ?? "")
        }
    }

    private var navigationControls: some View {
        VStack(spacing: 0) {
            control(
                icon: "plus",
                label: "Zoom in",
                enabled: controller.canZoomIn,
                action: controller.zoomIn
            )
            separator
            control(
                icon: "minus",
                label: "Zoom out",
                enabled: controller.canZoomOut,
                action: controller.zoomOut
            )
            separator
            control(
                icon: controller.hasLocationPermission ? "location.fill" : "location",
                label: "Show my location",
                enabled: controller.isAttached,
                action: controller.locateUser
            )
        }
        .background {
            Color.white
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .stroke(WaystoneMapTheme.ink.opacity(0.06), lineWidth: 4)
                .padding(-2)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 10)
        .alert(
            "Location unavailable",
            isPresented: Binding(
                get: { controller.locationError != nil },
                set: { if !$0 { controller.locationError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {
                controller.locationError = nil
            }
        } message: {
            Text(controller.locationError ?? "")
        }
    }

    private var separator: some View {
        Rectangle()
            .fill(WaystoneMapTheme.ink.opacity(0.08))
            .frame(width: 40, height: 0.5)
    }

    private func control(
        icon: String,
        label: String,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(WaystoneMapTheme.ink)
                .frame(width: 40, height: 40)
                .contentShape(Rectangle())
                .opacity(enabled ? 1 : 0.3)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}

#endif
