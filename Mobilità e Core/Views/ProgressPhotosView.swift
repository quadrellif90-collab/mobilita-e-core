//
//  ProgressPhotosView.swift
//  Mobilità e Core
//

import PhotosUI
import SwiftData
import SwiftUI
import UIKit

struct ProgressPhotosView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ProgressPhoto.monthStart, order: .reverse) private var photos: [ProgressPhoto]

    @State private var selectedMonth = ProgressPhotosView.monthStart(Date())
    @State private var activeSheet: ActiveSheet?
    @State private var showPostureDialog = false
    @State private var showSourceDialog = false
    @State private var pendingPosture: PhotoPosture = .davanti
    @State private var showPhotoPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var errorMessage = ""
    @State private var showError = false

    private var calendar: Calendar {
        Calendar.current
    }

    private enum ActiveSheet: Identifiable {
        case detail(ProgressPhoto)
        case compare

        var id: String {
            switch self {
            case .detail(let photo): return "detail-\(photo.uid.uuidString)"
            case .compare: return "compare"
            }
        }
    }

    // MARK: - Dati

    private var months: [Date] {
        var found: [Date] = []

        for photo in photos {
            let start = ProgressPhotosView.monthStart(photo.monthStart)
            if !found.contains(where: { calendar.isDate($0, inSameDayAs: start) }) {
                found.append(start)
            }
        }

        let current = ProgressPhotosView.monthStart(Date())
        if !found.contains(where: { calendar.isDate($0, inSameDayAs: current) }) {
            found.append(current)
        }

        return found.sorted { $0 > $1 }
    }

    private func photosFor(_ month: Date) -> [ProgressPhoto] {
        photos
            .filter { calendar.isDate($0.monthStart, inSameDayAs: month) }
            .sorted { $0.postureRaw < $1.postureRaw }
    }

    private func photo(in month: Date, posture: PhotoPosture) -> ProgressPhoto? {
        photosFor(month).first { $0.postureRaw == posture.rawValue }
    }

    private var selectedTitle: String {
        ProgressPhotosView.monthName(selectedMonth)
    }

    // MARK: - Vista

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                selectedCard
                monthsCard
                infoCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Foto")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    ForEach(months, id: \.self) { month in
                        Button(ProgressPhotosView.monthName(month)) {
                            selectedMonth = month
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(selectedTitle)
                            .font(.subheadline.weight(.semibold))
                        Image(systemName: "chevron.down")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(Palette.accent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Palette.accent.opacity(0.12), in: Capsule())
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showPostureDialog = true
                } label: {
                    Text("Aggiungi")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(Palette.accent, in: Capsule())
                }
            }
        }
        .confirmationDialog("Aggiungi foto", isPresented: $showPostureDialog, titleVisibility: .visible) {
            ForEach(PhotoPosture.allCases) { posture in
                Button(posture.title) {
                    begin(posture)
                }
            }
            Button("Annulla", role: .cancel) { }
        }
        .confirmationDialog("Da dove arriva la foto?", isPresented: $showSourceDialog, titleVisibility: .visible) {
            Button("Da Foto") {
                showPhotoPicker = true
            }
            Button("Scatta foto") {
                openCamera()
            }
            Button("Annulla", role: .cancel) { }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .detail(let photo):
                PhotoDetailSheet(photo: photo) {
                    delete(photo)
                }
            case .compare:
                PhotoCompareView(photos: photos, initialFirst: selectedMonth)
            }
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            load(item)
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in
                save(image: image, posture: pendingPosture)
            }
        }
        .alert("Foto non aggiunta", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }

    // MARK: - Mese scelto

    private var selectedCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button {
                activeSheet = .compare
            } label: {
                HStack(spacing: 6) {
                    Text("Confronta con un mese")
                        .font(.subheadline.weight(.semibold))
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 12) {
                postureFrame(.davanti, month: selectedMonth)
                postureFrame(.lato, month: selectedMonth)
            }
        }
        .padding(18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func postureFrame(_ posture: PhotoPosture, month: Date) -> some View {
        let existing = photo(in: month, posture: posture)

        return Button {
            if let existing {
                activeSheet = .detail(existing)
            } else {
                begin(posture, month: month)
            }
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Palette.inset)

                    if let existing, let image = ProgressPhotoImageCache.image(for: existing) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: "person.fill")
                            .font(.system(size: 90, weight: .light))
                            .foregroundStyle(Color.secondary.opacity(0.3))
                    }
                }
                .frame(height: 220)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                Text(posture.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Mesi

    private var monthsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mesi")
                .font(.title3.bold())

            VStack(spacing: 0) {
                ForEach(Array(months.enumerated()), id: \.element) { index, month in
                    monthRow(month)

                    if index < months.count - 1 {
                        Divider()
                            .padding(.leading, 16)
                    }
                }
            }

            Button {
                showPostureDialog = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                        .font(.subheadline.weight(.bold))
                    Text("Aggiungi foto")
                        .font(.headline)
                }
                .foregroundStyle(Palette.accent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Palette.accent.opacity(0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Palette.accent.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                }
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func monthRow(_ month: Date) -> some View {
        let items = photosFor(month)

        return Button {
            selectedMonth = month
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ProgressPhotosView.monthName(month))
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text(items.count == 1 ? "1 foto" : "\(items.count) foto")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 6)

                HStack(spacing: 6) {
                    ForEach(items.prefix(2)) { item in
                        thumbnail(item)
                    }
                }

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func thumbnail(_ photo: ProgressPhoto) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Palette.inset)

            if let image = ProgressPhotoImageCache.image(for: photo) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            }
        }
        .frame(width: 38, height: 50)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var infoCard: some View {
        HStack(alignment: .top, spacing: 12) {
            IconBadge(symbol: "lock", tint: .secondary, size: 44)

            Text("Le foto restano su questo dispositivo e non entrano nel backup.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Azioni

    private func begin(_ posture: PhotoPosture, month: Date? = nil) {
        pendingPosture = posture
        if let month {
            selectedMonth = month
        }
        showSourceDialog = true
    }

    private func openCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            report("La fotocamera non è disponibile su questo dispositivo: scegli una foto da Foto.")
            return
        }
        showCamera = true
    }

    private func load(_ item: PhotosPickerItem?) {
        guard let item else { return }
        let posture = pendingPosture

        Task { @MainActor in
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                save(image: image, posture: posture)
            } else {
                report("Non riesco a caricare la foto scelta.")
            }
            photoItem = nil
        }
    }

    private func save(image: UIImage, posture: PhotoPosture) {
        guard let data = image.jpegData(compressionQuality: 0.8) else {
            report("Non riesco a salvare la foto.")
            return
        }

        let month = ProgressPhotosView.monthStart(selectedMonth)

        if let existing = photo(in: month, posture: posture) {
            existing.imageData = data
            existing.createdAt = Date()
            ProgressPhotoImageCache.clear(uid: existing.uid)
        } else {
            modelContext.insert(ProgressPhoto(monthStart: month, posture: posture, imageData: data))
        }

        try? modelContext.save()
    }

    private func delete(_ photo: ProgressPhoto) {
        ProgressPhotoImageCache.clear(uid: photo.uid)
        modelContext.delete(photo)
        try? modelContext.save()
        activeSheet = nil
    }

    private func report(_ message: String) {
        errorMessage = message
        showError = true
    }

    // MARK: - Formattazione

    static func monthStart(_ date: Date) -> Date {
        Calendar.current.dateInterval(of: .month, for: date)?.start ?? date
    }

    static func monthName(_ date: Date) -> String {
        let calendar = Calendar.current
        let name = date.formatted(.dateTime.month(.wide)).capitalized

        if calendar.component(.year, from: date) == calendar.component(.year, from: Date()) {
            return name
        }

        return "\(name) \(date.formatted(.dateTime.year()))"
    }

    static func previousMonth(from month: Date, photos: [ProgressPhoto]) -> Date {
        let calendar = Calendar.current
        let current = monthStart(month)

        let earlier = photos
            .map { monthStart($0.monthStart) }
            .filter { $0 < current }
            .sorted { $0 > $1 }

        if let first = earlier.first { return first }

        return calendar.date(byAdding: .month, value: -1, to: current) ?? current
    }
}

