import Foundation

/// VideoKit 统一工业级日志工具
public enum VideoKitLog {
    public static var isEnabled: Bool = true
    
    public static func d(_ tag: String, _ message: String) {
        guard isEnabled else { return }
        print("💡 [VideoKit][\(tag)] \(message)")
    }
    
    public static func i(_ tag: String, _ message: String) {
        guard isEnabled else { return }
        print("🚀 [VideoKit][\(tag)] \(message)")
    }
    
    public static func w(_ tag: String, _ message: String) {
        guard isEnabled else { return }
        print("⚠️ [VideoKit][\(tag)] \(message)")
    }
    
    public static func e(_ tag: String, _ message: String, error: Error? = nil) {
        guard isEnabled else { return }
        if let err = error {
            print("❌ [VideoKit][\(tag)] \(message) | Error: \(err.localizedDescription) (\(err))")
        } else {
            print("❌ [VideoKit][\(tag)] \(message)")
        }
    }
}
