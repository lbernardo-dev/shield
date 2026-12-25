import SwiftUI

// MARK: - PaywallView

struct PaywallView: View {
  @EnvironmentObject var appState: AppState
  @Environment(\.openURL) private var openURL
  @Environment(\.colorScheme) private var scheme
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @StateObject private var pm = PremiumManager.shared
  @Binding var isPresented: Bool
  var trigger: PaywallTrigger = .manual
  var isMandatoryAccess = false
  var onRecoverOwnData: (() -> Void)? = nil
  @State private var selectedProductID = ShieldProduct.lifetime.rawValue
  @State private var didStartCheckout = false

  private let features: [(icon: String, title: String, detail: String)] = [
    ("doc.on.doc", "paywall_feature_unlimited_docs", "paywall_feature_unlimited_desc"),
    ("eye.slash", "paywall_feature_all_styles", "paywall_feature_styles_desc"),
    ("square.stack.3d.up", "paywall_feature_batch", "paywall_feature_batch_desc"),
    ("slider.horizontal.3", "paywall_feature_adjust_title", "paywall_feature_adjust_desc"),
    ("person.text.rectangle", "paywall_feature_modes", "paywall_feature_modes_desc"),
    ("icloud", "paywall_feature_icloud", "paywall_feature_icloud_desc"),
  ]

  private var isScreenshotModeEnabled: Bool {
    #if DEBUG
      return ASOScreenshotMode.isEnabled
    #else
      return false
    #endif
  }

  /// Temporary access is not a purchase: during it people can still see the offer and buy.
  private var hasPurchased: Bool { pm.accessState == .purchased }

