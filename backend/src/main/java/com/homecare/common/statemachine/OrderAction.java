package com.homecare.common.statemachine;

/** 订单状态机动作（与 t_order_status_log.action 枚举一致）；各状态下允许的角色见 OrderStateMachine。 */
public enum OrderAction {

    SUBMIT("提交"),
    ACCEPT("受理"),
    DISPATCH("派单"),
    TAKE("接单"),
    REFUSE("拒单"),
    RECYCLE("超时回收"),
    CHECKIN("签到"),
    CHECKOUT("签退"),
    RECORD("服务记录"),
    CONFIRM("确认完成"),
    SETTLE("结算"),
    CANCEL("取消"),
    SUSPEND("异常挂起");

    private final String label;

    OrderAction(String label) {
        this.label = label;
    }

    public String getLabel() {
        return label;
    }
}
