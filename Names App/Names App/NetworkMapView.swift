//
//  NetworkMapView.swift
//  Names App
//
//  Hub-and-spoke network map. Can group by relationship tier
//  or by category (mission friends, church friends, etc.).
//  "Connected through" links show as lines between people.
//
//  Uses UIScrollView for native pinch-to-zoom.
//

import SwiftUI
import UIKit

// MARK: - UIScrollView wrapper for native zoom

/// Wraps a single UIView in a UIScrollView for pinch-to-zoom + pan.
/// The content view is created ONCE and never replaced, so zoom/scroll state persists.
struct ZoomableCanvasView: UIViewRepresentable {
    let canvasView: UIView
    let contentSize: CGSize

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIScrollView {
        let scrollView = UIScrollView()
        scrollView.delegate = context.coordinator
        scrollView.minimumZoomScale = 0.15
        scrollView.maximumZoomScale = 3.0
        scrollView.bouncesZoom = true
        scrollView.showsVerticalScrollIndicator = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.backgroundColor = .clear

        canvasView.frame = CGRect(origin: .zero, size: contentSize)
        scrollView.addSubview(canvasView)
        scrollView.contentSize = contentSize
        context.coordinator.hostedView = canvasView

        // Zoom to fit initially
        DispatchQueue.main.async {
            let widthScale = scrollView.bounds.width / contentSize.width
            let heightScale = scrollView.bounds.height / contentSize.height
            let fitScale = min(widthScale, heightScale)
            // Start tighter than full-fit so nodes are legible right away.
            let defaultScale = min(scrollView.maximumZoomScale, max(scrollView.minimumZoomScale, fitScale * 1.2))
            scrollView.setZoomScale(defaultScale, animated: false)

            // Center
            let scaledW = contentSize.width * defaultScale
            let scaledH = contentSize.height * defaultScale
            let offX = max(0, (scaledW - scrollView.bounds.width) / 2)
            let offY = max(0, (scaledH - scrollView.bounds.height) / 2)
            scrollView.setContentOffset(CGPoint(x: offX, y: offY), animated: false)
        }

        return scrollView
    }

    func updateUIView(_ scrollView: UIScrollView, context: Context) {
        // Do NOT replace the canvas view — just update its frame if needed
        canvasView.frame = CGRect(origin: canvasView.frame.origin, size: contentSize)
    }

    class Coordinator: NSObject, UIScrollViewDelegate {
        var hostedView: UIView?

        func viewForZooming(in scrollView: UIScrollView) -> UIView? {
            return hostedView
        }

        func scrollViewDidZoom(_ scrollView: UIScrollView) {
            guard let hostedView = hostedView else { return }
            let boundsW = scrollView.bounds.width
            let boundsH = scrollView.bounds.height
            let contentW = scrollView.contentSize.width
            let contentH = scrollView.contentSize.height
            let offX = max((boundsW - contentW) / 2, 0)
            let offY = max((boundsH - contentH) / 2, 0)
            hostedView.frame.origin = CGPoint(x: offX, y: offY)
        }
    }
}

// MARK: - Group-by mode

enum NetworkGroupMode: String, CaseIterable {
    case tier = "Investment"
    case circle = "Closeness"
    case category = "Category"
}

// MARK: - Network Map View