  var body: some View {
    if hasPurchased && !isScreenshotModeEnabled {
      Color.clear
        .onAppear {
          isPresented = false
        }
    } else {
      ZStack {
        SeasonalThemeBackdrop()

        VStack(spacing: 0) {
          HStack {
            Spacer()
            if isMandatoryAccess {
              Button {
                onRecoverOwnData?()
              } label: {
                Label(
                  LanguageManager.shared.paywall("paywall_my_documents"),
                  systemImage: "doc.text.magnifyingglass"
                )
                .shieldFont(16, weight: .semibold)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .frame(minHeight: 44)
                .contentShape(.rect)
              }
              .accessibilityIdentifier("paywall.recoverOwnData")
            } else {
              Button {
                isPresented = false
              } label: {
                Image(systemName: "xmark")
                  .font(.system(size: 15, weight: .semibold))
                  .foregroundStyle(ShieldTheme.primary(scheme))
                  .frame(width: 44, height: 44)
                  .background(ShieldTheme.rowBackground(scheme), in: .circle)
              }
              .buttonStyle(ScaleButtonStyle())
              .accessibilityLabel(LanguageManager.shared.common("common_close"))
              .accessibilityIdentifier("paywall.close")
            }
          }
          .padding(.horizontal, ShieldTheme.s4)
          .padding(.top, ShieldTheme.s3)

          ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: ShieldTheme.s5) {
              heroSection
              subscriptionStatusSection
              planSelector
              featureList
              reassurance
              faqSection
            }
            .padding(.horizontal, ShieldTheme.s4)
            .padding(.bottom, ShieldTheme.s4)
            .frame(maxWidth: ShieldTheme.readableWidth)
            .frame(maxWidth: .infinity)
          }
        }
      }
      .safeAreaInset(edge: .bottom, spacing: 0) {
        ShieldStickyFooter {
          ctaSection
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
      }
      .preferredColorScheme(appState.requestedScheme)
      .interactiveDismissDisabled(isMandatoryAccess)
      .sensoryFeedback(.selection, trigger: selectedProductID)
      .sensoryFeedback(.success, trigger: hasPurchased) { _, purchased in purchased }
      .task {
        var properties = ["trigger": trigger.rawValue]
        if let feature = trigger.featureKey {
          properties["feature"] = feature
          AppState.trackEvent(
            "feature_gate_shown",
            properties: [
              "feature": feature,
              "trigger": trigger.rawValue,
            ])
        }
        if pm.isResolvingSubscription { await pm.updateProStatus() }
        await pm.loadProducts()
        selectAvailableProductIfNeeded()
        AppState.trackEvent("paywall_viewed", properties: properties)
      }
      .onChange(of: pm.products.map(\.id)) { _, _ in
        selectAvailableProductIfNeeded()
      }
      .onChange(of: hasPurchased) { _, purchased in
        if purchased && !isScreenshotModeEnabled {
          isPresented = false
        }
      }
      .onDisappear {
        if !hasPurchased {
          AppState.trackEvent(
            "paywall_dismissed",
            properties: [
              "trigger": trigger.rawValue,
              "started_checkout": didStartCheckout ? "true" : "false",
            ])
        }
      }
    }
  }

  // MARK: - Hero

  private var heroSection: some View {
    VStack(spacing: ShieldTheme.s3) {
      MaskIDIdentityMark(size: 72, presentation: .animatedOnce, treatment: .compact)
      Text(LanguageManager.shared.paywall("paywall_title"))
        .shieldFont(30, weight: .bold)
        .foregroundStyle(ShieldTheme.primary(scheme))
        .accessibilityAddTraits(.isHeader)
      Text(
        LanguageManager.shared.paywall(
          trigger == .manual ? "paywall_hero_subtitle" : trigger.localizationKey)
      )
      .shieldFont(17)
      .foregroundStyle(ShieldTheme.secondary(scheme))
      .multilineTextAlignment(.center)
      .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity)
  }

  // MARK: - What it includes

  private var featureList: some View {
    VStack(spacing: 0) {
      ForEach(features, id: \.title) { feature in
        paywallRow(
          icon: feature.icon,
          title: LanguageManager.shared.paywall(feature.title),
          detail: LanguageManager.shared.paywall(feature.detail))
      }
    }
    .padding(.vertical, ShieldTheme.s2)
    .paywallCard(scheme)
  }

  /// What does not change whether the person buys or not.
  private var reassurance: some View {
    VStack(spacing: 0) {
      paywallRow(
        icon: "checkmark.shield",
        title: LanguageManager.shared.paywall("paywall_free_value_title"),
        detail: LanguageManager.shared.paywall("paywall_free_value_desc"))
      paywallRow(
        icon: "iphone",
        title: LanguageManager.shared.paywall("paywall_on_device_core"),
        detail: LanguageManager.shared.paywall("paywall_on_device_rasterization_irreversible_pixel_level"))
    }
    .padding(.vertical, ShieldTheme.s2)
    .paywallCard(scheme)
  }

  private func paywallRow(icon: String, title: String, detail: String) -> some View {
    HStack(spacing: ShieldTheme.s3) {
      Image(systemName: icon)
        .font(.system(size: 20, weight: .medium))
        .foregroundStyle(ShieldTheme.accentColor(scheme))
        .frame(width: 32)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 1) {
        Text(title)
          .shieldFont(16, weight: .semibold)
          .foregroundStyle(ShieldTheme.primary(scheme))
        Text(detail)
          .shieldFont(14)
          .foregroundStyle(ShieldTheme.secondary(scheme))
      }
      .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: 0)
    }
    .padding(.horizontal, ShieldTheme.s4)
    .padding(.vertical, ShieldTheme.s2)
    .accessibilityElement(children: .combine)
  }

  // MARK: - Plan selector

  private var planSelector: some View {
    Group {
      if pm.isLoadingProducts {
        ProgressView()
          .frame(maxWidth: .infinity, minHeight: 84)
          .paywallCard(scheme)
      } else if pm.products.isEmpty {
        PaywallProductsUnavailable(onRetry: { Task { await pm.loadProducts() } })
      } else {
        VStack(spacing: 12) {
          ForEach(pm.products, id: \.id) { product in
            planRowView(for: product)
          }
        }
      }
    }
  }

  @ViewBuilder
  private func planRowView(for product: PremiumProduct) -> some View {
    PlanRow(
      product: product,
      isSelected: selectedProductID == product.id,
      isOnlyOption: pm.products.count == 1,
      savingsLabel: savingsLabel(for: product),
      lang: appState.language,
      onTap: {
        withAnimation(reduceMotion ? nil : ShieldMotion.state) { selectedProductID = product.id }
        AppState.trackEvent(
          "paywall_plan_selected",
          properties: [
            "plan": product.analyticsName
          ])
      }
    )
  }

  private func savingsLabel(for product: PremiumProduct) -> String? {
    if product.isEventAnnual, let discount = product.eventDiscountPercent {
      return LanguageManager.shared.str("paywall_save_percent", table: "Paywall", args: discount)
    }
    switch ShieldProduct(rawValue: product.id) {
    case .annual:
      guard let monthly = pm.products.first(where: { $0.id == ShieldProduct.monthly.rawValue })
      else { return nil }
      return pm.annualSavings(monthly: monthly, annual: product, lang: appState.language)
    case .annualEvent: return nil
    case .lifetime:
      guard let annual = pm.products.first(where: { $0.id == ShieldProduct.annual.rawValue })
      else { return nil }
      return pm.lifetimeSavings(annual: annual, lifetime: product, lang: appState.language)
    default:
      return nil
    }
  }

  // MARK: - FAQ Section

  private var faqSection: some View {
    VStack(alignment: .leading, spacing: 0) {
      faqItem(
        q: LanguageManager.shared.paywall("paywall_are_my_documents_sent_to_any"),
        a: LanguageManager.shared.paywall("paywall_no_ocr_masking_and_verification_run")
      )
      Divider().overlay(ShieldTheme.line(scheme)).padding(.leading, ShieldTheme.s4)
      faqItem(
        q: LanguageManager.shared.paywall("paywall_does_require_recurring_payments"),
        a: LanguageManager.shared.paywall("paywall_no_apple_processes_a_one_time")
      )
    }
    .paywallCard(scheme)
  }

  private func faqItem(q: String, a: String) -> some View {
    DisclosureGroup {
      Text(a)
        .shieldFont(15)
        .foregroundStyle(ShieldTheme.secondary(scheme))
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, ShieldTheme.s1)
    } label: {
      Text(q)
        .shieldFont(16, weight: .medium)
        .foregroundStyle(ShieldTheme.primary(scheme))
        .multilineTextAlignment(.leading)
        .frame(minHeight: 32)
    }
    .tint(ShieldTheme.accentColor(scheme))
    .padding(.horizontal, ShieldTheme.s4)
    .padding(.vertical, ShieldTheme.s3)
  }

  // MARK: - CTA

  private func purchaseSelectedProduct() {
    Task {
      guard let product = selectedPremiumProduct
      else { return }
      didStartCheckout = true
      AppState.trackEvent(
        "paywall_purchase_started",
        properties: [
          "plan": product.analyticsName,
          "event_id": product.eventIdentifier ?? "none",
          "campaign_id": product.campaignIdentifier ?? "none",
          "event_price": product.eventIdentifier == nil
            ? "none" : NSDecimalNumber(decimal: product.price).stringValue,
          "standard_price": product.comparisonProduct.map {
            NSDecimalNumber(decimal: $0.price).stringValue
          } ?? "none",
          "discount": product.eventDiscountPercent.map(String.init) ?? "none",
        ])
      await pm.purchase(product)
      if hasPurchased { isPresented = false }
    }
  }

  private var selectedPremiumProduct: PremiumProduct? {
    pm.products.first { $0.id == selectedProductID }
  }

  private func selectAvailableProductIfNeeded() {
    guard selectedPremiumProduct == nil else { return }
    selectedProductID =
      pm.products.first(where: { $0.id == ShieldProduct.lifetime.rawValue })?.id
      ?? pm.products.first?.id
      ?? selectedProductID
  }

  private var ctaSection: some View {
    VStack(spacing: ShieldTheme.s1) {
      SubscriptionRenewalDisclosure(product: selectedPremiumProduct)
      ShieldButton(
        label: LanguageManager.shared.paywall("paywall_get_pro"), isLoading: pm.isPurchasing,
        action: purchaseSelectedProduct
      )
      .disabled(!canPurchase)
      .opacity(canPurchase || pm.isPurchasing ? 1 : 0.5)
      .accessibilityIdentifier("paywall.purchase")
      footerLinks
    }
    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
  }

  @ViewBuilder
  private var subscriptionStatusSection: some View {
    if let purchaseError = pm.purchaseError {
      subscriptionStatusCard(
        message: purchaseError,
        symbol: "exclamationmark.triangle.fill",
        isError: true,
        showsRetry: false
      )
    } else if let purchaseNotice = pm.purchaseNotice {
      subscriptionStatusCard(
        message: purchaseNotice, symbol: "hourglass", isError: false, showsRetry: false)
    } else if !pm.hasResolvedSubscription || pm.subscriptionCheckFailed {
      subscriptionStatusCard(
        message: LanguageManager.shared.paywall(
          pm.isResolvingSubscription
            ? "paywall_subscription_checking"
            : "paywall_subscription_check_failed"
        ),
        symbol: pm.isResolvingSubscription ? "arrow.triangle.2.circlepath" : "wifi.exclamationmark",
        isError: false,
        showsRetry: !pm.isResolvingSubscription
      )
    }
  }

  private func subscriptionStatusCard(
    message: String,
    symbol: String,
    isError: Bool,
    showsRetry: Bool
  ) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Label {
        Text(message)
          .shieldFont(15)
          .foregroundStyle(isError ? ShieldTheme.danger : ShieldTheme.secondary(scheme))
          .fixedSize(horizontal: false, vertical: true)
      } icon: {
        Image(systemName: symbol)
          .foregroundStyle(isError ? ShieldTheme.danger : ShieldTheme.accentColor(scheme))
          .accessibilityHidden(true)
      }

      if showsRetry {
        HStack {
          Spacer(minLength: 0)
          Button(action: retrySubscriptionCheck) {
            Text(LanguageManager.shared.paywall("paywall_retry"))
              .shieldFont(15, weight: .semibold)
              .foregroundStyle(ShieldTheme.accentColor(scheme))
              .frame(minWidth: 44, minHeight: 44)
              .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .accessibilityIdentifier("paywall.subscriptionRetry")
        }
      }
    }
    .padding(ShieldTheme.s3)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(ShieldTheme.rowBackground(scheme), in: RoundedRectangle(cornerRadius: 14))
    .accessibilityElement(children: .contain)
  }

  private func retrySubscriptionCheck() {
    Task {
      await pm.updateProStatus()
      await pm.loadProducts()
    }
  }

  private var canPurchase: Bool {
    pm.hasResolvedSubscription && !pm.isResolvingSubscription && !pm.isPurchasing
      && selectedPremiumProduct != nil
  }

  // MARK: - Footer

  private var footerLinks: some View {
    HStack(spacing: 0) {
      restoreLink
      footerLinkSeparator
      privacyLink
      footerLinkSeparator
      termsLink
    }
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .contain)
    .accessibilityLabel(LanguageManager.shared.paywall("paywall_legal_actions"))
  }

  private var restoreLink: some View {
    Button {
      Task {
        appState.notice = await pm.restore()
        if hasPurchased { isPresented = false }
      }
    } label: {
      Group {
        if pm.isRestoring {
          ProgressView()
            .tint(ShieldTheme.tertiary(scheme))
            .controlSize(.mini)
        } else {
          Text(LanguageManager.shared.paywall("paywall_restore"))
        }
      }
      .shieldFont(13, weight: .medium)
      .foregroundColor(ShieldTheme.secondary(scheme))
      .padding(.horizontal, 2)
      .lineLimit(2)
      .minimumScaleFactor(0.8)
      .multilineTextAlignment(.center)
      .frame(maxWidth: .infinity, minHeight: 44)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .disabled(pm.isRestoring)
    .accessibilityIdentifier("paywall.restore")
  }

  private var privacyLink: some View {
    publicPageLink(
      title: LanguageManager.shared.paywall("paywall_privacy"),
      page: .privacy,
      identifier: "paywall.privacy"
    )
  }

  private var termsLink: some View {
    publicPageLink(
      title: LanguageManager.shared.paywall("paywall_terms"),
      page: .terms,
      identifier: "paywall.terms"
    )
  }

  private var footerLinkSeparator: some View {
    Text("·")
      .shieldFont(10, weight: .bold)
      .foregroundStyle(ShieldTheme.tertiary(scheme))
      .accessibilityHidden(true)
  }

  private func publicPageLink(
    title: String,
    page: ShieldPublicPage,
    identifier: String
  ) -> some View {
    Button {
      openPublicPage(page)
    } label: {
      Text(title)
        .shieldFont(13, weight: .medium)
        .foregroundColor(ShieldTheme.secondary(scheme))
        .lineLimit(2)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .minimumScaleFactor(0.75)
        .padding(.horizontal, 2)
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityHint(LanguageManager.shared.settings("settings_opens_browser"))
    .accessibilityIdentifier(identifier)
  }

  private func openPublicPage(_ page: ShieldPublicPage) {
    openURL(page.localizedURL(for: appState.language)) { accepted in
      guard !accepted else { return }
      openURL(page.compatibilityURL)
    }
  }
}

private extension View {
  func paywallCard(_ scheme: ColorScheme) -> some View {
    background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 20))
      .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(ShieldTheme.line(scheme)) }
  }
}

