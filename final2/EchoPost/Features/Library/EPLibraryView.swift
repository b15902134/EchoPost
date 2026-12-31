import SwiftUI

struct EPLibraryView: View {
    let store: EPStore
    let audio: EPAudio
    let open: (EPCard) -> Void
    @State private var query = ""
    @State private var category = "全部"
    @State private var mode = "全部"
    @State private var withAudio = false
    @State private var withPhotos = false
    @State private var favorites = false
    @AppStorage("EchoPost.libraryOldestFirst") private var oldestFirst = false
    @AppStorage("EchoPost.libraryStyle") private var style = "藝廊"
    @State private var selecting = false
    @State private var selectedIDs: Set<String> = []
    @State private var confirmingDiscard = false
    @State private var collectionError: String?

    private func apply(_ edit: EPStore.CollectionEdit, to ids: Set<String>) {
        do {
            try store.updateCollection(ids: ids, edit: edit)
            endSelection()
        } catch { collectionError = error.localizedDescription }
    }

    private func endSelection() {
        selecting = false
        selectedIDs.removeAll()
        confirmingDiscard = false
    }

    private var hasFilters: Bool {
        category != "全部" || mode != "全部" || withAudio || withPhotos || favorites || !query.isEmpty
    }

    private func clearFilters() {
        category = "全部"
        mode = "全部"
        withAudio = false
        withPhotos = false
        favorites = false
        query = ""
    }

    private func chip(_ title: String, remove: @escaping () -> Void) -> some View {
        Button(action: remove) {
            HStack(spacing: 6) {
                Text(title)
                Image(systemName: "xmark.circle.fill").accessibilityHidden(true)
            }.font(.subheadline).padding(.horizontal, 12).frame(minHeight: 44)
                .background(EPStyle.green.opacity(0.1), in: Capsule())
        }.buttonStyle(.plain)
            .accessibilityLabel(epText("取消篩選：", "Remove filter: ") + title)
    }

