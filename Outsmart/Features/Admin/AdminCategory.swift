import SwiftUI
import PhotosUI
import UIKit
import Observation
import FirebaseFirestore

// MARK: - Models

// A quiz category stored in the "Categories" collection
struct QuizCategory: Identifiable, Equatable {
    let id: String
    var title: String
    // Either a base64 encoded image uploaded by the admin, or an SF Symbol name
    var icon: String
}

// A category suggested by a player, stored in the "SuggestedCategories" collection
struct SuggestedCategory: Identifiable, Equatable {
    let id: String
    var title: String
    var username: String
}

// MARK: - Service

class CategoryService {
    private let db = Firestore.firestore()

    private let categoriesCollection = "Categories"
    private let suggestionsCollection = "SuggestedCategories"

    static let defaultIcon = "square.grid.2x2"

    // Listen for real-time changes in the categories collection
    func listenToCategories(completion: @escaping (Result<[QuizCategory], Error>) -> Void) -> ListenerRegistration {
        return db.collection(categoriesCollection)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let snapshot = snapshot else { return }

                // Read fields manually so documents missing a field don't break the whole list
                let categories = snapshot.documents.map { document in
                    let data = document.data()
                    return QuizCategory(
                        id: document.documentID,
                        title: data["title"] as? String ?? "Untitled",
                        icon: data["icon"] as? String ?? CategoryService.defaultIcon
                    )
                }
                .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }

                completion(.success(categories))
            }
    }

    // Listen for real-time changes in the suggested categories collection
    func listenToSuggestions(completion: @escaping (Result<[SuggestedCategory], Error>) -> Void) -> ListenerRegistration {
        return db.collection(suggestionsCollection)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let snapshot = snapshot else { return }

                let suggestions = snapshot.documents.map { document in
                    let data = document.data()
                    return SuggestedCategory(
                        id: document.documentID,
                        title: data["title"] as? String ?? "Untitled",
                        username: data["username"] as? String ?? "unknown"
                    )
                }

                completion(.success(suggestions))
            }
    }

    // Create a new category
    func addCategory(title: String, icon: String) async throws {
        try await db.collection(categoriesCollection).document().setData([
            "title": title,
            "icon": icon
        ])
    }

    // Update the title and icon of an existing category
    func updateCategory(id: String, title: String, icon: String) async throws {
        try await db.collection(categoriesCollection).document(id).updateData([
            "title": title,
            "icon": icon
        ])
    }

    // Delete a category
    func deleteCategory(id: String) async throws {
        try await db.collection(categoriesCollection).document(id).delete()
    }

    // Move a suggestion into the categories collection in a single batch
    func approveSuggestion(_ suggestion: SuggestedCategory) async throws {
        let batch = db.batch()
        let newCategoryRef = db.collection(categoriesCollection).document()

        batch.setData([
            "title": suggestion.title,
            "icon": CategoryService.defaultIcon
        ], forDocument: newCategoryRef)
        batch.deleteDocument(db.collection(suggestionsCollection).document(suggestion.id))

        try await batch.commit()
    }

    // Delete a suggestion
    func deleteSuggestion(id: String) async throws {
        try await db.collection(suggestionsCollection).document(id).delete()
    }
}

// MARK: - ViewModel

@MainActor
@Observable
class CategoryViewModel {
    private let categoryService = CategoryService()

    @ObservationIgnored private var categoriesListener: ListenerRegistration?
    @ObservationIgnored private var suggestionsListener: ListenerRegistration?

    var categories: [QuizCategory] = []
    var suggestions: [SuggestedCategory] = []
    var searchText = ""
    var isLoading = false
    var errorMessage = ""

