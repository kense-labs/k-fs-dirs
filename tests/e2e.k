import std;
import fs_dirs from "..";
import os;
fn main() {
    let home = str("home-", random_seed()); assert(make_dir(home)); var out = str("");
    assert(fs_dirs::resolve_dir(home, "测试", "data", false, true, out) == 0 && is_dir(out));
    let n = out.len; let cache = str(home, "/.cache"); assert(symlink(".local", cache));
    assert(fs_dirs::dirs_diagnostic(fs_dirs::resolve_dir(home, "x", "cache", false, true, out)) == "unsafe path" && out.len == n && delete_file(cache));
    assert(write_file(cache, "") && fs_dirs::resolve_dir(home, "x", "cache", false, true, out) == 3 && stat_size(cache, false) == 0 && delete_file(cache));
    if getuid() != 0 { assert(chmod(home, 365)); let rc = fs_dirs::resolve_dir(home, "x", "cache", false, true, out); assert(chmod(home, 448) && rc == 4 && stat_kind(cache, false) == 0); }
    var b = str(""); assert(fs_dirs::resolve_dir(home, "测试", "data", false, true, b) == 0 && b[..] == out[..]);
    assert(delete_dir(out) && delete_dir(str(home, "/.local/share")) && delete_dir(str(home, "/.local")) && delete_dir(home));

    // MemFs & BasePathFs jail tests
    var mfs = fs_dirs::MemFs { root: "/var/lib/k3s", cap_files: 4, .. };
    var p = str("");
    assert(fs_dirs::memfs_clean_path("/var/lib/k3s", "server/./tls/../cred/passwd", p) && p[..] == "/var/lib/k3s/server/cred/passwd");
    assert(!fs_dirs::memfs_clean_path("/var/lib/k3s", "../../etc/shadow", p));
    assert(fs_dirs::memfs_mkdir(mfs, "server", 448) == 0 && fs_dirs::memfs_stat(mfs, "server") == 2);
    assert(fs_dirs::memfs_mkdir(mfs, "server", 448) == 0);
    assert(fs_dirs::memfs_write(mfs, "server/token", "K10abc", 384) == 0 && fs_dirs::memfs_stat(mfs, "server/token") == 1);
    assert(fs_dirs::memfs_exists(mfs, "server/token") && !fs_dirs::memfs_exists(mfs, "server/nope") && fs_dirs::memfs_count(mfs) == 2);
    var ls = str("");
    assert(fs_dirs::memfs_list(mfs, "server", ls) == 0 && ls[..] == "token\n");
    assert(fs_dirs::memfs_mkdir(mfs, "server/token", 448) == 3 && fs_dirs::memfs_write(mfs, "server", "x", 384) == 3);
    assert(fs_dirs::memfs_write(mfs, "server/token", "K10abc", 384) == 0);
    var got = str("unchanged");
    assert(fs_dirs::memfs_read(mfs, "server/token", got) == 0 && got[..] == "K10abc");
    assert(fs_dirs::memfs_remove(mfs, "server") == 4);
    assert(fs_dirs::memfs_remove(mfs, "server/token") == 0 && fs_dirs::memfs_remove(mfs, "server") == 0);
    assert(fs_dirs::memfs_read(mfs, "server/token", got) == 2 && got[..] == "K10abc");
    print("E2E OK");
}