// MARK: - Confronto

struct PhotoCompareView: View {
    @Environment(\.dismiss) private var dismiss

    let photos: [ProgressPhoto]

    @State private var firstMonth: Date
    @State private var secondMonth: Date
    @State private var posture: PhotoPosture = .davanti

    init(photos: [ProgressPhoto], initialFirst: Date) {
        self.photos = photos
        _firstMonth = State(initialValue: initialFirst)
        _secondMonth = State(initialValue: ProgressPhotosView.previousMonth(from: initialFirst, photos: photos))
    }

    private var months: [Date] {
        var found = photos.map { ProgressPhotosView.monthStart($0.monthStart) }

        let current = ProgressPhotosView.monthStart(Date())
        found.append(current)
        found.append(secondMonth)

        var unique: [Date] = []
        for month in found where !unique.contains(where: { Calendar.current.isDate($0, inSameDayAs: month) }) {
            unique.append(ProgressPhotosView.monthStart(month))
        }

        return unique.sorted { $0 > $1 }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 10) {
                        monthPill(firstMonth, accent: false) {
                            firstMonth = $0
                        }
                        monthPill(secondMonth, accent: true) {
                            secondMonth = $0
                        }
                    }

                    Picker("Postura", selection: $posture) {
                        ForEach(PhotoPosture.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack(spacing: 12) {
                        frame(firstMonth)
                        frame(secondMonth)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
            .background(Palette.background)
            .navigationTitle("Confronta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fatto") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func monthPill(_ month: Date, accent: Bool, action: @escaping (Date) -> Void) -> some View {
        Menu {
            ForEach(months, id: \.self) { option in
                Button(ProgressPhotosView.monthName(option)) {
                    action(option)
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(ProgressPhotosView.monthName(month))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .foregroundStyle(accent ? Palette.accent : Color.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(accent ? Palette.accent.opacity(0.12) : Palette.inset, in: Capsule())
        }
    }

    private func frame(_ month: Date) -> some View {
        let photo = photos.first {
            Calendar.current.isDate($0.monthStart, inSameDayAs: month) && $0.postureRaw == posture.rawValue
        }

        return VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Palette.inset)

                if let photo, let image = ProgressPhotoImageCache.image(for: photo) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 70, weight: .light))
                        .foregroundStyle(Color.secondary.opacity(0.3))
                }
            }
            .frame(height: 210)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            Text(ProgressPhotosView.monthName(month))
                .font(.subheadline.weight(.semibold))

            Text(posture.title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Dettaglio foto

struct PhotoDetailSheet: View {
    @Environment(\.dismiss) private var dismiss

    let photo: ProgressPhoto
    let onDelete: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Palette.inset)

                        if let image = ProgressPhotoImageCache.image(for: photo) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                    Text("\(photo.posture.title) · \(ProgressPhotosView.monthName(photo.monthStart))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Button(role: .destructive) {
                        onDelete()
                        dismiss()
                    } label: {
                        Label("Elimina foto", systemImage: "trash")
                            .font(.subheadline.weight(.semibold))
                    }
                }
                .padding(20)
            }
            .background(Palette.background)
            .navigationTitle("Foto")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Fotocamera

struct CameraPicker: UIViewControllerRepresentable {
    let onCapture: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) { }

    func makeCoordinator() -> Coordinator {
        Coordinator(onCapture: onCapture)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let onCapture: (UIImage) -> Void

        init(onCapture: @escaping (UIImage) -> Void) {
            self.onCapture = onCapture
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                onCapture(image)
            }
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
