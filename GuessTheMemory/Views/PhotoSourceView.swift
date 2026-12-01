//
//  PhotoSourceView.swift
//  GuessTheMemory
//

import Photos
import PhotosUI
import SwiftUI

/// Lets the player say which of their photos the daily may use, rather than the app
/// quietly helping itself to the whole library.
struct PhotoSourceView: View {
    /// Called once a choice is saved, so a first run can go straight on to the puzzle.
    var onSave: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var model = PhotoSourceViewModel()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Your daily puzzle is built from a photo you took on this date in an earlier year. Choose where it may look.")
                        .font(.subheadline)
                        .foregroundStyle(Palette.inkSoft)
                        .listRowBackground(Color.clear)
                }

                Section {
                    choiceRow(title: "All my photos",
                              detail: "Any photo in your library",
                              isOn: model.useEntireLibrary) {
                        model.chooseEntireLibrary()
                    }
                }

                if model.isLimitedAccess {
                    limitedSection
                } else {
                    albumSection
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.background.ignoresSafeArea())
            .navigationTitle("Choose your memories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(!model.canSave)
                }
            }
            .task { model.load() }
        }
    }

    // MARK: - Sections

    private var albumSection: some View {
        Section("Albums") {
            if model.isLoading {
                HStack {
                    ProgressView()
                    Text("Looking through your albums…")
                        .foregroundStyle(Palette.inkSoft)
                }
            } else if model.albums.isEmpty {
                Text("No albums with photos in them yet.")
                    .foregroundStyle(Palette.inkSoft)
            } else {
                ForEach(model.albums) { album in
                    choiceRow(title: album.title,
                              detail: "\(album.count) photo\(album.count == 1 ? "" : "s")",
                              isOn: model.isOn(album)) {
                        model.toggle(album)
                    }
                }
            }
        }
    }

    /// With limited access there are no albums to offer — iOS only hands us the photos
    /// the player picked — so point them at the system's own picker instead.
    private var limitedSection: some View {
        Section("Selected photos") {
            Text("You've allowed this app to see only certain photos, so the daily draws from those.")
                .font(.subheadline)
                .foregroundStyle(Palette.inkSoft)
            Button("Change selected photos…") {
                model.presentSystemPicker()
            }
        }
    }

    private func choiceRow(title: String,
                           detail: String,
                           isOn: Bool,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(Palette.ink)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(Palette.inkSoft)
                }
                Spacer()
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isOn ? Palette.accent : Palette.inkFaint)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func save() {
        model.save()
        onSave?()
        dismiss()
    }
}

#Preview {
    PhotoSourceView()
}
