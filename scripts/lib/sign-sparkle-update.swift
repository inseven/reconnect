#!/usr/bin/swift

// Reconnect -- Psion connectivity for macOS
//
// Copyright (C) 2026 Jason Morley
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

// Print the Sparkle EdDSA signature for a signed and notarized app zip.
//
// Usage: sign-sparkle-update.swift Reconnect-<version>-<build>.zip
//
// SPARKLE_PRIVATE_KEY_BASE64 is the base64-encoded contents of the private key file exported by Sparkle's generate_keys.

import CryptoKit
import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

// Read a file from the zip without extracting anything to disk.
func contents(of path: String, inZip zipPath: String) throws -> Data {
    let process = Process()
    let output = Pipe()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
    process.arguments = ["-p", zipPath, path]
    process.environment = [:]
    process.standardOutput = output
    try process.run()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else {
        fail("Unable to read '\(path)' from '\(zipPath)'.")
    }
    return data
}

// Sparkle's key file is itself base64, so there are two layers to decode.
func decodePrivateKey(_ value: String) -> Data? {
    guard let file = Data(base64Encoded: value, options: .ignoreUnknownCharacters) else {
        return nil
    }
    return Data(base64Encoded: file, options: .ignoreUnknownCharacters)
}

guard CommandLine.arguments.count == 2 else {
    fail("Usage: sign-sparkle-update.swift <zip>")
}
let zipPath = CommandLine.arguments[1]

// Take the key out of the environment before running anything else.
guard let encodedPrivateKey = ProcessInfo.processInfo.environment["SPARKLE_PRIVATE_KEY_BASE64"] else {
    fail("SPARKLE_PRIVATE_KEY_BASE64 is not set.")
}
unsetenv("SPARKLE_PRIVATE_KEY_BASE64")

guard let privateKeyData = decodePrivateKey(encodedPrivateKey),
      let privateKey = try? Curve25519.Signing.PrivateKey(rawRepresentation: privateKeyData)
else {
    fail("SPARKLE_PRIVATE_KEY_BASE64 is not a valid key.")
}

do {
    let infoPlist = try contents(of: "Reconnect.app/Contents/Info.plist", inZip: zipPath)
    guard let info = try PropertyListSerialization.propertyList(from: infoPlist, format: nil) as? [String: Any],
          let encodedPublicKey = info["SUPublicEDKey"] as? String,
          let publicKeyData = Data(base64Encoded: encodedPublicKey)
    else {
        fail("Unable to find SUPublicEDKey in the app.")
    }
    let publicKey = try Curve25519.Signing.PublicKey(rawRepresentation: publicKeyData)

    let zip = try Data(contentsOf: URL(fileURLWithPath: zipPath))
    let signature = try privateKey.signature(for: zip)

    // Check against the key in the app, as that's what Sparkle will use.
    guard publicKey.isValidSignature(signature, for: zip) else {
        fail("The private key doesn't match the public key in the app.")
    }

    print(signature.base64EncodedString())
} catch {
    fail(error.localizedDescription)
}
