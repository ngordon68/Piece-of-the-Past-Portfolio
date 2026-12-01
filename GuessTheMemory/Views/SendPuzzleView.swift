//
//  SendPuzzleView.swift
//  GuessTheMemory
//

import SwiftUI

/// Free play's "send this to someone": add a name and a note, then hand the puzzle
/// file to the share sheet. The recipient only sees the photo once they've solved it.
struct SendPuzzleView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var model: SendPuzzleViewModel

    init(image: UIImage) {
        _model = State(initialValue: SendPuzzleViewModel(image: image))
    }

    var body: some View {
        @Bindable var model = model

        NavigationStack {
            Form {
                Section {
                    Image(uiImage: model.image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 200)
                        .clipShape(.rect(cornerRadius: 14))
                        .overlay {
                            PuzzleGridOverlay()
                                .stroke(.white.opacity(0.55), lineWidth: 1)
                        }
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                        .accessibilityLabel("The photo you're sending")
                } footer: {
                    Text("They'll have to solve the puzzle to see it, with no peeking.")
                }

                Section("From") {
                    TextField("Your name", text: $model.senderName)
                        .textContentType(.givenName)
                }

                Section("Note") {
                    TextField("Shown once it's solved", text: $model.message, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.background.ignoresSafeArea())
            .navigationTitle("Send as Puzzle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let puzzle = model.puzzle {
                    ShareLink(item: puzzle,
                              message: Text(model.shareMessage),
                              preview: SharePreview("A puzzle for you", image: model.previewImage)) {
                        Label("Send Puzzle", systemImage: "paperplane.fill")
                            .frame(maxWidth: .infinity)
                            .foregroundStyle(Palette.onAccent)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)
                }
            }
        }
    }
}

#Preview {
    SendPuzzleView(image: DefaultPuzzleImage.make())
}
