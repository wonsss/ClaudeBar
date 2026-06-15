import Foundation
import ServiceManagement

/// 로그인 시 자동 시작(로그인 항목) 등록/해제. macOS 13+ SMAppService 사용.
enum LoginItem {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
        } catch {
            NSLog("[ClaudeBar] login item toggle failed: %@", String(describing: error))
        }
    }
}
