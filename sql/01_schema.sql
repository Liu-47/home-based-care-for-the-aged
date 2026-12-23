-- ============================================================
-- 居家养老管理系统 · 建库建表脚本（骨架占位）
-- 约定：
--   1. MySQL 8，字符集 utf8mb4，引擎 InnoDB
--   2. 库名 homecare；表名 t_ 前缀；字段 snake_case
--   3. 主键统一 id BIGINT（雪花号）；业务单号另设唯一键（order_no、settle_no、event_no 等）
--   4. 金额字段统一 BIGINT，单位为“分”
--   5. 完整字段定义以项目报告《第一版》第 5 章表 5-3 至表 5-27 为准
--   6. 由成员 C 主导编写，成员 A / B 校对；改表同步更新 docs/表清单.md
-- 25 张表清单见 docs/表清单.md：
--   A 账户与档案：t_account、t_elder_binding、t_elder、t_assessment
--   B 机构与人员：t_org、t_staff、t_staff_cert、t_staff_schedule
--   C 服务与履约：t_service_price、t_work_order、t_order_status_log、t_dispatch、
--                  t_checkin、t_service_record、t_evaluation
--   D 健康与应急：t_health_measure、t_emergency_event
--   E 结算与监管：t_settlement、t_settlement_item、t_subsidy_batch、t_subsidy_item、
--                  t_complaint、t_inspection、t_audit_log
--   F 消息：      t_notification
-- ============================================================

CREATE DATABASE IF NOT EXISTS `homecare`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE `homecare`;

-- TODO(成员C 主导，A/B 校对): 按 docs/表清单.md 与报告第 5 章补充 25 张表的建表语句
