import Foundation
import Network

enum ConnectionStatus: Equatable {
    case active       // ethernet is the primary route
    case inactive     // cable connected but another interface (e.g. Wi-Fi) is routing
    case disconnected // no ethernet interface available
}

struct ThroughputInfo {
    let uploadBytesPerSec: Double
    let downloadBytesPerSec: Double

    static let zero = ThroughputInfo(uploadBytesPerSec: 0, downloadBytesPerSec: 0)

    var uploadFormatted:   String { formatBytesPerSec(uploadBytesPerSec) }
    var downloadFormatted: String { formatBytesPerSec(downloadBytesPerSec) }

    private func formatBytesPerSec(_ bps: Double) -> String {
        switch bps {
        case ..<1_000:
            return "< 1 KB/s"
        case 1_000..<1_000_000:
            return String(format: "%.0f KB/s", bps / 1_000)
        case 1_000_000..<1_000_000_000:
            return String(format: "%.1f MB/s", bps / 1_000_000)
        default:
            return String(format: "%.2f GB/s", bps / 1_000_000_000)
        }
    }
}

class EthernetMonitor {

    /// Called on the main thread whenever status, interfaces, or throughput changes.
    var onUpdate: (() -> Void)?

    private(set) var status:     ConnectionStatus = .disconnected
    private(set) var interfaces: [InterfaceInfo]  = []
    private(set) var throughput: ThroughputInfo   = .zero

    private let monitorQueue = DispatchQueue(label: "com.ethernetstatus.monitor", qos: .utility)

    // Two monitors: one restricted to ethernet (tells us if cable is connected),
    // one unrestricted (tells us which interface is actually routing traffic).
    private var ethernetMonitor: NWPathMonitor?
    private var defaultMonitor:  NWPathMonitor?

    private var ethernetSatisfied:      Bool = false
    private var defaultUsesEthernet:    Bool = false

    private var statsTimer: Timer?
    private var prevBytesIn:  UInt64 = 0
    private var prevBytesOut: UInt64 = 0
    private var prevTime:     Date   = Date()
    private var statsInitialised = false

    // MARK: - Lifecycle

    func start() {
        startEthernetMonitor()
        startDefaultMonitor()
        // Stats timer must be scheduled on the main run loop
        DispatchQueue.main.async { self.startStatsTimer() }
    }

    func stop() {
        ethernetMonitor?.cancel()
        defaultMonitor?.cancel()
        statsTimer?.invalidate()
    }

    // MARK: - Network path monitoring

    private func startEthernetMonitor() {
        let monitor = NWPathMonitor(requiredInterfaceType: .wiredEthernet)
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.ethernetSatisfied = (path.status == .satisfied)
                self?.interfaces = readEthernetInterfaces()
                self?.recalculateStatus()
            }
        }
        monitor.start(queue: monitorQueue)
        ethernetMonitor = monitor
    }

    private func startDefaultMonitor() {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.defaultUsesEthernet = path.usesInterfaceType(.wiredEthernet)
                self?.recalculateStatus()
            }
        }
        monitor.start(queue: monitorQueue)
        defaultMonitor = monitor
    }

    private func recalculateStatus() {
        let newStatus: ConnectionStatus
        if ethernetSatisfied {
            newStatus = defaultUsesEthernet ? .active : .inactive
        } else {
            newStatus = .disconnected
        }

        let changed = newStatus != status
        status = newStatus
        if changed { onUpdate?() }
    }

    // MARK: - Throughput sampling

    private func startStatsTimer() {
        statsTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.sampleThroughput()
        }
    }

    private func sampleThroughput() {
        let current = readEthernetInterfaces()
        guard !current.isEmpty else {
            if throughput.uploadBytesPerSec > 0 || throughput.downloadBytesPerSec > 0 {
                throughput = .zero
                onUpdate?()
            }
            statsInitialised = false
            return
        }

        // Sum across all ethernet interfaces
        let totalIn  = current.reduce(UInt64(0)) { $0 + UInt64($1.bytesReceived) }
        let totalOut = current.reduce(UInt64(0)) { $0 + UInt64($1.bytesSent) }
        let now      = Date()

        if statsInitialised {
            let interval = now.timeIntervalSince(prevTime)
            if interval > 0 {
                // Counters are UInt32 in the kernel — handle 2^32 wrap-around
                let deltaIn  = wrappedDelta32(current: totalIn,  previous: prevBytesIn)
                let deltaOut = wrappedDelta32(current: totalOut, previous: prevBytesOut)

                throughput = ThroughputInfo(
                    uploadBytesPerSec:   Double(deltaOut) / interval,
                    downloadBytesPerSec: Double(deltaIn)  / interval
                )
                onUpdate?()
            }
        } else {
            statsInitialised = true
        }

        prevBytesIn  = totalIn
        prevBytesOut = totalOut
        prevTime     = now
    }

    /// Calculates the delta between two UInt32-range counters stored as UInt64,
    /// correctly handling wrap-around at 2^32.
    private func wrappedDelta32(current: UInt64, previous: UInt64) -> UInt64 {
        let wrapPoint = UInt64(UInt32.max) + 1  // 4,294,967,296
        return current >= previous
            ? current - previous
            : current + wrapPoint - previous
    }
}
