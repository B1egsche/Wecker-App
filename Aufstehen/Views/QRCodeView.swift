import SwiftUI
import UIKit

/// Zeigt den QR-Code und bietet ihn zum Drucken oder Teilen an.
struct QRCodeView: View {
    @State private var payload = Secrets.qrPayload
    @State private var page: UIImage?
    @State private var confirmRenew = false

    var body: some View {
        List {
            Section {
                if let image = QRCodeImage.make(payload) {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 260)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical)
                }
            } footer: {
                Text("Druck den Code aus und häng ihn ins Bad – weit genug weg vom Bett, damit du wirklich aufstehen musst.")
            }

            Section {
                if let page {
                    ShareLink(
                        item: Image(uiImage: page),
                        preview: SharePreview("Wecker-QR-Code", image: Image(uiImage: page))
                    ) {
                        Label("Drucken, sichern oder teilen", systemImage: "square.and.arrow.up")
                    }
                }
                Button(role: .destructive) {
                    confirmRenew = true
                } label: {
                    Label("Neuen QR-Code erzeugen", systemImage: "arrow.triangle.2.circlepath")
                }
            } footer: {
                Text("Ein neuer Code macht den alten Ausdruck ungültig.")
            }
        }
        .navigationTitle("QR-Code")
        .onAppear {
            if page == nil {
                page = QRCodeImage.printablePage(payload)
            }
        }
        .confirmationDialog("Neuen QR-Code erzeugen?", isPresented: $confirmRenew, titleVisibility: .visible) {
            Button("Neuen Code erzeugen", role: .destructive) {
                Secrets.renewQRCode()
                payload = Secrets.qrPayload
                page = QRCodeImage.printablePage(payload)
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Der alte Ausdruck funktioniert danach nicht mehr.")
        }
    }
}
