import SwiftUI

// MARK: - DeliveredCopiesView

/// Who has a copy, since when and what it still showed.
struct DeliveredCopiesView: View {
  /// Only the copies of this document, or every copy when nil.
  var documentID: String?

  private enum Filter: String, CaseIterable, Identifiable {
    case all, visible, clean
    var id: String { rawValue }
    var key: String {
      switch self {
      case .all: "copies_filter_all"
      case .visible: "copies_filter_visible"
      case .clean: "copies_filter_clean"
      }
    }
  }

  @EnvironmentObject private var appState: AppState
  @ObservedObject private var store = DeliveredCopyStore.shared
  @Environment(\.dismiss) private var dismiss
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var query = ""
  @State private var filter: Filter = .all
  @State private var showsVault: Bool
  @State private var confirmsDeleteAll = false
  @State private var recentlyDeleted: DeliveredCopy?
  @State private var undoTask: Task<Void, Never>?
  @State private var newCopyDoc: DocumentItem?

  /// `documentID` of a Vault document is only passed after the Vault was opened for it.
  init(documentID: String? = nil) {
    self.documentID = documentID
    _showsVault = State(initialValue: documentID != nil)
  }

  private var strings: LanguageManager { .shared }

  private var all: [DeliveredCopy] { documentID.map(store.copies(of:)) ?? store.copies }

  private func csvExport(for copies: [DeliveredCopy]) -> String {
    func escape(_ value: String) -> String {
      let safe = value.replacingOccurrences(of: "\"", with: "\"\"")
      return "\"\(safe)\""
    }
    let header = "Date,Document,Recipient,Purpose,Format,Pages,Masks,VisibleKinds"
    let formatter = ISO8601DateFormatter()
    let rows = copies.map { copy in
      let visible = copy.visibleKinds.map { $0.title(lang: appState.language) }.joined(separator: "; ")
      return [
        escape(formatter.string(from: copy.date)),
        escape(copy.title),
        escape(copy.recipient ?? ""),
        escape(copy.purpose ?? ""),
        copy.format.rawValue.uppercased(),
        String(copy.pages),
        String(copy.maskCount),
        escape(visible),
      ].joined(separator: ",")
    }
    return ([header] + rows).joined(separator: "\n")
  }

