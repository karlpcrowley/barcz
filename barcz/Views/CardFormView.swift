import SwiftUI
import SwiftData
import PhotosUI
import VisionKit

struct CardFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // If editing an existing card, this is set
    var editing: BarcodeCard?

    @State private var name = ""
    @State private var barcodeValue = ""
    @State private var barcodeType: BarcodeType = .code128
    @State private var manualTypeOverride = false
    @State private var selectedColor: CardColor = .blue
    @State private var notes = ""
    @State private var expiryDate: Date? = nil
    @State private var hasExpiry = false

    // Photo picker
    @State private var photoItem: PhotosPickerItem?
    @State private var isDetecting = false
    @State private var detectionResults: [DetectedBarcode] = []
    @State private var showDetectionResults = false

    // Camera scanner
    @State private var showScanner = false
    @State private var scannerAvailable = false

    // Validation
    @State private var showValidationAlert = false

    private var isEditing: Bool { editing != nil }

    var body: some View {
        NavigationStack {
            Form {
                inputMethodSection
                cardDetailsSection
                barcodeSection
                previewSection
                colorSection
                expirySection
                notesSection
            }
            .navigationTitle(isEditing ? "Edit Card" : "New Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .fontWeight(.semibold)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Add") { save() }
                        .bold()
                        .fontWeight(.semibold)
                        .disabled(name.isEmpty || barcodeValue.isEmpty)
                }
            }
            .onAppear { loadExisting() }
            .fullScreenCover(isPresented: $showScanner) {
                BarcodeScannerView { value, type in
                    barcodeValue = value
                    if let type { barcodeType = type }
                }
            }
            .alert("Validation", isPresented: $showValidationAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Please enter a card name and barcode value.")
            }
            .confirmationDialog(
                "Barcodes Found",
                isPresented: $showDetectionResults,
                titleVisibility: .visible
            ) {
                ForEach(detectionResults) { result in
                    Button("\(result.type.displayName): \(result.value)") {
                        barcodeValue = result.value
                        barcodeType = result.type
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Select a barcode to use.")
            }
            .onChange(of: photoItem) { _, newItem in
                handlePhotoSelection(newItem)
            }
            .task {
                scannerAvailable = DataScannerViewController.isSupported
            }
        }
    }

    // MARK: - Sections

    private var inputMethodSection: some View {
        Section {
            HStack(spacing: 12) {
                if scannerAvailable {
                    Button {
                        showScanner = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "camera.viewfinder")
                            Text("Scan")
                        }
                        .frame(maxWidth: .infinity)
                        .fontWeight(.semibold)
                        .padding(12)
                        .foregroundStyle(.white)
                        .background(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color.blue.opacity(0.8),
                                    Color.blue.opacity(0.6)
                                ]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Scan barcode")
                    .accessibilityHint("Use camera to scan a barcode")
                }

                PhotosPicker(selection: $photoItem, matching: .images) {
                    HStack(spacing: 6) {
                        Image(systemName: "photo")
                        Text(isDetecting ? "Reading…" : "Photo")
                    }
                    .frame(maxWidth: .infinity)
                    .fontWeight(.semibold)
                    .padding(12)
                    .foregroundStyle(.white)
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.green.opacity(0.8),
                                Color.green.opacity(0.6)
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .disabled(isDetecting)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Pick photo")
                .accessibilityHint("Select a photo with a barcode")
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        } header: {
            Text("Scan a Barcode")
        } footer: {
            Text(scannerAvailable 
                ? "Use your camera or select a photo."
                : "Camera scanning requires a physical device. Use the photo option in the simulator.")
        }
    }

    private var cardDetailsSection: some View {
        Section("Card Details") {
            TextField("Card Name", text: $name)
                .textContentType(.organizationName)
                .autocorrectionDisabled()
        }
    }

    private var barcodeSection: some View {
        Section("Barcode") {
            TextField("Barcode Value", text: $barcodeValue)
                .font(.system(.body, design: .monospaced))
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .onChange(of: barcodeValue) { _, newValue in
                    guard !manualTypeOverride else { return }
                    barcodeType = BarcodeType.detect(from: newValue)
                }

            if !barcodeValue.isEmpty {
                HStack {
                    Image(systemName: barcodeType.systemImage)
                        .foregroundStyle(.secondary)
                    Text("Detected as **\(barcodeType.displayName)**")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            }

            DisclosureGroup("Override type") {
                Picker("Type", selection: $barcodeType) {
                    Section("Linear (1D)") {
                        ForEach(BarcodeType.linearTypes) { type in
                            Label(type.displayName, systemImage: type.systemImage)
                                .tag(type)
                        }
                    }
                    Section("Matrix (2D)") {
                        ForEach(BarcodeType.matrixTypes) { type in
                            Label(type.displayName, systemImage: type.systemImage)
                                .tag(type)
                        }
                    }
                }
                .onChange(of: barcodeType) { _, _ in
                    manualTypeOverride = true
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
    }

    private var previewSection: some View {
        Section("Preview") {
            if !barcodeValue.isEmpty {
                BarcodeImageView(value: barcodeValue, type: barcodeType)
                    .frame(maxHeight: barcodeType.isLinear ? 100 : 180)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .listRowBackground(Color.white)
            } else {
                HStack {
                    Spacer()
                    Text("Enter a value to see preview")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.vertical, 20)
            }
        }
    }

    private var colorSection: some View {
        Section("Color") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(CardColor.allCases) { color in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedColor = color
                            }
                        } label: {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            color.color.opacity(0.9),
                                            color.color.opacity(0.7)
                                        ]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 44, height: 44)
                                .overlay {
                                    if selectedColor == color {
                                        Circle()
                                            .stroke(.white, lineWidth: 3)
                                            .frame(width: 44, height: 44)
                                            .shadow(color: color.color.opacity(0.5), radius: 6)
                                        Image(systemName: "checkmark")
                                            .font(.caption.bold())
                                            .foregroundStyle(.white)
                                            .transition(.scale.combined(with: .opacity))
                                    } else {
                                        Circle()
                                            .stroke(Color(uiColor: .separator).opacity(0.3), lineWidth: 1)
                                            .frame(width: 44, height: 44)
                                    }
                                }
                                .scaleEffect(selectedColor == color ? 1.05 : 1.0)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Color: \(color.displayName)")
                        .accessibilityHint(selectedColor == color ? "Selected" : "Double tap to select")
                    }
                }
                .padding(.vertical, 8)
            }
        }
    }

    private var expirySection: some View {
        Section("Expiry") {
            Toggle("Mark as temporary", isOn: $hasExpiry)

            if hasExpiry {
                DatePicker(
                    "Expires",
                    selection: Binding(
                        get: { expiryDate ?? Date().addingTimeInterval(86400 * 30) },
                        set: { expiryDate = $0 }
                    ),
                    displayedComponents: .date
                )
                .foregroundStyle(.primary)
            }
        }
    }

    private var notesSection: some View {
        Section("Notes") {
            TextField("Optional notes", text: $notes, axis: .vertical)
                .lineLimit(3...6)
        }
    }

    // MARK: - Actions

    private func loadExisting() {
        guard let card = editing else { return }
        name = card.name
        barcodeValue = card.barcodeValue
        barcodeType = card.barcodeType
        manualTypeOverride = true
        selectedColor = CardColor.named(card.colorName)
        notes = card.notes
        if let expiry = card.expiryDate {
            hasExpiry = true
            expiryDate = expiry
        }
    }

    private func save() {
        guard !name.isEmpty, !barcodeValue.isEmpty else {
            showValidationAlert = true
            return
        }

        if let card = editing {
            card.name = name
            card.barcodeValue = barcodeValue
            card.barcodeType = barcodeType
            card.colorName = selectedColor.rawValue
            card.notes = notes
            card.expiryDate = hasExpiry ? expiryDate : nil
        } else {
            let card = BarcodeCard(
                name: name,
                barcodeValue: barcodeValue,
                barcodeType: barcodeType,
                colorName: selectedColor.rawValue,
                notes: notes,
                expiryDate: hasExpiry ? expiryDate : nil
            )
            modelContext.insert(card)
        }
        dismiss()
    }

    private func handlePhotoSelection(_ item: PhotosPickerItem?) {
        guard let item else { return }
        isDetecting = true
        Task {
            defer { isDetecting = false }
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let uiImage = UIImage(data: data) else { return }
            let results = await BarcodeDetector.detect(in: uiImage)
            if results.count == 1, let first = results.first {
                barcodeValue = first.value
                barcodeType = first.type
            } else if results.count > 1 {
                detectionResults = results
                showDetectionResults = true
            }
            photoItem = nil
        }
    }
}
