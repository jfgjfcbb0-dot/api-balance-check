# API Balance Check（OpenAI 兼容中转站余额查询）

## 这是什么

一个 POSIX `sh` 脚本，用来查询 **one-api / new-api 等 OpenAI 兼容中转站**的额度上限、累计已用和剩余余额。只依赖 `curl`、`awk`、`sed`，不需要 `jq`、`bc`，可在 Termux、安卓终端管理器、Linux 上运行。

## 先填哪两个值

| 要填的东西 | 填什么 | 常见错误填法 |
|---|---|---|
| 计费接口地址 | `https://你的站点/v1/dashboard/billing`（完整地址） | 只填 `https://你的站点`；或填成聊天接口 `.../v1/chat/completions` |
| API Key | 站点后台「令牌 / API 管理」里生成的 `sk-...` | 填网站登录密码、管理员密码或别的站点的 Key |

> 如果你从 OpenAI 配置里复制到的是 Base URL `https://你的站点/v1`，请在后面补上 `/dashboard/billing`，得到 `https://你的站点/v1/dashboard/billing`。
>
> 这个脚本主要面向提供 `/dashboard/billing` 兼容接口的中转站；OpenAI 官方平台的普通 API Key 通常不能直接用这个接口查询余额。

## 用法

```sh
# 直接运行，按提示输入计费接口地址和 API Key（推荐，Key 不回显在历史里）
sh check_balance.sh

# 位置参数：计费接口地址、API Key
sh check_balance.sh "https://your-relay.example.com/v1/dashboard/billing" "sk-xxxxxxxx"

# 环境变量
export BILLING_BASE="https://your-relay.example.com/v1/dashboard/billing"
export API_KEY="sk-xxxxxxxx"
sh check_balance.sh
```

脚本会请求：

| 用途 | 实际路径 |
|---|---|
| 套餐额度（`hard_limit_usd`） | `$BILLING_BASE/subscription` |
| 累计用量（`total_usage`） | `$BILLING_BASE/usage?start=...&end=...` |

输出中的「额度上限」「累计已用」「剩余余额」单位均为美元；脚本会自动识别 `total_usage` 是美元还是美分（美分自动除以 100），余额低于 2 美元时给出预警。

## 常见问题

- **提示额度接口请求失败**：先确认计费地址是否以 `/v1/dashboard/billing` 结尾、站点是否支持该接口、Key 是否有权限；把原始返回一起看，`401/403` 通常是 Key 或地址不对。
- **余额算出来是 0 或异常**：看 `subscription`/`usage` 的返回字段；不同中转站返回格式可能有差异。
- **换站点 / 换 Key**：无需改代码，用环境变量或位置参数传入；也可以改脚本顶部 `DEFAULT_BASE`（不要改出硬编码 Key；真实 Key 不要写进脚本）。

## 安全说明

- 脚本不保存、不上传 Key；只向填写的计费接口发起请求。
- 命令行参数可能被 shell 历史或进程列表看到，公共环境建议使用交互输入或环境变量。
- 不要把真实站点地址、Key 或查询结果提交到仓库。

## 许可证

MIT License，详见 `LICENSE`。
