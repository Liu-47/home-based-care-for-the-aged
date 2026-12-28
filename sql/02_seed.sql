-- 仅供开发和课程演示。全部身份、联系方式和业务记录均为虚构。
USE homecare;
SET NAMES utf8mb4;

-- 报告未设字典表。统一将编码作为字符串返回，保留订单状态前导零。
CREATE OR REPLACE SQL SECURITY INVOKER VIEW v_demo_dict (dict_type, code, label) AS
SELECT 'role', 'ELDER', '长者' UNION ALL
SELECT 'role', 'FAMILY', '家属' UNION ALL
SELECT 'role', 'STAFF', '护工' UNION ALL
SELECT 'role', 'DISPATCH', '调度员' UNION ALL
SELECT 'role', 'ORG_ADMIN', '机构管理员' UNION ALL
SELECT 'role', 'COMMUNITY', '社区' UNION ALL
SELECT 'role', 'FINANCE', '财务' UNION ALL
SELECT 'role', 'REG', '监管' UNION ALL
SELECT 'role', 'ADMIN', '运维' UNION ALL
SELECT 'elder_tag', '独居', '独居' UNION ALL
SELECT 'elder_tag', '失能', '失能' UNION ALL
SELECT 'elder_tag', '认知障碍', '认知障碍' UNION ALL
SELECT 'elder_tag', '低保', '低保' UNION ALL
SELECT 'elder_tag', '高龄', '高龄' UNION ALL
SELECT 'care_level', '0', '能力完好' UNION ALL
SELECT 'care_level', '1', '轻度失能' UNION ALL
SELECT 'care_level', '2', '中度失能' UNION ALL
SELECT 'care_level', '3', '重度失能' UNION ALL
SELECT 'category', '1', '助餐' UNION ALL
SELECT 'category', '2', '家政生活照料' UNION ALL
SELECT 'category', '3', '助浴助洁' UNION ALL
SELECT 'category', '4', '专科护理' UNION ALL
SELECT 'category', '5', '陪诊' UNION ALL
SELECT 'category', '6', '延续护理' UNION ALL
SELECT 'slot', 'AM', '上午' UNION ALL
SELECT 'slot', 'PM', '下午' UNION ALL
SELECT 'slot', 'EVE', '晚间' UNION ALL
SELECT 'slot', 'NIGHT', '夜间值班' UNION ALL
SELECT 'order_status', '000', '待提交' UNION ALL
SELECT 'order_status', '100', '待受理' UNION ALL
SELECT 'order_status', '110', '已受理待派单' UNION ALL
SELECT 'order_status', '120', '已派单待接单' UNION ALL
SELECT 'order_status', '125', '待改派' UNION ALL
SELECT 'order_status', '130', '已接单待上门' UNION ALL
SELECT 'order_status', '140', '服务中' UNION ALL
SELECT 'order_status', '150', '待确认核验' UNION ALL
SELECT 'order_status', '160', '异常挂起' UNION ALL
SELECT 'order_status', '170', '已完成' UNION ALL
SELECT 'order_status', '180', '已结算' UNION ALL
SELECT 'order_status', '900', '已取消';

