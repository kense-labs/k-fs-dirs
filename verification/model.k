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

    // 100..131 (32): memfs_clean_path BasePathFs jail checks
    let bases: const u8[:][] = ["/var/lib/k3s", "/"];
    let rels: const u8[:][] = [
        "a/b", "a/./b", "a/c/../b", "", ".", "/", "a//b", "sub/file.yaml",
        "..", "a/../..", "../etc/passwd", "a/../../b", "a\\b", "a\x00b", "a\nb", "a/b/../../..",
    ];
    for bi in 2 {
        for ri in 16 {
            var out = str("keep");
            let ok = fs_dirs::memfs_clean_path(bases[bi], rels[ri], out);
            let want = ri < 8;
            let post = if ok { starts_with(out[..], bases[bi]) } else { out[..] == "keep" };
            law(k, want, ok, post); k += 1;
        }
    }

    // 132..163 (32): MemFs write/read/mkdir/remove/cap/conflict checks
    for cap in [1, 2] {
        for is_dir_first in 2 {
            for target_idx in 4 {
                for op in 2 {
                    var fs = fs_dirs::MemFs { root: "/jail", cap_files: cap as i64, .. };
                    if is_dir_first == 1 { assert(fs_dirs::memfs_mkdir(fs, "d", 448) == 0); }
                    else { assert(fs_dirs::memfs_write(fs, "d", "v1", 384) == 0); }
                    var rc: i64 = 0;
                    var post = true;
                    if op == 0 {
                        // write to target_idx: 0="d", 1="d/child", 2="../escape", 3=""
                        let p = if target_idx == 0 { "d" } else if target_idx == 1 { "d/child" } else if target_idx == 2 { "../escape" } else { "" };
                        rc = fs_dirs::memfs_write(fs, p, "v2", 384);
                        if rc == 0 {
                            var rb = str("");
                            post = fs_dirs::memfs_read(fs, p, rb) == 0 && rb[..] == "v2";
                        }
                    } else {
                        // remove target_idx: 0="d", 1="d/child" (after adding if cap==2), 2="missing", 3="../escape"
                        if is_dir_first == 1 && cap == 2 && target_idx == 0 {
                            assert(fs_dirs::memfs_write(fs, "d/child", "x", 384) == 0);
                        }
                        let p = if target_idx == 0 { "d" } else if target_idx == 1 { "d/child" } else if target_idx == 2 { "missing" } else { "../escape" };
                        rc = fs_dirs::memfs_remove(fs, p);
                        if rc == 0 { post = fs_dirs::memfs_stat(fs, p) == 0; }
                    }
                    let want = if op == 0 {
                        if target_idx == 0 { is_dir_first == 0 }
                        else if target_idx == 1 { cap == 2 }
                        else { false }
                    } else {
                        target_idx == 0 && !(is_dir_first == 1 && cap == 2)
                    };
                    law(k, want, rc == 0, post); k += 1;
                }
            }
        }
    }
    var lfs = fs_dirs::MemFs { root: "/jail", cap_files: 4, .. };
    assert(fs_dirs::memfs_mkdir(lfs, "d", 448) == 0 && fs_dirs::memfs_write(lfs, "d/a", "1", 384) == 0);
    var ls = str("");
    let rc_ls = fs_dirs::memfs_list(lfs, "d", ls);
    law(k, true, rc_ls == 0, ls[..] == "a\n" && fs_dirs::memfs_exists(lfs, "d/a") && fs_dirs::memfs_count(lfs) == 2);
}
