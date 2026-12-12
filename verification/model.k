import std;
import fs_dirs from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
import os;
fn main() {
    let home = str("fixture-", random_seed()); assert(make_dir(home)); var root = str(""); assert(realpath(home, root));
    let apps = ["abc", "k.2", "中", "", ".", "..", "a/b", "a\\b", "a\x00b", "\n"]; let kinds = ["data", "cache", "config", "state", "bad"];
    let expected = ["/.local/share/", "/.cache/", "/.config/", "/.local/state/", "/Library/Application Support/", "/Library/Caches/", "/Library/Preferences/", "/Library/Logs/"];
    var k = 0; for mode in 2 { for i in apps.len { for j in kinds.len {
        var out = str("!"); let rc = fs_dirs::resolve_dir(home, apps[i], kinds[j], mode == 1, false, out);
        let want = i < 3 && j < 4; var ok = out[..] == "!" && rc == (if i >= 3 { 1 } else { 2 });
        if want { let answer = str("!", root, expected[mode * 4 + j], apps[i]); ok = out[..] == answer[..]; }
        law(k, want, rc == 0, ok); k += 1;
    } } }
    assert(delete_dir(home));
}
