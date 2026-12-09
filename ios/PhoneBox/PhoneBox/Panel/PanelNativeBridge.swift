import Foundation
import WebKit

/// Exposes the small set of native panel actions that iOS can safely match.
final class PanelNativeBridge: NSObject, WKScriptMessageHandlerWithReply {
    static let messageName = "phoneboxNative"

    private let bridgeKey: String
    private let computerIDs: Set<String>
    private let onSelect: @MainActor (String) -> Void
    private let onBrightness: @MainActor (Double) -> Void

    init(
        bridgeKey: String,
        computers: [PairedComputer],
        onSelect: @escaping @MainActor (String) -> Void,
        onBrightness: @escaping @MainActor (Double) -> Void
    ) {
        self.bridgeKey = bridgeKey
        self.computerIDs = Set(computers.map(\.id))
        self.onSelect = onSelect
        self.onBrightness = onBrightness
        super.init()
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage,
        replyHandler: @escaping (Any?, String?) -> Void
    ) {
        guard message.frameInfo.isMainFrame,
              let body = message.body as? [String: Any],
              body["key"] as? String == bridgeKey else {
            replyHandler(["ok": false], nil)
            return
        }

        switch body["method"] as? String {
        case "selectPc":
            guard let id = body["id"] as? String, computerIDs.contains(id) else { break }
            DispatchQueue.main.async { [onSelect] in
                onSelect(id)
                replyHandler(["ok": true], nil)
            }
            return
        case "setBrightness":
            guard let value = (body["value"] as? NSNumber)?.doubleValue, value.isFinite else { break }
            DispatchQueue.main.async { [onBrightness] in
                onBrightness(value)
                replyHandler(["ok": true], nil)
            }
            return
        default:
            break
        }
        replyHandler(["ok": false], nil)
    }
}