  var body: some View {
    let scheme = appState.preferredScheme
    let vaultedIDs = Set(appState.documents.filter(\.isVaulted).map(\.id))
    let docByID = Dictionary(appState.documents.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    let entries = all
    let hidden = showsVault ? [] : entries.filter { $0.fromVault || vaultedIDs.contains($0.documentID) }
    let accessible = entries.filter { showsVault || !($0.fromVault || vaultedIDs.contains($0.documentID)) }
    let visibleCount = accessible.count { !$0.visibleKinds.isEmpty }
    let found = accessible.filter { copy in
      guard copy.matches(query) else { return false }
      return switch filter {
      case .all: true
      case .visible: !copy.visibleKinds.isEmpty
      case .clean: copy.visibleKinds.isEmpty
      }
    }
    NavigationStack {
      ScrollView {
        LazyVStack(spacing: ShieldTheme.s3) {
          if store.isUnreadable {
            ShieldStateView(
              kind: .error, mood: .attention,
              title: strings.vault("copies_unreadable_title"), message: strings.vault("copies_unreadable_body"),
              actionLabel: strings.common("common_retry"), action: store.load)
          } else if entries.isEmpty {
            ShieldStateView(
              kind: .empty, mood: .resting,
              title: strings.vault("copies_empty_title"), message: strings.vault("copies_empty_body"))
          } else {
            VStack(alignment: .leading, spacing: 6) {
              Label(strings.vault("copies_note"), systemImage: "lock.fill")
                .shieldFont(13)
                .foregroundStyle(ShieldTheme.secondary(scheme))
              if accessible.count > 1 || visibleCount > 0 {
                Text(
                  accessible.count == 1
                    ? strings.vault("copies_summary_line_one", visibleCount)
                    : strings.vault("copies_summary_line", accessible.count, visibleCount)
                )
                .shieldFont(13, weight: .semibold)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .monospacedDigit()
              }
              if accessible.count > 1 {
                DockChips {
                  ForEach(Filter.allCases) { option in
                    ToolChip(
                      title: strings.vault(option.key),
                      icon: option == .visible ? "eye" : option == .clean ? "eye.slash" : "tray.full",
                      state: filter == option ? .selected : .normal
                    ) {
                      withAnimation(reduceMotion ? nil : ShieldMotion.state) { filter = option }
                    }
                    .accessibilityIdentifier("copies.filter.\(option.rawValue)")
                  }
                }
                .padding(.horizontal, -ShieldTheme.s4)
              }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if found.isEmpty, (!query.isEmpty || filter != .all) {
              ShieldStateView(
                kind: .empty, mood: .listening,
                title: strings.home("home_no_results"), message: strings.vault("copies_no_results"))
            }
            ForEach(found) { copy in
              let linkedDoc = docByID[copy.documentID]
              DeliveredCopyRow(
                copy: copy,
                showsTitle: documentID == nil,
                onNewCopy: linkedDoc.map { doc in { newCopyDoc = doc } },
                onDelete: { deleteWithUndo(copy) }
              )
            }
            if !hidden.isEmpty {
              HomeRow(
                scheme: scheme, icon: "lock.rectangle.stack",
                title: strings.vault("copies_vault_hidden", hidden.count),
                detail: strings.vault("copies_vault_unlock")
              ) {
                appState.withVaultAccess(isNeeded: true) { showsVault = true }
              }
              .printedCard()
              .accessibilityIdentifier("copies.unlockVault")
            }
          }
        }
        .frame(maxWidth: 700)
        .frame(maxWidth: .infinity)
        .padding(ShieldTheme.s4)
      }
      .background(SeasonalThemeBackdrop())
      .contentMargins(.bottom, 76, for: .scrollContent)
      .navigationTitle(strings.vault("copies_title"))
      .navigationBarTitleDisplayMode(.inline)
      .searchable(text: $query, prompt: strings.vault("copies_search"))
      .safeAreaInset(edge: .bottom, spacing: 0) {
        if let deleted = recentlyDeleted {
          HStack(spacing: ShieldTheme.s3) {
            Text(strings.vault("copies_deleted_undo"))
              .shieldFont(15, weight: .semibold)
              .foregroundStyle(ShieldTheme.primary(scheme))
            Spacer(minLength: 0)
            Button(strings.vault("copies_undo")) {
              undoTask?.cancel()
              store.add(deleted)
              withAnimation(reduceMotion ? nil : ShieldMotion.state) {
                recentlyDeleted = nil
              }
            }
            .shieldFont(15, weight: .bold)
            .foregroundStyle(ShieldTheme.accentColor(scheme))
            .frame(minHeight: 44)
          }
          .padding(.horizontal, ShieldTheme.s4)
          .padding(.vertical, ShieldTheme.s2)
          .printedCard()
          .padding(.horizontal, ShieldTheme.s4)
          .padding(.bottom, ShieldTheme.s2)
          .transition(.move(edge: .bottom).combined(with: .opacity))
        }
      }
      .toolbar {
        if #available(iOS 26.0, *) {
          ToolbarItem(placement: .cancellationAction) {
            DockIconAction(strings.common("common_close"), icon: "xmark") { dismiss() }
              .accessibilityIdentifier("copies.close")
          }
          .sharedBackgroundVisibility(.hidden)
        } else {
          ToolbarItem(placement: .cancellationAction) {
            DockIconAction(strings.common("common_close"), icon: "xmark") { dismiss() }
              .accessibilityIdentifier("copies.close")
          }
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
          if !accessible.isEmpty {
            ShareLink(
              item: csvExport(for: accessible),
              subject: Text(strings.vault("copies_title")),
              message: Text(strings.vault("copies_note"))
            ) {
              Image(systemName: "square.and.arrow.up")
            }
            .tint(ShieldTheme.primary(scheme))
            .accessibilityLabel(strings.vault("copies_export_log"))
            .accessibilityIdentifier("copies.exportLog")
          }
          if documentID == nil, !store.copies.isEmpty || store.isUnreadable {
            Button(strings.vault("copies_delete_all"), systemImage: "trash", role: .destructive) {
              confirmsDeleteAll = true
            }
            .tint(ShieldTheme.danger)
            .accessibilityIdentifier("copies.deleteAll")
          }
        }
      }
      .sheet(item: $newCopyDoc) { doc in
        NewCopySheet(doc: doc) { request in
          appState.pendingNewCopy = request
          dismiss()
          Task { @MainActor in
            await Task.yield()
            appState.selectedDoc = doc
          }
        }
        .environmentObject(appState)
      }
      .confirmationDialog(
        strings.vault("copies_delete_all_title"), isPresented: $confirmsDeleteAll, titleVisibility: .visible
      ) {
        Button(strings.vault("copies_delete_all"), role: .destructive) { store.deleteAll() }
        Button(strings.common("common_cancel"), role: .cancel) {}
      } message: {
        Text(strings.vault("copies_delete_all_message"))
      }
    }
    .preferredColorScheme(appState.requestedScheme)
    .onDisappear { undoTask?.cancel() }
    .onChange(of: scenePhase) { _, phase in
      guard phase == .background, showsVault else { return }
      if documentID == nil { showsVault = false } else if entries.contains(where: { $0.fromVault || vaultedIDs.contains($0.documentID) }) { dismiss() }
    }
  }

  private func deleteWithUndo(_ copy: DeliveredCopy) {
    undoTask?.cancel()
    store.delete([copy.id])
    withAnimation(reduceMotion ? nil : ShieldMotion.state) {
      recentlyDeleted = copy
    }
    undoTask = Task { @MainActor in
      try? await Task.sleep(for: .seconds(5))
      guard !Task.isCancelled else { return }
      withAnimation(reduceMotion ? nil : ShieldMotion.state) {
        recentlyDeleted = nil
      }
    }
  }
}

private struct DeliveredCopyRow: View {
  let copy: DeliveredCopy
  let showsTitle: Bool
  var onNewCopy: (() -> Void)? = nil
  let onDelete: () -> Void
  @EnvironmentObject private var appState: AppState

