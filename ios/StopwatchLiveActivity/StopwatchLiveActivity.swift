import ActivityKit
import SwiftUI
import WidgetKit

@main
struct FitMeAdiLiveActivityBundle: WidgetBundle {
  var body: some Widget {
    StopwatchLiveActivity()
  }
}

struct LiveActivitiesAppAttributes: ActivityAttributes, Identifiable {
  public typealias LiveDeliveryData = ContentState

  public struct ContentState: Codable, Hashable {
    var appGroupId: String
  }

  var id = UUID()
}

extension LiveActivitiesAppAttributes {
  func prefixedKey(_ key: String) -> String {
    "\(id)_\(key)"
  }
}

@available(iOSApplicationExtension 16.1, *)
struct StopwatchLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: LiveActivitiesAppAttributes.self) { context in
      let startTime = stopwatchStartTime(for: context)
      let title = activityTitle(for: context)
      HStack {
        Image(systemName: "stopwatch")
        Text(title)
          .fontWeight(.semibold)
        Spacer()
        Text(startTime, style: .timer)
          .monospacedDigit()
          .fontWeight(.bold)
      }
      .padding()
      .activityBackgroundTint(.black)
      .activitySystemActionForegroundColor(.white)
    } dynamicIsland: { context in
      let startTime = stopwatchStartTime(for: context)
      let title = activityTitle(for: context)
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Label(title, systemImage: "stopwatch")
        }
        DynamicIslandExpandedRegion(.trailing) {
          Text(startTime, style: .timer)
            .monospacedDigit()
        }
        DynamicIslandExpandedRegion(.bottom) {
          Text("Workout in progress")
        }
      } compactLeading: {
        Image(systemName: "stopwatch")
      } compactTrailing: {
        Text(startTime, style: .timer)
          .monospacedDigit()
      } minimal: {
        Image(systemName: "stopwatch")
      }
      .keylineTint(.cyan)
    }
  }

  private func stopwatchStartTime(
    for context: ActivityViewContext<LiveActivitiesAppAttributes>
  ) -> Date {
    let sharedDefault = UserDefaults(suiteName: context.state.appGroupId)!
    let key = context.attributes.prefixedKey("startTime")
    guard
      let value = sharedDefault.string(forKey: key),
      let date = ISO8601DateFormatter().date(from: value)
    else {
      return Date()
    }
    return date
  }

  private func activityTitle(
    for context: ActivityViewContext<LiveActivitiesAppAttributes>
  ) -> String {
    let sharedDefault = UserDefaults(suiteName: context.state.appGroupId)!
    let key = context.attributes.prefixedKey("title")
    return sharedDefault.string(forKey: key) ?? "Stopwatch"
  }
}
