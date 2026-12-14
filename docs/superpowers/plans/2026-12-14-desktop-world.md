# DesktopWorld 迁移执行计划

目标：保留现有雨雪、偏好键和贴图，让各天气共享桌面环境和伙伴能力。使用 macOS 13+、Swift、AppKit、SpriteKit，无额外依赖。

每步先补 `Tests/DesktopWeatherTests.swift` 的行为断言，用下列命令检查，再接入模块，复跑、检查 `git diff --cached --check`，单独提交。只操作主工作区。

```sh
swiftc -target arm64-apple-macos13.0 Sources/[A-Z]*.swift Tests/DesktopWeatherTests.swift -o /tmp/SnowTaleWorldTests && /tmp/SnowTaleWorldTests
```

1. `Sources/CompanionRegistry.swift`：验证旧编号、阵容顺序、姿态、声音。用稳定类型区分角色和数量限制，映射既有资源。提交 `refactor: register companion identities and artwork`。
2. `Sources/CompanionRuntime.swift`：验证同种实例 ID 不同、跨屏持有实例、目标消失。共用运动、平台、拖拽与迁移；保留两种绘制器。提交 `refactor: share companion runtime across displays`。
3. `Sources/DesktopWorld.swift`：验证切换、逐屏布局、窗口快照复用和唤醒。将天气更新和覆盖窗口分离，拆面板与首选项。提交 `refactor: isolate desktop and weather lifecycles`。
4. `Sources/AuroraSky.swift`：验证第三主题无降水、流星触发、参数持久化、场景清理。接入极光和面板。提交 `feat: add aurora skies and meteor showers`。
5. `Sources/CompanionMind.swift`：固定输入检查决策、短期记忆及 30/60 Hz 一致性；两类伙伴使用统一决策时钟。提交 `feat: drive companions with personality and memory`。
6. `Sources/CompanionLibrary.swift`：临时目录验证导入、拒绝无效数据、换装和阵容恢复。接入设置界面，保留预设阵容。提交 `feat: customize companions and import local artwork`。

最后用 `zsh make-app.sh` 构建通用版，验签并检查资源与本机安装，`bash make-dmg.sh` 打包并校验镜像。
