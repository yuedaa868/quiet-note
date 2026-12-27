# 静记 quiet_note（课堂作业十）

移动应用软件开发 · 第12周“本地数据存储”。仓库原先是“静记”HTML 高保真原型，本阶段把原型落地为 Flutter Windows 应用，完整实现 `local_store` 的三步功能。原 HTML 原型与样式参数文档保留在 `prototype/`。

## 阶段三总报告

阶段作业三总报告（含作业 8～11、4 张 Widget 图与 19 张全屏截图）在 [`docs/stage3/`](docs/stage3/)：

- [阶段作业三报告 DOCX](docs/stage3/mapp-stage-3-report-20251060268-王跃达.docx)
- [阶段作业三报告 PDF](docs/stage3/mapp-stage-3-report-20251060268-王跃达.pdf)
- [Widget 图](docs/stage3/widgets/)
- [全屏截图](docs/stage3/screenshots/)

## 已实现

- 主题记忆：`ThemeMode.system/light/dark` 写入 `shared_preferences`；启动异步读回，缺失或损坏时回退 `ThemeMode.system`。
- 备忘录 CRUD：`sqflite` 建 `notes` 表，新增、编辑、删除、置顶；列表按 `pinned DESC, updatedAt DESC` 排序。
- 关键词搜索：`WHERE title LIKE ? OR body LIKE ? OR tags LIKE ?`，`whereArgs` 参数化，防注入；无结果时显示可清空的友好空态。
- 导出 JSON：读取全部笔记写入快照文件；优先应用文档目录，失败时依次降级到应用支持目录、当前目录，并显示最终路径。
- 表单校验：标题必填、最多 40 字；保存后 `pop(true)` 通知首页刷新。
- 删除确认、置顶优先、示例数据明确标注。

## 运行

```powershell
flutter pub get
flutter run -d windows
```

验收演示入口：

```powershell
$env:APP_DEMO='list'          # 写入/展示示例笔记
$env:APP_DEMO='editor_error'  # 直接打开新建页并显示必填校验错误
$env:APP_DEMO='editor_edit'   # 打开第一条笔记的编辑页，验证修改/删除入口
$env:APP_DEMO='search_empty'  # 使用不存在的关键词触发空结果
$env:APP_DEMO='export'        # 打开设置页并自动导出 JSON
$env:APP_DEMO='settings'      # 打开设置页
$env:APP_DEMO='theme_dark'    # 保存深色并打开设置页
flutter run -d windows
```

## 测试

```powershell
dart analyze lib test
flutter test
```

测试覆盖：主题默认值兜底与保存后读回、SQLite 增删改查/置顶/LIKE 注入串、JSON 导出结构、标题必填、新建→列表→搜索流程、切换深色后重建 App 读回。

## 平台说明

- Windows/Linux 使用 `sqflite_common_ffi` 承载 SQLite；Android/iOS 继续走 `sqflite`。Windows 桌面 release 构建时 `sqlite3` 原生资产构建钩子需要联网下载 SQLite DLL，首次构建可能因网络失败，重试即可。
- 当前工作区环境曾出现“文档”目录写拒绝；代码已加入多级目录降级，release 运行成功导出到用户文档目录下的 `quiet_note_export.json`。

## AI 使用说明

本工程在 DeepSeek Harness AI 助手辅助下完成从 HTML 原型到 Flutter 数据层/界面层的落地与测试；所有运行、截图和导出结果均在本地核验。示例笔记为教学虚构数据。