  private var strings: LanguageManager { .shared }

  private var visible: String {
    let kinds = copy.visibleKinds.map { $0.title(lang: appState.language) }
    return kinds.isEmpty
      ? strings.vault("copies_nothing_visible")
      : strings.vault("copies_visible", kinds.formatted(.list(type: .and).locale(Locale(identifier: appState.language.rawValue))))
  }

  var body: some View {
    let scheme = appState.preferredScheme
    let recipient = copy.recipient ?? strings.vault("copies_no_recipient")
    VStack(alignment: .leading, spacing: 6) {
      HStack(alignment: .top, spacing: 0) {
        VStack(alignment: .leading, spacing: ShieldTheme.s1) {
          Text(recipient)
            .shieldHeading(17)
            .foregroundStyle(ShieldTheme.primary(scheme))
          if showsTitle || copy.purpose != nil {
            Text([showsTitle ? copy.title : nil, copy.purpose].compactMap(\.self).joined(separator: " · "))
              .shieldFont(15)
              .foregroundStyle(ShieldTheme.primary(scheme))
          }
          Text(
            "\(copy.date.formatted(Date.FormatStyle(date: .long, time: .shortened).locale(Locale(identifier: appState.language.rawValue)))) · \(copy.format == .pdf ? "PDF" : strings.editor("editor_export_image"))"
          )
          .shieldFont(13)
          .foregroundStyle(ShieldTheme.secondary(scheme))
          Label(visible, systemImage: copy.visibleKinds.isEmpty ? "eye.slash" : "eye")
            .shieldFont(14, weight: .medium)
            .foregroundStyle(copy.visibleKinds.isEmpty ? ShieldTheme.success : ShieldTheme.warning)
            .padding(.top, 2)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        Button(action: onDelete) {
          Image(systemName: "trash")
            .font(.system(size: 16, weight: .medium))
            .foregroundStyle(ShieldTheme.secondary(scheme))
            .frame(width: 44, height: 44)
            .contentShape(.rect)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityLabel(strings.vault("copies_delete_one", recipient))
        .accessibilityIdentifier("copies.delete")
      }

      if let onNewCopy {
        Divider().overlay(ShieldTheme.line(scheme))
        Button(action: onNewCopy) {
          Label(strings.vault("copies_new_copy_action"), systemImage: "doc.on.doc")
            .shieldFont(14, weight: .semibold)
            .foregroundStyle(ShieldTheme.accentColor(scheme))
            .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("copies.newCopy")
      }
    }
    .padding(.leading, ShieldTheme.s4)
    .padding(.trailing, ShieldTheme.s1)
    .padding(.vertical, 10)
    .printedCard()
  }
}

// MARK: - NewCopySheet

/// The same document for someone else: who it is for decides what stays covered.
struct NewCopySheet: View {
  let doc: DocumentItem
  let onStart: (NewCopyRequest) -> Void

  @EnvironmentObject private var appState: AppState
  @Environment(\.dismiss) private var dismiss
  @State private var recipient = ""
  @State private var preset: RedactionPreset?

  private var strings: LanguageManager { .shared }

  var body: some View {
    let scheme = appState.preferredScheme
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: ShieldTheme.s4) {
          HStack(spacing: ShieldTheme.s3) {
            DocumentThumbnailView(
              doc: doc, size: CGSize(width: 84, height: 54), maxPixelSize: 300, contentMode: .fit, isVaultUnlocked: true)
              .accessibilityHidden(true)
            Text(strings.editor("new_copy_explanation"))
              .shieldFont(15)
              .foregroundStyle(ShieldTheme.secondary(scheme))
          }
          TextField(strings.editor("editor_mark_recipient_field"), text: $recipient)
            .shieldFont(16)
            .textContentType(.organizationName)
            .submitLabel(.done)
            .padding(.horizontal, ShieldTheme.s4)
            .frame(minHeight: 52)
            .printedCard()
            .accessibilityLabel(strings.editor("editor_mark_who"))
            .accessibilityIdentifier("newCopy.recipient")
          Text(strings.editor("new_copy_purpose"))
            .shieldHeading(18)
            .foregroundStyle(ShieldTheme.primary(scheme))
            .accessibilityAddTraits(.isHeader)
          VStack(spacing: 0) {
            ForEach(RedactionPreset.allCases) { option in
              row(option, scheme: scheme)
              if option != RedactionPreset.allCases.last { SettingsRowDivider(inset: 60) }
            }
          }
          .printedCard()
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: 640)
        .frame(maxWidth: .infinity)
        .padding(ShieldTheme.s4)
      }
      .scrollDismissesKeyboard(.interactively)
      .background(SeasonalThemeBackdrop())
      .onAppear {
        #if DEBUG
          guard StoreSampleDocuments.isEnabled else { return }
          // The hotel advice is about Spain; the English pictures show a rental.
          let isEnglish = LanguageManager.shared.current == .en
          recipient = isEnglish ? "Northside Lettings" : "Hotel Sol"
          preset = isEnglish ? .rental : .hotel
        #endif
      }
      .navigationTitle(strings.editor("new_copy_title"))
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(strings.common("common_close"), systemImage: "xmark") { dismiss() }
            .tint(ShieldTheme.primary(scheme))
        }
      }
      .safeAreaInset(edge: .bottom, spacing: 0) {
        ShieldStickyFooter {
          ShieldButton(label: strings.editor("new_copy_start"), icon: "doc.on.doc") {
            guard let preset else { return }
            onStart(NewCopyRequest(
              documentID: doc.id, recipient: recipient.trimmingCharacters(in: .whitespacesAndNewlines), preset: preset))
            dismiss()
          }
          .disabled(preset == nil)
          .accessibilityIdentifier("newCopy.start")
          .frame(maxWidth: 560)
          .frame(maxWidth: .infinity)
        }
      }
    }
    .preferredColorScheme(appState.requestedScheme)
  }

  private func row(_ option: RedactionPreset, scheme: ColorScheme) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      Button {
        preset = option
      } label: {
        HStack(spacing: ShieldTheme.s3) {
          Image(systemName: option.icon)
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(ShieldTheme.accentColor(scheme))
            .frame(width: 32)
            .accessibilityHidden(true)
          Text(option.copyPurpose(lang: appState.language))
            .shieldFont(16, weight: .medium)
            .foregroundStyle(ShieldTheme.primary(scheme))
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
          Image(systemName: preset == option ? "checkmark.circle.fill" : "circle")
            .font(.system(size: 21))
            .foregroundStyle(preset == option ? ShieldTheme.accentColor(scheme) : ShieldTheme.tertiary(scheme))
            .accessibilityHidden(true)
        }
        .padding(.horizontal, ShieldTheme.s3)
        .frame(minHeight: 52)
        .contentShape(.rect)
      }
      .buttonStyle(ScaleButtonStyle())
      .accessibilityAddTraits(preset == option ? .isSelected : [])
      .accessibilityIdentifier("newCopy.preset.\(option.rawValue)")
      if preset == option {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
          Text(option.subtitle(lang: appState.language))
            .shieldFont(14)
            .foregroundStyle(ShieldTheme.secondary(scheme))
          PresetAdvice(preset: option)
        }
        .padding(.leading, 56)
        .padding([.trailing, .bottom], ShieldTheme.s3)
      }
    }
  }
}

