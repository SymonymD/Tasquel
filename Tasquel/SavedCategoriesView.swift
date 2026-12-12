import SwiftUI

// MARK: - Removing a Saved Category

extension View {
    /// The one confirmation for removing a saved category, used by Settings and Add Category.
    /// `onRemoved`: the removed one and where it was in the list, once it's gone.
    func savedCategoryRemoval(_ template: Binding<CategoryTemplate?>, store: ChecklistStore,
                              onRemoved: @escaping (CategoryTemplate, Int) -> Void = { _, _ in }) -> some View {
        confirmationDialog(
            "Remove \(template.wrappedValue?.name ?? "")?",
            isPresented: Binding(get: { template.wrappedValue != nil }, set: { if !$0 { template.wrappedValue = nil } }),
            titleVisibility: .visible
        ) {
            Button("Remove Saved Category", role: .destructive) {
                if let removed = template.wrappedValue {
                    let index = store.savedCategories.firstIndex { $0.id == removed.id } ?? store.savedCategories.count
                    store.removeSavedCategory(removed.id)
                    onRemoved(removed, index)
                }
                template.wrappedValue = nil
            }
        } message: {
            Text("It won't be offered in Add Category any more. Categories already in your weeks stay.")
        }
    }
}

// MARK: - Saved Categories (Settings)

/// Edit the saved categories offered in Add Category: rename and change icons in place,
/// reorder, add and delete. Renaming or re-iconing one also changes its card in this
/// week and later weeks.
struct SavedCategoriesView: View {
    let store: ChecklistStore
    @State private var editing: TemplateDraft?
    @State private var templateToRemove: CategoryTemplate?
    @State private var editMode: EditMode = .inactive

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }
    private var retro: Bool { Theme.isRetro(theme) }

    /// A template being edited, or a new one when `id` is nil.
    struct TemplateDraft: Identifiable {
        var id: UUID?
        var name: String
        var symbol: String
    }

    var body: some View {
        List {
            Section {
                // In edit mode each row ends with the same trash as Add Category's (one tap,
                // then the confirmation) and a reorder handle; otherwise a swipe left shows it,
                // as on a task (`SwipeToDelete`; the user, 2026-12-12: the system's swipe action
                // until then).
                ForEach(store.savedCategories) { template in
                    SavedCategoryRow(store: store, template: template,
                                     onRemove: editMode.isEditing ? { templateToRemove = template } : nil)
                        .modifier(SwipeToDelete(id: template.id, name: template.name, isEnabled: !editMode.isEditing,
                                                store: store, theme: theme,
                                                onDelete: { templateToRemove = template }, deleteWord: "Remove",
                                                reachesRowMargins: true))
                }
                .onMove { store.moveSavedCategories(fromOffsets: $0, toOffset: $1) }
                .listRowBackground(Theme.hasOwnBackground(theme) ? Theme.cardFill(theme) : nil)

                Button {
                    editing = TemplateDraft(id: nil, name: "", symbol: "folder")
                } label: {
                    Label("New Saved Category", systemImage: "plus.circle")
                        .font(retro ? Theme.bodyFont(theme) : .body)
                        .foregroundStyle(Theme.accent(theme, rc: rc))
                }
                .listRowBackground(Theme.hasOwnBackground(theme) ? Theme.cardFill(theme) : nil)
            } header: {
                // Edit and Done in words beside the heading, as in Add Category (the review's
                // B12: a pencil and a ✓ here; words in the toolbar get squeezed into a circle
                // with Button Shapes on, see SheetDoneButton).
                HStack {
                    Text(retro ? "[OFFERED_IN_ADD_CATEGORY]" : "Offered in Add Category")
                    Spacer()
                    if !store.savedCategories.isEmpty || editMode.isEditing {
                        Button(retro ? (editMode.isEditing ? "[DONE]" : "[EDIT]") : (editMode.isEditing ? "Done" : "Edit")) {
                            withAnimation { editMode = editMode.isEditing ? .inactive : .active }
                        }
                        .font(retro ? .system(.subheadline, design: .monospaced).bold() : .subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent(theme, rc: rc))
                        .textCase(nil)
                        .accessibilityLabel(editMode.isEditing ? "Done Editing Saved Categories" : "Edit Saved Categories")
                    }
                }
            } footer: {
                Text("Tap a name to rename it, or an icon to change it. Tap Edit to remove or reorder. A new name or icon also applies to the category's card this week and in later weeks.")
            }
        }
        .emojiPickerHost()
        .environment(\.editMode, $editMode)
        .scrollContentBackground(Theme.hasOwnBackground(theme) ? .hidden : .automatic)
        .background(Theme.hasOwnBackground(theme) ? Theme.background(theme) : Color.clear)
        .sheetTitle("Saved Categories", theme: theme, rc: rc)
        .sheet(item: $editing) { draft in
            TemplateEditor(store: store, draft: draft)
                .presentationDetents([.medium])
        }
        .savedCategoryRemoval($templateToRemove, store: store)
    }
}

// MARK: - Saved Category Row

