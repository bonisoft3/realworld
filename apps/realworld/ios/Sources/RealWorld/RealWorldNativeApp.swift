import Foundation
import Omnishell

public final class RealWorldNativeApp: @unchecked Sendable {
    public let db: SqlDatabase
    public let kv: KeyValueStore
    public let engine: OmnishellEngine
    public let divKitHost: RealWorldDivKitHost
    public let actionHandler: RealWorldDivActionHandler
    private var userOnAstChanged: ((String) -> Void)?

    public var uiAst: String {
        engine.uiAst
    }

    public var onAstChanged: ((String) -> Void)? {
        get { userOnAstChanged }
        set { userOnAstChanged = newValue }
    }

    public init(dbPath: String = ":memory:", bundleScript: String? = nil) {
        do {
            let sqliteDb = try CSystemSqliteDatabase(path: dbPath)
            self.db = sqliteDb

            let kvStore = try SqliteKeyValueStore(db: sqliteDb)
            self.kv = kvStore

            let storageBridge = StorageBridge(sqlDatabase: sqliteDb, keyValueStore: kvStore)
            let networkBridge = NetworkBridge(client: URLSessionFetchClient())

            let script = bundleScript ?? Self.loadDefaultBundle()

            let jscEngine = JavaScriptCoreOmnishellEngine(
                networkBridge: networkBridge,
                storageBridge: storageBridge,
                initialScript: script,
                origin: "https://realworld.bonisoft3.com"
            )
            let host = RealWorldDivKitHost()
            host.delegate.origin = "https://realworld.bonisoft3.com"
            self.divKitHost = host
            self.engine = jscEngine
            self.actionHandler = RealWorldDivActionHandler(engine: jscEngine)

            jscEngine.onAstChanged = { [weak self, weak jscEngine] ast in
                let applyAst = {
                    _ = host.delegate.render(astJson: ast) { actionUri in
                        jscEngine?.dispatchAction(actionUri)
                    }
                    self?.userOnAstChanged?(ast)
                }
                #if canImport(UIKit)
                if Thread.isMainThread {
                    applyAst()
                } else {
                    DispatchQueue.main.async(execute: applyAst)
                }
                #else
                applyAst()
                #endif
            }
        } catch {
            fatalError("Failed to initialize RealWorldNativeApp: \(error)")
        }
    }

    public func start() {
        do {
            try engine.start()
        } catch {
            fatalError("Failed to start RealWorld engine: \(error)")
        }
    }

    public func close() {
        engine.close()
    }

    public func dispatchAction(_ action: String) {
        engine.dispatchAction(action)
    }

    private static func loadDefaultBundle() -> String {
        // Try Bundle.module resource
        if let url = Bundle.module.url(forResource: "realworld_bundle", withExtension: "js") ??
                     Bundle.module.url(forResource: "realworld_bundle", withExtension: "js", subdirectory: "bundle") {
            if let content = try? String(contentsOf: url, encoding: .utf8), !content.isEmpty {
                return content
            }
        }

        // Fallback: resolve relative to file location
        let fileUrl = URL(fileURLWithPath: #filePath)
        let rootBundleUrl = fileUrl
            .deletingLastPathComponent() // Sources/RealWorld
            .deletingLastPathComponent() // Sources
            .deletingLastPathComponent() // apps/realworld/ios
            .appendingPathComponent("Sources/RealWorld/Resources/bundle/realworld_bundle.js")

        if let content = try? String(contentsOf: rootBundleUrl, encoding: .utf8), !content.isEmpty {
            return content
        }

        fatalError("Could not locate realworld_bundle.js in Bundle.module or package directory")
    }
}