// MARK: - PresetAdvice

/// What an authority says about handing over a copy for this purpose, with its source and date.
struct PresetAdvice: View {
  let preset: RedactionPreset
  @EnvironmentObject private var appState: AppState

  var body: some View {
    let scheme = appState.preferredScheme
    let strings = LanguageManager.shared
    if preset == .hotel,
      let source = URL(
        string: "https://www.aepd.es/prensa-y-comunicacion/notas-de-prensa/aepd-informa-de-que-no-esta-permitido-solicitar-copia-dni-o-pasaporte-en-hospedajes")
    {
      VStack(alignment: .leading, spacing: ShieldTheme.s1) {
        Label(strings.editor("advice_hotel_title"), systemImage: "info.circle.fill")
          .shieldFont(15, weight: .semibold)
          .foregroundStyle(ShieldTheme.primary(scheme))
        Text(strings.editor("advice_hotel_body"))
          .shieldFont(14)
          .foregroundStyle(ShieldTheme.secondary(scheme))
        Link(strings.editor("advice_hotel_source"), destination: source)
          .shieldFont(14, weight: .semibold)
          .tint(ShieldTheme.accentColor(scheme))
          .frame(minHeight: 44)
          .accessibilityIdentifier("advice.source")
      }
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
    } else if let keys = Self.guidanceKeys(for: preset) {
      VStack(alignment: .leading, spacing: ShieldTheme.s1) {
        Label(strings.editor(keys.title), systemImage: "lightbulb.fill")
          .shieldFont(15, weight: .semibold)
          .foregroundStyle(ShieldTheme.primary(scheme))
        Text(strings.editor(keys.body))
          .shieldFont(14)
          .foregroundStyle(ShieldTheme.secondary(scheme))
      }
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
  }

  private static func guidanceKeys(for preset: RedactionPreset) -> (title: String, body: String)? {
    switch preset {
    case .rental: ("advice_rental_title", "advice_rental_body")
    case .employment: ("advice_employment_title", "advice_employment_body")
    case .banking: ("advice_banking_title", "advice_banking_body")
    case .marketplace: ("advice_marketplace_title", "advice_marketplace_body")
    case .travel: ("advice_travel_title", "advice_travel_body")
    case .hotel, .school, .insurance, .custom: nil
    }
  }
}

// MARK: - Entry points

/// The two things about copies that every document menu offers.
struct DocumentCopyActions: View {
  let onNewCopy: () -> Void
  let onDelivered: () -> Void

