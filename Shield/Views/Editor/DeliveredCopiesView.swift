import SwiftUI

// MARK: - DeliveredCopiesView

/// Who has a copy, since when and what it still showed.
struct DeliveredCopiesView: View {
  /// Only the copies of this document, or every copy when nil.
  var documentID: String?

  @EnvironmentObject private var appState: AppState
  @ObservedObject private var store = DeliveredCopyStore.shared
  @Environment(\.dismiss) private var dismiss
  @Environment(\.scenePhase) private var scenePhase
  @State private var query = ""
  @State private var showsVault: Bool
  @State private var confirmsDeleteAll = false

  /// `documentID` of a Vault document is only passed after the Vault was opened for it.
  init(documentID: String? = nil) {
    self.documentID = documentID
    _showsVault = State(initialValue: documentID != nil)
  }

  private var strings: LanguageManager { .shared }

  private var all: [DeliveredCopy] { documentID.map(store.copies(of:)) ?? store.copies }

  private func isPrivate(_ copy: DeliveredCopy) -> Bool {
    copy.fromVault || appState.documents.contains { $0.id == copy.documentID && $0.isVaulted }
  }

  var body: some View {
    let scheme = appState.preferredScheme
    let hidden = showsVault ? [] : all.filter(isPrivate)
    let found = all.filter { copy in copy.matches(query) && (showsVault || !isPrivate(copy)) }
    NavigationStack {
      ScrollView {
        LazyVStack(spacing: ShieldTheme.s3) {
          if store.isUnreadable {
            ShieldStateView(
              kind: .error, mood: .attention,
              title: strings.vault("copies_unreadable_title"), message: strings.vault("copies_unreadable_body"),
              actionLabel: strings.common("common_retry"), action: store.load)
          } else if all.isEmpty {
            ShieldStateView(
              kind: .empty, mood: .resting,
              title: strings.vault("copies_empty_title"), message: strings.vault("copies_empty_body"))
          } else {
            Label(strings.vault("copies_note"), systemImage: "lock.fill")
              .shieldFont(13)
              .foregroundStyle(ShieldTheme.secondary(scheme))
              .frame(maxWidth: .infinity, alignment: .leading)
            if found.isEmpty, !query.isEmpty {
              ShieldStateView(
                kind: .empty, mood: .listening,
                title: strings.home("home_no_results"), message: strings.vault("copies_no_results"))
            }
            ForEach(found) { copy in
              DeliveredCopyRow(copy: copy, showsTitle: documentID == nil) { store.delete([copy.id]) }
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
      .navigationTitle(strings.vault("copies_title"))
      .navigationBarTitleDisplayMode(.inline)
      .searchable(text: $query, prompt: strings.vault("copies_search"))
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(strings.common("common_close"), systemImage: "xmark") { dismiss() }
            .tint(ShieldTheme.primary(scheme))
            .accessibilityIdentifier("copies.close")
        }
        if documentID == nil, !store.copies.isEmpty || store.isUnreadable {
          ToolbarItem(placement: .topBarTrailing) {
            Button(strings.vault("copies_delete_all"), systemImage: "trash", role: .destructive) {
              confirmsDeleteAll = true
            }
            .tint(ShieldTheme.danger)
            .accessibilityIdentifier("copies.deleteAll")
          }
        }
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
    .onChange(of: scenePhase) { _, phase in
      guard phase == .background, showsVault else { return }
      if documentID == nil { showsVault = false } else if all.contains(where: isPrivate) { dismiss() }
    }
  }
}

private struct DeliveredCopyRow: View {
  let copy: DeliveredCopy
  let showsTitle: Bool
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
    .padding(.leading, ShieldTheme.s4)
    .padding(.vertical, ShieldTheme.s3)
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
              doc: doc, size: CGSize(width: 72, height: 52), maxPixelSize: 260, isVaultUnlocked: true)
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
        ShieldButton(label: strings.editor("new_copy_start"), icon: "doc.on.doc") {
          guard let preset else { return }
          onStart(NewCopyRequest(
            documentID: doc.id, recipient: recipient.trimmingCharacters(in: .whitespacesAndNewlines), preset: preset))
          dismiss()
        }
        .disabled(preset == nil)
        .opacity(preset == nil ? 0.5 : 1)
        .accessibilityIdentifier("newCopy.start")
        .frame(maxWidth: 560)
        .padding(ShieldTheme.s4)
        .frame(maxWidth: .infinity)
        .bottomBarFade(scheme)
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
    if preset == .hotel,
      let source = URL(
        string: "https://www.aepd.es/prensa-y-comunicacion/notas-de-prensa/aepd-informa-de-que-no-esta-permitido-solicitar-copia-dni-o-pasaporte-en-hospedajes")
    {
      let scheme = appState.preferredScheme
      VStack(alignment: .leading, spacing: ShieldTheme.s1) {
        Label(LanguageManager.shared.editor("advice_hotel_title"), systemImage: "info.circle.fill")
          .shieldFont(15, weight: .semibold)
          .foregroundStyle(ShieldTheme.primary(scheme))
        Text(LanguageManager.shared.editor("advice_hotel_body"))
          .shieldFont(14)
          .foregroundStyle(ShieldTheme.secondary(scheme))
        Link(LanguageManager.shared.editor("advice_hotel_source"), destination: source)
          .shieldFont(14, weight: .semibold)
          .tint(ShieldTheme.accentColor(scheme))
          .frame(minHeight: 44)
          .accessibilityIdentifier("advice.source")
      }
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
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
