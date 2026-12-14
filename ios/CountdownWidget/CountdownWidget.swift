import SwiftUI
import WidgetKit

// home_widget 通过 App Group 的 UserDefaults 写入这些 key，
// 与主 App (Flutter) 用 HomeWidget.setAppGroupId 指向同一个 group。
private let widgetGroupId = "group.com.example.toolbox"

struct CountdownEntry: TimelineEntry {
    let date: Date
    let title: String
    let remaining: String
    let tint: String
}

struct CountdownProvider: TimelineProvider {
    private func loadEntry() -> CountdownEntry {
        let data = UserDefaults(suiteName: widgetGroupId)
        return CountdownEntry(
            date: Date(),
            title: data?.string(forKey: "countdown_title") ?? "打开 App 添加倒计时",
            remaining: data?.string(forKey: "countdown_remaining") ?? "",
            tint: data?.string(forKey: "countdown_tint") ?? "#5B84FF"
        )
    }

    func placeholder(in context: Context) -> CountdownEntry {
        CountdownEntry(date: Date(), title: "示例倒计时", remaining: "3天 05:12", tint: "#5B84FF")
    }

    func getSnapshot(in context: Context, completion: @escaping (CountdownEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CountdownEntry>) -> Void) {
        let entry = loadEntry()
        // 每 15 分钟刷新一次（Widget 无法秒级刷新）
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct CountdownWidgetEntryView: View {
    var entry: CountdownProvider.Entry

    private var tintColor: Color {
        let s = entry.tint.replacingOccurrences(of: "#", with: "")
        let v = UInt64(s, radix: 16) ?? 0x5B84FF
        return Color(red: Double((v >> 16) & 0xFF) / 255,
                     green: Double((v >> 8) & 0xFF) / 255,
                     blue: Double(v & 0xFF) / 255)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.title)
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 2)
            if entry.remaining.isEmpty {
                Text("打开 App 添加倒计时")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else {
                Text(entry.remaining)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(tintColor)
                    .minimumScaleFactor(0.6)
            }
        }
        .padding()
    }
}

private func widgetContent(for entry: CountdownEntry) -> AnyView {
    let base = CountdownWidgetEntryView(entry: entry)
    if #available(iOS 17.0, *) {
        return AnyView(base.containerBackground(.fill.tertiary, for: .widget))
    } else {
        return AnyView(base.padding().background(Color(uiColor: .secondarySystemBackground)))
    }
}

@main
struct CountdownWidgetBundle: WidgetBundle {
    var body: some Widget {
        CountdownWidget()
    }
}

struct CountdownWidget: Widget {
    let kind: String = "CountdownWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CountdownProvider()) { entry in
            widgetContent(for: entry)
        }
        .configurationDisplayName("倒计时")
        .description("显示最近的一个倒计时。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
