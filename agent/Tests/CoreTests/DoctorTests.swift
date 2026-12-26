import Foundation
import HandDeskCore

final class DoctorTests {
    static let planted = [
        "planted-p12-password-1f9a", "ghp_PlantedGithubToken1234567890", "sk-plantedOpenAiKey0987654321",
        "planted-person", "100.101.102.101", "10.20.30.40", "192.168.7.8", "mac.tail1234.ts.net", "shelfbox.lab",
        "planted-pass", "0123456789abcdef0123456789abcdef",
    ]

    func factsWithEverythingPlanted() -> DoctorFacts {
        var f = DoctorFacts()
        f.osVersion = "Version 14.5 (Build 23F79)"; f.arch = "arm64"; f.runtime = "Swift 5.10"
        f.home = "/Users/planted-person"
        f.environment = ["HANDDESK_P12_PASSWORD": "planted-p12-password-1f9a", "GH_TOKEN": "ghp_PlantedGithubToken1234567890",
                         "OPENAI_API_KEY": "sk-plantedOpenAiKey0987654321"]
        f.displays = ["Main display 1512x982 at 100.101.102.101", "mac.tail1234.ts.net 10.20.30.40"]
        f.webRoot = "/Users/planted-person/www?token=0123456789abcdef0123456789abcdef"
        f.webPresent = true
        f.adbPath = "https://planted-user:planted-pass@shelfbox.lab/adb on 192.168.7.8"
        f.files = [("pairing token file", true)]
        return f
    }

    func testPlantedSecretsNeverAppearInTheReport() {
        let text = Doctor.render(factsWithEverythingPlanted()).text
        for secret in Self.planted { if text.contains(secret) { XCTFail("leaked \(secret) in:\n\(text)") } }
        XCTAssertTrue(text.contains("~"))
    }

    func testReportHasEverySectionAndNamesOnlyForSettings() {
        let text = Doctor.render(factsWithEverythingPlanted()).text
        for h in ["### Tool", "### Platform", "### Configuration", "### Checks"] { XCTAssertTrue(text.contains(h), h) }
        XCTAssertTrue(text.contains("- HANDDESK_P12_PASSWORD (environment): set"))
        XCTAssertTrue(text.contains("- pairing token file: set"))
        XCTAssertTrue(text.contains("- version: \(agentVersion)"))
        XCTAssertTrue(Doctor.render(DoctorFacts()).text.contains("HANDDESK_P12_PASSWORD (environment): not set"))
    }

    func testExitCodeIsOneWhenACheckFailsAndZeroWhenAllPass() {
        var f = DoctorFacts()
        f.screenRecording = true; f.accessibility = true; f.displays = ["Main display 1x1"]; f.webPresent = true
        XCTAssertEqual(Doctor.render(f).exitCode, 0)
        let mutations: [(inout DoctorFacts) -> Void] = [{ $0.screenRecording = false }, { $0.accessibility = false },
                                                        { $0.displays = [] }, { $0.webPresent = false }]
        for mutate in mutations {
            var broken = f
            mutate(&broken)
            XCTAssertEqual(Doctor.render(broken).exitCode, 1)
            XCTAssertTrue(Doctor.render(broken).text.contains(": fail,"))
        }
    }

    func testRedactionRules() {
        XCTAssertEqual(Redact.text("/Users/a/x", home: "/Users/a"), "~/x")
        XCTAssertEqual(Redact.text("https://u:p@example.com/a", home: ""), "https://<redacted>@example.com/a")
        XCTAssertEqual(Redact.text("Authorization: Bearer abcdef123456", home: ""), "Authorization: Bearer <redacted>")
        XCTAssertEqual(Redact.text("PASSWORD=hunter2", home: ""), "PASSWORD=<redacted>")
        XCTAssertEqual(Redact.text("{\"api_key\": \"abc\"}", home: ""), "{\"api_key\": \"<redacted>\"}")
        XCTAssertEqual(Redact.text("172.16.0.1 172.32.0.1 100.63.0.1 100.127.0.1 8.8.8.8", home: ""),
                       "<private-ip> 172.32.0.1 100.63.0.1 <private-ip> 8.8.8.8")
        XCTAssertEqual(Redact.text("a.b.ts.net x.lab x.example.com", home: ""), "<private-host> <private-host> x.example.com")
        XCTAssertEqual(Redact.text("fd7a:115c:a1e0::1 fe80::1", home: ""), "<private-ip> <private-ip>")
        XCTAssertEqual(Redact.text("deadbeefdeadbeefdeadbeefdeadbeef", home: ""), "<redacted>")
        XCTAssertEqual(Redact.text("version 0.4.1 (abc1234) macOS 14.5", home: ""), "version 0.4.1 (abc1234) macOS 14.5")
    }
}
