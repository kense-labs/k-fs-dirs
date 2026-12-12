# 有限域契约验证

- 实现提交 `3633a7db07955622d5fb93e36ac08c069d7cf9dd`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为在调用方指定的可信主目录内，按 Unix 默认目录或 macOS 约定解析配置、数据、缓存和状态目录，可逐级创建。拒绝链接和非目录项，失败时尝试逆序清理新建空目录。假设单写入者，未处理目录并发替换、环境变量覆盖或硬中断恢复。
- [独立判据及枚举](model.k) 生成 100 个观察值，期望为真的有 24 个，为假的有 76 个。
- 输入边界为两种布局、十个应用名及五个目录种类，与独立的完整后缀表核对绝对路径、非法输入、输出不变和只解析时目录仍为空。端到端另测真实创建、重复调用、链接、空文件和非 root 只读目录。
- 契约文件 SHA-256 为 `ff869bb7c0836a97fcb8828014406936e1aa8243ff712800d5ab5b65a0097785`。

## 结果

```text
states: 199 generated, 100 distinct, 0 left on queue, depth 2
actions (times enabled): Done=99 Evaluate=99
VERDICT: PASS
states: 201 generated, 101 distinct, 0 left on queue, depth 2
actions (times enabled): Done=100 Evaluate=100
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `c == 92` 改为 `c == 93` 后，第 35 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