    // Categories filtered by the search bar text
    var filteredCategories: [QuizCategory] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return categories }
        return categories.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    // Start listening to the categories collection
    func startListeningToCategories() {
        guard categoriesListener == nil else { return }

        isLoading = true
        categoriesListener = categoryService.listenToCategories { [weak self] result in
            Task { @MainActor in
                guard let self = self else { return }
                self.isLoading = false

                switch result {
                case .success(let categories):
                    self.categories = categories
                    self.errorMessage = ""
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    // Start listening to the suggested categories collection
    func startListeningToSuggestions() {
        guard suggestionsListener == nil else { return }

        suggestionsListener = categoryService.listenToSuggestions { [weak self] result in
            Task { @MainActor in
                guard let self = self else { return }

                switch result {
                case .success(let suggestions):
                    self.suggestions = suggestions
                    self.errorMessage = ""
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func stopListeningToCategories() {
        categoriesListener?.remove()
        categoriesListener = nil
    }

    func stopListeningToSuggestions() {
        suggestionsListener?.remove()
        suggestionsListener = nil
    }

    // Adds a new category, or updates it when an existing category is passed in
    func saveCategory(existing: QuizCategory?, title: String, icon: String) async -> Bool {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return false }

        return await perform {
            if let existing = existing {
                try await self.categoryService.updateCategory(id: existing.id, title: trimmedTitle, icon: icon)
            } else {
                try await self.categoryService.addCategory(title: trimmedTitle, icon: icon)
            }
        }
    }

    func deleteCategory(_ category: QuizCategory) async {
        _ = await perform {
            try await self.categoryService.deleteCategory(id: category.id)
        }
    }

    func approveSuggestion(_ suggestion: SuggestedCategory) async {
        _ = await perform {
            try await self.categoryService.approveSuggestion(suggestion)
        }
    }

    func deleteSuggestion(_ suggestion: SuggestedCategory) async {
        _ = await perform {
            try await self.categoryService.deleteSuggestion(id: suggestion.id)
        }
    }

    // Runs a Firestore operation while tracking loading and error state
    private func perform(_ operation: @escaping () async throws -> Void) async -> Bool {
        isLoading = true
        defer { isLoading = false }

        do {
            try await operation()
            errorMessage = ""
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - Categories Page

struct AdminCategory: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel = CategoryViewModel()
    @State private var editorState: CategoryEditorState?
    @State private var categoryToDelete: QuizCategory?
    @State private var showSuggestions = false

    private let columns = [
        GridItem(.flexible(), spacing: 20),
        GridItem(.flexible(), spacing: 20)
    ]

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Categories")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(theme.bodyText)

                // Search bar and add button
                HStack(spacing: 15) {
                    CategorySearchBar(text: $viewModel.searchText)

                    Button {
                        editorState = CategoryEditorState(category: nil)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(theme.buttonText)
                            .frame(width: 50, height: 50)
                            .background(theme.primary)
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Add category")
                }
                .padding(.horizontal, 25)

                ScrollView {
                    VStack(alignment: .leading, spacing: 25) {
                        if viewModel.filteredCategories.isEmpty && !viewModel.isLoading {
                            CategoryEmptyState(message: viewModel.searchText.isEmpty ? "No categories yet." : "No categories match your search.")
                        } else {
                            LazyVGrid(columns: columns, spacing: 20) {
                                ForEach(viewModel.filteredCategories) { category in
                                    CategoryCard(
                                        category: category,
                                        onDelete: { categoryToDelete = category },
                                        onEdit: { editorState = CategoryEditorState(category: category) }
                                    )
                                }
                            }
                        }

                        CustomButton(title: "Suggested Categories") {
                            showSuggestions = true
                        }
                    }
                    .padding(.horizontal, 25)
                    .padding(.bottom, 30)
                }

                if !viewModel.errorMessage.isEmpty {
                    CustomToast(message: viewModel.errorMessage, icon: "exclamationmark.triangle.fill", backgroundColor: AppColors.pastelRed)
                }
            }

            // Add / edit popup
            if let editorState = editorState {
                CategoryEditorPopup(
                    category: editorState.category,
                    onCancel: { self.editorState = nil },
                    onSave: { title, icon in
                        let saved = await viewModel.saveCategory(existing: editorState.category, title: title, icon: icon)
                        if saved {
                            self.editorState = nil
                        }
                    }
                )
                .id(editorState.id)
            }

            // Delete confirmation popup
            if let category = categoryToDelete {
                ConfirmationPopup(
                    message: "Are you sure you want to delete \(category.title) from categories?",
                    confirmTitle: "Delete",
                    onCancel: { categoryToDelete = nil },
                    onConfirm: {
                        categoryToDelete = nil
                        Task { await viewModel.deleteCategory(category) }
                    }
                )
            }

            if viewModel.isLoading {
                CustomLoadingView()
            }
        }
        .animation(.easeInOut(duration: 0.2), value: editorState?.id)
        .animation(.easeInOut(duration: 0.2), value: categoryToDelete?.id)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                AdminBackButton { dismiss() }
            }
        }
        .navigationDestination(isPresented: $showSuggestions) {
            CategorySuggestionsView(viewModel: viewModel)
        }
        .onAppear {
            viewModel.startListeningToCategories()
        }
        .onDisappear {
            // Keep listening while the suggestions page is pushed on top
            if !showSuggestions {
                viewModel.stopListeningToCategories()
            }
        }
    }
}

// Identifies which category (if any) the editor popup is opened for
struct CategoryEditorState: Identifiable {
    let id = UUID()
    let category: QuizCategory?
}

// MARK: - Category Suggestions Page

struct CategorySuggestionsView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel
    @Environment(\.dismiss) private var dismiss

    var viewModel: CategoryViewModel

    // Single column grid, rows are generated from Firestore data
    private let columns = [GridItem(.flexible())]

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Category suggestions")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(theme.bodyText)

                ScrollView {
                    if viewModel.suggestions.isEmpty {
                        CategoryEmptyState(message: "No suggestions right now.")
                    } else {
                        LazyVGrid(columns: columns, spacing: 0) {
                            ForEach(viewModel.suggestions) { suggestion in
                                SuggestionRow(
                                    suggestion: suggestion,
                                    onAdd: { Task { await viewModel.approveSuggestion(suggestion) } },
                                    onDelete: { Task { await viewModel.deleteSuggestion(suggestion) } }
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }

                if !viewModel.errorMessage.isEmpty {
                    CustomToast(message: viewModel.errorMessage, icon: "exclamationmark.triangle.fill", backgroundColor: AppColors.pastelRed)
                }
            }

            if viewModel.isLoading {
                CustomLoadingView()
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                AdminBackButton { dismiss() }
            }
        }
        .onAppear {
            viewModel.startListeningToSuggestions()
        }
        .onDisappear {
            viewModel.stopListeningToSuggestions()
        }
    }
}

// MARK: - Reusable Components

// Back chevron used in the admin pages
struct AdminBackButton: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(themeViewModel.selectedTheme.bodyText)
        }
        .accessibilityLabel("Back")
    }
}

// Rounded search field used to filter categories
struct CategorySearchBar: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    @Binding var text: String
    var placeholder: String = "Search Categories"

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(theme.secondaryText)

            TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(theme.secondaryText))
                .foregroundStyle(theme.bodyText)
                .tint(theme.text)
                .autocorrectionDisabled()

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(theme.secondaryText)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 12)
        .background(theme.secondaryText.opacity(0.15))
        .clipShape(Capsule())
    }
}

