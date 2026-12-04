import SwiftUI
import SwiftData

/// 三 Tab 架构 + 中央 ＋（PRD §5.2 信息架构）
struct RootTabView: View {
    @State private var tab = 0
    @State private var showSave = false

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $tab) {
                CalendarView().tag(0).tabItem { Label("日历", systemImage: "calendar") }
                CareView().tag(1).tabItem { Label("照护", systemImage: "cross.case") }
                MineView().tag(2).tabItem { Label("我的", systemImage: "cat") }
            }
            fab
        }
        .sheet(isPresented: $showSave) { SaveSheetView() }
    }

    private var fab: some View {
        Button { showSave = true } label: {
            Image(systemName: "plus")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .background(Circle().fill(.pink.gradient))
                .overlay(Circle().strokeBorder(.white, lineWidth: 4))
                .shadow(radius: 8, y: 4)
        }
        .padding(.bottom, 42)
    }
}
