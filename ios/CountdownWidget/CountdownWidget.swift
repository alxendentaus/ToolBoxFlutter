import SwiftUI
import WidgetKit

// home_widget 在 Flutter 侧 setAppGroupId 写入的默认 group。
private let defaultGroupId = "group.com.example.toolbox"

/// 收集所有可能的 App Group（侧载重签会改 group 名）：
/// 1. 默认 group
/// 2. Info.plist 中 ALTAppGroups（SideStore/AltStore 重签写入的改名 group）
/// 注意 App 写数据用写死的默认 group，Widget 必须把所有候选都试一遍，
/// 否则会出现「App 写旧 group、Widget 读新 group」导致永远读不到数据。
private func candidateGroups() -> [String] {
    var result = [defaultGroupId]
    if let groups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] {
        for g in groups where !result.contains(g) {
            result.append(g)
        }
    }
    return result
}

struct CountdownEntry: TimelineEntry {
    let date: Date
    let title: String
    let remaining: String
    let tint: String
    let diagnostic: String?   // 读不到数据时的诊断码（nil = 正常）
}

struct CountdownProvider: TimelineProvider {
    private func loadEntry() -> CountdownEntry {
        let groups = candidateGroups()
        var validContainers = 0
        var found: UserDefaults?

        for g in groups {
            guard let d = UserDefaults(suiteName: g) else { continue }
            if FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: g) != nil {
                validContainers += 1
            }
            // 哪个 group 里有 App 写入的数据就用哪个
            if d.string(forKey: "countdown_title") != nil {
                found = d
                break
            }
        }

        if let d = found {
            return CountdownEntry(
                date: Date(),
                title: d.string(forKey: "countdown_title") ?? "打开 App 添加倒计时",
                remaining: d.string(forKey: "countdown_remaining") ?? "",
                tint: d.string(forKey: "countdown_tint") ?? "#5B84FF",
                diagnostic: nil
            )
        }

        // 没读到数据：给出诊断码 G<候选组数>C<有效容器数>，便于定位
        // G1C0 = 无 App Group 权限；G1C1 = 有容器但 App 没写进去；G2C1 = 重签改名不匹配
        let diag = "G\(groups.count)C\(validContainers)"
        return CountdownEntry(
            date: Date(),
            title: "诊断",
            remaining: diag,
            tint: "#8E8E93",
            diagnostic: diag
        )
    }

    func placeholder(in context: Context) -> CountdownEntry {
        CountdownEntry(date: Date(), title: "示例倒计时", remaining: "05:12:33",
                       tint: "#5B84FF", diagnostic: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (CountdownEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CountdownEntry>) -> Void) {
        let entry = loadEntry()
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date())
            ?? Date().addingTimeInterval(900)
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
            if entry.diagnostic != nil {
                Text(entry.remaining)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.orange)
                Text("诊断码")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if entry.remaining.isEmpty {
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
