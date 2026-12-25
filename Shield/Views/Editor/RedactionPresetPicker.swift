import SwiftUI

// MARK: - RedactionPresetPickerSheet

struct RedactionPresetPickerSheet: View {
    let lang: AppLanguage
    let onSelect: (RedactionPreset) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var showingCustomProfileManager = false
    @State private var customProfiles = ProtectionProfileStore.loadProfiles()
    @State private var activeCustomProfile = ProtectionProfileStore.load()

    private var activeCustomProfileTitle: String {
        activeCustomProfile == .privacyFirst
            ? (LanguageManager.shared.editor("preset_custom"))
            : activeCustomProfile.name
    }

    var body: some View {
        VStack(spacing: 0) {
            // Drag handle
            Capsule()
                .frame(width: 36, height: 4)
                .foregroundColor(ShieldTheme.textTertiary.opacity(0.5))
                .padding(.top, 10)

            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                        Text(LanguageManager.shared.editor("preset_what_does_the_recipient_actually_need"))
                        .shieldFont(18, weight: .bold)
                        .foregroundColor(ShieldTheme.textPrimary)

                    Text(LanguageManager.shared.editor("editor_mode_preset_explanation"))
                        .shieldFont(13, weight: .regular)
                        .foregroundColor(ShieldTheme.textSecondary)
                        .accessibilityIdentifier("editor.preset.explanation")
                }

                Spacer()

                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .shieldFont(13, weight: .semibold)
                        .foregroundColor(ShieldTheme.textTertiary)
                        .frame(width: 28, height: 28)
                        .background(ShieldTheme.surface3)
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 16)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    ForEach(RedactionPreset.allCases) { preset in
                        Button {
                            if preset == .custom {
                                showingCustomProfileManager = true
                            } else {
                                onSelect(preset)
                                dismiss()
                            }
                        } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(hex: preset.iconColorHex).opacity(0.15))
                                        .frame(width: 44, height: 44)

                                    Image(systemName: preset.icon)
                                        .shieldFont(18, weight: .semibold)
                                        .foregroundColor(Color(hex: preset.iconColorHex))
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(preset == .custom ? activeCustomProfileTitle : preset.title(lang: lang))
                                        .shieldFont(15, weight: .semibold)
                                        .foregroundColor(ShieldTheme.textPrimary)

                                    Text(preset == .custom
                                         ? (LanguageManager.shared.editor("preset_data_types_profiles", "\(activeCustomProfile.maskedEntities.count)", "\(customProfiles.count)"))
                                         : preset.subtitle(lang: lang))
                                        .shieldFont(12, weight: .regular)
                                        .foregroundColor(ShieldTheme.textSecondary)
                                        .lineLimit(2)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .shieldFont(12, weight: .semibold)
                                    .foregroundColor(ShieldTheme.textTertiary)
                            }
                            .padding(14)
                            .background(ShieldTheme.surface2)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(ShieldTheme.surfaceLine, lineWidth: 0.8)
                            )
                        }
                        .buttonStyle(ScaleButtonStyle())
                        .accessibilityIdentifier("editor.preset.\(preset.rawValue)")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .background(ShieldTheme.surface1.ignoresSafeArea())
        .presentationDetents(horizontalSizeClass == .regular ? [.large] : [.medium, .large])
        .sheet(isPresented: $showingCustomProfileManager) {
            CustomProtectionProfileManager(
                lang: lang,
                profiles: customProfiles,
                activeProfileName: activeCustomProfile.name
            ) { selectedProfile in
                onSelect(.custom)
                dismiss()
            } onRefresh: {
                activeCustomProfile = ProtectionProfileStore.load()
                customProfiles = ProtectionProfileStore.loadProfiles()
            }
        }
    }
}

