# sql — 数据库脚本

MySQL 8，库名 `homecare`，字符集 `utf8mb4`。表清单与字段依据见 `docs/表清单.md` 与项目报告《第一版》第 5 章。

| 脚本 | 说明 | 负责人 |
| --- | --- | --- |
| `01_schema.sql` | 建库与建表（25 张表 DDL、索引、唯一约束、外键） | 成员 C 主导，A / B 校对 |
| `02_seed.sql` | 字典、角色权限、演示账号与演示业务数据 | 成员 C 搭底，三端各自补充本端数据 |

## 执行

```bash
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_seed.sql
```

## 约定

- 表名 `t_` 前缀，字段 snake_case；主键统一 `id` BIGINT（雪花号），业务单号另设唯一键（`order_no`、`settle_no`、`event_no` 等）。
- 金额字段统一 BIGINT，单位为 **分**；时间 DATETIME；订单状态使用 `000 / 100 / 110 / 120 / 125 / 130 / 140 / 150 / 160 / 170 / 180 / 900` 字符串码。
- 订单状态变化只能通过公共状态机校验后写 `t_work_order` 与 `t_order_status_log`，禁止绕过。
- 表结构调整须同步更新本目录脚本与 `docs/表清单.md`，并在群里通知全组。
- 当前两个脚本仅为骨架占位（已创建 `homecare` 库），具体建表语句与种子数据由团队按任务分批补充。
