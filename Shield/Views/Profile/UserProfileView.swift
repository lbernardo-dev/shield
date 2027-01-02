import SwiftUI
import PhotosUI

// MARK: - UserProfileView

struct UserProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var profileManager = UserProfileManager.shared

    @State private var firstName: String = ""
    @State private var lastName: String = ""

    @State private var showCameraPicker = false
    @State private var showPhotoLibrary = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var cameraImage: UIImage? = nil
    @State private var photoFailed = false

    private var strings: LanguageManager { .shared }

    var body: some View {
        NavigationStack {
            ZStack {
                SeasonalThemeBackdrop()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: ShieldTheme.s5) {
                        avatar
                        personalInfoSection
                        quickPreferencesSection
                        Label(
                            strings.settings("settings_profile_local_note"),
                            systemImage: "lock.fill"
                        )
                        .shieldFont(13)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, ShieldTheme.s1)
                    }
                    .frame(maxWidth: ShieldTheme.readableWidth)
                    .padding(.horizontal, ShieldTheme.s4)
                    .padding(.vertical, ShieldTheme.s4)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(strings.settings("settings_profile_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if #available(iOS 26.0, *) {
                    ToolbarItem(placement: .cancellationAction) {
                        DockIconAction(strings.common("common_close"), icon: "xmark") { dismiss() }
                            .accessibilityIdentifier("profile.close")
                    }
                    .sharedBackgroundVisibility(.hidden)
                } else {
                    ToolbarItem(placement: .cancellationAction) {
                        DockIconAction(strings.common("common_close"), icon: "xmark") { dismiss() }
                            .accessibilityIdentifier("profile.close")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(strings.common("common_save"), action: saveProfile)
                        .fontWeight(.semibold)
                        .tint(ShieldTheme.accentColor(scheme))
                        .accessibilityIdentifier("profile.save")
                }
            }
            .photosPicker(isPresented: $showPhotoLibrary, selection: $selectedPhotoItem, matching: .images)
            .alert(strings.settings("settings_profile_photo_failed"), isPresented: $photoFailed) {}
            .fullScreenCover(isPresented: $showCameraPicker) {
                CameraPickerView(image: $cameraImage)
                    .ignoresSafeArea()
            }
            .onChange(of: cameraImage) { _, newImage in
                if let newImage {
                    profileManager.setAvatarImage(newImage)
                }
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        profileManager.setAvatarImage(uiImage)
                    } else {
                        photoFailed = true
                    }
                    selectedPhotoItem = nil
                }
            }
            .onAppear {
                firstName = profileManager.profile.firstName
                lastName = profileManager.profile.lastName
            }
        }
        .environment(\.settingsSheetClose) { dismiss() }
    }

    // MARK: - Photo

    private var avatar: some View {
        VStack(spacing: ShieldTheme.s3) {
            ZStack(alignment: .bottomTrailing) {
                Group {
                    if let image = profileManager.avatarImage {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else if !profileManager.profile.initials.isEmpty && profileManager.profile.hasData {
                        Text(profileManager.profile.initials)
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .foregroundStyle(ShieldTheme.primary(scheme))
                    } else {
                        Image(systemName: "person.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(ShieldTheme.primary(scheme).opacity(0.65))
                    }
                }
                .frame(width: 104, height: 104)
                .background(ShieldTheme.cardBackground(scheme))
                .clipShape(.circle)
                .overlay {
                    Circle()
                        .strokeBorder(ShieldTheme.outline(scheme), lineWidth: ShieldTheme.edge)
                }

                Image(systemName: "camera.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(ShieldTheme.onHighlight)
                    .frame(width: 30, height: 30)
                    .background(ShieldTheme.highlight, in: .circle)
                    .overlay {
                        Circle()
                            .strokeBorder(ShieldTheme.outline(scheme), lineWidth: ShieldTheme.edge)
                    }
                    .offset(x: 2, y: 2)
            }
            .accessibilityHidden(true)

            Menu {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button(strings.settings("settings_profile_take_photo"), systemImage: "camera") {
                        showCameraPicker = true
                    }
                }
                Button(strings.settings("settings_profile_choose_library"), systemImage: "photo.on.rectangle") {
                    showPhotoLibrary = true
                }
                if profileManager.avatarImage != nil {
                    Button(strings.settings("settings_profile_remove_photo"), systemImage: "trash", role: .destructive) {
                        profileManager.removeAvatarImage()
                    }
                }
            } label: {
                Text(strings.settings("settings_profile_change_photo"))
                    .shieldFont(16, weight: .semibold)
                    .foregroundStyle(ShieldTheme.accentColor(scheme))
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .accessibilityIdentifier("profile.photo")
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Personal Information Form

    private var personalInfoSection: some View {
        SettingsCardSection(
            title: strings.settings("settings_profile_personal_info"),
            icon: "person.text.rectangle"
        ) {
            VStack(spacing: 0) {
                profileTextField(
                    label: strings.settings("settings_profile_first_name"),
                    text: $firstName,
                    placeholder: strings.settings("settings_profile_first_name_placeholder"),
                    icon: "person"
                )

                SettingsRowDivider()

                profileTextField(
                    label: strings.settings("settings_profile_last_name"),
                    text: $lastName,
                    placeholder: strings.settings("settings_profile_last_name_placeholder"),
                    icon: "person.2"
                )
            }
        }
    }

    // MARK: - Quick Preferences

    private var quickPreferencesSection: some View {
        SettingsCardSection(
            title: strings.settings("settings_section_personalization"),
            icon: "slider.horizontal.3"
        ) {
            SettingsControlRow(
                icon: "circle.lefthalf.filled",
                title: strings.settings("settings_appearance_mode")
            ) {
                Picker("", selection: Binding(
                    get: {
                        appState.followsSystemAppearance ? 0 : (appState.preferredScheme == .dark ? 2 : 1)
                    },
                    set: { choice in
                        switch choice {
                        case 0: appState.setRegularAppearanceScheme(nil)
                        case 1: appState.setRegularAppearanceScheme(.light)
                        default: appState.setRegularAppearanceScheme(.dark)
                        }
                    }
                )) {
                    Text(strings.settings("settings_appearance_system")).tag(0)
                    Text(strings.settings("settings_appearance_light")).tag(1)
                    Text(strings.settings("settings_appearance_dark")).tag(2)
                }
                .pickerStyle(.menu)
                .tint(ShieldTheme.accentColor(scheme))
            }

            SettingsRowDivider()

            SettingsControlRow(
                icon: "character.book.closed",
                title: strings.settings("settings_language")
            ) {
                Picker("", selection: Binding(
                    get: { strings.currentLanguage },
                    set: { newLang in appState.language = newLang }
                )) {
                    ForEach(AppLanguage.allCases, id: \.self) { lang in
                        Text(lang == .es ? "Español" : "English").tag(lang)
                    }
                }
                .pickerStyle(.menu)
                .tint(ShieldTheme.accentColor(scheme))
            }

            SettingsRowDivider()

            NavigationLink {
                SeasonalThemeGalleryView()
                    .environmentObject(appState)
            } label: {
                SettingsControlRow(
                    icon: "wand.and.stars",
                    title: strings.settings("settings_themes_title"),
                    subtitle: ShieldTheme.activeThemeID.title(language: strings.currentLanguage)
                ) {
                    Image(systemName: "chevron.forward")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ShieldTheme.tertiary(scheme))
                }
                .contentShape(.rect)
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityIdentifier("profile.themes")
        }
    }

    private func profileTextField(
        label: String,
        text: Binding<String>,
        placeholder: String,
        icon: String,
        keyboard: UIKeyboardType = .default,
        autocapitalization: TextInputAutocapitalization = .words
    ) -> some View {
        HStack(spacing: ShieldTheme.s3) {
            SettingsIconBadge(icon: icon)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .shieldFont(13)
                    .foregroundStyle(ShieldTheme.secondary(scheme))

                TextField(placeholder, text: text)
                    .font(.body)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                    .keyboardType(keyboard)
                    .textInputAutocapitalization(autocapitalization)
            }
        }
        .padding(.horizontal, ShieldTheme.s4)
        .padding(.vertical, 10)
    }

    private func saveProfile() {
        profileManager.update(
            firstName: firstName,
            lastName: lastName,
            email: "",
            phone: ""
        )
        if ShieldHaptics.isEnabled {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        dismiss()
    }
}