struct NetworkMapView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    let focusedGroup: Group?
    @State private var selectedPersonId: UUID?
    @State private var positions: [UUID: CGPoint] = [:]
    @State private var hubPositions: [UUID: CGPoint] = [:]
    @State private var hubMeta: [UUID: HubInfo] = [:]
    @State private var groupMode: NetworkGroupMode = .tier
    @State private var canvasHostView: UIView? = nil
    @State private var canvasSize: CGSize = CGSize(width: 1400, height: 1400)
    @State private var canvasId = UUID()

    struct HubInfo: Identifiable {
        let id: UUID
        let name: String
        let icon: String
        let color: Color
        let count: Int
    }
    
    init(viewModel: NamesViewModel, groupsViewModel: GroupsViewModel, focusedGroup: Group? = nil) {
        self.viewModel = viewModel
        self.groupsViewModel = groupsViewModel
        self.focusedGroup = focusedGroup
    }
    
    private var effectiveMode: NetworkGroupMode {
        focusedGroup != nil ? .category : groupMode
    }

    var body: some View {
        ZStack {
            AppColors.warmCream.ignoresSafeArea()

            GeometryReader { geo in
                if let hostView = canvasHostView {
                    ZoomableCanvasView(canvasView: hostView, contentSize: canvasSize)
                        .id(canvasId)
                        .ignoresSafeArea()
                } else {
                    Color.clear.onAppear {
                        buildCanvas()
                    }
                }
            }

            if focusedGroup == nil {
                // Top bar: mode toggle (full width)
                VStack {
                    Picker("Group by", selection: $groupMode) {
                        ForEach(NetworkGroupMode.allCases, id: \.self) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.sm)

                    Spacer()
                }
            }

            // Selected person card
            if let personId = selectedPersonId,
               let person = viewModel.people.first(where: { $0.id == personId }) {
                VStack {
                    Spacer()
                    selectedPersonCard(person: person)
                        .padding(.horizontal, AppSpacing.xl)
                        .padding(.bottom, AppSpacing.xl)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .navigationTitle(focusedGroup == nil ? "Network Map" : "\(focusedGroup?.name ?? "Category") Network")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: groupMode) { _ in
            buildCanvas()
        }
    }

    // MARK: - Layout Result (passed directly, not through @State)

    struct LayoutResult {
        var positions: [UUID: CGPoint] = [:]
        var hubPositions: [UUID: CGPoint] = [:]
        var hubMeta: [UUID: HubInfo] = [:]
        var canvasSize: CGSize = CGSize(width: 1400, height: 1400)
    }

    // MARK: - Build Canvas

    private func buildCanvas() {
        let mode = effectiveMode
        let layout = computeLayout(mode: mode)

        // Also store in @State for the selected person card and hub-to-person line routing
        positions = layout.positions
        hubPositions = layout.hubPositions
        hubMeta = layout.hubMeta
        canvasSize = layout.canvasSize

        let content = makeCanvasView(layout: layout, mode: mode)
        let hosting = UIHostingController(rootView: content)
        hosting.view.backgroundColor = .clear
        hosting.view.frame = CGRect(origin: .zero, size: layout.canvasSize)

        canvasHostView = hosting.view
        canvasId = UUID()
    }

    private func makeCanvasView(layout: LayoutResult, mode: NetworkGroupMode) -> some View {
        let pos = layout.positions
        let hPos = layout.hubPositions
        let hMeta = layout.hubMeta
        let cSize = layout.canvasSize
        let allPeople = viewModel.allPeople()
        let active = viewModel.activePeople()

        return ZStack {
            // Concentric ring guides (circle mode only)
            if mode == .circle {
                let cx = cSize.width / 2
                let cy = cSize.height / 2
                ForEach([160, 340, 520, 680] as [CGFloat], id: \.self) { radius in
                    Circle()
                        .stroke(AppColors.textTertiary.opacity(0.08), lineWidth: 1)
                        .frame(width: radius * 2, height: radius * 2)
                        .position(x: cx, y: cy)
                }
                VStack(spacing: 2) {
                    Image(systemName: "person.fill")
                        .font(.system(size: 16, weight: .medium))
                    Text("You")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                }
                .foregroundColor(AppColors.textTertiary.opacity(0.4))
                .position(x: cx, y: cy)
            }

            // Connection lines
            ForEach(allPeople.filter { $0.connectedThroughId != nil }, id: \.id) { person in
                if let fromPos = pos[person.id],
                   let toId = person.connectedThroughId,
                   let toPos = pos[toId] {
                    Path { path in
                        path.move(to: fromPos)
                        path.addLine(to: toPos)
                    }
                    .stroke(AppColors.terracotta, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    .opacity(0.35)
                }
            }

            // Hub-to-person lines
            ForEach(active, id: \.id) { person in
                if let personPos = pos[person.id] {
                    let hid = hubIdForPerson(person, mode: mode)
                    if let hubPos = hPos[hid],
                       let meta = hMeta[hid] {
                        Path { path in
                            path.move(to: hubPos)
                            path.addLine(to: personPos)
                        }
                        .stroke(meta.color.opacity(0.12), lineWidth: 1)
                    }
                }
            }

            // Hub nodes
            ForEach(Array(hMeta.values)) { hub in
                if let hubPos = hPos[hub.id] {
                    hubView(hub: hub)
                        .position(hubPos)
                }
            }

            // Person nodes
            ForEach(active, id: \.id) { person in
                if let personPos = pos[person.id] {
                    personNodeView(person: person)
                        .position(personPos)
                        .onTapGesture {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedPersonId = selectedPersonId == person.id ? nil : person.id
                            }
                        }
                }
            }
        }
        .frame(width: cSize.width, height: cSize.height)
    }

    /// Returns the hub ID for a person given a specific mode (not dependent on @State)
    private func hubIdForPerson(_ person: Person, mode: NetworkGroupMode) -> UUID {
        switch mode {
        case .tier:
            return tierHubId(person.relationshipTier)
        case .circle:
            switch person.closeness {
            case .inner: return innerHubId
            case .middle: return middleHubId
            case .outer: return outerHubId
            case .none: return unsetHubId
            }
        case .category:
            if let firstCat = person.categoryIds.first { return firstCat }
            if let gid = person.groupId { return gid }
            return uncategorizedHubId
        }
    }

    // MARK: - Hub ID routing

    private let innerHubId = UUID(uuidString: "00000010-0000-0000-0000-000000000000")!
    private let middleHubId = UUID(uuidString: "00000020-0000-0000-0000-000000000000")!
    private let outerHubId = UUID(uuidString: "00000030-0000-0000-0000-000000000000")!
    private let unsetHubId = UUID(uuidString: "00000040-0000-0000-0000-000000000000")!

    private func currentHubId(for person: Person) -> UUID {
        switch groupMode {
        case .tier:
            return tierHubId(person.relationshipTier)
        case .circle:
            switch person.closeness {
            case .inner: return innerHubId
            case .middle: return middleHubId
            case .outer: return outerHubId
            case .none: return unsetHubId
            }
        case .category:
            if let firstCat = person.categoryIds.first { return firstCat }
            if let gid = person.groupId { return gid }
            return uncategorizedHubId
        }
    }

    // MARK: - Layout

    private let nodeSize: CGFloat = 60
    private let uncategorizedHubId = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!

    private func tierHubId(_ tier: RelationshipTier) -> UUID {
        switch tier {
        case .core: return UUID(uuidString: "00000001-0000-0000-0000-000000000000")!
        case .intentional: return UUID(uuidString: "00000002-0000-0000-0000-000000000000")!
        case .keepInTouch: return UUID(uuidString: "00000003-0000-0000-0000-000000000000")!
        case .remember: return UUID(uuidString: "00000004-0000-0000-0000-000000000000")!
        }
    }

    private func radiusForCount(_ count: Int) -> CGFloat {
        let minRadius: CGFloat = 90
        if count <= 1 { return minRadius }
        let needed = CGFloat(count) * nodeSize / (2 * .pi)
        return max(needed, minRadius)
    }

    private func ringsForCount(_ count: Int) -> [(startIndex: Int, count: Int, radius: CGFloat)] {
        if count <= 10 {
            return [(0, count, radiusForCount(count))]
        }
        let innerCount = min(8, count / 2)
        let outerCount = count - innerCount
        let innerRadius = radiusForCount(innerCount)
        let outerRadius = innerRadius + nodeSize + 20

        if outerCount > 16 {
            let mid = outerCount / 2
            let ring2Radius = innerRadius + nodeSize + 20
            let ring3Radius = ring2Radius + nodeSize + 20
            return [
                (0, innerCount, innerRadius),
                (innerCount, mid, ring2Radius),
                (innerCount + mid, outerCount - mid, ring3Radius)
            ]
        }

        return [
            (0, innerCount, innerRadius),
            (innerCount, outerCount, outerRadius)
        ]
    }

    /// Diameter a group needs including its rings
    private func groupDiameter(memberCount: Int) -> CGFloat {
        let rings = ringsForCount(memberCount)
        let outerRadius = rings.last?.radius ?? radiusForCount(memberCount)
        return (outerRadius + nodeSize) * 2 + 60
    }

    private func computeLayout(mode: NetworkGroupMode) -> LayoutResult {
        switch mode {
        case .tier:
            return computeLayoutByTier()
        case .circle:
            return computeLayoutByCircle()
        case .category:
            return computeLayoutByCategory()
        }
    }

    // MARK: - Tier layout

    private func tierColor(for tier: RelationshipTier) -> Color {
        switch tier {
        case .core: return AppColors.terracotta
        case .intentional: return AppColors.sage
        case .keepInTouch: return AppColors.amber
        case .remember: return AppColors.dustyBlue
        }
    }

    private func computeLayoutByTier() -> LayoutResult {
        var result = LayoutResult()
        let activePeople = viewModel.activePeople()
        let tiers: [(tier: RelationshipTier, people: [Person])] = RelationshipTier.allCases.compactMap { tier in
            let members = activePeople.filter { $0.relationshipTier == tier }
            guard !members.isEmpty else { return nil }
            return (tier, members)
        }

        guard !tiers.isEmpty else {
            result.canvasSize = CGSize(width: 800, height: 800)
            return result
        }

        let maxDiam = tiers.map { groupDiameter(memberCount: $0.people.count) }.max() ?? 300
        let hubSpacing = tiers.count <= 1 ? 0 : max(maxDiam * 0.6, 300)
        let totalSize = max(hubSpacing * 2 + maxDiam + 200, 800)
        result.canvasSize = CGSize(width: totalSize, height: totalSize)

        let cx = totalSize / 2
        let cy = totalSize / 2

        for (i, tier) in tiers.enumerated() {
            let hid = tierHubId(tier.tier)
            let angle = tiers.count <= 1 ? 0 : CGFloat(i) / CGFloat(tiers.count) * 2 * .pi - .pi / 2
            let hx = cx + cos(angle) * hubSpacing
            let hy = cy + sin(angle) * hubSpacing

            result.hubPositions[hid] = CGPoint(x: hx, y: hy)
            result.hubMeta[hid] = HubInfo(id: hid, name: tier.tier.label, icon: tier.tier.icon, color: tierColor(for: tier.tier), count: tier.people.count)
            placePeopleAround(center: CGPoint(x: hx, y: hy), people: tier.people, into: &result.positions)
        }

        return result
    }

    // MARK: - Circle layout (concentric rings)

    private func closenessColor(_ level: Closeness) -> Color {
        switch level {
        case .inner: return AppColors.terracotta
        case .middle: return AppColors.sage
        case .outer: return AppColors.dustyBlue
        }
    }

    private func computeLayoutByCircle() -> LayoutResult {
        var result = LayoutResult()
        let activePeople = viewModel.activePeople()

        let innerPeople = activePeople.filter { $0.closeness == .inner }
        let middlePeople = activePeople.filter { $0.closeness == .middle }
        let outerPeople = activePeople.filter { $0.closeness == .outer }
        let unsetPeople = activePeople.filter { $0.closeness == nil }

        let totalSize: CGFloat = 1600
        result.canvasSize = CGSize(width: totalSize, height: totalSize)
        let cx = totalSize / 2
        let cy = totalSize / 2

        let ring1Radius: CGFloat = 160
        let ring2Radius: CGFloat = 340
        let ring3Radius: CGFloat = 520
        let ring4Radius: CGFloat = 680

        if !innerPeople.isEmpty {
            result.hubMeta[innerHubId] = HubInfo(id: innerHubId, name: "Inner Circle", icon: "circle.fill", color: AppColors.terracotta, count: innerPeople.count)
            result.hubPositions[innerHubId] = CGPoint(x: cx, y: cy - ring1Radius + 30)
            placeOnRing(center: CGPoint(x: cx, y: cy), radius: ring1Radius, people: innerPeople, into: &result.positions)
        }

        if !middlePeople.isEmpty {
            result.hubMeta[middleHubId] = HubInfo(id: middleHubId, name: "Middle Circle", icon: "circle.inset.filled", color: AppColors.sage, count: middlePeople.count)
            result.hubPositions[middleHubId] = CGPoint(x: cx, y: cy - ring2Radius + 30)
            placeOnRing(center: CGPoint(x: cx, y: cy), radius: ring2Radius, people: middlePeople, into: &result.positions)
        }

        if !outerPeople.isEmpty {
            result.hubMeta[outerHubId] = HubInfo(id: outerHubId, name: "Outer Circle", icon: "circle", color: AppColors.dustyBlue, count: outerPeople.count)
            result.hubPositions[outerHubId] = CGPoint(x: cx, y: cy - ring3Radius + 30)
            placeOnRing(center: CGPoint(x: cx, y: cy), radius: ring3Radius, people: outerPeople, into: &result.positions)
        }

        if !unsetPeople.isEmpty {
            result.hubMeta[unsetHubId] = HubInfo(id: unsetHubId, name: "Not Tagged", icon: "questionmark.circle", color: AppColors.textTertiary, count: unsetPeople.count)
            result.hubPositions[unsetHubId] = CGPoint(x: cx, y: cy - ring4Radius + 30)
            placeOnRing(center: CGPoint(x: cx, y: cy), radius: ring4Radius, people: unsetPeople, into: &result.positions)
        }

        return result
    }

    /// Place people evenly around a ring centered at `center`
    private func placeOnRing(center: CGPoint, radius: CGFloat, people: [Person], into positions: inout [UUID: CGPoint]) {
        let sorted = people.sorted { p1, p2 in
            if p1.isFavorite != p2.isFavorite { return p1.isFavorite }
            return p1.name < p2.name
        }

        // If too many people for one ring, compute minimum spacing
        let circumference = 2 * .pi * radius
        let maxPerRing = Int(circumference / nodeSize)

        if sorted.count <= maxPerRing {
            // Single ring
            for (i, person) in sorted.enumerated() {
                let angle = CGFloat(i) / CGFloat(max(sorted.count, 1)) * 2 * .pi - .pi / 2
                positions[person.id] = CGPoint(
                    x: center.x + cos(angle) * radius,
                    y: center.y + sin(angle) * radius
                )
            }
        } else {
            // Two rings: inner ring at radius, outer at radius + nodeSize + 10
            let innerCount = maxPerRing
            let outerCount = sorted.count - innerCount
            let outerRadius = radius + nodeSize + 15

            for i in 0..<innerCount {
                let angle = CGFloat(i) / CGFloat(innerCount) * 2 * .pi - .pi / 2
                positions[sorted[i].id] = CGPoint(
                    x: center.x + cos(angle) * radius,
                    y: center.y + sin(angle) * radius
                )
            }
            for i in 0..<outerCount {
                let angle = CGFloat(i) / CGFloat(outerCount) * 2 * .pi - .pi / 2
                positions[sorted[innerCount + i].id] = CGPoint(
                    x: center.x + cos(angle) * outerRadius,
                    y: center.y + sin(angle) * outerRadius
                )
            }
        }
    }

    // MARK: - Category layout

    private func computeLayoutByCategory() -> LayoutResult {
        var result = LayoutResult()
        let activePeople = viewModel.activePeople()
        
        if let focusedGroup {
            let members = activePeople.filter { $0.categoryIds.contains(focusedGroup.id) || $0.groupId == focusedGroup.id }
            let groupColor = AppColors.groupColor(for: focusedGroup.color)
            let totalSize: CGFloat = 1200
            let center = CGPoint(x: totalSize / 2, y: totalSize / 2)
            
            result.canvasSize = CGSize(width: totalSize, height: totalSize)
            result.hubPositions[focusedGroup.id] = center
            result.hubMeta[focusedGroup.id] = HubInfo(
                id: focusedGroup.id,
                name: focusedGroup.name,
                icon: "tag.fill",
                color: groupColor,
                count: members.count
            )
            placePeopleAround(center: center, people: members, into: &result.positions)
            return result
        }

        var categoryBuckets: [(id: UUID, name: String, color: Color, people: [Person])] = []
        for group in groupsViewModel.groups {
            let members = activePeople.filter { $0.categoryIds.contains(group.id) || $0.groupId == group.id }
            if !members.isEmpty {
                categoryBuckets.append((id: group.id, name: group.name, color: AppColors.groupColor(for: group.color), people: members))
            }
        }

        let categorizedIds = Set(categoryBuckets.flatMap { $0.people.map(\.id) })
        let uncategorized = activePeople.filter { !categorizedIds.contains($0.id) }
        if !uncategorized.isEmpty {
            categoryBuckets.append((id: uncategorizedHubId, name: "Other", color: AppColors.textTertiary, people: uncategorized))
        }

        categoryBuckets.sort { $0.people.count > $1.people.count }

        guard !categoryBuckets.isEmpty else {
            result.canvasSize = CGSize(width: 800, height: 800)
            return result
        }

        let count = categoryBuckets.count
        let cols = count <= 2 ? count : (count <= 4 ? 2 : 3)
        let rows = Int(ceil(Double(count) / Double(cols)))

        let maxDiam = categoryBuckets.map { groupDiameter(memberCount: $0.people.count) }.max() ?? 300
        let cellSize = max(maxDiam + 80, 400)
        let totalW = CGFloat(cols) * cellSize + 200
        let totalH = CGFloat(rows) * cellSize + 200
        result.canvasSize = CGSize(width: max(totalW, 800), height: max(totalH, 800))

        var placedIds = Set<UUID>()

        for (i, bucket) in categoryBuckets.enumerated() {
            let col = i % cols
            let row = i / cols
            let hx = CGFloat(col) * cellSize + cellSize / 2 + 100
            let hy = CGFloat(row) * cellSize + cellSize / 2 + 100

            result.hubPositions[bucket.id] = CGPoint(x: hx, y: hy)
            result.hubMeta[bucket.id] = HubInfo(id: bucket.id, name: bucket.name, icon: "tag.fill", color: bucket.color, count: bucket.people.count)

            let uniquePeople = bucket.people.filter { !placedIds.contains($0.id) }
            placePeopleAround(center: CGPoint(x: hx, y: hy), people: uniquePeople, into: &result.positions)
            for p in uniquePeople { placedIds.insert(p.id) }
        }

        return result
    }

    // MARK: - Shared layout helper

    private func placePeopleAround(center: CGPoint, people: [Person], into positions: inout [UUID: CGPoint]) {
        let sorted = people.sorted { p1, p2 in
            if p1.isFavorite != p2.isFavorite { return p1.isFavorite }
            return p1.name < p2.name
        }

        let rings = ringsForCount(sorted.count)
        for ring in rings {
            for i in 0..<ring.count {
                let personIndex = ring.startIndex + i
                guard personIndex < sorted.count else { break }
                let person = sorted[personIndex]
                let angle = CGFloat(i) / CGFloat(max(ring.count, 1)) * 2 * .pi - .pi / 2
                positions[person.id] = CGPoint(
                    x: center.x + cos(angle) * ring.radius,
                    y: center.y + sin(angle) * ring.radius
                )
            }
        }
    }

    // MARK: - Hub View

    private func hubView(hub: HubInfo) -> some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(hub.color.opacity(0.15))
                    .frame(width: 64, height: 64)
                Circle()
                    .stroke(hub.color, lineWidth: 2.5)
                    .frame(width: 64, height: 64)
                VStack(spacing: 1) {
                    Image(systemName: hub.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(hub.color)
                    Text("\(hub.count)")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(hub.color)
                }
            }
            Text(hub.name)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(AppColors.textPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(hub.color.opacity(0.12))
                )
        }
    }

    // MARK: - Person Node

    private func personNodeView(person: Person) -> some View {
        let isSelected = selectedPersonId == person.id
        let isFav = person.isFavorite
        let color = nodeColor(for: person)
        let size: CGFloat = isSelected ? 46 : (isFav ? 42 : 34)

        return VStack(spacing: 3) {
            ZStack {
                if person.photoFileName != nil {
                    PersonAvatar(person: person, size: size)
                } else {
                    Circle()
                        .fill(color.opacity(isFav ? 0.25 : 0.15))
                        .frame(width: size, height: size)
                        .overlay(
                            Text(person.name.prefix(1).uppercased())
                                .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
                                .foregroundColor(color)
                        )
                }

                Circle()
                    .stroke(isSelected ? color : color.opacity(isFav ? 0.6 : 0.3), lineWidth: isSelected ? 2.5 : (isFav ? 2 : 1))
                    .frame(width: size + 4, height: size + 4)

                if isFav {
                    VStack {
                        HStack {
                            Spacer()
                            Image(systemName: "star.fill")
                                .font(.system(size: 9))
                                .foregroundColor(AppColors.favoriteGold)
                                .padding(3)
                                .background(Circle().fill(AppColors.cardBackground))
                        }
                        Spacer()
                    }
                    .frame(width: size + 4, height: size + 4)
                }
            }

            Text(person.name.components(separatedBy: " ").first ?? person.name)
                .font(.system(size: isFav ? 10 : 9, weight: isFav ? .semibold : .medium, design: .rounded))
                .foregroundColor(AppColors.textPrimary)
                .lineLimit(1)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(AppColors.cardBackground)
                        .shadow(color: Color.black.opacity(0.06), radius: 2, x: 0, y: 1)
                )
        }
    }

    private func nodeColor(for person: Person) -> Color {
        if let firstCatId = person.categoryIds.first,
           let group = groupsViewModel.getGroup(by: firstCatId) {
            return AppColors.groupColor(for: group.color)
        }
        if let gid = person.groupId, let group = groupsViewModel.getGroup(by: gid) {
            return AppColors.groupColor(for: group.color)
        }
        return tierColor(for: person.relationshipTier)
    }

    // MARK: - Selected Person Card

    private func selectedPersonCard(person: Person) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack(spacing: AppSpacing.md) {
                PersonAvatar(person: person, size: 48)

                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text(person.name)
                        .font(AppTypography.headline)
                        .foregroundColor(AppColors.textPrimary)

                    HStack(spacing: 6) {
                        HStack(spacing: 4) {
                            Image(systemName: person.relationshipTier.icon)
                                .font(.system(size: 10, weight: .medium))
                            Text(person.relationshipTier.label)
                                .font(AppTypography.caption2)
                        }
                        .foregroundColor(tierColor(for: person.relationshipTier))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(tierColor(for: person.relationshipTier).opacity(0.12)))

                        let categories = person.categoryIds.compactMap { groupsViewModel.getGroup(by: $0) }
                        ForEach(Array(categories.prefix(2))) { cat in
                            GroupBadge(group: cat, compact: true)
                        }
                    }
                }

                Spacer()

                NavigationLink(destination: PersonDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, person: person)) {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(AppColors.terracotta)
                }
            }

            if !person.whyTheyMatter.isEmpty {
                Text(person.whyTheyMatter)
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textSecondary)
                    .italic()
                    .lineLimit(2)
            }

            HStack(spacing: AppSpacing.lg) {
                if !person.whereMet.isEmpty {
                    HStack(spacing: AppSpacing.xs) {
                        Image(systemName: "mappin")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(AppColors.terracotta)
                        Text(person.whereMet)
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textSecondary)
                    }
                }

                if let connectedId = person.connectedThroughId,
                   let connector = viewModel.people.first(where: { $0.id == connectedId }) {
                    HStack(spacing: AppSpacing.xs) {
                        Image(systemName: "person.line.dotted.person")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(AppColors.sage)
                        Text("via \(connector.name)")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textSecondary)
                    }
                }
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppColors.cardBackground)
                .shadow(color: Color.black.opacity(0.1), radius: 16, x: 0, y: 8)
        )
    }
}
