# SciencePool 技能包

- `SKILL.md`、`agents/`：技能本体，只在显式调用 `/sciencepool`（Claude Code）或 `$sciencepool`（Codex）时启用。
- `bin/sciencepool`：配套的 Linux x86_64 命令行程序（v0.0.1）。
- `config-example/`：成员与本机配置示例。

## 安装

```bash
install -m 700 bin/sciencepool ~/.local/bin/
mkdir -p ~/.config/sciencepool
cp -r config-example/profiles ~/.config/sciencepool/
cp config-example/members.example.toml ~/.config/sciencepool/members.toml
cp config-example/local.example.toml ~/.config/sciencepool/local.toml   # 按文件内说明修改入口和权限
sciencepool members                                                     # 检查入口是否可用
```

示例配置的权限全部为 standard，是否给某位成员 full 由使用者自行决定。