// Displays a category icon, either an uploaded image or an SF Symbol
struct CategoryIconView: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let icon: String
    var size: CGFloat = 70

    // Decodes the icon when it was uploaded as a base64 image
    private var uploadedImage: UIImage? {
        guard let data = Data(base64Encoded: icon) else { return nil }
        return UIImage(data: data)
    }

    var body: some View {
        Group {
            if let image = uploadedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: icon.isEmpty ? CategoryService.defaultIcon : icon)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(themeViewModel.selectedTheme.bodyText)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// Small capsule button used on cards and rows
struct SmallCapsuleButton: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let title: String
    var color: Color? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(themeViewModel.selectedTheme.buttonText)
                .frame(minWidth: 60)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(color ?? themeViewModel.selectedTheme.primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// A single category tile in the categories grid
struct CategoryCard: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let category: QuizCategory
    let onDelete: () -> Void
    let onEdit: () -> Void

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 12) {
            CategoryIconView(icon: category.icon)

            Text(category.title)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(theme.bodyText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            HStack(spacing: 8) {
                SmallCapsuleButton(title: "Delete", action: onDelete)
                SmallCapsuleButton(title: "Edit", action: onEdit)
            }
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(theme.secondaryText.opacity(0.6), lineWidth: 1)
        }
    }
}

// A single row in the category suggestions list
struct SuggestionRow: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let suggestion: SuggestedCategory
    let onAdd: () -> Void
    let onDelete: () -> Void

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(suggestion.title)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(theme.bodyText)

                    Text("@\(suggestion.username)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(theme.secondaryText)
                }

                Spacer()

                SmallCapsuleButton(title: "Add", color: AppColors.grayishPurple, action: onAdd)
                SmallCapsuleButton(title: "Delete", color: AppColors.darkRed, action: onDelete)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 10)

            Divider()
                .background(theme.secondaryText)
        }
    }
}

