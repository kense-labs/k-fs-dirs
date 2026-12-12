namespace fs_dirs;
import std;
import os;
fn dirs_diagnostic(rc: i64) -> const u8[:] { if rc == 0 { return "ok"; } if rc == 1 { return "invalid component"; } if rc == 2 { return "unsupported directory"; } if rc == 3 { return "unsafe path"; } return "directory creation failed"; }
fn component(s: const u8[:]) -> bool {
    if s.len == 0 || s.len > 255 || s == "." || s == ".." { return false; }
    for c in s { if c < 32 || c == 47 || c == 92 || c == 127 { return false; } } return true;
}
// Caller supplies a trusted home directory. Resolve one of the four per-user directory classes.
fn resolve_dir(home: const u8[:], app: const u8[:], kind: const u8[:], mac: bool, create: bool, out: u8[>..]&) -> i64 {
    if !component(app) { return 1; }
    let kinds = ["config", "data", "cache", "state"]; let posix = [".config", ".local/share", ".cache", ".local/state"];
    let apple = ["Library/Preferences", "Library/Application Support", "Library/Caches", "Library/Logs"];
    var slot = -1; for i in 4 { if kind == kinds[i] { slot = i; } }
    if slot < 0 { return 2; }
    if home.len == 0 || contains(home, 0) || stat_kind(home, false) != 2 { return 3; }
    let relative = if mac { apple[slot] } else { posix[slot] };
    let suffix = str(relative, "/", app); var path = str(""); if !realpath(home, path) { return 3; }
    var made: i64[3] = [0; 3]; var count = 0; var rc = 0;
    var start = 0; for i in suffix.len + 1 {
        if i != suffix.len && suffix[i] != 47 { continue; }
        if path.len != 1 { path.push(47); } path.append(suffix[start..i]); start = i + 1;
        let mode = stat_kind(path, false);
        if mode == 2 { continue; }
        if mode != 0 { rc = 3; break; }
        if create {
            if !make_dir(path) || stat_kind(path, false) != 2 { rc = 4; break; }
            made[count] = path.len; count += 1;
        }
    }
    if rc != 0 {
        while count > 0 { count -= 1; delete_dir(path[0..made[count]]); } return rc;
    }
    out.append(path); return 0;
}
