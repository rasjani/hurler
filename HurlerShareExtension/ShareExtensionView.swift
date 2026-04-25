import SwiftUI

struct ShareExtensionView: View {
    @ObservedObject var viewModel: ShareViewModel
    let onOpen: (URL) -> Void
    let onDone: () -> Void

    var body: some View {
        NavigationStack {
            content
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle("Hurler")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done", action: onDone)
                    }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            VStack(spacing: 16) {
                ProgressView()
                Text("Scanning image...")
                    .foregroundStyle(.secondary)
            }

        case .result(let link):
            VStack(spacing: 16) {
                Image(systemName: iconName(for: link.source))
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(.green)

                Text("URL found")
                    .font(.title2.bold())

                Button {
                    onOpen(link.url)
                } label: {
                    Text(link.url.absoluteString)
                        .font(.body.monospaced())
                        .multilineTextAlignment(.center)
                        .lineLimit(6)
                }
                .buttonStyle(.borderedProminent)

                if let message = viewModel.openErrorMessage {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }

        case .empty:
            VStack(spacing: 12) {
                Image(systemName: "link.badge.plus")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(.secondary)

                Text("No URL found")
                    .font(.title2.bold())

                Text("Hurler scanned the image text and QR codes, but did not find a usable URL.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

        case .failure(let message):
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(.orange)

                Text("Could not scan image")
                    .font(.title2.bold())

                Text(message)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func iconName(for source: DetectedLinkSource) -> String {
        switch source {
        case .ocr:
            return "text.viewfinder"
        case .qrCode:
            return "qrcode.viewfinder"
        }
    }
}