// Message shown when a list has no items
struct CategoryEmptyState: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let message: String

    var body: some View {
        Text(message)
            .font(.system(size: 17))
            .foregroundStyle(themeViewModel.selectedTheme.secondaryText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
    }
}

// Confirmation popup with a cancel and a destructive confirm button
struct ConfirmationPopup: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let message: String
    var confirmTitle: String = "Delete"
    let onCancel: () -> Void
    let onConfirm: () -> Void

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture(perform: onCancel)

            VStack(spacing: 25) {
                Text(message)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(theme.bodyText)
                    .multilineTextAlignment(.center)

                HStack(spacing: 20) {
                    CustomButton(title: "Cancel", color: AppColors.lightBlue, textColor: .black, action: onCancel, width: 120)
                    CustomButton(title: confirmTitle, color: AppColors.darkRed, textColor: .white, action: onConfirm, width: 120)
                }
            }
            .padding(25)
            .frame(maxWidth: 340)
            .background(theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 25))
            .padding(.horizontal, 25)
        }
        .transition(.opacity)
    }
}

// Popup for adding a new category or editing an existing one's icon and title
struct CategoryEditorPopup: View {
    @Environment(ThemeViewModel.self) private var themeViewModel

    let category: QuizCategory?
    let onCancel: () -> Void
    let onSave: (_ title: String, _ icon: String) async -> Void

    @State private var title: String
    @State private var icon: String
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var showValidation = false
    @State private var isSaving = false
    @State private var imageError = ""

    init(category: QuizCategory?, onCancel: @escaping () -> Void, onSave: @escaping (_ title: String, _ icon: String) async -> Void) {
        self.category = category
        self.onCancel = onCancel
        self.onSave = onSave
        _title = State(initialValue: category?.title ?? "")
        _icon = State(initialValue: category?.icon ?? CategoryService.defaultIcon)
    }

    private var theme: AppTheme {
        return themeViewModel.selectedTheme
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                CategoryIconView(icon: icon, size: 110)

                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    Text("Upload new icon")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(theme.buttonText)
                        .padding(.horizontal, 25)
                        .padding(.vertical, 10)
                        .background(theme.primary)
                        .clipShape(Capsule())
                }

                if !imageError.isEmpty {
                    Text(imageError)
                        .font(.system(size: 14))
                        .foregroundStyle(.red)
                }

                CustomTextField(
                    title: "Title",
                    placeholder: "Enter new title",
                    text: $title,
                    showValidation: showValidation,
                    textColor: theme.bodyText
                )

                HStack(spacing: 20) {
                    CustomButton(title: "Cancel", color: AppColors.lightBlue, textColor: .black, action: onCancel, width: 120)
                    CustomButton(title: "Save", color: AppColors.darkRed, textColor: .white, action: save, width: 120)
                }
                .disabled(isSaving)
            }
            .padding(25)
            .frame(maxWidth: 360)
            .background(theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(theme.secondaryText.opacity(0.6), lineWidth: 1)
            }
            .padding(.horizontal, 25)
        }
        .transition(.opacity)
        .onChange(of: selectedPhoto) { _, newItem in
            guard let newItem = newItem else { return }
            Task { await loadIcon(from: newItem) }
        }
    }

    private func save() {
        showValidation = true
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        isSaving = true
        Task {
            await onSave(title, icon)
            isSaving = false
        }
    }

    // Loads the picked photo, shrinks it and stores it as a base64 string
    // Icons are kept small so they fit comfortably inside a Firestore document
    private func loadIcon(from item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let iconData = image.resizedForCategoryIcon().pngData() else {
                imageError = "Couldn't load that image."
                return
            }

            icon = iconData.base64EncodedString()
            imageError = ""
        } catch {
            imageError = error.localizedDescription
        }
    }
}

extension UIImage {
    // Resizes the image so its longest side is at most `maxDimension` points
    func resizedForCategoryIcon(maxDimension: CGFloat = 160) -> UIImage {
        let scale = min(maxDimension / size.width, maxDimension / size.height, 1)
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1

        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

#Preview {
    NavigationStack {
        AdminCategory()
    }
    .environment(ThemeViewModel())
}