// MARK: - PlanRow

struct SubscriptionRenewalDisclosure: View {
  let product: PremiumProduct?
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    if let product,
      let renewalPeriodLabel = product.renewalPeriodLabel
    {
      HStack(alignment: .top, spacing: 8) {
        Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
          .shieldFont(15, weight: .semibold)
          .foregroundStyle(ShieldTheme.accentColor(scheme))
          .accessibilityHidden(true)

        Text(
          SubscriptionRenewalDisclosureCopy.text(
            displayPrice: product.displayPrice,
            renewalPeriodLabel: renewalPeriodLabel,
            language: LanguageManager.shared.current
          )
        )
        .shieldFont(12, weight: .semibold)
        .foregroundStyle(ShieldTheme.primary(scheme))
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 9)
      .background(ShieldTheme.accentDim(scheme))
      .overlay(
        RoundedRectangle(cornerRadius: 12)
          .stroke(ShieldTheme.accentStroke(scheme), lineWidth: 1)
      )
      .clipShape(RoundedRectangle(cornerRadius: 12))
      .accessibilityElement(children: .combine)
      .accessibilityIdentifier("subscription.renewalDisclosure")
    }
  }
}

@MainActor
enum SubscriptionRenewalDisclosureCopy {
  static func text(
    displayPrice: String,
    renewalPeriodLabel: String,
    language: AppLanguage
  ) -> String {
    let format = LanguageManager.shared.t(
      "paywall_renewal_disclosure",
      table: "Paywall",
      language: language
    )
    return String(
      format: format,
      locale: Locale(identifier: language.rawValue),
      arguments: [displayPrice + renewalPeriodLabel]
    )
  }
}

