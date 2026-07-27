import Darwin
import Foundation

/// Local control channel so external tools (e.g. Thaw's build/watch scripts) can drive
/// MenuBarSpawner without clicking through the GUI. Protocol is newline-delimited JSON
/// over a Unix domain socket at ~/Library/Application Support/MenuBarSpawner/control.sock.
///
/// Requests:  {"cmd":"add"|"update","id":"optional","title":"","icon":"","tint":"neutral|info|success|warning|error","value":"","ttl":5}
///            {"cmd":"remove","id":"..."}
///            {"cmd":"clear"}
///            {"cmd":"list"}
/// Responses: {"ok":true,...} or {"ok":false,"error":"..."}
///
/// `accept`/`read` are blocking BSD calls, so this deliberately runs on a plain
/// `DispatchQueue` background thread rather than Swift concurrency's cooperative
/// thread pool — parking a Task there would starve every other Task in the process.
final class IPCServer {
    private weak var manager: SpawnerManager?
    private let socketPath: String
    private var listenSocket: Int32 = -1
    // Concurrent: acceptLoop() below never returns, so a serial queue would permanently
    // starve every handle(clientFD:) job dispatched onto it from that same loop.
    private let queue = DispatchQueue(label: "menubarspawner.ipc", qos: .utility, attributes: .concurrent)

    init(manager: SpawnerManager) {
        self.manager = manager
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MenuBarSpawner", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.socketPath = dir.appendingPathComponent("control.sock").path
    }

    func start() {
        unlink(socketPath)

        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { return }

        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        let pathBytes = Array(socketPath.utf8)
        guard pathBytes.count < MemoryLayout.size(ofValue: addr.sun_path) else {
            close(fd)
            return
        }
        withUnsafeMutableBytes(of: &addr.sun_path) { raw in
            raw.copyBytes(from: pathBytes)
        }

        let addrSize = socklen_t(MemoryLayout<sockaddr_un>.size)
        let bindResult = withUnsafePointer(to: &addr) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(fd, $0, addrSize) }
        }
        guard bindResult == 0 else {
            close(fd)
            return
        }
        guard listen(fd, 8) == 0 else {
            close(fd)
            return
        }
        chmod(socketPath, 0o600)
        listenSocket = fd

        queue.async { [weak self] in self?.acceptLoop() }
    }

    func stop() {
        if listenSocket >= 0 { close(listenSocket) }
        listenSocket = -1
        unlink(socketPath)
    }

    private func acceptLoop() {
        while true {
            let clientFD = accept(listenSocket, nil, nil)
            guard clientFD >= 0 else { break }
            queue.async { [weak self] in self?.handle(clientFD: clientFD) }
        }
    }

    private func handle(clientFD: Int32) {
        defer { close(clientFD) }
        var buffer = Data()
        var chunk = [UInt8](repeating: 0, count: 4096)

        while true {
            let n = chunk.withUnsafeMutableBytes { read(clientFD, $0.baseAddress, $0.count) }
            guard n > 0 else { break }
            buffer.append(contentsOf: chunk[0..<n])

            while let newlineIndex = buffer.firstIndex(of: 0x0A) {
                let lineData = Data(buffer[buffer.startIndex..<newlineIndex])
                buffer.removeSubrange(buffer.startIndex...newlineIndex)

                var response = process(lineData)
                response.append(0x0A)
                response.withUnsafeBytes { raw in
                    _ = write(clientFD, raw.baseAddress, raw.count)
                }
            }
        }
    }

    private func process(_ lineData: Data) -> Data {
        guard let manager else {
            return Self.encode(["ok": false, "error": "manager unavailable"])
        }
        guard
            let obj = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any],
            let cmd = obj["cmd"] as? String
        else {
            return Self.encode(["ok": false, "error": "invalid command"])
        }

        // `accept`/`read` above run on our dedicated background thread, well outside
        // Swift concurrency's cooperative pool, so blocking here on the main thread's
        // response is safe and won't starve other Tasks.
        return DispatchQueue.main.sync {
            MainActor.assumeIsolated {
                Self.dispatch(cmd: cmd, obj: obj, manager: manager)
            }
        }
    }

    @MainActor
    private static func dispatch(cmd: String, obj: [String: Any], manager: SpawnerManager) -> Data {
        switch cmd {
        case "add", "update":
            let id = obj["id"] as? String
            let title = obj["title"] as? String
            let icon = obj["icon"] as? String
            let tint = (obj["tint"] as? String).flatMap { ItemTint(rawValue: $0.lowercased()) }
            let value = obj["value"] as? String
            let ttl = obj["ttl"] as? Double

            // kind: "symbol" (default), "image" (imageBase64 required), or "spacer" (width optional)
            let kind = (obj["kind"] as? String)?.lowercased() ?? "symbol"
            let isSpacer = kind == "spacer"
            let width = obj["width"] as? Double
            let imageIsTemplate = obj["imageTemplate"] as? Bool
            let imageData: Data? = (obj["imageBase64"] as? String).flatMap { Data(base64Encoded: $0) }
            if kind == "image", imageData == nil {
                return encode(["ok": false, "error": "kind 'image' requires a valid base64 imageBase64"])
            }

            if cmd == "update", let id {
                manager.update(
                    id: id, title: title, icon: icon, imageData: imageData, imageIsTemplate: imageIsTemplate,
                    spacerWidth: width.map { CGFloat($0) }, tint: tint, value: value, ttl: ttl
                )
                return encode(["ok": true, "id": id])
            }
            let resultID = manager.spawn(
                id: id, title: title ?? "", icon: icon ?? "", imageData: imageData,
                imageIsTemplate: imageIsTemplate ?? false, isSpacer: isSpacer,
                spacerWidth: width.map { CGFloat($0) } ?? 20, tint: tint ?? .neutral, value: value, ttl: ttl
            )
            return encode(["ok": true, "id": resultID])

        case "remove":
            guard let id = obj["id"] as? String else {
                return encode(["ok": false, "error": "missing id"])
            }
            manager.remove(id: id)
            return encode(["ok": true])

        case "clear":
            manager.removeAll()
            return encode(["ok": true])

        case "list":
            return encode(["ok": true, "items": manager.snapshot()])

        default:
            return encode(["ok": false, "error": "unknown cmd"])
        }
    }

    private static func encode(_ obj: [String: Any]) -> Data {
        (try? JSONSerialization.data(withJSONObject: obj)) ?? Data("{}".utf8)
    }
}
