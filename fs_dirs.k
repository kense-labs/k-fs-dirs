namespace fs_dirs;
import std;
import os;
inline fn dirs_diagnostic(rc: i64) -> const u8[:] { if rc == 0 { return "ok"; } if rc == 1 { return "invalid component"; } if rc == 2 { return "unsupported directory"; } if rc == 3 { return "unsafe path"; } return "directory creation failed"; }
inline fn component(s: const u8[:]) -> bool {
    if s.len == 0 || s.len > 255 || s == "." || s == ".." { return false; }
    for c in s { if c < 32 || c == 47 || c == 92 || c == 127 { return false; } } return true;
}
// Caller supplies a trusted home directory. Resolve one of the four per-user directory classes.
inline fn resolve_dir(home: const u8[:], app: const u8[:], kind: const u8[:], mac: bool, create: bool, out: u8[>..]&) -> i64 {
    if !component(app) { return 1; }
    let kinds = ["config", "data", "cache", "state"]; let posix = [".config", ".local/share", ".cache", ".local/state"];
    let apple = ["Library/Preferences", "Library/Application Support", "Library/Caches", "Library/Logs"];
    var slot = -1; for i in 4 { if kind == kinds[i] { slot = i; } }
    if slot < 0 || slot >= 4 { return 2; }
    if home.len == 0 || contains(home, 0) || stat_kind(home, false) != 2 { return 3; }
    let relative = if mac { apple[slot] } else { posix[slot] };
    let suffix = str(relative, "/", app); var path = str(""); if !realpath(home, path) { return 3; }
    var made: i64[3] = [0; 3]; var count = 0; var rc = 0;
    var start = 0; for i in suffix.len + 1 {
        if i != suffix.len && suffix[i] != 47 { continue; }
        if path.len != 1 { path.push(47); }
        let st = start;
        if st >= 0 && st <= i && i <= suffix.len { path.append(suffix[st..i]); }
        start = i + 1;
        let mode = stat_kind(path, false);
        if mode == 2 { continue; }
        if mode != 0 { rc = 3; break; }
        if create {
            if !make_dir(path) || stat_kind(path, false) != 2 { rc = 4; break; }
            if count >= 0 && count < 3 { made[count] = path.len; } count += 1;
        }
    }
    if rc != 0 {
        while count > 0 { count -= 1; let m = if count < 3 { made[count] } else { 0 }; if m >= 0 && m <= path.len { delete_dir(path[0..m]); } } return rc;
    }
    out.append(path); return 0;
}

// ---- spf13/afero-compatible MemFs & BasePathFs chroot path jail ----

struct MemEntry {
    path:   u8[..256]  = "",
    is_dir: bool       = false,
    mode:   i32        = 420,
    data:   u8[..4096] = "",
}

struct MemFs {
    root:      u8[..128]     = "/",
    cap_files: i64           = 64,
    entries:   MemEntry[>..] = [],
}

inline fn memfs_clean_path(base: const u8[:], rel: const u8[:], out: u8[>..]&) -> bool {
    if base.len == 0 || base[0] != '/' || base.len > 128 || rel.len > 256 { return false; }
    for c in base { if c < 32 || c == 92 || c == 127 { return false; } }
    for c in rel { if c < 32 || c == 92 || c == 127 { return false; } }
    var tmp: u8[>..] = [];
    var blen = base.len;
    while blen > 1 && base[blen - 1] == '/' { blen -= 1; }
    if blen > 1 { tmp.append(base[0..blen]); }
    let root_len = tmp.len;
    var depth: i64 = 0;
    var pos: i64 = 0;
    let rn = rel.len;
    while pos < rn {
        while pos < rn && rel[pos] == '/' { pos += 1; }
        if pos >= rn { break; }
        var end = pos;
        while end < rn && rel[end] != '/' { end += 1; }
        let seg_len = end - pos;
        if seg_len == 1 && rel[pos] == '.' {
            pos = end;
            continue;
        }
        if seg_len == 2 && rel[pos] == '.' && rel[pos + 1] == '.' {
            if depth == 0 { return false; }
            depth -= 1;
            var k = tmp.len - 1;
            while k > root_len && tmp[k] != '/' { k -= 1; }
            tmp.resize(k);
            pos = end;
            continue;
        }
        if depth >= 32 || seg_len > 255 { return false; }
        tmp.push('/');
        tmp.append(rel[pos..end]);
        depth += 1;
        pos = end;
    }
    if tmp.len == 0 { tmp.push('/'); }
    if tmp.len > 256 { return false; }
    out.clear();
    out.append(tmp[..]);
    return true;
}

