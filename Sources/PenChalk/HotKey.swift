import AppKit
import Carbon.HIToolbox

/// 다른 앱이 앞에 있어도 동작하는 전역 단축키 하나. 별도 권한이 필요 없다.
final class HotKey {
    private static var handlers: [UInt32: () -> Void] = [:]
    private static var eventHandler: EventHandlerRef?
    private static var nextIdentifier: UInt32 = 1

    private var reference: EventHotKeyRef?
    /// 등록 결과. noErr(0)가 아니면 단축키를 쓸 수 없다.
    let status: OSStatus

    var isRegistered: Bool { status == noErr }

    init(keyCode: Int, carbonModifiers: Int, handler: @escaping () -> Void) {
        Self.installEventHandlerIfNeeded()
        let identifier = Self.nextIdentifier
        Self.nextIdentifier += 1
        Self.handlers[identifier] = handler
        let hotKeyID = EventHotKeyID(signature: OSType(0x5343_5250), id: identifier)
        status = RegisterEventHotKey(
            UInt32(keyCode), UInt32(carbonModifiers), hotKeyID, GetApplicationEventTarget(), 0, &reference
        )
    }

    deinit {
        if let reference { UnregisterEventHotKey(reference) }
    }

    private static func installEventHandlerIfNeeded() {
        guard eventHandler == nil else { return }
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hotKeyID = EventHotKeyID()
            let result = GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID
            )
            if result == noErr { HotKey.handlers[hotKeyID.id]?() }
            return noErr
        }, 1, &eventType, nil, &eventHandler)
    }
}