struct PaywallProductsUnavailable: View {
  let onRetry: () -> Void
  var showsRetry = true
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    VStack(spacing: 14) {
      Image(systemName: "wifi.exclamationmark")
        .shieldFont(30, weight: .semibold)
        .foregroundStyle(ShieldTheme.tertiary(scheme))
      Text(LanguageManager.shared.paywall("paywall_products_unavailable"))
        .shieldFont(15, weight: .semibold)
        .foregroundStyle(ShieldTheme.primary(scheme))
        .multilineTextAlignment(.center)
      Text(LanguageManager.shared.paywall("paywall_products_unavailable_tip"))
        .shieldFont(13)
        .foregroundStyle(ShieldTheme.tertiary(scheme))
        .multilineTextAlignment(.center)
      if showsRetry {
        Button(action: onRetry) {
          HStack(spacing: 8) {
            Image(systemName: "arrow.clockwise")
            Text(LanguageManager.shared.paywall("paywall_retry"))
          }
          .shieldFont(14, weight: .semibold)
          .foregroundStyle(ShieldTheme.accentColor(scheme))
          .padding(.horizontal, 20)
          .frame(minHeight: ShieldTheme.minimumTapTarget)
          .background(ShieldTheme.accentDim(scheme), in: .rect(cornerRadius: 12))
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier("paywall.retry")
      }
    }
    .padding(.vertical, 22)
    .padding(.horizontal, 16)
    .frame(maxWidth: .infinity)
  }
}

