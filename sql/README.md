# sql — 数据库脚本

MySQL 8，库名 `homecare`，字符集 `utf8mb4 / utf8mb4_0900_ai_ci`。字段级设计依据为项目报告《第一版》第 5 章 5.4（表 5-3—表 5-27），表级导航见 `docs/表清单.md`。

| 脚本 | 内容 | 状态 | 负责人 |
| --- | --- | --- | --- |
| `01_schema.sql` | 建库 + 25 张表 DDL（326 列，含表/列注释、索引、唯一约束、物理外键） | 已完成，已在 MySQL 8 实测 | 成员 C 主导维护，A / B 校对 |
| `02_seed.sql` | 字典、角色编码、演示账号与演示业务数据 | 已完成，MySQL 8 验证通过 | 成员 C 搭底，三端各自补充本端数据 |

## 执行

```bash
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_seed.sql
```

`01_schema.sql` 可重复执行（`CREATE DATABASE / TABLE IF NOT EXISTS`）；需要整体重建时先 `DROP DATABASE homecare;` 再执行。

## 测试账号与使用说明

仅在开发库运行，禁用真实短信与外呼。Windows 下可以在项目根目录运行 `mysql --default-character-set=utf8mb4 -u root -p`，登录后依次执行以下命令。已建表时可略过第一行。

```sql
SOURCE sql/01_schema.sql
SOURCE sql/02_seed.sql
SELECT dict_type, code, label FROM homecare.v_demo_dict ORDER BY dict_type, code;
SELECT order_no, expect_slot, status_code FROM homecare.t_work_order WHERE id BETWEEN 101001 AND 101003;
```

账号采用手机号验证码登录，未配置固定密码或通用验证码。当前前端登录页仍为角色选择示例。角色编码保存在 `t_account.role_code`，菜单、鉴权和短信接口由应用层实现。

| 手机号 | 角色 | 用途 |
| --- | --- | --- |
| 13900009001 | ELDER | 本人下单与确认 |
| 13900009002 | FAMILY | 绑定同一长者，代下单与查询 |
| 13900009003 | STAFF | 查看明日上午已接工单 |
| 13900009004 | DISPATCH | 调度晴川护工，明日下午有空班 |
| 13900009005 | ORG_ADMIN | 晴川机构管理 |
| 13900009006 | COMMUNITY | 社区受理、回访和告警 |
| 13900009007 | FINANCE | 上月结算和补贴清单 |
| 13900009008 | REG | 监管抽查 |
| 13900009009 | ADMIN | 系统运维 |
| 13900009010 | ORG_ADMIN | 青禾机构，用于跨机构隔离测试 |

- 字典视图提供角色、特殊标签、失能等级、服务类目、排班时段和订单状态共 40 项，编码为字符串。原有 25 张表结构保持不变。
- 首次导入共 64 行。订单 101001 已结算，清洁 60 分钟，应付 60 元，补贴 42 元，自付 18 元。101002 已接单，101003 待受理。日期按导入时刻前 10 分钟所在日期生成。
- 执行账号需有读取、写入、创建及替换视图、创建和调用及删除存储过程的权限。脚本保留名称 `v_demo_dict` 和 `sp_homecare_demo_seed_v1`。业务写入在同一事务内，冲突时回滚，外键检查保持开启。
- 重跑会刷新字典视图。若机构 91001 的合同号为 `DEMO-HC-V1`，则跳过全批业务写入，保留联调修改，不滚动日期或修复手动删除的记录。

## 01_schema.sql 已落库的结构（开发速查）

- 25 张表、326 列；表名、列名、类型、必填、说明、列顺序与报告表 5-3—表 5-27 逐字段一致（仅 2 处长度勘误，见下）。
- 主键统一 `id`（`BIGINT`，应用生成雪花号，不设 `AUTO_INCREMENT`）；业务单号另设唯一键。
- 唯一约束 14 个：
  - 单列唯一：`t_account.phone`、`t_elder.id_card_no`、`t_work_order.order_no`、`t_emergency_event.event_no`、`t_settlement.settle_no`、`t_subsidy_batch.batch_no`、`t_complaint.complaint_no`、`t_checkin.order_no`、`t_service_record.order_no`、`t_staff.account_id`（REL-06 1:1）。
  - 组合唯一：`t_staff_schedule(staff_id, work_date, slot_code)`、`t_dispatch(order_no, round_no)`、`t_service_price(item_code, version_no)`、`t_settlement(org_id, period)`（机构按月一张结算单）。
- 物理外键 31 个，默认 RESTRICT：表 5-2 的关系中除 REL-30、REL-31（`t_inspection.target_no` 多态引用）外的 30 个 FK 列，加上 `t_org.parent_id` 自关联。
  - REF 引用（`operator_id`、`actor_id`、`audit_by`、`confirm_by`、`adj_by`、`inspector_id`、`created_by`、`published_by`、`verify_by`、`evaluator_id`、`measurer_id`、`to_staff_id`、`to_org_id` 等）与多态 `target_no` 只建索引，不建外键（报告 5.2 口径）。
- 条件唯一：`t_assessment` 的“同一长者仅 1 条 `status=2` 且未过期的有效结论”依赖当前日期，索引无法表达，由服务层保证；库内建 `(elder_id, status)` 索引支撑查询。
- 字段长度勘误（报告中类型长度小于枚举取值，已按报告本意修正，请同步修订报告表 5-10、表 5-11）：
  - `t_staff_schedule.slot_code`：报告 `CHAR(2)`，枚举含 `EVE`（3 字符）、`NIGHT`（5 字符）→ `VARCHAR(8)`；
  - `t_service_price.unit`：报告 `CHAR(4)`，枚举含 `VISIT`（5 字符）→ `VARCHAR(8)`。
- 脚本在建表期间临时 `SET FOREIGN_KEY_CHECKS = 0`，末尾恢复为 `1`，以兼容按报告顺序建表时的前向引用（如 `t_elder_binding` 引用后建的 `t_elder`）。
- 其余设计说明见 `01_schema.sql` 文件头注释（默认值、时间列、未设字典表等）。

## 约定

- 表名 `t_` 前缀，字段 snake_case；主键统一 `id` BIGINT（雪花号），业务单号另设唯一键（`order_no`、`settle_no`、`event_no` 等）。
- 金额存“分”（`_fen` 后缀；按报告字段表类型：ENT-09 价格表为 `INT`，其余为 `BIGINT`）；比例存万分比（7000＝70%）；时间 DATETIME（需毫秒用 `DATETIME(3)`），业务日期 DATE，时刻 TIME。
- 订单状态变化只能通过公共状态机校验后写 `t_work_order` 与 `t_order_status_log`，禁止绕过。
- 表结构调整须同步更新本目录脚本、`docs/表清单.md` 与报告字段表，并在群里通知全组。