private struct CustomProtectionProfileManager: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var profiles: [CustomProtectionProfile]
    @State private var activeProfileName: String
    @State private var editingProfile = CustomProtectionProfile.privacyFirst
    @State private var editingOriginalName: String?
    @State private var showingEditor = false
    @State private var profileNameToDelete: String?
    @State private var showingStoreError = false

    let lang: AppLanguage
    let onSelect: (CustomProtectionProfile) -> Void
    let onRefresh: () -> Void

    init(
        lang: AppLanguage,
        profiles: [CustomProtectionProfile],
        activeProfileName: String,
        onSelect: @escaping (CustomProtectionProfile) -> Void,
        onRefresh: @escaping () -> Void
    ) {
        self.lang = lang
        _profiles = State(initialValue: profiles)
        _activeProfileName = State(initialValue: activeProfileName)
        self.onSelect = onSelect
        self.onRefresh = onRefresh
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(profiles, id: \.name) { profile in
                        HStack(spacing: 10) {
                            Button {
                                do {
                                    try ProtectionProfileStore.setActive(profile)
                                    activeProfileName = profile.name
                                    onSelect(profile)
                                    dismiss()
                                } catch {
                                    showingStoreError = true
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(displayName(for: profile))
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(LanguageManager.shared.editor("preset_data_types", "\(profile.maskedEntities.count)"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                                if profile.name == activeProfileName {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(ShieldTheme.success)
                                        .accessibilityHidden(true)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityValue(profile.name == activeProfileName
                                                ? (LanguageManager.shared.editor("preset_selected"))
                                                : (LanguageManager.shared.editor("preset_not_selected")))
                            .accessibilityIdentifier("editor.customProfile.use.\(profile.name)")

                            Menu {
                                Button(LanguageManager.shared.editor("preset_edit"), systemImage: "pencil") {
                                    edit(profile)
                                }
                                Button(LanguageManager.shared.editor("preset_duplicate"), systemImage: "plus.square.on.square") {
                                    do {
                                        _ = try ProtectionProfileStore.duplicate(profile, lang: lang)
                                        profiles = ProtectionProfileStore.loadProfiles()
                                    } catch {
                                        showingStoreError = true
                                    }
                                }
                                Button(LanguageManager.shared.editor("preset_delete"), systemImage: "trash", role: .destructive) {
                                    profileNameToDelete = profile.name
                                }
                            } label: {
                                Image(systemName: "ellipsis")
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .accessibilityLabel(LanguageManager.shared.editor("preset_profile_actions"))
                        }
                    }
                } footer: {
                    Text(LanguageManager.shared.editor("preset_profiles_stay_on_this_device_choose"))
                }
            }
            .navigationTitle(LanguageManager.shared.editor("editor_protection_profiles_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LanguageManager.shared.editor("preset_close")) { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(action: createProfile) {
                        Label(LanguageManager.shared.editor("preset_new_profile"), systemImage: "plus")
                    }
                    .accessibilityIdentifier("editor.customProfile.create")
                }
            }
            .confirmationDialog(
                LanguageManager.shared.editor("preset_delete_this_profile"),
                isPresented: Binding(
                    get: { profileNameToDelete != nil },
                    set: { if !$0 { profileNameToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button(LanguageManager.shared.editor("preset_delete_profile"), role: .destructive) {
                    if let profileNameToDelete {
                        do {
                            try ProtectionProfileStore.delete(name: profileNameToDelete)
                            profiles = ProtectionProfileStore.loadProfiles()
                            activeProfileName = ProtectionProfileStore.load().name
                        } catch {
                            showingStoreError = true
                        }
                    }
                    profileNameToDelete = nil
                }
                Button(LanguageManager.shared.editor("preset_cancel"), role: .cancel) {
                    profileNameToDelete = nil
                }
            }
            .sheet(isPresented: $showingEditor) {
                CustomProtectionProfileEditor(profile: editingProfile, lang: lang) { updatedProfile in
                    do {
                        _ = try ProtectionProfileStore.save(updatedProfile, replacingName: editingOriginalName)
                        profiles = ProtectionProfileStore.loadProfiles()
                        activeProfileName = ProtectionProfileStore.load().name
                        editingOriginalName = nil
                        return true
                    } catch {
                        return false
                    }
                }
            }
            .alert(
                LanguageManager.shared.editor("preset_could_not_save"),
                isPresented: $showingStoreError
            ) {
                Button(LanguageManager.shared.editor("preset_ok"), role: .cancel) {}
            } message: {
                Text(LanguageManager.shared.editor("preset_the_profile_stays_encrypted_on_this"))
            }
        }
        .presentationDetents(horizontalSizeClass == .regular ? [.large] : [.medium, .large])
        .onDisappear(perform: onRefresh)
    }

    private func createProfile() {
        let name = LanguageManager.shared.editor("preset_custom_profile")
        editingProfile = CustomProtectionProfile.newProfile(name: name)
        editingOriginalName = nil
        showingEditor = true
    }

    private func edit(_ profile: CustomProtectionProfile) {
        editingProfile = profile
        editingOriginalName = profile.name
        showingEditor = true
    }

    private func displayName(for profile: CustomProtectionProfile) -> String {
        profile == .privacyFirst
            ? (LanguageManager.shared.editor("preset_custom"))
            : profile.name
    }
}

private struct CustomProtectionProfileEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var profile: CustomProtectionProfile
    @State private var showingSaveError = false

    let lang: AppLanguage
    let onSave: (CustomProtectionProfile) -> Bool

    init(profile: CustomProtectionProfile, lang: AppLanguage, onSave: @escaping (CustomProtectionProfile) -> Bool) {
        _profile = State(initialValue: profile)
        self.lang = lang
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(LanguageManager.shared.editor("preset_profile_name"), text: $profile.name)
                        .accessibilityIdentifier("editor.customProfile.name")
                } header: {
                    Text(LanguageManager.shared.editor("preset_profile"))
                }

                Section {
                    ForEach(OCRSensitiveEntityKind.allCases, id: \.self) { kind in
                        Toggle(kind.title(lang: lang), isOn: binding(for: kind))
                            .accessibilityIdentifier("editor.customProfile.entity.\(kind.rawValue)")
                    }
                } header: {
                    Text(LanguageManager.shared.editor("preset_data_to_hide"))
                } footer: {
                    Text(LanguageManager.shared.editor("preset_this_profile_creates_on_device_suggestions"))
                }

                Section {
                    Picker(LanguageManager.shared.editor("preset_mask_style"), selection: maskStyleBinding) {
                        ForEach(MaskStyle.allCases.filter { !$0.isPremium }, id: \.self) { style in
                            Text(style.label(lang: lang)).tag(style)
                        }
                    }
                    .accessibilityIdentifier("editor.customProfile.maskStyle")
                } header: {
                    Text(LanguageManager.shared.editor("preset_appearance"))
                } footer: {
                    Text(LanguageManager.shared.editor("preset_style_is_a_visual_preference_export"))
                }

                Section {
                    Toggle(LanguageManager.shared.editor("preset_add_watermark"), isOn: watermarkBinding)
                        .accessibilityIdentifier("editor.customProfile.watermarkEnabled")
                    if profile.shouldApplyWatermark {
                        TextField(
                            LanguageManager.shared.editor("preset_watermark_text"),
                            text: watermarkTextBinding,
                            axis: .vertical
                        )
                        .lineLimit(1...2)
                        .accessibilityIdentifier("editor.customProfile.watermarkText")
                    }
                } header: {
                    Text(LanguageManager.shared.editor("preset_watermark"))
                } footer: {
                    Text(LanguageManager.shared.editor("preset_the_watermark_may_contain_information_visible"))
                }

                Section {
                    Picker(LanguageManager.shared.editor("preset_preferred_format"), selection: outputFormatBinding) {
                        Text(LanguageManager.shared.editor("preset_protected_pdf"))
                            .tag(ProtectionProfileOutputFormat.pdf)
                        Text(LanguageManager.shared.editor("preset_protected_image_current_page"))
                            .tag(ProtectionProfileOutputFormat.image)
                    }
                    .accessibilityIdentifier("editor.customProfile.outputFormat")
                    Text(LanguageManager.shared.editor("preset_every_format_is_rasterized_and_verified"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                } header: {
                    Text(LanguageManager.shared.editor("preset_safe_output"))
                }
            }
            .accessibilityIdentifier("editor.customProfile.form")
            .scrollContentBackground(.hidden)
            .background(ShieldTheme.surface1)
            .navigationTitle(LanguageManager.shared.editor("preset_custom_profile"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LanguageManager.shared.editor("preset_cancel")) { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    let cleanedName = String(profile.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
                    profile.name = cleanedName.isEmpty
                        ? (LanguageManager.shared.editor("preset_custom"))
                        : cleanedName
                    if onSave(profile) {
                        dismiss()
                    } else {
                        showingSaveError = true
                    }
                } label: {
                    Text(LanguageManager.shared.editor("preset_save_profile"))
                        .shieldFont(14, weight: .bold)
                        .foregroundColor(ShieldTheme.accentText)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 48)
                        .background(ShieldTheme.accent(scheme), in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(profile.maskedEntities.isEmpty)
                .opacity(profile.maskedEntities.isEmpty ? 0.55 : 1)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(ShieldTheme.surface1)
            }
            .alert(
                LanguageManager.shared.editor("preset_could_not_save_profile"),
                isPresented: $showingSaveError
            ) {
                Button(LanguageManager.shared.editor("preset_ok"), role: .cancel) {}
            } message: {
                Text(LanguageManager.shared.editor("preset_encrypted_storage_is_unavailable_right_now"))
            }
        }
        .presentationDetents(horizontalSizeClass == .regular ? [.large] : [.medium, .large])
    }

    private func binding(for kind: OCRSensitiveEntityKind) -> Binding<Bool> {
        Binding(
            get: { profile.maskedEntities.contains(kind) },
            set: { profile.setMasked($0, kind: kind) }
        )
    }

    private var maskStyleBinding: Binding<MaskStyle> {
        Binding(
            get: { profile.maskStyle },
            set: { profile.maskStyleRawValue = $0.rawValue }
        )
    }

    private var watermarkBinding: Binding<Bool> {
        Binding(
            get: { profile.shouldApplyWatermark },
            set: { profile.appliesWatermark = $0 }
        )
    }

    private var watermarkTextBinding: Binding<String> {
        Binding(
            get: { profile.watermarkText ?? "" },
            set: { profile.watermarkText = String($0.prefix(80)) }
        )
    }

    private var outputFormatBinding: Binding<ProtectionProfileOutputFormat> {
        Binding(
            get: { profile.preferredOutputFormat },
            set: { profile.preferredOutputFormatRawValue = $0.rawValue }
        )
    }
}