struct PlanRow: View {
  @EnvironmentObject var appState: AppState
  @Environment(\.colorScheme) private var scheme
  @Environment(\.dynamicTypeSize) private var typeSize
  let product: PremiumProduct
  let isSelected: Bool
  /// With a single product there is nothing to choose, so the selection mark is left out.
  var isOnlyOption = false
  let savingsLabel: String?
  let lang: AppLanguage
  let onTap: () -> Void

  var body: some View {
    let plan = ShieldProduct(rawValue: product.id)
    let isAnnual = product.isEventAnnual || plan == .annual || plan == .annualEvent
    let hasBadges = savingsLabel != nil

    Button(action: onTap) {
      let layout = typeSize.isAccessibilitySize
        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 16))
      layout {
        if !isOnlyOption {
          Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
            .font(.system(size: 22))
            .foregroundStyle(isSelected ? ShieldTheme.accentColor(scheme) : ShieldTheme.tertiary(scheme))
        }

        // Content details
        VStack(alignment: .leading, spacing: 4) {
          Text(planName)
            .shieldFont(17, weight: .semibold)
            .foregroundColor(ShieldTheme.primary(scheme))

          Text(planSubtitle)
            .shieldFont(14)
            .foregroundColor(ShieldTheme.secondary(scheme))

          if hasBadges {
            HStack(spacing: 6) {
              if let s = savingsLabel {
                Text(s)
                  .shieldFont(11, weight: .bold)
                  .foregroundColor(ShieldTheme.accentColor(scheme))
                  .padding(.horizontal, 8)
                  .padding(.vertical, 4)
                  .background(ShieldTheme.accentDim(scheme))
                  .clipShape(Capsule())
              }
            }
            .padding(.top, 2)
          }
        }

        if !typeSize.isAccessibilitySize { Spacer() }

        // Pricing
        VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
          if let comparisonPrice = product.comparisonDisplayPrice {
            Text(comparisonPrice)
              .shieldFont(11, weight: .medium)
              .foregroundColor(ShieldTheme.tertiary(scheme))
              .strikethrough()
          }
          Text(product.displayPrice)
            .shieldFont(22, weight: .bold)
            .foregroundColor(ShieldTheme.primary(scheme))
          Text(periodLabel)
            .shieldFont(14)
            .foregroundColor(ShieldTheme.secondary(scheme))
        }
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 12)
      .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
      .background(isSelected ? selectedPlanBackground : ShieldTheme.cardBackground(scheme))
      .overlay(
        RoundedRectangle(cornerRadius: 20)
          .stroke(
            isSelected ? ShieldTheme.accent(scheme) : ShieldTheme.line(scheme),
            lineWidth: isSelected ? 2 : 1)
      )
      .clipShape(RoundedRectangle(cornerRadius: 20))
    }
    .buttonStyle(ScaleButtonStyle())
    .accessibilityIdentifier("paywall.plan.\(product.packageIdentifier)")
    .accessibilityValue(isSelected ? LanguageManager.shared.common("common_selected") : "")
    .accessibilityAddTraits(isSelected ? .isSelected : [])
    .overlay(alignment: .topTrailing) {
      if isAnnual {
        Text(LanguageManager.shared.paywall("paywall_best_value").uppercased())
          .shieldFont(10, weight: .bold)
          .foregroundColor(ShieldTheme.accentText)
          .padding(.horizontal, 8)
          .padding(.vertical, 4)
          .background(ShieldTheme.accent(scheme))
          .clipShape(Capsule())
          .offset(y: -8)
          .padding(.trailing, 16)
      }
    }
  }

  private var planName: String {
    if product.isEventAnnual {
      return LanguageManager.shared.paywall("paywall_plan_annual_event")
    }
    switch ShieldProduct(rawValue: product.id) {
    case .monthly: return LanguageManager.shared.paywall("paywall_plan_monthly")
    case .annual: return LanguageManager.shared.paywall("paywall_plan_annual")
    case .annualEvent: return LanguageManager.shared.paywall("paywall_plan_annual_event")
    case .lifetime: return LanguageManager.shared.paywall("paywall_plan_lifetime")
    case nil: return product.displayName
    }
  }

  private var planSubtitle: String {
    if product.isEventAnnual {
      return LanguageManager.shared.paywall("paywall_billed_annually")
    }
    switch ShieldProduct(rawValue: product.id) {
    case .monthly: return LanguageManager.shared.paywall("paywall_billed_monthly")
    case .annual: return LanguageManager.shared.paywall("paywall_billed_annually")
    case .annualEvent: return LanguageManager.shared.paywall("paywall_billed_annually")
    case .lifetime: return LanguageManager.shared.paywall("paywall_billed_once")
    case nil: return ""
    }
  }

  private var selectedPlanBackground: Color {
    ShieldTheme.accent(scheme).opacity(scheme == .dark ? 0.24 : 0.14)
  }

  private var periodLabel: String {
    if product.isEventAnnual {
      return LanguageManager.shared.paywall("paywall_per_year")
    }
    switch ShieldProduct(rawValue: product.id) {
    case .monthly: return LanguageManager.shared.paywall("paywall_per_month")
    case .annual: return LanguageManager.shared.paywall("paywall_per_year")
    case .annualEvent: return LanguageManager.shared.paywall("paywall_per_year")
    case .lifetime: return LanguageManager.shared.paywall("paywall_once_short")
    case nil: return ""
    }
  }
}
