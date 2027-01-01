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

import SwiftUI

extension RemoteCommandServicesClient.BatteryStates {
    
    public var systemImage: String {
        switch self {
        case .PSI_BATT_DEAD:
            return "battery.0percent"
        case .PSI_BATT_VERYLOW:
            return "battery.25percent"
        case .PSI_BATT_LOW:
            return "battery.50percent"
        case .PSI_BATT_GOOD:
            return "battery.100percent"
        }
    }
    
    public var localizedDescriptionKey: LocalizedStringKey {
        switch self {
        case .PSI_BATT_DEAD:
            return "Dead"
        case .PSI_BATT_VERYLOW:
            return "Very Low"
        case .PSI_BATT_LOW:
            return "Low"
        case .PSI_BATT_GOOD:
            return "Good"
        }
    }
    
}
