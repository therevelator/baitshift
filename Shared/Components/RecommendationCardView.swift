import SwiftUI

// MARK: - Recommendation Card View

struct RecommendationCardView: View {
    let recommendation: LocalizedRecommendation
    var isExpanded: Bool = false
    var onExpand: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerSection
            Divider().background(AppTheme.Colors.border)
            actionSection
            if isExpanded {
                Divider().background(AppTheme.Colors.border)
                reasonSection
                if recommendation.historyBoost {
                    Divider().background(AppTheme.Colors.border)
                    historyBoostSection
                }
            }
        }
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.CornerRadius.md)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.md)
                .stroke(recommendation.priority.color.opacity(0.3), lineWidth: 1)
        )
        .onTapGesture { onExpand?() }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sm)
                    .fill(recommendation.priority.color.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: recommendation.category.iconName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(recommendation.priority.color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(recommendation.title)
                    .font(AppTheme.Typography.headline)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                    .lineLimit(2)

                HStack(spacing: 4) {
                    Text(LocalizedStringKey(recommendation.category.localizedKey))
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Text("•")
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Text(LocalizedStringKey(recommendation.priority.localizedKey))
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(recommendation.priority.color)
                }
            }

            Spacer()

            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(AppTheme.Colors.textSecondary)
        }
        .padding(AppTheme.Spacing.md)
    }

    // MARK: - Action

    private var actionSection: some View {
        HStack(alignment: .top, spacing: AppTheme.Spacing.sm) {
            Image(systemName: "arrow.right.circle.fill")
                .foregroundColor(AppTheme.Colors.accent)
                .font(.system(size: 14))
                .padding(.top, 2)
            Text(recommendation.action)
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(AppTheme.Spacing.md)
    }

    // MARK: - Reason

    private var reasonSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Label("De ce?", systemImage: "info.circle.fill")
                .font(AppTheme.Typography.caption)
                .foregroundColor(AppTheme.Colors.textSecondary)
            Text(recommendation.reason)
                .font(AppTheme.Typography.callout)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if !recommendation.triggerFactors.isEmpty {
                triggerFactorsView
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.surfaceElevated.opacity(0.5))
    }

    // MARK: - Trigger Factors

    private var triggerFactorsView: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Text("Factori declanșatori:")
                .font(AppTheme.Typography.caption2)
                .foregroundColor(AppTheme.Colors.textDisabled)
                .padding(.top, AppTheme.Spacing.xs)
            FlowLayout(spacing: 4) {
                ForEach(recommendation.triggerFactors, id: \.type.rawValue) { factor in
                    TriggerChip(factor: factor)
                }
            }
        }
    }

    // MARK: - History Boost

    private var historyBoostSection: some View {
        HStack(spacing: AppTheme.Spacing.xs) {
            Image(systemName: "star.fill")
                .font(.system(size: 12))
                .foregroundColor(AppTheme.Colors.alertLight)
            if let lure = recommendation.topLureHint {
                Text("Din istoria ta: \(lure) a funcționat în condiții similare")
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.alertLight)
            } else {
                Text("Confirmat de succesele tale anterioare")
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.alertLight)
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.alertLight.opacity(0.08))
    }
}

// MARK: - Trigger Chip

struct TriggerChip: View {
    let factor: TriggerFactor

    var body: some View {
        Text(factor.type.rawValue.replacingOccurrences(of: "_", with: " ").capitalized)
            .font(AppTheme.Typography.caption2)
            .foregroundColor(AppTheme.Colors.textSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(AppTheme.Colors.surfaceElevated)
            .cornerRadius(AppTheme.CornerRadius.pill)
    }
}

// MARK: - Flow Layout (wrapping HStack)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                totalHeight += rowHeight + spacing
                rowHeight = 0
            }
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        totalHeight += rowHeight
        return CGSize(width: proposal.width ?? 0, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > bounds.maxX && currentX > bounds.minX {
                currentX = bounds.minX
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: currentX, y: currentY), proposal: ProposedViewSize(size))
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - No Activity Banner

struct NoActivityBanner: View {
    let minutes: Int

    var body: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            ZStack {
                Circle()
                    .fill(AppTheme.Colors.alert.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: "clock.badge.exclamationmark.fill")
                    .foregroundColor(AppTheme.Colors.alert)
                    .font(.system(size: 16))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(LocalizedStringKey("banner.no_activity.title"))
                    .font(AppTheme.Typography.callout.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(String(format: NSLocalizedString("banner.no_activity.detail", comment: ""), minutes))
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
            Text("!")
                .font(.system(size: 20, weight: .black))
                .foregroundColor(AppTheme.Colors.alert)
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.alert.opacity(0.1))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.md)
                .stroke(AppTheme.Colors.alert.opacity(0.3), lineWidth: 1)
        )
        .cornerRadius(AppTheme.CornerRadius.md)
    }
}