    private var activeFilters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button(epText("全部清除", "Clear all"), action: clearFilters).font(.subheadline)
                if category != "全部" { chip(EPInterfaceLabel.title(category)) { category = "全部" } }
                if favorites { chip(epText("最愛", "Favorites")) { favorites = false } }
                if withAudio { chip(epText("有聲音", "With audio")) { withAudio = false } }
                if withPhotos { chip(epText("有照片", "With photos")) { withPhotos = false } }
                if mode != "全部" { chip(EPInterfaceLabel.title(mode == "草稿" ? "草稿" : "時光膠囊")) { mode = "全部" } }
                if !query.isEmpty { chip(String(query.prefix(24))) { query = "" } }
            }
        }
    }

    private var cards: [EPCard] {
        let search = EPCollectionSearch(query)
        let labels = Dictionary(uniqueKeysWithValues: EPCard.categories.map { ($0, EPInterfaceLabel.title($0)) })
        let filtered = store.cards.filter { card in
            !card.isDemo && [.draft,.memory,.capsule].contains(card.kind) &&
            (category == "全部" || card.category == category) &&
            (mode != "草稿" || card.kind == .draft) &&
            (mode != "膠囊" || card.kind == .capsule) &&
            (!favorites || card.favorite) &&
            (!withAudio || card.hasSound) &&
            (!withPhotos || card.imageFile != nil || card.albumPhotos?.isEmpty == false) &&
            search.matches(card, categoryLabel: labels[card.category] ?? "")
        }
        return oldestFirst ? Array(filtered.reversed()) : filtered
    }
    var body: some View {
        let visible = cards
        let visibleIDs = Set(visible.map(\.id))
        let selection = selectedIDs.intersection(visibleIDs)
        ScrollView {
            VStack(alignment:.leading,spacing:24) {
                #if os(iOS)
                NavigationLink { EPMemoryExperience(store:store,audio:audio,open:open) } label: {
                    Label(epText("回憶探索", "Explore memories"),systemImage:"globe.asia.australia")
                }.buttonStyle(.bordered)
                #endif
                EPPageHeading(title: String(localized: "收藏", bundle: EPInterfaceLanguage.bundle), subtitle: epText("聲音明信片", "Sound postcards"))
                HStack {
                    Text(verbatim: EPInterfaceLanguage.postcardCount(visible.count)).font(.subheadline).foregroundStyle(EPStyle.muted)
                    Spacer()
                    Menu {
                        Picker(String(localized: "主題", bundle: EPInterfaceLanguage.bundle),selection:$category) { ForEach(["全部"]+EPCard.categories,id:\.self) { Text(EPInterfaceLabel.title($0)).tag($0) } }
                        Toggle(String(localized: "只看最愛", bundle: EPInterfaceLanguage.bundle),isOn:$favorites)
                        Toggle(epText("有聲音", "With audio"), isOn: $withAudio)
                        Toggle(epText("有照片", "With photos"), isOn: $withPhotos)
                        Button(epText("清除篩選", "Clear filters"), action: clearFilters)
                            .disabled(!hasFilters)
                        Toggle(String(localized: "最早優先", bundle: EPInterfaceLanguage.bundle),isOn:$oldestFirst)
                    } label: { Label(String(localized: "篩選", bundle: EPInterfaceLanguage.bundle),systemImage:"line.3.horizontal.decrease") }
                    Menu {
                        Picker(String(localized: "瀏覽方式", bundle: EPInterfaceLanguage.bundle),selection:$style) {
                            ForEach(["藝廊","手帳","收藏桌","檔案館"],id:\.self) { Text(EPInterfaceLabel.title($0)).tag($0) }
                        }
                        NavigationLink(String(localized: "聲音地圖", bundle: EPInterfaceLanguage.bundle)) { EPMemoryMap(store:store,audio:audio) }
                    } label: { Image(systemName:"rectangle.grid.2x2").padding(8) }.accessibilityLabel(String(localized: "檢視方式與地圖", bundle: EPInterfaceLanguage.bundle))
                }
                Picker(String(localized: "收藏區", bundle: EPInterfaceLanguage.bundle),selection:$mode) { ForEach(["全部","草稿","膠囊"],id:\.self) { Text(EPInterfaceLabel.title($0 == "全部" ? "全部作品" : $0 == "膠囊" ? "時光膠囊" : $0)).tag($0) } }.pickerStyle(.segmented)
                if hasFilters { activeFilters }
                if !visibleIDs.isEmpty {
                    HStack {
                        if selecting {
                            Button(selection == visibleIDs ? String(localized: "取消全選", bundle: EPInterfaceLanguage.bundle) : String(localized: "全選", bundle: EPInterfaceLanguage.bundle)) {
                                selectedIDs = selection == visibleIDs ? [] : visibleIDs
                            }
                        }
                        Spacer()
                        Button(selecting ? String(localized: "取消", bundle: EPInterfaceLanguage.bundle) : String(localized: "選取", bundle: EPInterfaceLanguage.bundle)) {
                            if selecting { endSelection() } else { selecting = true }
                        }
                    }
                }
                if visible.isEmpty {
                    if hasFilters {
                        EPFeatureEmptyState(symbol: "magnifyingglass", title: epText("找不到符合的明信片", "No matching postcards"),
                                            message: epText("試著減少關鍵字，或取消部分篩選。", "Try fewer keywords or remove a filter."))
                    } else {
                        EPFeatureEmptyState(symbol: "rectangle.stack", title: epText("收藏還是空的", "Your collection is empty"),
                                            message: epText("點「製作」留下第一張明信片。", "Tap Create to save your first postcard."))
                    }
                } else if selecting {
                    LazyVStack(spacing: 12) {
                        ForEach(visible) { item in
                            let checked = selection.contains(item.id)
                            Button {
                                if checked { selectedIDs.remove(item.id) }
                                else { selectedIDs.insert(item.id) }
                            } label: {
                                EPCompactRow(card: item, store: store, selected: checked)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(checked ? .isSelected : [])
                        }
                    }
                } else {
                    EPMemoryBrowser(cards:visible,store:store,style:style,open:open)
                }
            }.padding(EPInterface.pageInset).frame(maxWidth:1100).frame(maxWidth:.infinity)
        }.background(EPStyle.paper).navigationTitle("")
            .safeAreaInset(edge: .bottom) {
                if selecting {
                    HStack {
                        Text(String(localized: "已選取 \(selection.count) 份", bundle: EPInterfaceLanguage.bundle))
                        Spacer()
                        Menu {
                            Button(epText("加入最愛", "Add to favorites"), systemImage: "heart") {
                                apply(.favorite(true), to: selection)
                            }
                            Button(epText("取消最愛", "Remove from favorites"), systemImage: "heart.slash") {
                                apply(.favorite(false), to: selection)
                            }
                            Menu(epText("更改分類", "Change category"), systemImage: "tag") {
                                ForEach(EPCard.categories, id: \.self) { value in
                                    Button(EPInterfaceLabel.title(value)) { apply(.category(value), to: selection) }
                                }
                            }
                        } label: {
                            Label(epText("整理", "Organize"), systemImage: "folder")
                                .frame(minWidth: 44, minHeight: 44)
                        }.disabled(selection.isEmpty)
                        Button(String(localized: "刪除所選收藏", bundle: EPInterfaceLanguage.bundle), systemImage: "trash", role: .destructive) {
                            confirmingDiscard = true
                        }
                        .labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44)
                        .disabled(selection.isEmpty)
                        .confirmationDialog(String(localized: "確定刪除 \(selection.count) 份本機收藏？", bundle: EPInterfaceLanguage.bundle), isPresented: $confirmingDiscard, titleVisibility: .visible) {
                            Button(String(localized: "刪除 \(selection.count) 份本機收藏", bundle: EPInterfaceLanguage.bundle), role: .destructive) {
                                do {
                                    try store.deleteLocalCollection(ids: selection)
                                    endSelection()
                                } catch { collectionError = error.localizedDescription }
                            }
                            Button(String(localized: "取消", bundle: EPInterfaceLanguage.bundle), role: .cancel) {}
                        } message: {
                            Text(String(localized: "所選本機收藏及其專用照片和音訊將永久刪除，無法復原。", bundle: EPInterfaceLanguage.bundle))
                        }
                    }
                    .padding().background(EPStyle.card)
                }
            }
            .onChange(of: mode) { endSelection() }
            .onChange(of: visibleIDs) { _, ids in
                selectedIDs.formIntersection(ids)
                if ids.isEmpty { endSelection() }
            }
            .alert(epText("無法更新收藏", "Could not update collection"), isPresented: Binding(get: { collectionError != nil }, set: { if !$0 { collectionError = nil } })) {
                Button(String(localized: "好", bundle: EPInterfaceLanguage.bundle)) { collectionError = nil }
            } message: { Text(collectionError ?? "") }
            .searchable(text:$query,prompt:epText("地點、姓名、日期或關鍵字", "Place, name, date or keywords"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}
