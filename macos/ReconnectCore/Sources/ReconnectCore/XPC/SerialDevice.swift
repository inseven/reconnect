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

public class SerialDevice: NSObject, Identifiable {

    public var id: String {
        return path
    }

    public override var hash: Int {
        var hasher = Hasher()
        hasher.combine(path)
        hasher.combine(isAvailable)
        hasher.combine(configuration)
        return hasher.finalize()
    }

    public override var debugDescription: String {
        return "{path = '\(path)', isAvailable = \(isAvailable), configuration = \(configuration)}"
    }

    public let path: String
    public let isAvailable: Bool
    public let configuration: SerialDeviceConfiguration

    public init(path: String, isAvailable: Bool, configuration: SerialDeviceConfiguration) {
        self.path = path
        self.isAvailable = isAvailable
        self.configuration = configuration
    }

    public override func isEqual(_ object: Any?) -> Bool {
        guard let object = object as? SerialDevice else {
            return false
        }
        return (object.path == path &&
                object.isAvailable == isAvailable &&
                object.configuration.isEqual(to: configuration))
    }

}

extension SerialDevice {

    public var isUsable: Bool {
        return isAvailable && configuration.isEnabled
    }

}
