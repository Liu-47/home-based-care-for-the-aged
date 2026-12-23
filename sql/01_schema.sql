-- ============================================================
-- 居家养老管理系统 · 数据库建表脚本（MySQL 8）
-- ============================================================
-- 依据：项目报告《第一版》第 5 章 5.4 表5-3—表5-27（ENT-01—ENT-25 实体定义）。
--       25 张表 326 个字段的名称、类型、必填、说明与列顺序逐字段对照报告字段表；
--       键与索引按报告 5.2（键清单）与 5.4（键/约束列）落地。
-- 约定：
--   1. MySQL 8，字符集 utf8mb4 / utf8mb4_0900_ai_ci，引擎 InnoDB。
--   2. 库名 homecare；表名 t_ 前缀；字段 snake_case；每张表、每列均带 COMMENT。
--   3. 主键 id BIGINT 且 NOT NULL，由应用生成雪花号（MyBatis-Plus ASSIGN_ID），
--      不设 AUTO_INCREMENT；业务单号另设唯一键（order_no、settle_no、event_no 等）。
--   4. 金额字段存“分”（统一 _fen 后缀）；比例存万分比（7000＝70%）；
--      时间用 DATETIME（需毫秒的用 DATETIME(3)），业务日期用 DATE，时刻用 TIME。
--   5. 外键策略（报告 5.2 口径）：
--      · 表5-2 的 32 条关系中，除 REL-30、REL-31（ENT-23.target_no 多态引用）外，
--        30 个 FK 列均落为物理 FOREIGN KEY，默认 RESTRICT；
--      · t_org.parent_id 自关联同样落为物理外键；
--      · REF 引用（操作人、经办人、审核人、确认人等对 t_account / t_elder / t_org 的引用）
--        只建索引、不建外键；ENT-23.target_no 多态引用只建索引。
--   6. 时间列：created_at 统一 DEFAULT CURRENT_TIMESTAMP；
--      表5-10 t_staff_schedule 只有 updated_at、表5-11 t_service_price 只有 published_at，
--      按报告字段表落库，不额外加列。
--   7. 唯一约束（含报告明确与外键推导）：
--      · 单列唯一：t_account.phone、t_elder.id_card_no、t_work_order.order_no、
--        t_emergency_event.event_no、t_settlement.settle_no、t_subsidy_batch.batch_no、
--        t_complaint.complaint_no、t_checkin.order_no、t_service_record.order_no、
--        t_staff.account_id（REL-06 1:1）；
--      · 组合唯一：t_staff_schedule(staff_id, work_date, slot_code)、
--        t_dispatch(order_no, round_no)、t_service_price(item_code, version_no)、
--        t_settlement(org_id, period)（机构按月一张结算单）。
--   8. 条件唯一：t_assessment 要求“同一长者仅 1 条 status=2 且未过期的有效结论”，
--      该条件依赖当前日期（非确定性），MySQL 唯一索引无法表达，由服务层保证，
--      库内建 (elder_id, status) 索引支撑查询。
--   9. 状态/标记类列给出初始默认值（如 status、offline_flag、valid_flag 等）；
--      枚举取值、业务口径均写在列 COMMENT 中，不另建字典表（报告未设）。
--  10. 脚本可重复执行：建库、建表均用 IF NOT EXISTS；
--      建表期间临时关闭外键检查以兼容建表顺序，结束后恢复。
--  11. 字段长度勘误（报告中 2 处类型长度小于枚举取值，按报告本意做最小修正，
--      请同步修订报告表5-10、表5-11；其余 324 列的类型/必填/顺序/说明与报告逐字一致）：
--      · 表5-10 t_staff_schedule.slot_code：报告 CHAR(2)，枚举含 EVE（3 字符）、NIGHT（5 字符），
--        改为 VARCHAR(8)；
--      · 表5-11 t_service_price.unit：报告 CHAR(4)，枚举含 VISIT（5 字符），改为 VARCHAR(8)。
-- 分工：成员 C 主导维护本脚本，成员 A / B 校对；改表须同步更新 docs/表清单.md 与本文件。
-- ============================================================

CREATE DATABASE IF NOT EXISTS `homecare`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE `homecare`;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;


-- ============================================================
-- A 账户与档案（ENT-01—ENT-04）
-- ============================================================