/// A saved category's icon menu and name, both edited in place. The name is saved when
/// editing ends; an empty name, or one another saved category has, goes back to the old one.
/// With `onRemove`, a remove button leads the row.
struct SavedCategoryRow: View {
    let store: ChecklistStore
    let template: CategoryTemplate
    var onRemove: (() -> Void)? = nil
    @State private var name: String
    @FocusState private var isFocused: Bool
    /// The trash's size, as a swipe shows it on a task's row, growing with the text. It reaches
    /// into the row's margins (`trashReach` above and below), as the swipe's does
    /// (`SwipeToDelete.reachesRowMargins`), so the row keeps its height in edit mode.
    @ScaledMetric(relativeTo: .body) private var trashWidth: CGFloat = 48
    @ScaledMetric(relativeTo: .body) private var trashHeight: CGFloat = 36
    @ScaledMetric(relativeTo: .body) private var trashReach: CGFloat = 7

    init(store: ChecklistStore, template: CategoryTemplate, onRemove: (() -> Void)? = nil) {
        self.store = store
        self.template = template
        self.onRemove = onRemove
        _name = State(initialValue: template.name)
    }

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }
    private var isTaken: Bool { store.isSavedCategoryNameTaken(name, excluding: template.id) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                CategorySymbolMenu(symbol: Binding(
                    get: { template.symbol },
                    set: { store.updateSavedCategory(template.id, name: template.name, symbol: $0) }
                )) {
                    CategoryIcon(symbol: template.symbol)
                        .foregroundStyle(Theme.accent(theme, rc: rc))
                        .frame(width: 28)
                        .touchTarget()
                }
                TextField("Category name", text: $name)
                    .font(Theme.isRetro(theme) ? Theme.bodyFont(theme) : .body)
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                    .focused($isFocused)
                    .submitLabel(.done)
                    .onSubmit(commit)
                // The trash a swipe left shows on a task, a red rounded button, at the row's end
                // (the user, 2026-12-12: "use same trash button as for tasks", meaning the
                // swipe's, kept where it is; a red − led the row before).
                if let onRemove {
                    Button(action: onRemove) {
                        Image(systemName: "trash")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Theme.onDestructive(theme))
                            .frame(width: trashWidth, height: trashHeight)
                            .background(Theme.destructive(theme),
                                        in: RoundedRectangle(cornerRadius: Theme.isRetro(theme) ? 2 : 8))
                            .padding(.vertical, -trashReach)
                            .touchTarget()
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Remove \(template.name)")
                }
            }
            if isFocused && isTaken {
                Text("Another category is already named \(ChecklistStore.cleanName(name)).")
                    .font(.footnote)
                    .foregroundStyle(Theme.destructive(theme))
            }
        }
        .onChange(of: isFocused) { _, focused in
            if !focused { commit() }
        }
        .onChange(of: template.name) { _, newName in
            if !isFocused { name = newName }
        }
        // Leaving editing (Add Category's Done Editing) removes the row while it may still
        // have focus, so focus never changes; save what was typed here instead.
        .onDisappear(perform: commit)
    }

    private func commit() {
        guard ChecklistStore.cleanName(name) != template.name else {
            name = template.name
            return
        }
        if store.updateSavedCategory(template.id, name: name, symbol: template.symbol) {
            name = ChecklistStore.cleanName(name)
        } else {
            name = template.name
        }
    }
}

// MARK: - Template Editor

private struct TemplateEditor: View {
    let store: ChecklistStore
    @State var draft: SavedCategoriesView.TemplateDraft
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isNameFocused: Bool
    private var theme: AppearanceMode { store.appearanceMode }

    private var isTaken: Bool { store.isSavedCategoryNameTaken(draft.name, excluding: draft.id) }
    private var canSave: Bool { !ChecklistStore.cleanName(draft.name).isEmpty && !isTaken }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        CategorySymbolMenu(symbol: $draft.symbol) {
                            CategoryIcon(symbol: draft.symbol)
                                .font(.title2)
                                .frame(width: 44, height: 44)
                                .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
                        }
                        TextField("Category name", text: $draft.name)
                            .focused($isNameFocused)
                            .submitLabel(.done)
                            .onSubmit(save)
                    }
                } footer: {
                    if isTaken {
                        Text("Another category is already named \(ChecklistStore.cleanName(draft.name)).")
                            .foregroundStyle(Theme.destructive(theme))
                    } else {
                        Text("Tap the icon to change it.")
                    }
                }
                .listRowBackground(Theme.hasOwnBackground(theme) ? Theme.cardFill(theme) : nil)
            }
            // The theme's own background and rows, as in the list it opens from (it had the
            // system's gray and white in Seasonal, 2026-11-19).
            .scrollContentBackground(Theme.hasOwnBackground(theme) ? .hidden : .automatic)
            .background(Theme.hasOwnBackground(theme) ? Theme.background(theme) : Color.clear)
            .navigationTitle(draft.id == nil ? "New Saved Category" : "Edit Saved Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(!canSave)
                }
            }
            .onAppear { if draft.id == nil { isNameFocused = true } }
        }
        .emojiPickerHost()
        .preferredColorScheme(store.colorScheme)
        .fontDesign(Theme.isRetro(store.appearanceMode) ? .monospaced : nil)
        // Cancel and Save in the theme's accent, as in Add Category.
        .tint(Theme.isRetro(theme) || Theme.isSeasonal(theme) ? Theme.accent(theme, rc: store.retroColor) : nil)
    }

    private func save() {
        guard canSave else { return }
        if let id = draft.id {
            store.updateSavedCategory(id, name: draft.name, symbol: draft.symbol)
        } else {
            store.addSavedCategory(name: draft.name, symbol: draft.symbol)
        }
        dismiss()
    }
}
