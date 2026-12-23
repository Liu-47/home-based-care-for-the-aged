-- ============================================================
-- 居家养老管理系统 · 初始化与演示数据脚本（骨架占位）
-- 内容：字典（特殊标签、失能等级、服务类目等）、角色与菜单、演示账号、演示业务数据
-- 要求：脚本可重复执行（建议 INSERT ... ON DUPLICATE KEY UPDATE 或先清理后插入）
-- 注意：建表脚本 01_schema.sql 已落库（含物理外键，默认 RESTRICT），
--       演示数据请按父表→子表顺序插入：t_org → t_account → t_elder → t_elder_binding /
--       t_assessment → t_staff → t_staff_cert / t_staff_schedule → t_service_price →
--       t_work_order → 其余子表；或临时 SET FOREIGN_KEY_CHECKS = 0 并在末尾恢复为 1。
-- 分工：成员 C 搭底，成员 A / B / C 各自补充本端演示数据
-- 注意：演示数据不得包含真实个人敏感信息
-- ============================================================

USE `homecare`;

-- TODO: 补充字典、角色权限、演示账号与演示业务数据
