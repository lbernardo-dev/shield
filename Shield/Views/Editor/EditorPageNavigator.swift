import SwiftUI

// MARK: - EditorPageThumbnail

struct EditorPageThumbnail: View {
    @ObservedObject var vm: EditorViewModel
    let index: Int
    @Environment(\.colorScheme) private var scheme
    @State private var image: UIImage?

    private var count: Int {
        index == vm.currentPage ? vm.redactions.count : vm.doc.redactions(for: index).count
    }
    private var needsReview: Bool {
        vm.batchReviewPendingPageIndices.contains(index) || !vm.doc.viewedPageIndices.contains(index)
    }

    var body: some View {
        let isCurrent = index == vm.currentPage
        Button { vm.goToPage(index) } label: {
            VStack(spacing: 4) {
                ZStack {
                    ShieldTheme.rowBackground(scheme)
                    if let image {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Image(systemName: "doc.text").foregroundStyle(ShieldTheme.tertiary(scheme))
                    }
                }
                .frame(width: 54, height: 70)
                .clipShape(.rect(cornerRadius: ShieldTheme.rXS))
                .overlay {
                    RoundedRectangle(cornerRadius: ShieldTheme.rXS)
                        .strokeBorder(
                            isCurrent ? ShieldTheme.accentColor(scheme) : ShieldTheme.outline(scheme),
                            lineWidth: isCurrent ? 3 : 1.5)
                }
                .overlay(alignment: .topTrailing) {
                    if needsReview {
                        Circle().fill(ShieldTheme.warningFill).frame(width: 10, height: 10).padding(5)
                    }
                }
                HStack(spacing: 4) {
                    Text("\(index + 1)")
                    if count > 0 { Label("\(count)", systemImage: "shield.fill").labelStyle(.titleAndIcon) }
                }
                .font(.system(size: 11, weight: isCurrent ? .bold : .medium))
                .foregroundStyle(isCurrent ? ShieldTheme.accentColor(scheme) : ShieldTheme.secondary(scheme))
            }
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LanguageManager.shared.editor("editor_page_indicator", index + 1, vm.pageCount))
        .accessibilityValue(
            LanguageManager.shared.editor("editor_page_masks", count)
                + (needsReview ? ", " + LanguageManager.shared.editor("editor_page_unseen") : ""))
        .accessibilityAddTraits(isCurrent ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("editor.page.\(index + 1)")
        .task(id: vm.doc.imageFileName(for: index)) {
            guard let name = vm.doc.imageFileName(for: index) else { return }
            image = await AppState.loadImage(fileName: name, isVaulted: vm.doc.isVaulted)?
                .byPreparingThumbnail(ofSize: CGSize(width: 232, height: 304))
        }
    }
}
