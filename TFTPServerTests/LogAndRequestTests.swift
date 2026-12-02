// TFTP Server — a native macOS GUI for the built-in TFTP service.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import XCTest
@testable import TFTPServer

final class LogAndRequestTests: XCTestCase {
    func testRecognizesLogStreamPreamble() {
        XCTAssertTrue(LogStreamMonitor.isPreamble(#"Filtering the log data using "process == "tftpd"""#))
        XCTAssertTrue(LogStreamMonitor.isPreamble("Timestamp               Ty Process[PID:TID]"))
    }

    func testRealTftpdLinesAreNotPreamble() {
        XCTAssertFalse(LogStreamMonitor.isPreamble("2026-09-08 13:49:06.276 I  tftpd[60472:711a1] Filename: 'huge_1gb.bin'"))
    }

    func testExportLineContainsSourceAndMessage() {
        let entry = LogEntry(date: Date(), source: .application, message: "Server started")
        XCTAssertTrue(entry.exportLine.contains("[App] Server started"))
    }

    func testPubliclyReadableDetectsOthersReadBit() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("perm-\(UUID().uuidString).bin")
        try Data([1]).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let service = FileSystemService()

        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: url.path)
        XCTAssertTrue(service.isPubliclyReadable(at: url))

        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        XCTAssertFalse(service.isPubliclyReadable(at: url))

        XCTAssertFalse(service.isPubliclyReadable(at: url.appendingPathComponent("missing")))
    }
}

final class ClientIPTimestampTests: XCTestCase {
    func testParsesTimestampOnReferenceDay() throws {
        let reference = Calendar.current.date(bySettingHour: 20, minute: 53, second: 10, of: Date())!
        let parsed = try XCTUnwrap(ClientIPCaptureService.timestamp(
            of: "20:53:09.500000 IP 10.0.0.5.1234 > 10.0.0.1.69: UDP, length 20", near: reference))
        XCTAssertEqual(parsed.timeIntervalSince(reference), -0.5, accuracy: 0.01)
    }

    func testHandlesMidnightWrap() throws {
        let reference = Calendar.current.date(bySettingHour: 0, minute: 0, second: 1, of: Date())!
        let parsed = try XCTUnwrap(ClientIPCaptureService.timestamp(
            of: "23:59:59.000000 IP 10.0.0.5.1234 > 10.0.0.1.69: UDP, length 20", near: reference))
        XCTAssertEqual(parsed.timeIntervalSince(reference), -2, accuracy: 0.01)
    }

    func testRejectsLinesWithoutTimestamp() {
        XCTAssertNil(ClientIPCaptureService.timestamp(of: "listening on any", near: Date()))
    }
}

final class CaptureDedupTests: XCTestCase {
    func testKeepsSeparateRequestsWithIdenticalContent() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("dedup-\(UUID().uuidString).log").path
        defer { try? FileManager.default.removeItem(atPath: path) }
        try """
        10:00:00.000000 IP 127.0.0.1.5000 > 127.0.0.1.69: UDP, length 70
        10:00:00.000015 IP 127.0.0.1.5000 > 127.0.0.1.69: UDP, length 70
        10:00:01.500000 IP 127.0.0.1.5000 > 127.0.0.1.69: UDP, length 70
        """.write(toFile: path, atomically: true, encoding: .utf8)
        XCTAssertEqual(ClientIPCaptureService.readCapturedLines(path: path).count, 2)
    }
}
