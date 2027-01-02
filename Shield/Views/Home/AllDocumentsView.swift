import SwiftUI

struct AllDocumentsView: View {
  @EnvironmentObject var appState: AppState
  @Environment(\.dismiss) private var dismiss
  @State private var metric: HomeLibraryMetric
  @State private var pendingDeleteDoc: DocumentItem? = nil
  @State private var newCopyDoc: DocumentItem?
  @State private var deliveredCopiesDoc: DocumentItem?

  init(metric: HomeLibraryMetric = .documents) {
    _metric = State(initialValue: metric)
  }

  private var visibleDocuments: [DocumentItem] {
    appState.filteredDocuments.filter(metric.includes)
  }

  private var hasActiveFilter: Bool {
    appState.hasActiveFilter || metric != .documents
  }

  var body: some View {
    library
      .documentCopySheets(newCopy: $newCopyDoc, delivered: $deliveredCopiesDoc) { doc in
        appState.selectedDoc = doc
        dismiss()
      }
  }

  private var library: some View {
    NavigationStack {
      ZStack {
        SeasonalThemeBackdrop()

        Group {
          if visibleDocuments.isEmpty {
            ShieldStateView(
              kind: .empty,
              mood: hasActiveFilter ? .listening : .resting,
              title: hasActiveFilter
                ? LanguageManager.shared.home("home_no_results")
                : LanguageManager.shared.home("home_no_documents"),
              message: hasActiveFilter
                ? LanguageManager.shared.home("home_no_results_subtitle")
                : LanguageManager.shared.home("home_no_documents_subtitle"),
              actionLabel: hasActiveFilter
                ? LanguageManager.shared.home("home_clear_filters")
                : nil
            ) {
              if hasActiveFilter {
                withAnimation(ShieldMotion.state) {
                  appState.activeCategoryID = DocumentCategory.all.rawValue
                  appState.searchQuery = ""
                  metric = .documents
                }
              }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
          } else {
            ScrollView(showsIndicators: false) {
              LazyVStack(spacing: 8) {
                ForEach(visibleDocuments) { doc in
                  DocumentRow(
                    doc: doc,
                    lang: appState.language,
                    vaultUnlocked: appState.isVaultUnlocked,
                    action: {
                      guard !doc.isLocked else { return }
                      appState.withVaultAccess(for: doc) {
                        appState.prepareSearchNavigation(to: doc)
                        appState.selectedDoc = doc
                        dismiss()
                      }
                    }
                  ) {
                    Button {
                      appState.toggleFavorite(doc)
                    } label: {
                      Label(
                        doc.isFavorite
                          ? LanguageManager.shared.home("home_remove_favorite")
                          : LanguageManager.shared.home("home_mark_favorite"),
                        systemImage: doc.isFavorite ? "star.slash" : "star")
                    }
                    Button {
                      appState.withVaultAccess(for: doc) { appState.toggleVault(doc) }
                    } label: {
                      Label(
                        doc.isVaulted
                          ? LanguageManager.shared.vault("vault_move_out")
                          : LanguageManager.shared.vault("vault_move_to_vault"),
                        systemImage: doc.isVaulted ? "lock.open" : "lock")
                    }
                    DocumentCopyActions(
                      onNewCopy: { appState.withVaultAccess(for: doc) { newCopyDoc = doc } },
                      onDelivered: { appState.withVaultAccess(for: doc) { deliveredCopiesDoc = doc } })
                    Divider()
                    Button(role: .destructive) {
                      pendingDeleteDoc = doc
                    } label: {
                      Label(LanguageManager.shared.common("common_delete"), systemImage: "trash")
                    }
                  }
                }
              }
              .padding(.horizontal, ShieldTheme.s4)
              .padding(.top, 8)
              .padding(.bottom, 32)
            }
          }
        }
      }
      .navigationTitle(
        metric == .documents
          ? LanguageManager.shared.home("home_all_documents")
          : LanguageManager.shared.home(metric.localizationKey)
      )
      .navigationBarTitleDisplayMode(.inline)
      .preferredColorScheme(appState.requestedScheme)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Menu {
            Picker(LanguageManager.shared.home("home_filters"), selection: $metric) {
              ForEach(HomeLibraryMetric.allCases, id: \.self) { item in
                Label(LanguageManager.shared.home(item.localizationKey), systemImage: item.icon).tag(item)
              }
            }
            Picker(LanguageManager.shared.home("home_filter_category"), selection: $appState.activeCategoryID) {
              ForEach(DocumentCategory.allCases) { category in
                Text(category.label(lang: appState.language)).tag(category.rawValue)
              }
              ForEach(appState.customCategories) { Text($0.name).tag($0.id) }
            }
            .pickerStyle(.menu)
            Picker(LanguageManager.shared.home("home_filter_sort"), selection: $appState.sortOption) {
              ForEach(SortOption.allCases) { option in
                Text(option.label(lang: appState.language)).tag(option)
              }
            }
            .pickerStyle(.menu)
          } label: {
            Image(systemName: hasActiveFilter ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
          }
          .accessibilityLabel(LanguageManager.shared.home("home_filters"))
          .accessibilityIdentifier("library.filters")
        }
        ToolbarItem(placement: .navigationBarTrailing) {
          Button(LanguageManager.shared.common("common_close")) { dismiss() }
            .font(.body.weight(.semibold))
            .foregroundColor(ShieldTheme.accentColor(appState.preferredScheme))
        }
      }
      .searchable(
        text: $appState.searchQuery,
        placement: .navigationBarDrawer(displayMode: .automatic),
        prompt: Text(LanguageManager.shared.home("home_search_content_hint"))
      )
      .onAppear {
        appState.prepareLocalSearchIndexIfNeeded()
      }
      .onChange(of: appState.searchQuery) { _, _ in
        appState.prepareLocalSearchIndexIfNeeded()
      }
      .alert(
        pendingDeleteDoc?.isVaulted == true
          ? LanguageManager.shared.vault("vault_delete_confirmation_title")
          : LanguageManager.shared.home("home_delete_confirm_title"),
        isPresented: Binding(
          get: { pendingDeleteDoc != nil },
          set: { if !$0 { pendingDeleteDoc = nil } }
        )
      ) {
        Button(LanguageManager.shared.common("common_delete"), role: .destructive) {
          if let doc = pendingDeleteDoc {
            appState.withVaultAccess(for: doc) { appState.deleteDocument(doc) }
          }
          pendingDeleteDoc = nil
        }
        Button(LanguageManager.shared.common("common_cancel"), role: .cancel) {
          pendingDeleteDoc = nil
        }
      } message: {
        Text(
          pendingDeleteDoc?.isVaulted == true
            ? LanguageManager.shared.vault("vault_delete_confirmation_message")
            : LanguageManager.shared.home("home_delete_confirmation_message")
        )
      }
    }
  }
}