  var body: some View {
    Button(LanguageManager.shared.editor("new_copy_title"), systemImage: "doc.on.doc", action: onNewCopy)
      .accessibilityIdentifier("document.newCopy")
    Button(LanguageManager.shared.vault("copies_title"), systemImage: "tray.full", action: onDelivered)
      .accessibilityIdentifier("document.deliveredCopies")
  }
}

extension View {
  /// `open` receives the document once the sheet has closed, with its request waiting for the editor.
  func documentCopySheets(
    newCopy: Binding<DocumentItem?>, delivered: Binding<DocumentItem?>, open: @escaping (DocumentItem) -> Void
  ) -> some View {
    modifier(DocumentCopySheets(newCopy: newCopy, delivered: delivered, open: open))
  }
}

private struct DocumentCopySheets: ViewModifier {
  @Binding var newCopy: DocumentItem?
  @Binding var delivered: DocumentItem?
  let open: (DocumentItem) -> Void
  @EnvironmentObject private var appState: AppState
  @State private var prepared: DocumentItem?

  func body(content: Content) -> some View {
    content
      .sheet(item: $newCopy, onDismiss: {
        guard let doc = prepared else { return }
        prepared = nil
        open(doc)
      }) { doc in
        NewCopySheet(doc: doc) { request in
          appState.pendingNewCopy = request
          prepared = doc
        }
        .environmentObject(appState)
      }
      .sheet(item: $delivered) { doc in
        DeliveredCopiesView(documentID: doc.id).environmentObject(appState)
      }
  }
}
