# API Balance Check（OpenAI 兼容中转站余额查询）

一个 POSIX `sh` 脚本，用于查询 OpenAI 兼容中转站（one-api / new-api 等计费面板）的额度上限、累计已用和剩余余额。

- 只依赖 `curl`、`awk`、`sed`，无需 `jq`、`bc`。
- 兼容 `sh` / `bash` / `mksh`，可在 Termux、安卓终端管理器、Linux 上运行。
- **不内置任何 API Key，也不内置站点地址**；直接运行时会提示输入站点地址和 Key。

## 用法

```sh
# 直接运行，按提示输入计费地址和 API Key
sh check_balance.sh

# 位置参数：计费地址、API Key
sh check_balance.sh "https://your-relay.example.com/v1/dashboard/billing" "sk-xxxxxxxx"

# 环境变量
export BILLING_BASE="https://your-relay.example.com/v1/dashboard/billing"
export API_KEY="sk-xxxxxxxx"
sh check_balance.sh
```

计费地址应指向 OpenAI 兼容面板的 `/v1/dashboard/billing` 基础路径。脚本会请求：

| 用途 | 路径 |
| --- | --- |
| 套餐额度（hard_limit_usd） | `$BILLING_BASE/subscription` |
| 累计用量（total_usage） | `$BILLING_BASE/usage?start=...&end=...` |

脚本会自动识别 `total_usage` 的单位为美元还是美分，并计算 `余额 = 额度上限 - 累计已用`；余额低于 2 美元时输出预警。

## 安全说明

- Key 只在运行时通过交互输入、命令行参数或环境变量传入，不会写入脚本文件。
- 命令行传参可能被 shell 历史或进程列表看到，公共或多人环境建议使用交互输入或环境变量。
- 本脚本仅发起计费查询请求，不保存、不上传任何 Key。

## 许可证

MIT License，详见 `LICENSE`。