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
    print("E2E OK");
}
