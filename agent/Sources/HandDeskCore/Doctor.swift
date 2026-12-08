import Foundation

/// Filled in by the release workflow from the tag's commit; a local build says "unknown".
public let agentCommit = "unknown"

/// `handdesk doctor`: one markdown report a person can paste into an issue. It reads local facts only and sends nothing.
/// The text is redacted as a whole before it is printed, so a path, a URL or a setting that carries a secret cannot leak
/// even if a check forgets to hold it back; settings are listed by name and whether they are set, never by value.
public struct DoctorCheck: Equatable {
    public var name: String
    public var ok: Bool
    public var detail: String
    public init(name: String, ok: Bool, detail: String) { self.name = name; self.ok = ok; self.detail = detail }
}

/// What the app target learned about this Mac; the report is built from these, so tests can plant any value.
public struct DoctorFacts {
    public var version = agentVersion
    public var commit = agentCommit
    public var osVersion = ""
    public var arch = ""
    public var runtime = ""
    public var home = ""
    public var environment: [String: String] = [:]
    public var screenRecording = false
    public var accessibility = false
    public var displays: [String] = []
    public var virtualDisplays = false
    public var webRoot = ""
    public var webPresent = false
    public var adbPath: String?
    /// Presence of the files the agent keeps, by label.
    public var files: [(label: String, present: Bool)] = []
    public init() {}
}

public enum Doctor {
    /// Environment variables the agent reads; only whether each is set is reported.
    public static let environmentNames = ["HANDDESK_P12_PASSWORD"]

    public static func runChecks(_ f: DoctorFacts) -> [DoctorCheck] {
        [
            DoctorCheck(name: "Screen Recording permission", ok: f.screenRecording,
                        detail: f.screenRecording ? "granted" : "not granted (System Settings > Privacy & Security > Screen Recording)"),
            DoctorCheck(name: "Accessibility permission", ok: f.accessibility,
                        detail: f.accessibility ? "granted" : "not granted (System Settings > Privacy & Security > Accessibility)"),
            DoctorCheck(name: "Displays", ok: !f.displays.isEmpty,
                        detail: f.displays.isEmpty ? "no active display" : f.displays.joined(separator: ", ")),
            DoctorCheck(name: "Web page", ok: f.webPresent,
                        detail: f.webPresent ? "found at \(f.webRoot)" : "no index.html at \(f.webRoot) (pass --web DIR to start)"),
            DoctorCheck(name: "Virtual displays", ok: true,
                        detail: f.virtualDisplays ? "available (private CoreGraphics API present)" : "not available on this macOS"),
            DoctorCheck(name: "adb", ok: true,
                        detail: f.adbPath != nil ? "found at \(f.adbPath!)" : "not found (only the USB route to the Quest needs it)"),
        ]
    }

    public static func exitCode(_ checks: [DoctorCheck]) -> Int32 { checks.allSatisfy(\.ok) ? 0 : 1 }

    public static func render(_ f: DoctorFacts) -> (text: String, exitCode: Int32) {
        let results = runChecks(f)
        var out = "## handdesk doctor\n\n"
        out += "### Tool\n- name: handdesk\n- version: \(f.version)\n- commit: \(f.commit)\n\n"
        out += "### Platform\n- os: \(f.osVersion)\n- arch: \(f.arch)\n- runtime: \(f.runtime)\n\n"
        out += "### Configuration\n"
        for name in environmentNames {
            out += "- \(name) (environment): \((f.environment[name] ?? "").isEmpty ? "not set" : "set")\n"
        }
        for file in f.files { out += "- \(file.label): \(file.present ? "set" : "not set")\n" }
        out += "\n### Checks\n"
        for c in results { out += "- \(c.name): \(c.ok ? "ok" : "fail"), \(c.detail)\n" }
        return (Redact.text(out, home: f.home), exitCode(results))
    }
}

public enum Redact {
    private static let rules: [(pattern: String, template: String)] = [
        // user:password@ inside a URL
        (#"([A-Za-z][A-Za-z0-9+.\-]*://)[^/\s@]+@"#, "$1<redacted>@"),
        // well-known token prefixes, JWTs, Authorization values
        (#"(?i)\b(?:gh[pousr]_|github_pat_|glpat-|xox[abprs]-|sk-|pk-|npm_|AKIA|ASIA)[A-Za-z0-9_\-]{8,}"#, "<redacted-token>"),
        (#"\beyJ[A-Za-z0-9_\-]{5,}\.[A-Za-z0-9_\-]{5,}(?:\.[A-Za-z0-9_\-]*)?"#, "<redacted-token>"),
        (#"(?i)\b(bearer|basic)\s+[A-Za-z0-9._~+/=\-]{8,}"#, "$1 <redacted>"),
        // name=value and "name": "value" where the name says it is a secret
        (#"(?i)\b([A-Za-z0-9_.\-]*(?:token|secret|passw(?:or)?d|api[_\-]?key|auth|credential|private[_\-]?key)[A-Za-z0-9_.\-]*)=[^\s,;&]+"#, "$1=<redacted>"),
        (#"(?i)"([^"]*(?:token|secret|passw(?:or)?d|api[_\-]?key|auth|credential|private[_\-]?key)[^"]*)"\s*:\s*"[^"]*""#, "\"$1\": \"<redacted>\""),
        // private, tailnet (100.64.0.0/10) and link-local addresses
        (#"\b(?:10\.\d{1,3}|192\.168|172\.(?:1[6-9]|2\d|3[01])|100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])|169\.254)\.\d{1,3}\.\d{1,3}\b"#, "<private-ip>"),
        (#"(?i)\b(?:fd[0-9a-f]{2}|fe80)(?::[0-9a-f]{0,4}){2,7}"#, "<private-ip>"),
        // names that only resolve on a private network
        (#"(?i)\b(?:[a-z0-9\-]+\.)+(?:lab|ts\.net|local|lan|internal|home\.arpa|corp|intranet|localdomain)\b"#, "<private-host>"),
        // anything else that is long and token-shaped (the pairing token is 32 hex characters)
        (#"\b[A-Za-z0-9_\-]{24,}\b"#, "<redacted>"),
    ]

    public static func text(_ s: String, home: String) -> String {
        var t = s
        if home.count > 1 { t = t.replacingOccurrences(of: home, with: "~") }
        for r in rules { t = t.replacingOccurrences(of: r.pattern, with: r.template, options: .regularExpression) }
        return t
    }
}
