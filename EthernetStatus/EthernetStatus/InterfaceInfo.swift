import Foundation
import Darwin

struct InterfaceInfo {
    let name: String
    let ipv4: String?
    let ipv6: String?
    let mac: String?
    let linkSpeed: UInt32      // bits per second (UInt32 from if_data.ifi_baudrate)
    let bytesReceived: UInt32  // total bytes since boot, wraps at 2^32
    let bytesSent: UInt32      // total bytes since boot, wraps at 2^32

    var linkSpeedDescription: String {
        guard linkSpeed > 0 else { return "Unknown" }
        let bps = Double(linkSpeed)
        if bps >= 1e9 {
            let v = bps / 1e9
            return v.truncatingRemainder(dividingBy: 1) == 0
                ? String(format: "%.0f Gbps", v)
                : String(format: "%.2f Gbps", v)
        } else if bps >= 1e6 {
            let v = bps / 1e6
            return v.truncatingRemainder(dividingBy: 1) == 0
                ? String(format: "%.0f Mbps", v)
                : String(format: "%.1f Mbps", v)
        } else {
            return String(format: "%.0f Kbps", bps / 1e3)
        }
    }
}

/// Reads all physical ethernet interfaces using getifaddrs().
/// Returns one InterfaceInfo per ethernet interface found.
func readEthernetInterfaces() -> [InterfaceInfo] {
    var ifaddrPtr: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&ifaddrPtr) == 0, let base = ifaddrPtr else { return [] }
    defer { freeifaddrs(ifaddrPtr) }

    var ipv4Map:     [String: String] = [:]
    var ipv6Map:     [String: String] = [:]
    var macMap:      [String: String] = [:]
    var speedMap:    [String: UInt32] = [:]
    var bytesInMap:  [String: UInt32] = [:]
    var bytesOutMap: [String: UInt32] = [:]
    var ethernetNames: [String] = []

    var ptr: UnsafeMutablePointer<ifaddrs>? = base
    while let current = ptr {
        defer { ptr = current.pointee.ifa_next }

        guard let addrPtr = current.pointee.ifa_addr else { continue }
        let name = String(cString: current.pointee.ifa_name)
        let family = Int32(addrPtr.pointee.sa_family)

        switch family {

        case AF_INET:
            var buf = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(addrPtr, socklen_t(addrPtr.pointee.sa_len),
                           &buf, socklen_t(buf.count), nil, 0, NI_NUMERICHOST) == 0 {
                ipv4Map[name] = String(cString: buf)
            }

        case AF_INET6:
            var buf = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(addrPtr, socklen_t(addrPtr.pointee.sa_len),
                           &buf, socklen_t(buf.count), nil, 0, NI_NUMERICHOST) == 0 {
                let ip = String(cString: buf)
                // Skip loopback; prefer link-local (fe80) over global addresses
                if ip != "::1" && (ipv6Map[name] == nil || ip.hasPrefix("fe80")) {
                    // Strip zone ID suffix (e.g. %en0) that getnameinfo appends
                    ipv6Map[name] = ip.components(separatedBy: "%").first ?? ip
                }
            }

        case AF_LINK:
            // Extract MAC address.
            // sockaddr_dl layout: 8 bytes of fixed fields, then sdl_data[]
            // MAC bytes start at sdl_data[sdl_nlen], i.e. offset 8 + sdl_nlen
            addrPtr.withMemoryRebound(to: sockaddr_dl.self, capacity: 1) { dlPtr in
                let sdl = dlPtr.pointee
                if sdl.sdl_alen == 6 {
                    let macStart = UnsafeRawPointer(dlPtr)
                        .advanced(by: 8 + Int(sdl.sdl_nlen))
                        .assumingMemoryBound(to: UInt8.self)
                    let addr = (0..<6).map { String(format: "%02x", macStart[$0]) }
                        .joined(separator: ":")
                    if addr != "00:00:00:00:00:00" {
                        macMap[name] = addr
                    }
                }
            }

            // Extract link speed and byte counters from ifa_data (points to if_data).
            if let rawData = current.pointee.ifa_data {
                let d = rawData.assumingMemoryBound(to: if_data.self).pointee
                speedMap[name]    = d.ifi_baudrate
                bytesInMap[name]  = d.ifi_ibytes
                bytesOutMap[name] = d.ifi_obytes
                // IFT_ETHER = 0x06 per <net/if_types.h> — physical ethernet
                if d.ifi_type == 0x06 && !name.hasPrefix("lo") {
                    if !ethernetNames.contains(name) {
                        ethernetNames.append(name)
                    }
                }
            }

        default:
            break
        }
    }

    return ethernetNames.compactMap { name in
        guard macMap[name] != nil else { return nil }  // skip virtual/software interfaces
        return InterfaceInfo(
            name:          name,
            ipv4:          ipv4Map[name],
            ipv6:          ipv6Map[name],
            mac:           macMap[name],
            linkSpeed:     speedMap[name]    ?? 0,
            bytesReceived: bytesInMap[name]  ?? 0,
            bytesSent:     bytesOutMap[name] ?? 0
        )
    }
}
