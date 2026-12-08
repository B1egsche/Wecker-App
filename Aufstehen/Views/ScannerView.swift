import SwiftUI
import UIKit
import AVFoundation
import Vision
import VisionKit

/// Vollbild-Scanner für den QR-Code im Bad.
struct ScannerView: View {
    @EnvironmentObject private var engine: WeckerEngine
    @Environment(\.dismiss) private var dismiss
    @State private var message = "Halte die Kamera auf den QR-Code im Bad."
    @State private var camera = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var finished = false
    @State private var pendingStart: Date?
    @State private var confirmShown = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color.black
                    .ignoresSafeArea()

                if !DataScannerViewController.isSupported {
                    hint("Dieses Gerät unterstützt den Scanner nicht. Nutze den Notfallcode.")
                } else if camera == .authorized {
                    QRScanner { code in
                        handle(code)
                    }
                    .ignoresSafeArea()
                } else if camera == .notDetermined {
                    ProgressView()
                        .tint(.white)
                        .frame(maxHeight: .infinity)
                } else {
                    VStack(spacing: 16) {
                        hint("Kein Kamerazugriff. Erlaube ihn in den Einstellungen unter „Aufstehen“ → Kamera.")
                        Button("Einstellungen öffnen") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxHeight: .infinity)
                }

                Text(message)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                    .padding()
            }
            .navigationTitle("QR-Code scannen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") {
                        dismiss()
                    }
                }
            }
            .task {
                if camera == .notDetermined {
                    let granted = await AVCaptureDevice.requestAccess(for: .video)
                    camera = granted ? .authorized : .denied
                }
            }
            .alert("Wecker abstellen?", isPresented: $confirmShown, presenting: pendingStart) { _ in
                Button("Abstellen", role: .destructive) {
                    finish(upcomingConfirmed: true)
                }
                Button("Abbrechen", role: .cancel) {
                    message = "Nichts abgestellt."
                    Task {
                        try? await Task.sleep(nanoseconds: 1_500_000_000)
                        dismiss()
                    }
                }
            } message: { start in
                Text(DismissResult.confirmationText(start))
            }
        }
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding()
    }

    private func handle(_ code: String) {
        guard !finished else { return }
        guard Secrets.isValidQR(code) else {
            message = "Das ist nicht dein Wecker-QR-Code."
            return
        }
        finished = true
        finish(upcomingConfirmed: false)
    }

    /// Wecker beenden. Klingelt nichts, kommt erst die Rückfrage (siehe `.alert` oben).
    private func finish(upcomingConfirmed: Bool) {
        Task {
            let result = await engine.dismiss(method: "QR-Code", upcomingConfirmed: upcomingConfirmed)
            if case .needsConfirmation(let start) = result {
                pendingStart = start
                confirmShown = true
                return
            }
            message = result.message
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            dismiss()
        }
    }
}

/// Bindet Apples Live-Scanner (VisionKit) in SwiftUI ein.
private struct QRScanner: UIViewControllerRepresentable {
    let onCode: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onCode: onCode)
    }

    func makeUIViewController(context: Context) -> ScannerHostController {
        ScannerHostController(delegate: context.coordinator)
    }

    func updateUIViewController(_ controller: ScannerHostController, context: Context) {
        context.coordinator.onCode = onCode
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var onCode: (String) -> Void

        init(onCode: @escaping (String) -> Void) {
            self.onCode = onCode
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            for item in addedItems {
                if case .barcode(let barcode) = item, let payload = barcode.payloadStringValue {
                    onCode(payload)
                }
            }
        }
    }
}

/// Hülle um den Scanner, damit er erst startet, wenn er wirklich auf dem Bildschirm ist.
final class ScannerHostController: UIViewController {
    private let scanner: DataScannerViewController

    init(delegate: DataScannerViewControllerDelegate) {
        scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.qr])],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        super.init(nibName: nil, bundle: nil)
        scanner.delegate = delegate
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) wird nicht verwendet")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        addChild(scanner)
        scanner.view.frame = view.bounds
        scanner.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(scanner.view)
        scanner.didMove(toParent: self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        try? scanner.startScanning()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        scanner.stopScanning()
    }
}