CREATE TABLE IF NOT EXISTS `t_account` (
  `id` BIGINT NOT NULL COMMENT '主键，雪花号',
  `phone` VARCHAR(20) NOT NULL COMMENT '手机号，登录名；验证码登录，不存明文密码',
  `name` VARCHAR(50) NOT NULL COMMENT '姓名或昵称',
  `id_card_no` VARCHAR(64) NULL COMMENT '身份证号（加密存储，列表脱敏，仅授权角色可见）',
  `role_code` VARCHAR(16) NOT NULL COMMENT '角色：ELDER 长者／FAMILY 家属／STAFF 护工／DISPATCH 调度员／ORG_ADMIN 机构管理员／COMMUNITY 社区／FINANCE 财务／REG 监管／ADMIN 运维',
  `org_id` BIGINT NULL COMMENT '所属机构或社区（行级权限边界，按机构隔离，NFR-12）',
  `status` TINYINT NOT NULL DEFAULT 1 COMMENT '1 正常／0 停用／2 锁定',
  `last_login_at` DATETIME NULL COMMENT '最近登录时间',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（审计列，以下各表同）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_account_phone` (`phone`),
  KEY `idx_account_id_card_no` (`id_card_no`),
  KEY `idx_account_role_code` (`role_code`),
  KEY `idx_account_org_id` (`org_id`) COMMENT 'REF→ENT-05（行级权限边界）'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-01 账号：登录、角色与机构范围；一个账号对应一个手机号';

CREATE TABLE IF NOT EXISTS `t_elder_binding` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `account_id` BIGINT NOT NULL COMMENT '被授权的账号（家属、帮办员、坐席或长者本人）',
  `elder_id` BIGINT NOT NULL COMMENT '长者档案',
  `relation` CHAR(2) NOT NULL COMMENT '关系：01 本人／02 配偶／03 子女／04 其他监护人／05 社区帮办员／06 电话坐席',
  `auth_scope` VARCHAR(80) NOT NULL COMMENT '授权范围（多选）：ORDER 可下单／HEALTH 可查健康／FEE 可查费用／CONFIRM 可代确认',
  `entrust_source` CHAR(2) NOT NULL COMMENT '委托来源：01 本人／02 家属代下／03 帮办代录／04 坐席代录；03、04 必留经办账号',
  `status` TINYINT NOT NULL DEFAULT 1 COMMENT '1 生效／0 已解绑／2 已过期；每长者“本人＋家属”账号默认上限 3 个（FR-01）',
  `valid_from` DATETIME NOT NULL COMMENT '授权起始',
  `valid_to` DATETIME NULL COMMENT '授权截止；到期自动失效，可提前撤回',
  `consent_at` DATETIME NULL COMMENT '单独同意时间（可撤回，NFR-09）',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_binding_account` (`account_id`),
  KEY `idx_binding_elder` (`elder_id`),
  CONSTRAINT `fk_elder_binding_account_id` FOREIGN KEY (`account_id`) REFERENCES `t_account` (`id`),
  CONSTRAINT `fk_elder_binding_elder_id` FOREIGN KEY (`elder_id`) REFERENCES `t_elder` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-02 绑定与授权：账号与长者的授权关系；每长者“本人＋家属”账号默认上限 3 个';

CREATE TABLE IF NOT EXISTS `t_elder` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `name` VARCHAR(50) NOT NULL COMMENT '姓名',
  `gender` TINYINT NOT NULL COMMENT '1 男／2 女',
  `birth_date` DATE NOT NULL COMMENT '出生日期（用于年龄与大字版判定）',
  `id_card_no` VARCHAR(64) NOT NULL COMMENT '身份证号（加密；全系统唯一，实名核验依据）',
  `phone` VARCHAR(20) NULL COMMENT '联系电话（外呼走虚拟中间号，接单人员不见真实号码）',
  `addr_detail` VARCHAR(200) NOT NULL COMMENT '常住地址（含门牌；详细门牌单独加密，签退 2 小时后对护工端隐藏）',
  `door_note` VARCHAR(256) NULL COMMENT '门禁、钥匙与独居提示（加密；仅当单授权护工可见）',
  `community_id` BIGINT NOT NULL COMMENT '所属社区或服务站',
  `guardian` VARCHAR(100) NULL COMMENT '监护人或紧急联系人（姓名＋电话）',
  `disease_allergy` VARCHAR(500) NULL COMMENT '疾病史、过敏药物与饮食忌口（加密）',
  `care_level` TINYINT NULL COMMENT '失能等级快照：0 能力完好／1 轻度／2 中度／3 重度（取 ENT-04 最新有效结论）',
  `tags` VARCHAR(100) NULL COMMENT '特殊标签（字典多选）：独居、失能、认知障碍、低保、高龄',
  `version` INT NOT NULL DEFAULT 1 COMMENT '档案版本（每次变更 +1，三端一致，T2）',
  `status` TINYINT NOT NULL DEFAULT 1 COMMENT '1 正常／2 待核实（评估过期或地址变更）',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_elder_id_card_no` (`id_card_no`),
  KEY `idx_elder_community` (`community_id`),
  CONSTRAINT `fk_elder_community_id` FOREIGN KEY (`community_id`) REFERENCES `t_org` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-03 长者档案：全系统唯一权威档案；敏感列加密存储、列表脱敏';

CREATE TABLE IF NOT EXISTS `t_assessment` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `elder_id` BIGINT NOT NULL COMMENT '长者档案',
  `apply_source` TINYINT NOT NULL COMMENT '1 长者或家属申请／2 社区发起／3 到期复评',
  `assess_org` VARCHAR(100) NULL COMMENT '评估机构',
  `assessor` VARCHAR(50) NULL COMMENT '评估员',
  `disable_level` TINYINT NULL COMMENT '0 能力完好／1 轻度失能／2 中度失能／3 重度失能',
  `conclusion` VARCHAR(500) NULL COMMENT '评估结论与照护建议',
  `valid_from` DATE NULL COMMENT '有效期起',
  `valid_to` DATE NULL COMMENT '有效期止（到期前 30 天提醒复评）',
  `status` TINYINT NOT NULL DEFAULT 0 COMMENT '0 待评估／1 已预约／2 已出结论／3 已过期／4 已作废；条件唯一：同一长者仅 1 条 status＝2 且未过期，派单与补贴只认这一条',
  `evidence_url` VARCHAR(256) NULL COMMENT '评估报告附件',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_assessment_elder` (`elder_id`, `status`) COMMENT '条件唯一“同一长者仅 1 条有效结论”由服务层保证，本索引支撑查最新有效评估',
  CONSTRAINT `fk_assessment_elder_id` FOREIGN KEY (`elder_id`) REFERENCES `t_elder` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-04 能力评估：同一长者仅 1 条 status=2 且未过期的有效结论（条件唯一，由服务层保证）';


-- ============================================================
-- B 机构与人员（ENT-05—ENT-08）
-- ============================================================

CREATE TABLE IF NOT EXISTS `t_org` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `org_name` VARCHAR(100) NOT NULL COMMENT '机构或站点名称',
  `org_type` TINYINT NOT NULL COMMENT '1 养老服务机构／2 社区服务站／3 医疗协作机构',
  `parent_id` BIGINT NULL COMMENT '上级机构（站点挂机构；机构为 NULL；自关联，不画连线）',
  `area_codes` VARCHAR(200) NOT NULL COMMENT '覆盖片区编码（逗号分隔，候选“半径覆盖”判定用）',
  `radius_km` DECIMAL(5,2) NULL COMMENT '服务半径（公里）',
  `service_items` VARCHAR(256) NULL COMMENT '可承接项目编码列表',
  `contract_no` VARCHAR(50) NULL COMMENT '签约协议编号',
  `accept_order` TINYINT NOT NULL DEFAULT 1 COMMENT '1 接单／0 暂停接单（暂停后派单候选自动排除，T9）',
  `status` TINYINT NOT NULL DEFAULT 1 COMMENT '1 正常／0 停用',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_org_parent` (`parent_id`),
  CONSTRAINT `fk_org_parent_id` FOREIGN KEY (`parent_id`) REFERENCES `t_org` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-05 机构与站点：parent_id 自关联（站点挂机构）';

CREATE TABLE IF NOT EXISTS `t_staff` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `name` VARCHAR(50) NOT NULL COMMENT '姓名',
  `phone` VARCHAR(20) NOT NULL COMMENT '手机号',
  `org_id` BIGINT NOT NULL COMMENT '所属机构',
  `employment` TINYINT NOT NULL COMMENT '1 全职／2 兼职／3 劳务派遣',
  `staff_type` TINYINT NOT NULL COMMENT '1 养老护理员／2 护士／3 陪诊员／4 家政员',
  `skills` VARCHAR(200) NULL COMMENT '擅长项目编码（候选“项目匹配”用）',
  `max_disable_level` TINYINT NOT NULL COMMENT '可承接最高失能等级 0—3',
  `area_codes` VARCHAR(200) NULL COMMENT '可服务片区编码',
  `account_id` BIGINT NULL COMMENT '登录账号（1:1；设备与账号绑定，NFR-11）',
  `accept_status` TINYINT NOT NULL COMMENT '1 可接单／2 已排满／3 休息／4 停用（资质过期或审核未过自动置 4）',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_staff_org` (`org_id`),
  UNIQUE KEY `uk_staff_account` (`account_id`) COMMENT '账号与人员 1:1（REL-06）；NULL 不参与唯一判断',
  CONSTRAINT `fk_staff_org_id` FOREIGN KEY (`org_id`) REFERENCES `t_org` (`id`),
  CONSTRAINT `fk_staff_account_id` FOREIGN KEY (`account_id`) REFERENCES `t_account` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-06 服务人员：account_id 与账号 1:1';

CREATE TABLE IF NOT EXISTS `t_staff_cert` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `staff_id` BIGINT NOT NULL COMMENT '持证人员',
  `cert_type` TINYINT NOT NULL COMMENT '1 健康证／2 养老护理员证／3 护士执业证／4 背景核查材料／5 其他',
  `cert_no` VARCHAR(50) NOT NULL COMMENT '证书编号',
  `issuer` VARCHAR(100) NULL COMMENT '发证机关',
  `valid_from` DATE NOT NULL COMMENT '有效期起',
  `valid_to` DATE NOT NULL COMMENT '有效期止；过期即限制接单，任何角色不得人工放行',
  `audit_status` TINYINT NOT NULL DEFAULT 0 COMMENT '0 待审／1 通过／2 驳回',
  `audit_by` BIGINT NULL COMMENT '审核账号',
  `remind_30` TINYINT NOT NULL DEFAULT 0 COMMENT '到期前 30 天提醒标记：0 未提醒／1 已提醒',
  `remind_7` TINYINT NOT NULL DEFAULT 0 COMMENT '到期前 7 天提醒标记：0 未提醒／1 已提醒',
  `file_url` VARCHAR(256) NULL COMMENT '证照附件',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_cert_staff` (`staff_id`),
  KEY `idx_cert_audit_by` (`audit_by`),
  KEY `idx_cert_valid_to` (`valid_to`, `audit_status`) COMMENT '到期扫描与资质拦截',
  CONSTRAINT `fk_staff_cert_staff_id` FOREIGN KEY (`staff_id`) REFERENCES `t_staff` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-07 资质证书：valid_to 过期即限制接单，任何角色不得人工放行';

CREATE TABLE IF NOT EXISTS `t_staff_schedule` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `staff_id` BIGINT NOT NULL COMMENT '服务人员',
  `work_date` DATE NOT NULL COMMENT '排班日期',
  `slot_code` VARCHAR(8) NOT NULL COMMENT '时段：AM 上午／PM 下午／EVE 晚间／NIGHT 夜间值班',
  `start_time` TIME NOT NULL COMMENT '时段起',
  `end_time` TIME NOT NULL COMMENT '时段止',
  `area_codes` VARCHAR(100) NULL COMMENT '当班服务片区',
  `slot_status` TINYINT NOT NULL COMMENT '1 可接单／2 已约满／3 请假；唯一约束 (staff_id, work_date, slot_code) 防同段重复排班（T12）',
  `updated_by` BIGINT NULL COMMENT '维护人',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_schedule_staff_date_slot` (`staff_id`, `work_date`, `slot_code`) COMMENT '防同段重复排班（T12）',
  KEY `idx_schedule_work_date` (`work_date`),
  KEY `idx_schedule_updated_by` (`updated_by`),
  CONSTRAINT `fk_staff_schedule_staff_id` FOREIGN KEY (`staff_id`) REFERENCES `t_staff` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-08 排班与可服务时段：唯一 (staff_id, work_date, slot_code) 防同段重复排班';


-- ============================================================
-- C 服务与履约（ENT-09—ENT-15）
-- ============================================================

CREATE TABLE IF NOT EXISTS `t_service_price` (
  `id` BIGINT NOT NULL COMMENT '主键（即价格版本行 id，订单 item_id 引用本列）',
  `item_code` VARCHAR(20) NOT NULL COMMENT '项目编码（按类目分段：MEAL-助餐、HOME-家政生活照料、BATH-助浴助洁、NURSE-专科护理、ESC-陪诊、CONT-延续护理）',
  `item_name` VARCHAR(80) NOT NULL COMMENT '项目名称',
  `category` TINYINT NOT NULL COMMENT '1 助餐／2 家政生活照料／3 助浴助洁／4 专科护理／5 陪诊／6 延续护理（5、6 为简版类目，对应 P04、P20）',
  `std_duration_min` SMALLINT NOT NULL COMMENT '标准时长（分钟）',
  `unit` VARCHAR(8) NOT NULL COMMENT '计价单位：HOUR／VISIT／MEAL／DAY',
  `price_fen` INT NOT NULL COMMENT '单价（分）',
  `subsidy_rate` INT NOT NULL COMMENT '补贴比例（万分比，7000＝70%）',
  `selfpay_rate` INT NOT NULL COMMENT '自付比例（万分比）',
  `subsidy_cap_fen` INT NULL COMMENT '单次或月度封顶（分），按区配置',
  `apply_levels` VARCHAR(10) NULL COMMENT '适用失能等级（如 23 表示中度、重度）',
  `version_no` INT NOT NULL COMMENT '价格版本号（每次发布 +1）；唯一约束 (item_code, version_no)',
  `effective_from` DATETIME NOT NULL COMMENT '生效起',
  `effective_to` DATETIME NULL COMMENT '生效止（空＝当前有效）',
  `status` TINYINT NOT NULL DEFAULT 0 COMMENT '0 草稿／1 生效／2 停用；历史工单按创建时版本取值（T10、T26）',
  `published_by` BIGINT NULL COMMENT '发布账号',
  `published_at` DATETIME NULL COMMENT '发布时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_price_item_version` (`item_code`, `version_no`) COMMENT '报告表5-11 的 item_code IDX 由本唯一键最左前缀覆盖',
  KEY `idx_price_status_effective` (`status`, `effective_from`),
  KEY `idx_price_published_by` (`published_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-09 服务项目与价格版本：唯一 (item_code, version_no)；历史工单按创建时版本取值';

CREATE TABLE IF NOT EXISTS `t_work_order` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `order_no` VARCHAR(24) NOT NULL COMMENT '业务单号（WO＋日期＋顺序号）',
  `elder_id` BIGINT NOT NULL COMMENT '长者',
  `item_id` BIGINT NOT NULL COMMENT '服务项目（指向创建时的价格版本行）',
  `org_id` BIGINT NULL COMMENT '承接机构（派单时写入）',
  `staff_id` BIGINT NULL COMMENT '当前承接护工（改派后更新）',
  `addr_detail` VARCHAR(200) NOT NULL COMMENT '服务地址（下单时快照，不随档案变更）',
  `expect_slot` VARCHAR(24) NOT NULL COMMENT '期望日期与时段（如 2026-12-25 AM）',
  `duration_min` SMALLINT NOT NULL COMMENT '预约时长（分钟）',
  `cycle_rule` VARCHAR(32) NULL COMMENT '周期规则（如 W2＝每周 2 次；空＝单次）',
  `special_need` VARCHAR(200) NULL COMMENT '特殊要求与忌口提示',
  `entrust_source` CHAR(2) NOT NULL COMMENT '委托来源：01 本人／02 家属代下／03 帮办代录／04 坐席代录',
  `operator_id` BIGINT NOT NULL COMMENT '经办账号（代下、代录必留）',
  `status_code` CHAR(3) NOT NULL DEFAULT '000' COMMENT '状态码：000 待提交／100 待受理／110 已受理待派单／120 已派单待接单／130 已接单待上门／140 服务中／150 待确认核验／125 待改派／160 异常挂起／170 已完成／180 已结算／900 已取消；只经 ENT-11 写入变更',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（计价版本与周期计算的基准）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_work_order_no` (`order_no`),
  KEY `idx_order_elder` (`elder_id`),
  KEY `idx_order_item` (`item_id`),
  KEY `idx_order_org` (`org_id`),
  KEY `idx_order_staff` (`staff_id`),
  KEY `idx_order_status` (`status_code`),
  KEY `idx_order_operator` (`operator_id`),
  CONSTRAINT `fk_work_order_elder_id` FOREIGN KEY (`elder_id`) REFERENCES `t_elder` (`id`),
  CONSTRAINT `fk_work_order_item_id` FOREIGN KEY (`item_id`) REFERENCES `t_service_price` (`id`),
  CONSTRAINT `fk_work_order_org_id` FOREIGN KEY (`org_id`) REFERENCES `t_org` (`id`),
  CONSTRAINT `fk_work_order_staff_id` FOREIGN KEY (`staff_id`) REFERENCES `t_staff` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-10 订单：status_code 只经 t_order_status_log 写入变更';

CREATE TABLE IF NOT EXISTS `t_order_status_log` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `order_no` VARCHAR(24) NOT NULL COMMENT '订单号',
  `from_status` CHAR(3) NULL COMMENT '原状态（创建时为空）',
  `to_status` CHAR(3) NOT NULL COMMENT '新状态（取值同 ENT-10.status_code）',
  `action` VARCHAR(16) NOT NULL COMMENT '动作：SUBMIT／ACCEPT／DISPATCH／TAKE／REFUSE／RECYCLE／CHECKIN／CHECKOUT／RECORD／CONFIRM／SETTLE／CANCEL／SUSPEND',
  `actor_id` BIGINT NULL COMMENT '操作账号（系统定时任务为空）',
  `actor_role` VARCHAR(16) NOT NULL COMMENT '操作角色：ELDER／FAMILY／STAFF／DISPATCH／COMMUNITY／FINANCE／SYSTEM',
  `op_time` DATETIME(3) NOT NULL COMMENT '操作时间（终端时间）',
  `server_time` DATETIME(3) NOT NULL COMMENT '服务器时间（双记；离线补传不改本列）',
  `offline_flag` TINYINT NOT NULL DEFAULT 0 COMMENT '1 补传（保留 op_time 原始时间戳并标“补传”）／0 在线',
  `basis` VARCHAR(200) NULL COMMENT '依据：拒单理由、改派原因、超时规则编号',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '写入时间（只增不改）',
  PRIMARY KEY (`id`),
  KEY `idx_status_log_order` (`order_no`, `server_time`) COMMENT '按订单还原状态时间线（G1）',
  KEY `idx_status_log_actor` (`actor_id`),
  CONSTRAINT `fk_order_status_log_order_no` FOREIGN KEY (`order_no`) REFERENCES `t_work_order` (`order_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-11 订单状态流水：只增不改，记录每次状态变更的时间、操作人、依据';

CREATE TABLE IF NOT EXISTS `t_dispatch` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `order_no` VARCHAR(24) NOT NULL COMMENT '订单号',
  `round_no` SMALLINT NOT NULL COMMENT '第几轮派单（每次改派 +1）；唯一约束 (order_no, round_no)',
  `candidate_snapshot` VARCHAR(1000) NULL COMMENT '候选快照（JSON）：五项条件命中情况——资质有效、排班空闲、半径覆盖、项目匹配、失能等级匹配（T13）',
  `to_staff_id` BIGINT NOT NULL COMMENT '派给人员（随 REL-12 同向）',
  `to_org_id` BIGINT NOT NULL COMMENT '派给机构（随 REL-09 同向）',
  `dispatch_mode` TINYINT NOT NULL COMMENT '1 系统建议采纳／2 人工改派／3 超时回收重派',
  `dispatch_at` DATETIME NOT NULL COMMENT '派单时间',
  `accept_deadline` DATETIME NOT NULL COMMENT '接单截止（到期未接单自动回收至 125，T14）',
  `accept_result` TINYINT NOT NULL DEFAULT 0 COMMENT '0 待接单／1 已接单／2 拒单／3 超时回收',
  `refuse_reason` VARCHAR(200) NULL COMMENT '拒单理由（拒单时必填，T15）',
  `cross_org_flag` TINYINT NOT NULL DEFAULT 0 COMMENT '1 跨机构改派（需街道确认）／0 同机构',
  `confirm_by` BIGINT NULL COMMENT '跨机构改派确认人',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dispatch_order_round` (`order_no`, `round_no`),
  KEY `idx_dispatch_to_staff` (`to_staff_id`),
  KEY `idx_dispatch_to_org` (`to_org_id`),
  KEY `idx_dispatch_deadline` (`accept_deadline`, `accept_result`) COMMENT '接单超时回收扫描（T14）',
  KEY `idx_dispatch_confirm_by` (`confirm_by`),
  CONSTRAINT `fk_dispatch_order_no` FOREIGN KEY (`order_no`) REFERENCES `t_work_order` (`order_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-12 派单与改派记录：唯一 (order_no, round_no)';

CREATE TABLE IF NOT EXISTS `t_checkin` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `order_no` VARCHAR(24) NOT NULL COMMENT '订单号（一单一条，1:1）',
  `staff_id` BIGINT NOT NULL COMMENT '实际签到护工（随 REL-12 同向）',
  `checkin_time_term` DATETIME(3) NOT NULL COMMENT '终端签到时间',
  `checkin_time_srv` DATETIME(3) NOT NULL COMMENT '服务器签到时间',
  `checkin_mask` TINYINT NOT NULL COMMENT '签到通道位掩码：1 定位／2 门牌码（扫胸牌或门牌二维码）／4 胸牌扫码；任一位通过即签到成功',
  `checkin_geo` VARCHAR(40) NULL COMMENT '签到坐标与精度（lat,lng,±m；加密，仅签到至签退区间采集，NFR-10）',
  `checkout_time_term` DATETIME(3) NULL COMMENT '终端签退时间',
  `checkout_time_srv` DATETIME(3) NULL COMMENT '服务器签退时间',
  `checkout_mask` TINYINT NULL COMMENT '签退通道位掩码（同签到）',
  `service_minutes` SMALLINT NULL COMMENT '核定服务时长（签到至签退，计入工时；改派不重复计）',
  `travel_minutes` SMALLINT NULL COMMENT '路途时长（不计工时，单独统计供调度参考）',
  `offline_flag` TINYINT NOT NULL DEFAULT 0 COMMENT '1 离线补传（保留原始时间戳，恢复网络 1 分钟内自动补传，T17）／0 在线',
  `pending_verify` TINYINT NOT NULL DEFAULT 0 COMMENT '1 待核实（双通道均未通过时允许提交但标记待核实）／0 已核实',
  `verify_by` BIGINT NULL COMMENT '社区核验人',
  `suspicious_flag` TINYINT NOT NULL DEFAULT 0 COMMENT '1 短时间异常距离或换机签到预警（NFR-11 防代签）／0 正常',
  `device_id` VARCHAR(64) NULL COMMENT '设备指纹（与账号绑定）',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_checkin_order` (`order_no`) COMMENT '一单一条签到签退记录（REL-15，1:1）',
  KEY `idx_checkin_staff` (`staff_id`),
  KEY `idx_checkin_verify_by` (`verify_by`),
  CONSTRAINT `fk_checkin_order_no` FOREIGN KEY (`order_no`) REFERENCES `t_work_order` (`order_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-13 签到签退记录：一单一条（order_no 唯一）';

CREATE TABLE IF NOT EXISTS `t_service_record` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `order_no` VARCHAR(24) NOT NULL COMMENT '订单号（一单一条，1:1）',
  `staff_id` BIGINT NOT NULL COMMENT '提交护工（随 REL-12 同向）',
  `checklist` VARCHAR(1000) NOT NULL COMMENT '逐项完成勾选（项目明细编码:1 完成／0 未完成，JSON）',
  `photo_before` VARCHAR(256) NULL COMMENT '服务前照片地址列表',
  `photo_after` VARCHAR(256) NULL COMMENT '服务后照片地址列表',
  `confirm_type` TINYINT NOT NULL COMMENT '1 电子签名／2 语音确认／3 照片留存（三选一，T18）',
  `confirm_by_name` VARCHAR(50) NULL COMMENT '确认人（长者或家属）',
  `confirm_at` DATETIME NULL COMMENT '确认时间',
  `submit_at` DATETIME NOT NULL COMMENT '提交时间（一次完整记录不超过 2 分钟，NFR-03）',
  `offline_flag` TINYINT NOT NULL DEFAULT 0 COMMENT '1 离线补传／0 在线',
  `remark` VARCHAR(200) NULL COMMENT '备注；发现跌倒、无应答、拒绝服务等异常时转 ENT-17',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_service_record_order` (`order_no`) COMMENT '一单一条服务记录（REL-16，1:1）',
  KEY `idx_service_record_staff` (`staff_id`),
  CONSTRAINT `fk_service_record_order_no` FOREIGN KEY (`order_no`) REFERENCES `t_work_order` (`order_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-14 服务记录与确认：一单一条（order_no 唯一）';

CREATE TABLE IF NOT EXISTS `t_evaluation` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `order_no` VARCHAR(24) NOT NULL COMMENT '被评价订单',
  `evaluator_id` BIGINT NOT NULL COMMENT '评价账号',
  `evaluator_role` TINYINT NOT NULL COMMENT '1 长者本人／2 家属',
  `eval_method` TINYINT NOT NULL COMMENT '1 大图标点选／2 语音口述',
  `score` TINYINT NOT NULL COMMENT '总体：1 满意／2 一般／3 不满意',
  `score_items` VARCHAR(20) NULL COMMENT '分项：态度、准时、规范，各 1—3',
  `content` VARCHAR(500) NULL COMMENT '文字或语音转写',
  `device_fp` VARCHAR(64) NULL COMMENT '评价设备指纹（防代评，T23）',
  `fast_flag` TINYINT NOT NULL DEFAULT 0 COMMENT '1 同设备短时“极速好评”被标记（触发人工回访）／0 正常',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_evaluation_order` (`order_no`),
  KEY `idx_evaluation_evaluator` (`evaluator_id`),
  CONSTRAINT `fk_evaluation_order_no` FOREIGN KEY (`order_no`) REFERENCES `t_work_order` (`order_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-15 服务评价：长者与家属各可评一次，含防代评设备指纹';


-- ============================================================
-- D 健康与应急（ENT-16—ENT-17）
-- ============================================================

CREATE TABLE IF NOT EXISTS `t_health_measure` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `elder_id` BIGINT NOT NULL COMMENT '长者',
  `order_no` VARCHAR(24) NULL COMMENT '上门时测得挂单；设备直传为空',
  `measure_item` TINYINT NOT NULL COMMENT '1 血压／2 血糖／3 血氧／4 体温／5 体重',
  `value_1` DECIMAL(6,2) NOT NULL COMMENT '主值（如收缩压）',
  `value_2` DECIMAL(6,2) NULL COMMENT '第二值（如舒张压）',
  `unit` VARCHAR(10) NOT NULL COMMENT '单位：mmHg／mmol/L／%／℃／kg',
  `measure_time` DATETIME NOT NULL COMMENT '测量时间',
  `device_id` VARCHAR(64) NULL COMMENT '设备编号（蓝牙读取；P02 模拟上报时填模拟设备号）',
  `measurer_id` BIGINT NULL COMMENT '测量人（设备直传为空）',
  `over_threshold` TINYINT NOT NULL DEFAULT 0 COMMENT '1 超阈值（即时提示并推送社区与家属，T19）／0 未超',
  `threshold_snapshot` VARCHAR(50) NULL COMMENT '当次阈值（如“收缩压≥140”）',
  `push_status` TINYINT NOT NULL DEFAULT 0 COMMENT '1 已推送／0 待推送（DF-14 出）',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_health_elder_time` (`elder_id`, `measure_time`),
  KEY `idx_health_order` (`order_no`),
  KEY `idx_health_measurer` (`measurer_id`),
  CONSTRAINT `fk_health_measure_elder_id` FOREIGN KEY (`elder_id`) REFERENCES `t_elder` (`id`),
  CONSTRAINT `fk_health_measure_order_no` FOREIGN KEY (`order_no`) REFERENCES `t_work_order` (`order_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-16 健康测量记录：超阈值即时提示并推送社区与家属';

CREATE TABLE IF NOT EXISTS `t_emergency_event` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `event_no` VARCHAR(24) NOT NULL COMMENT '事件编号',
  `elder_id` BIGINT NOT NULL COMMENT '长者',
  `order_no` VARCHAR(24) NULL COMMENT '关联订单（无单直呼为空）',
  `source` TINYINT NOT NULL COMMENT '1 一键呼叫／2 设备告警（简版为模拟上报）／3 跌倒／4 无应答／5 拒绝服务／6 环境风险／7 体征超阈值',
  `occur_at` DATETIME NOT NULL COMMENT '发生时间',
  `geo` VARCHAR(40) NULL COMMENT '发生位置（加密；无定位为空）',
  `level` TINYINT NOT NULL COMMENT '1 一般／2 紧急／3 危急',
  `current_layer` TINYINT NOT NULL DEFAULT 0 COMMENT '当前通知层级：0 未通知／1 家属／2 社区／3 120',
  `timeline` VARCHAR(1000) NOT NULL COMMENT '处置时间线（JSON）：call 呼叫／notify 通知／response 响应／arrive 到达／dispose 处置／revisit 回访，各含时间与操作人（T21）',
  `escalate_flag` TINYINT NOT NULL DEFAULT 0 COMMENT '1 发生过超时升级（家属超时→社区、社区超时→120 或街道）／0 未升级',
  `external_ref` VARCHAR(50) NULL COMMENT '120 接警号或转介回执号（DF-11、DF-22）',
  `status` TINYINT NOT NULL DEFAULT 0 COMMENT '0 待响应／1 响应中／2 已处置／3 已回访／4 误报／5 已升级',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_emergency_event_no` (`event_no`),
  KEY `idx_event_elder` (`elder_id`),
  KEY `idx_event_order` (`order_no`),
  KEY `idx_event_status` (`status`, `level`),
  CONSTRAINT `fk_emergency_event_elder_id` FOREIGN KEY (`elder_id`) REFERENCES `t_elder` (`id`),
  CONSTRAINT `fk_emergency_event_order_no` FOREIGN KEY (`order_no`) REFERENCES `t_work_order` (`order_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-17 异常与紧急事件：级联通知时间线与超时升级';


-- ============================================================
-- E 结算与监管（ENT-18—ENT-24）
-- ============================================================

CREATE TABLE IF NOT EXISTS `t_settlement` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `settle_no` VARCHAR(24) NOT NULL COMMENT '结算单号（月＋机构）',
  `org_id` BIGINT NOT NULL COMMENT '结算机构',
  `period` CHAR(7) NOT NULL COMMENT '结算月份（YYYY-MM）',
  `total_due_fen` BIGINT NOT NULL COMMENT '应付合计（分）',
  `total_subsidy_fen` BIGINT NOT NULL COMMENT '补贴合计（分）',
  `total_selfpay_fen` BIGINT NOT NULL COMMENT '自付合计（分）',
  `total_other_fen` BIGINT NOT NULL COMMENT '其他减免合计（分）',
  `item_count` INT NOT NULL COMMENT '有效明细条数',
  `check_status` TINYINT NOT NULL DEFAULT 0 COMMENT '0 未校验／1 一级校验通过／2 两级校验通过／3 校验不平挂起；应付＝补贴＋自付＋其他减免，且等于明细汇总（NFR-14、T25）',
  `diff_reason` VARCHAR(300) NULL COMMENT '差异原因与复核说明',
  `confirm_by` BIGINT NULL COMMENT '财务确认人',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_settlement_no` (`settle_no`),
  UNIQUE KEY `uk_settlement_org_period` (`org_id`, `period`) COMMENT '机构按月一张结算单',
  KEY `idx_settlement_confirm_by` (`confirm_by`),
  CONSTRAINT `fk_settlement_org_id` FOREIGN KEY (`org_id`) REFERENCES `t_org` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-18 结算单：机构按月一张，两级校验；应付＝补贴＋自付＋其他减免';

CREATE TABLE IF NOT EXISTS `t_settlement_item` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `settle_id` BIGINT NOT NULL COMMENT '所属结算单',
  `order_no` VARCHAR(24) NOT NULL COMMENT '订单号',
  `staff_id` BIGINT NOT NULL COMMENT '工时归属护工（最终承接人）',
  `service_minutes` SMALLINT NOT NULL COMMENT '核定工时（取 ENT-13）',
  `price_id` BIGINT NOT NULL COMMENT '价格版本行（订单创建时；计价快照引用，不画线）',
  `unit_price_fen` BIGINT NOT NULL COMMENT '单价（分）',
  `subsidy_rate` INT NOT NULL COMMENT '补贴比例（万分比快照）',
  `due_fen` BIGINT NOT NULL COMMENT '应付（分）',
  `subsidy_fen` BIGINT NOT NULL COMMENT '补贴（分）',
  `selfpay_fen` BIGINT NOT NULL COMMENT '自付（分）',
  `other_fen` BIGINT NOT NULL COMMENT '其他减免（分）',
  `valid_flag` TINYINT NOT NULL DEFAULT 1 COMMENT '1 有效／0 作废（改派时原承接人条目置 0，不计合计）',
  `adj_before_fen` BIGINT NULL COMMENT '调整前金额（分）',
  `adj_reason` VARCHAR(200) NULL COMMENT '调整原因',
  `adj_by` BIGINT NULL COMMENT '调整人',
  `check_result` TINYINT NOT NULL DEFAULT 1 COMMENT '1 平／2 不平（标差异）',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_settle_item_settle` (`settle_id`),
  KEY `idx_settle_item_order` (`order_no`),
  KEY `idx_settle_item_staff` (`staff_id`),
  KEY `idx_settle_item_price` (`price_id`),
  KEY `idx_settle_item_adj_by` (`adj_by`),
  CONSTRAINT `fk_settlement_item_settle_id` FOREIGN KEY (`settle_id`) REFERENCES `t_settlement` (`id`),
  CONSTRAINT `fk_settlement_item_order_no` FOREIGN KEY (`order_no`) REFERENCES `t_work_order` (`order_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-19 结算明细：一订单一明细（改派/拆单可多条），valid_flag=0 作废行不计合计';

CREATE TABLE IF NOT EXISTS `t_subsidy_batch` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `batch_no` VARCHAR(24) NOT NULL COMMENT '批次号',
  `area_code` VARCHAR(12) NOT NULL COMMENT '区或街道编码',
  `period` CHAR(7) NOT NULL COMMENT '申报期间（YYYY-MM）',
  `policy_ver` INT NULL COMMENT '适用价格政策版本',
  `item_count` INT NOT NULL COMMENT '名单条数',
  `total_fen` BIGINT NOT NULL COMMENT '申报总额（分）',
  `status` TINYINT NOT NULL DEFAULT 0 COMMENT '0 待生成／1 已生成清单／2 已申报／3 已拨付／4 已核销',
  `accept_no` VARCHAR(50) NULL COMMENT '受理号（回填）',
  `pay_receipt_no` VARCHAR(50) NULL COMMENT '拨付回执号（DF-10 入）',
  `created_by` BIGINT NOT NULL COMMENT '创建账号',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_subsidy_batch_no` (`batch_no`),
  KEY `idx_subsidy_batch_area` (`area_code`, `period`),
  KEY `idx_subsidy_batch_creator` (`created_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-20 补贴批次：按区按月的申报批次与拨付核销';

CREATE TABLE IF NOT EXISTS `t_subsidy_item` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `batch_id` BIGINT NOT NULL COMMENT '所属批次',
  `elder_id` BIGINT NOT NULL COMMENT '长者',
  `order_no` VARCHAR(24) NOT NULL COMMENT '订单号',
  `qualify` TINYINT NOT NULL COMMENT '1 符合／0 不符合',
  `unqual_reason` VARCHAR(200) NULL COMMENT '不符合原因：资格到期、失能等级不符、重复申报等（T27）',
  `subsidy_fen` BIGINT NOT NULL COMMENT '申报补贴（分）',
  `writeoff_status` TINYINT NOT NULL DEFAULT 0 COMMENT '0 未核销／1 已核销／2 核销异常（T28）',
  `writeoff_at` DATETIME NULL COMMENT '核销时间',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_subsidy_item_batch` (`batch_id`),
  KEY `idx_subsidy_item_elder` (`elder_id`),
  KEY `idx_subsidy_item_order` (`order_no`),
  CONSTRAINT `fk_subsidy_item_batch_id` FOREIGN KEY (`batch_id`) REFERENCES `t_subsidy_batch` (`id`),
  CONSTRAINT `fk_subsidy_item_elder_id` FOREIGN KEY (`elder_id`) REFERENCES `t_elder` (`id`),
  CONSTRAINT `fk_subsidy_item_order_no` FOREIGN KEY (`order_no`) REFERENCES `t_work_order` (`order_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-21 补贴申报名单：资格判定、金额与核销';

CREATE TABLE IF NOT EXISTS `t_complaint` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `complaint_no` VARCHAR(24) NOT NULL COMMENT '投诉单号',
  `source` TINYINT NOT NULL COMMENT '1 长者端／2 家属端／3 电话／4 回访转办／5 抽查发现',
  `elder_id` BIGINT NULL COMMENT '涉事长者',
  `order_no` VARCHAR(24) NULL COMMENT '关联订单',
  `category` VARCHAR(50) NOT NULL COMMENT '分类：服务质量／迟到早退／收费争议／服务态度／虚假签到／隐私泄露',
  `content` VARCHAR(500) NOT NULL COMMENT '投诉描述',
  `evidence_url` VARCHAR(256) NULL COMMENT '证据附件',
  `limit_hours` SMALLINT NOT NULL COMMENT '处置时限（小时）',
  `assignee_org_id` BIGINT NOT NULL COMMENT '处置机构',
  `assignee_id` BIGINT NULL COMMENT '处置人',
  `status` TINYINT NOT NULL DEFAULT 0 COMMENT '0 待受理／1 处置中／2 待反馈／3 已办结／4 已升级街道（T29）',
  `result` VARCHAR(500) NULL COMMENT '处置结果',
  `feedback` TINYINT NULL COMMENT '投诉人反馈：1 认可／2 不认可（退回继续处置，T30）／3 未反馈',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_complaint_no` (`complaint_no`),
  KEY `idx_complaint_order` (`order_no`),
  KEY `idx_complaint_elder` (`elder_id`),
  KEY `idx_complaint_org` (`assignee_org_id`),
  KEY `idx_complaint_assignee` (`assignee_id`),
  CONSTRAINT `fk_complaint_order_no` FOREIGN KEY (`order_no`) REFERENCES `t_work_order` (`order_no`),
  CONSTRAINT `fk_complaint_assignee_org_id` FOREIGN KEY (`assignee_org_id`) REFERENCES `t_org` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-22 投诉单：来源、分类、时限、处置与反馈';

CREATE TABLE IF NOT EXISTS `t_inspection` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `target_type` TINYINT NOT NULL COMMENT '1 工单／2 投诉单／3 服务评价（决定 target_no 指向哪张表）',
  `target_no` VARCHAR(24) NOT NULL COMMENT '对象编号（多态：订单号、投诉单号或评价 id）',
  `record_type` TINYINT NOT NULL COMMENT '1 随机抽查／2 投诉强制回访／3 异常单回访／4 防代评人工回访',
  `rule_code` VARCHAR(20) NOT NULL COMMENT '规则编号（如 SP-01 抽查 5%、RV-01 投诉必回访，T22）',
  `score` SMALLINT NULL COMMENT '抽查得分或扣分（进入结算，T22）',
  `conclusion` TINYINT NULL COMMENT '1 合格／2 不合格／3 待整改',
  `items` VARCHAR(500) NULL COMMENT '抽查项与扣分明细',
  `inspector_id` BIGINT NOT NULL COMMENT '抽查或回访人',
  `revisit_result` TINYINT NULL COMMENT '回访结果：1 认可／2 不认可／3 无法联系',
  `closed_at` DATETIME NULL COMMENT '办结时间',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_inspection_target` (`target_type`, `target_no`) COMMENT '多态对象查询：按 target_type＋target_no 定位',
  KEY `idx_inspection_inspector` (`inspector_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-23 抽查与回访记录：target_no 多态，按 target_type 区分（1 工单／2 投诉单／3 服务评价）';

CREATE TABLE IF NOT EXISTS `t_audit_log` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `actor_id` BIGINT NOT NULL COMMENT '操作账号',
  `actor_role` VARCHAR(16) NOT NULL COMMENT '操作角色',
  `org_id` BIGINT NULL COMMENT '所属机构（按机构检索用，行级权限边界）',
  `action_type` VARCHAR(24) NOT NULL COMMENT '类型：AUTH_CHANGE 授权变更／PRICE_CHANGE 价格变更／AMOUNT_ADJUST 金额调整／DATA_EXPORT 数据导出／SENSITIVE_QUERY 敏感查询／CROSS_ORG_QUERY 跨机构查询／CERT_AUDIT 资质审核',
  `target_type` VARCHAR(20) NOT NULL COMMENT '对象类型（实体名或表名）',
  `target_id` VARCHAR(40) NOT NULL COMMENT '对象编号',
  `before_val` VARCHAR(500) NULL COMMENT '变更前（脱敏）',
  `after_val` VARCHAR(500) NULL COMMENT '变更后（脱敏）',
  `client_ip` VARCHAR(45) NULL COMMENT '终端 IP',
  `device_fp` VARCHAR(64) NULL COMMENT '设备指纹',
  `happened_at` DATETIME(3) NOT NULL COMMENT '发生时间',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '写入时间（只增不改，保存不少于 3 年，NFR-13）',
  PRIMARY KEY (`id`),
  KEY `idx_audit_actor` (`actor_id`),
  KEY `idx_audit_org_time` (`org_id`, `happened_at`),
  KEY `idx_audit_action_time` (`action_type`, `happened_at`),
  KEY `idx_audit_target` (`target_type`, `target_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-24 审计日志：只增不改，保存不少于 3 年（NFR-13）';


-- ============================================================
-- F 消息（ENT-25）
-- ============================================================

CREATE TABLE IF NOT EXISTS `t_notification` (
  `id` BIGINT NOT NULL COMMENT '主键',
  `receiver_id` BIGINT NULL COMMENT '接收账号（按角色群发时为空）',
  `receiver_role` VARCHAR(16) NULL COMMENT '按角色群发时的角色码',
  `msg_type` TINYINT NOT NULL COMMENT '1 派单／2 改派／3 签到提醒／4 状态变化／5 到期提醒（资质、评估）／6 超时升级／7 告警推送／8 回访待办',
  `ref_type` VARCHAR(16) NULL COMMENT '关联对象类型',
  `ref_no` VARCHAR(24) NULL COMMENT '关联对象编号',
  `channel` TINYINT NOT NULL COMMENT '1 站内／2 短信／3 电话（H5 无强推送，重要提醒以短信或电话兜底，表2-4）',
  `status` TINYINT NOT NULL DEFAULT 0 COMMENT '0 未读／1 已读／2 已处理',
  `due_at` DATETIME NULL COMMENT '处理时限（到期未处理置顶并升级）',
  `escalated` TINYINT NOT NULL DEFAULT 0 COMMENT '1 已升级提醒／0 未升级',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_notification_receiver` (`receiver_id`, `status`),
  KEY `idx_notification_role` (`receiver_role`, `status`),
  KEY `idx_notification_ref` (`ref_type`, `ref_no`),
  CONSTRAINT `fk_notification_receiver_id` FOREIGN KEY (`receiver_id`) REFERENCES `t_account` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ENT-25 消息与待办：派单、到期、告警与回访提醒及处理状态';

SET FOREIGN_KEY_CHECKS = 1;