inline fn memfs_find(fs: const MemFs&, full: const u8[:]) -> i64 {
    for i in fs.entries.len {
        if fs.entries[i].path[..] == full { return i; }
    }
    return -1;
}

inline fn memfs_stat(fs: const MemFs&, path: const u8[:]) -> i32 {
    var full: u8[>..] = [];
    if !memfs_clean_path(fs.root[..], path, full) { return -1; }
    if full[..] == fs.root[..] || full[..] == "/" { return 2; }
    let idx = memfs_find(fs, full[..]);
    if idx < 0 || idx >= fs.entries.len { return 0; }
    return if fs.entries[idx].is_dir { 2 } else { 1 };
}

inline fn memfs_mkdir(fs: MemFs&, path: const u8[:], mode: i32) -> i64 {
    if mode <= 0 || mode > 511 { return 1; }
    var full: u8[>..] = [];
    if !memfs_clean_path(fs.root[..], path, full) { return 3; }
    if full[..] == fs.root[..] || full[..] == "/" { return 0; }
    let idx = memfs_find(fs, full[..]);
    if idx >= 0 && idx < fs.entries.len {
        return if fs.entries[idx].is_dir { 0 } else { 3 };
    }
    if fs.entries.len >= fs.cap_files { return 4; }
    fs.entries.push(MemEntry { path: full[..], is_dir: true, mode: mode, data: "" });
    return 0;
}

inline fn memfs_write(fs: MemFs&, path: const u8[:], data: const u8[:], mode: i32) -> i64 {
    if mode <= 0 || mode > 511 || data.len > 4096 { return 1; }
    var full: u8[>..] = [];
    if !memfs_clean_path(fs.root[..], path, full) { return 3; }
    if full[..] == fs.root[..] || full[..] == "/" { return 3; }
    let idx = memfs_find(fs, full[..]);
    if idx >= 0 && idx < fs.entries.len {
        if fs.entries[idx].is_dir { return 3; }
        fs.entries[idx].data = data;
        fs.entries[idx].mode = mode;
        return 0;
    }
    if fs.entries.len >= fs.cap_files { return 4; }
    fs.entries.push(MemEntry { path: full[..], is_dir: false, mode: mode, data: data });
    return 0;
}

inline fn memfs_read(fs: const MemFs&, path: const u8[:], out: u8[>..]&) -> i64 {
    var full: u8[>..] = [];
    if !memfs_clean_path(fs.root[..], path, full) { return 3; }
    let idx = memfs_find(fs, full[..]);
    if idx < 0 || idx >= fs.entries.len || fs.entries[idx].is_dir { return 2; }
    out.clear();
    out.append(fs.entries[idx].data[..]);
    return 0;
}

inline fn memfs_remove(fs: MemFs&, path: const u8[:]) -> i64 {
    var full: u8[>..] = [];
    if !memfs_clean_path(fs.root[..], path, full) { return 3; }
    if full[..] == fs.root[..] || full[..] == "/" { return 3; }
    let idx = memfs_find(fs, full[..]);
    if idx < 0 || idx >= fs.entries.len { return 2; }
    if fs.entries[idx].is_dir {
        var prefix = str(full[..], "/");
        for i in fs.entries.len {
            if i != idx && starts_with(fs.entries[i].path[..], prefix[..]) { return 4; }
        }
    }
    if idx < fs.entries.len - 1 {
        fs.entries[idx] = fs.entries[fs.entries.len - 1];
    }
    fs.entries.pop();
    return 0;
}

inline fn memfs_exists(fs: const MemFs&, path: const u8[:]) -> bool {
    return memfs_stat(fs, path) > 0;
}

inline fn memfs_count(fs: const MemFs&) -> i64 {
    return fs.entries.len;
}

inline fn memfs_list(fs: const MemFs&, dir: const u8[:], out: u8[>..]&) -> i64 {
    var full: u8[>..] = [];
    if !memfs_clean_path(fs.root[..], dir, full) { return 3; }
    var prefix: u8[>..] = [];
    prefix.append(full[..]);
    if prefix.len == 0 || prefix[prefix.len - 1] != '/' { prefix.push('/'); }
    out.clear();
    let plen = prefix.len;
    for i in fs.entries.len {
        let ep = fs.entries[i].path[..];
        if starts_with(ep, prefix[..]) && ep.len > plen {
            let tail = ep[plen..ep.len];
            if !contains(tail, '/') {
                out.append(tail);
                out.push('\n');
            }
        }
    }
    return 0;
}