-- 整批提交。以演示机构为标记，重跑保留联调期间修改的业务数据。
DROP PROCEDURE IF EXISTS sp_homecare_demo_seed_v1;
DELIMITER //
CREATE PROCEDURE sp_homecare_demo_seed_v1()
SQL SECURITY INVOKER
seed: BEGIN
  DECLARE d DATE DEFAULT (DATE(NOW() - INTERVAL 10 MINUTE));
  DECLARE prev_day DATE DEFAULT (LAST_DAY(d - INTERVAL 1 MONTH) - INTERVAL 5 DAY);
  DECLARE base DATE DEFAULT (prev_day - INTERVAL 30 DAY);
  DECLARE done_no VARCHAR(24) DEFAULT (DATE_FORMAT(prev_day,'WO%Y%m%d9001'));
  DECLARE taken_no VARCHAR(24) DEFAULT (DATE_FORMAT(d,'WO%Y%m%d9002'));
  DECLARE new_no VARCHAR(24) DEFAULT (DATE_FORMAT(d,'WO%Y%m%d9003'));
  DECLARE ts DATETIME DEFAULT (NOW() - INTERVAL 10 MINUTE);
  DECLARE service_at DATETIME DEFAULT (TIMESTAMP(prev_day,'09:00:00'));
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
  IF EXISTS (SELECT 1 FROM t_org WHERE id=91001 AND contract_no='DEMO-HC-V1') THEN
    COMMIT;
    SELECT '演示数据已初始化，跳过写入' AS result;
    LEAVE seed;
  END IF;

  INSERT INTO t_org (id,org_name,org_type,parent_id,area_codes,radius_km,service_items,contract_no,created_at) VALUES
    (91001,'晴川养老服务中心（演示）',1,NULL,'990001',5,'HOME-01,MEAL-01,BATH-01','DEMO-HC-V1',base),
    (91002,'晴川社区站（演示）',2,91001,'990001',3,'HOME-01','DEMO-STATION',base),
    (91003,'青禾护理中心（演示）',1,NULL,'990002',5,'NURSE-01,ESC-01,CONT-01','DEMO-SECOND',base);

  -- 验证码登录，无固定密码。测试环境须禁用真实外呼与短信。
  INSERT INTO t_account (id,phone,name,role_code,org_id,created_at) VALUES
    (92001,'13900009001','演示长者','ELDER',91002,base),
    (92002,'13900009002','演示家属','FAMILY',91002,base),
    (92003,'13900009003','演示护工','STAFF',91001,base),
    (92004,'13900009004','演示调度','DISPATCH',91001,base),
    (92005,'13900009005','演示机构管理员','ORG_ADMIN',91001,base),
    (92006,'13900009006','演示社区专员','COMMUNITY',91002,base),
    (92007,'13900009007','演示财务','FINANCE',91001,base),
    (92008,'13900009008','演示监管','REG',NULL,base),
    (92009,'13900009009','演示运维','ADMIN',NULL,base),
    (92010,'13900009010','演示青禾管理员','ORG_ADMIN',91003,base);

  INSERT INTO t_elder (id,name,gender,birth_date,id_card_no,phone,addr_detail,community_id,care_level,tags,created_at) VALUES
    (93001,'演示长者',2,'1942-05-03','DEMO-ID-A','13900009001','晴川示范区A栋',91002,2,'高龄,失能',base),
    (93002,'演示长者乙',1,'1952-08-10','DEMO-ID-B',NULL,'晴川示范区B栋',91002,NULL,'独居',base);
  INSERT INTO t_elder_binding (id,account_id,elder_id,relation,auth_scope,entrust_source,valid_from,consent_at,created_at) VALUES
    (94001,92001,93001,'01','ORDER,HEALTH,FEE,CONFIRM','01',base,base,base),
    (94002,92002,93001,'03','ORDER,HEALTH,FEE,CONFIRM','02',base,base,base);
  INSERT INTO t_assessment (id,elder_id,apply_source,assess_org,assessor,disable_level,conclusion,valid_from,valid_to,status,created_at) VALUES
    (95001,93001,1,'晴川社区站','演示评估员',2,'中度失能',base,d+INTERVAL 1 YEAR,2,base),
    (95002,93002,2,'晴川社区站',NULL,NULL,NULL,NULL,NULL,0,ts);

  INSERT INTO t_staff (id,name,phone,org_id,employment,staff_type,skills,max_disable_level,area_codes,account_id,accept_status,created_at)
    VALUES (96001,'演示护工','13900009003',91001,1,1,'HOME-01,MEAL-01',3,'990001',92003,1,base);
  INSERT INTO t_staff_cert (id,staff_id,cert_type,cert_no,issuer,valid_from,valid_to,audit_status,audit_by,created_at) VALUES
    (97001,96001,1,'DEMO-HEALTH','演示中心',base,d+INTERVAL 6 MONTH,1,92005,base),
    (97002,96001,2,'DEMO-CARE','演示中心',base,d+INTERVAL 1 YEAR,1,92005,base);
  INSERT INTO t_staff_schedule (id,staff_id,work_date,slot_code,start_time,end_time,area_codes,slot_status,updated_by,updated_at) VALUES
    (98001,96001,prev_day,'AM','09:00','10:00','990001',2,92004,base),
    (98002,96001,d+INTERVAL 1 DAY,'AM','09:00','10:00','990001',2,92004,ts),
    (98003,96001,d+INTERVAL 1 DAY,'PM','14:00','17:00','990001',1,92004,ts);

  INSERT INTO t_service_price (id,item_code,item_name,category,std_duration_min,unit,price_fen,subsidy_rate,selfpay_rate,apply_levels,version_no,effective_from,status,published_by,published_at) VALUES
    (99001,'HOME-01','居家清洁',2,60,'HOUR',6000,7000,3000,'0123',1,base,1,92005,base),
    (99002,'MEAL-01','送餐上门',1,30,'MEAL',2000,5000,5000,'0123',1,base,1,92005,base),
    (99003,'BATH-01','上门助浴',3,60,'VISIT',9000,7000,3000,'123',1,base,1,92005,base),
    (99004,'NURSE-01','专科护理',4,45,'VISIT',8000,5000,5000,'23',1,base,1,92005,base),
    (99005,'ESC-01','陪诊服务',5,60,'HOUR',5000,3000,7000,'0123',1,base,1,92005,base),
    (99006,'CONT-01','延续护理',6,60,'VISIT',7500,5000,5000,'23',1,base,1,92005,base);

  INSERT INTO t_work_order (id,order_no,elder_id,item_id,org_id,staff_id,addr_detail,expect_slot,duration_min,entrust_source,operator_id,status_code,created_at) VALUES
    (101001,done_no,93001,99001,91001,96001,'晴川示范区A栋',CONCAT(prev_day,' AM'),60,'01',92001,'180',service_at-INTERVAL 1 HOUR),
    (101002,taken_no,93001,99001,91001,96001,'晴川示范区A栋',CONCAT(d+INTERVAL 1 DAY,' AM'),60,'02',92002,'130',ts),
    (101003,new_no,93001,99001,NULL,NULL,'晴川示范区A栋',CONCAT(d+INTERVAL 1 DAY,' PM'),60,'01',92001,'100',ts);

  -- 两笔派单共用相同的五项候选条件
  INSERT INTO t_dispatch (id,order_no,round_no,candidate_snapshot,to_staff_id,to_org_id,dispatch_mode,dispatch_at,accept_deadline,accept_result,created_at)
  SELECT id+1000,order_no,1,JSON_OBJECT('cert',1,'schedule',1,'area',1,'skill',1,'level',1),
         staff_id,org_id,1,created_at+INTERVAL 2 MINUTE,created_at+INTERVAL 17 MINUTE,1,created_at+INTERVAL 2 MINUTE
  FROM t_work_order WHERE id IN (101001,101002);

  INSERT INTO t_order_status_log (id,order_no,from_status,to_status,action,actor_id,actor_role,op_time,server_time,created_at)
  SELECT events.id,events.order_no,events.src,events.dest,events.act,a.id,a.role_code,events.at_time,events.at_time,events.at_time
  FROM (
    SELECT 103001 id, done_no order_no, NULL src, '100' dest, 'SUBMIT' act, 92001 actor, service_at-INTERVAL 1 HOUR+INTERVAL 0 MINUTE at_time UNION ALL
    SELECT 103002 id, done_no order_no, '100' src, '110' dest, 'ACCEPT' act, 92006 actor, service_at-INTERVAL 1 HOUR+INTERVAL 1 MINUTE at_time UNION ALL
    SELECT 103003 id, done_no order_no, '110' src, '120' dest, 'DISPATCH' act, 92004 actor, service_at-INTERVAL 1 HOUR+INTERVAL 2 MINUTE at_time UNION ALL
    SELECT 103004 id, done_no order_no, '120' src, '130' dest, 'TAKE' act, 92003 actor, service_at-INTERVAL 1 HOUR+INTERVAL 3 MINUTE at_time UNION ALL
    SELECT 103005 id, done_no order_no, '130' src, '140' dest, 'CHECKIN' act, 92003 actor, service_at+INTERVAL 0 MINUTE at_time UNION ALL
    SELECT 103006 id, done_no order_no, '140' src, '150' dest, 'CHECKOUT' act, 92003 actor, service_at+INTERVAL 60 MINUTE at_time UNION ALL
    SELECT 103007 id, done_no order_no, '150' src, '170' dest, 'CONFIRM' act, 92001 actor, service_at+INTERVAL 65 MINUTE at_time UNION ALL
    SELECT 103008 id, done_no order_no, '170' src, '180' dest, 'SETTLE' act, 92007 actor, ts at_time UNION ALL
    SELECT 103011 id, taken_no order_no, NULL src, '100' dest, 'SUBMIT' act, 92002 actor, ts+INTERVAL 0 MINUTE at_time UNION ALL
    SELECT 103012 id, taken_no order_no, '100' src, '110' dest, 'ACCEPT' act, 92006 actor, ts+INTERVAL 1 MINUTE at_time UNION ALL
    SELECT 103013 id, taken_no order_no, '110' src, '120' dest, 'DISPATCH' act, 92004 actor, ts+INTERVAL 2 MINUTE at_time UNION ALL
    SELECT 103014 id, taken_no order_no, '120' src, '130' dest, 'TAKE' act, 92003 actor, ts+INTERVAL 3 MINUTE at_time UNION ALL
    SELECT 103021 id, new_no order_no, NULL src, '100' dest, 'SUBMIT' act, 92001 actor, ts+INTERVAL 0 MINUTE at_time
  ) events JOIN t_account a ON a.id=events.actor;

  INSERT INTO t_checkin (id,order_no,staff_id,checkin_time_term,checkin_time_srv,checkin_mask,checkout_time_term,checkout_time_srv,checkout_mask,service_minutes,travel_minutes,device_id,created_at)
    VALUES (104001,done_no,96001,service_at,service_at,2,service_at+INTERVAL 1 HOUR,service_at+INTERVAL 1 HOUR,2,60,15,'DEMO-DEVICE',service_at);
  INSERT INTO t_service_record (id,order_no,staff_id,checklist,confirm_type,confirm_by_name,confirm_at,submit_at,created_at)
    VALUES (105001,done_no,96001,'{"floor":1,"kitchen":1}',1,'演示长者',service_at+INTERVAL 65 MINUTE,service_at+INTERVAL 60 MINUTE,service_at+INTERVAL 60 MINUTE);
  INSERT INTO t_evaluation (id,order_no,evaluator_id,evaluator_role,eval_method,score,content,created_at)
    VALUES (106001,done_no,92001,1,1,2,'清洁完成，希望提前告知到达时间',service_at+INTERVAL 70 MINUTE);
  INSERT INTO t_health_measure (id,elder_id,order_no,measure_item,value_1,value_2,unit,measure_time,device_id,measurer_id,created_at)
    VALUES (107001,93001,done_no,1,122,78,'mmHg',service_at+INTERVAL 5 MINUTE,'DEMO-BP',92003,service_at+INTERVAL 5 MINUTE);
  INSERT INTO t_emergency_event (id,event_no,elder_id,source,occur_at,level,timeline,status,created_at)
    VALUES (108001,'DEMO-EV-01',93001,1,ts,1,JSON_ARRAY(JSON_OBJECT('action','call','time',ts,'actor',92001)),0,ts);

  -- 上月 1 小时清洁，6000 分 = 补贴 4200 分 + 自付 1800 分
  INSERT INTO t_settlement (id,settle_no,org_id,period,total_due_fen,total_subsidy_fen,total_selfpay_fen,total_other_fen,item_count,check_status,confirm_by,created_at)
    VALUES (109001,DATE_FORMAT(prev_day,'ST%Y%m91001'),91001,DATE_FORMAT(prev_day,'%Y-%m'),6000,4200,1800,0,1,2,92007,ts);
  INSERT INTO t_settlement_item (id,settle_id,order_no,staff_id,service_minutes,price_id,unit_price_fen,subsidy_rate,due_fen,subsidy_fen,selfpay_fen,other_fen,created_at)
    VALUES (110001,109001,done_no,96001,60,99001,6000,7000,6000,4200,1800,0,ts);
  INSERT INTO t_subsidy_batch (id,batch_no,area_code,period,policy_ver,item_count,total_fen,status,created_by,created_at)
    VALUES (111001,'DEMO-SB-01','990001',DATE_FORMAT(prev_day,'%Y-%m'),1,1,4200,1,92007,ts);
  INSERT INTO t_subsidy_item (id,batch_id,elder_id,order_no,qualify,subsidy_fen,created_at)
    VALUES (112001,111001,93001,done_no,1,4200,ts);

  INSERT INTO t_complaint (id,complaint_no,source,elder_id,order_no,category,content,limit_hours,assignee_org_id,assignee_id,status,result,feedback,created_at)
    VALUES (113001,'DEMO-CP-01',1,93001,done_no,'服务质量','上门前没有提前联系',48,91002,92006,3,'已约定下次提前联系',1,service_at+INTERVAL 2 HOUR);
  INSERT INTO t_inspection (id,target_type,target_no,record_type,rule_code,conclusion,inspector_id,revisit_result,closed_at,created_at)
    VALUES (114001,2,'DEMO-CP-01',2,'RV-01',1,92006,1,service_at+INTERVAL 4 HOUR,service_at+INTERVAL 3 HOUR);
  INSERT INTO t_audit_log (id,actor_id,actor_role,org_id,action_type,target_type,target_id,before_val,after_val,happened_at,created_at)
    VALUES (115001,92005,'ORG_ADMIN',91001,'CERT_AUDIT','t_staff_cert','97001','待审','通过',base,base);
  INSERT INTO t_notification (id,receiver_id,msg_type,ref_type,ref_no,channel,status,created_at) VALUES
    (116001,92003,1,'ORDER',taken_no,1,2,ts+INTERVAL 2 MINUTE),
    (116002,92006,4,'ORDER',new_no,1,0,ts),
    (116003,92002,7,'EVENT','DEMO-EV-01',1,0,ts);
  COMMIT;
END//
DELIMITER ;
CALL sp_homecare_demo_seed_v1();
DROP PROCEDURE sp_homecare_demo_seed_v1;
