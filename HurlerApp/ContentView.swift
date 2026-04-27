import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 56, weight: .semibold))
                .foregroundStyle(.blue)

            VStack(spacing: 12) {
                Text("Share an image to Hurler")
                    .font(.title.bold())
                    .multilineTextAlignment(.center)

                Text(
                    "Take a screenshot or choose a photo, open the iOS share sheet, and select Hurler. " +
                    "The share extension will scan the image for visible URLs and QR code URLs."
                )
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(32)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
