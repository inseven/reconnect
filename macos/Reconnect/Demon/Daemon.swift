// Reconnect -- Psion connectivity for macOS
//
// Copyright (C) 2024-2026 Jason Morley
//
// This program is free software; you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation; either version 2 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program; if not, write to the Free Software
// Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA  02111-1307, USA.

import Foundation
import os

import Interact

import ReconnectCore

// Callbacks on main.
@MainActor protocol DaemonDelegate: NSObject {
    
    func daemon(_ daemon: Daemon, setSerialDevices devices: [SerialDevice])
    func deviceDidConnect(_ connectionDetails: DeviceConnectionDetails)
    func deviceDidDisconnect(_ connectionDetails: DeviceConnectionDetails)
    
}

@MainActor
class Daemon: NSObject {

    enum SettingsKey: String {
        case knownDevices
    }
    
    weak var delegate: (any DaemonDelegate)? = nil

    private let logger = Logger(subsystem: "Reconnect", category: "Daemon")
    private let settings = KeyedDefaults<SettingsKey>()
    private let serialDeviceMonitor = SerialDeviceMonitor()
    private let sessionManager = SessionManager()

    // Dynamic property generating an array of SerialDevice instances that represent the union of available and
    // previously enabled devices. Intended as a convenience for updating connected clients.
    private var serialDevices: [SerialDevice] {
        return Set(knownSerialDevices.keys)
            .union(connectedSerialDevices)
            .sorted()
            .map { path in
                return SerialDevice(path: path,
                                    isAvailable: connectedSerialDevices.contains(path),
                                    configuration: knownSerialDevices[path] ?? SerialDeviceConfiguration())
            }
    }

    // Synchronized on main thread.
    private var count: Int = 0
    private var connectedSerialDevices: Set<String> = []
    private var knownSerialDevices: [String: SerialDeviceConfiguration] = [:] {
        didSet {
            do {
                try settings.set(codable: knownSerialDevices, forKey: .knownDevices)
            } catch {
                logger.error("Failed to save known serial devices with error \(error).")
            }
        }
    }
    private var connectedDevices: Set<DeviceConnectionDetails> = []

    override init() {
        super.init()
        serialDeviceMonitor.delegate = self
        sessionManager.delegate = self
        do {
            knownSerialDevices = try settings.codable(forKey: .knownDevices, default: [:])
        } catch {
            logger.error("Failed to load known serial devices with error \(error).")
            knownSerialDevices = [:]
        }
    }

    func start() {
        logger.notice("Starting...")
        serialDeviceMonitor.start()
    }

    fileprivate func updateConnectedSerialDevices() {
        dispatchPrecondition(condition: .onQueue(.main))
        DispatchQueue.main.async { [delegate, serialDevices] in
            delegate?.daemon(self, setSerialDevices: serialDevices)
        }
    }

    fileprivate func reconfigureSessionManager() {
        dispatchPrecondition(condition: .onQueue(.main))

        let activeDeviceConfigurations = self.knownSerialDevices
            .compactMap { path, configuration -> NCP.DeviceConfiguration? in
                guard configuration.isEnabled else {  // Remove disabled devices.
                    return nil
                }
                return NCP.DeviceConfiguration(path: path, baudRate: configuration.baudRate)
            }
            .filter { configuration in
                return self.connectedSerialDevices.contains(configuration.path)
            }

        sessionManager.update(activeDeviceConfigurations)
    }
    
    func configureSerialDevice(path: String, configuration: SerialDeviceConfiguration) {
        dispatchPrecondition(condition: .onQueue(.main))
        logger.notice("Configure serial device (path = '\(path)', configuration = \(configuration))...")
        DispatchQueue.main.async {
            self.knownSerialDevices[path] = configuration
            self.reconfigureSessionManager()
            self.updateConnectedSerialDevices()
        }
    }

}

extension Daemon: SerialDeviceMonitorDelegate {

    func serialDeviceMonitor(serialDeviceMonitor: SerialDeviceMonitor, didAddDevices devices: [String]) {
        dispatchPrecondition(condition: .onQueue(.main))
        for device in devices {
            logger.notice("Serial device added '\(device)'.")
            connectedSerialDevices.insert(device)
        }
        reconfigureSessionManager()
        updateConnectedSerialDevices()
    }

    func serialDeviceMonitor(serialDeviceMonitor: SerialDeviceMonitor, didRemoveDevices devices: [String]) {
        dispatchPrecondition(condition: .onQueue(.main))
        for device in devices {
            logger.notice("Serial device removed '\(device)'")
            connectedSerialDevices.remove(device)
        }
        reconfigureSessionManager()
        updateConnectedSerialDevices()
    }

}

extension Daemon: NCPDelegate {

    func ncp(_ ncp: NCP, didChangeConnectionState isConnected: Bool, protocolVersion: Int32) {
        dispatchPrecondition(condition: .onQueue(.main))
        // Right now it connections and disconnections don't seem to be perfectly matched so we explicitly gate these
        // on our internal state to ensure we give clients matched pairs of events.
        if isConnected {
            logger.notice("Device connected on port \(ncp.port).")
            guard !connectedDevices.contains(where: { $0.port == ncp.port }) else {
                return
            }
            let connectionDetails = DeviceConnectionDetails(port: ncp.port, protocolVersion: protocolVersion)
            connectedDevices.insert(connectionDetails)
            let count = connectedDevices.count
            logger.notice("\(count) connected devices")
            DispatchQueue.main.async { [delegate] in
                delegate?.deviceDidConnect(connectionDetails)
            }
        } else {
            logger.notice("Device disconnected on port \(ncp.port).")
            guard let connectionDetails = connectedDevices.first(where: { $0.port == ncp.port }) else {
                return
            }
            connectedDevices.remove(connectionDetails)
            let count = connectedDevices.count
            logger.notice("\(count) connected devices")
            DispatchQueue.main.async { [delegate] in
                delegate?.deviceDidDisconnect(connectionDetails)
            }
        }
    }

}
