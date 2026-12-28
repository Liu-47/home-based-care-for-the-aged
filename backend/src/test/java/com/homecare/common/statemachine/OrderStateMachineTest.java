package com.homecare.common.statemachine;

import com.homecare.common.exception.BusinessException;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class OrderStateMachineTest {

    @Test
    void mainChainFollowsLegalTransitions() {
        String status = "000";
        status = OrderStateMachine.next(status, OrderAction.SUBMIT, "ELDER");
        assertEquals("100", status);
        status = OrderStateMachine.next(status, OrderAction.ACCEPT, "COMMUNITY");
        assertEquals("110", status);
        status = OrderStateMachine.next(status, OrderAction.DISPATCH, "DISPATCH");
        assertEquals("120", status);
        status = OrderStateMachine.next(status, OrderAction.TAKE, "STAFF");
        assertEquals("130", status);
        status = OrderStateMachine.next(status, OrderAction.CHECKIN, "STAFF");
        assertEquals("140", status);
        status = OrderStateMachine.next(status, OrderAction.RECORD, "STAFF");
        assertEquals("140", status);
        status = OrderStateMachine.next(status, OrderAction.CHECKOUT, "STAFF");
        assertEquals("150", status);
        status = OrderStateMachine.next(status, OrderAction.CONFIRM, "ELDER");
        assertEquals("170", status);
        status = OrderStateMachine.next(status, OrderAction.SETTLE, "FINANCE");
        assertEquals("180", status);
        assertTrue(OrderStateMachine.allowedActions(status).isEmpty());
    }

    @Test
    void refuseAndRecycleLeadToReassign() {
        assertEquals("125", OrderStateMachine.next("120", OrderAction.REFUSE, "STAFF"));
        assertEquals("125", OrderStateMachine.next("120", OrderAction.RECYCLE, "SYSTEM"));
        assertEquals("125", OrderStateMachine.next("120", OrderAction.RECYCLE, "DISPATCH"));
        assertEquals("120", OrderStateMachine.next("125", OrderAction.DISPATCH, "DISPATCH"));
        assertEquals("120", OrderStateMachine.next("125", OrderAction.DISPATCH, "ORG_ADMIN"));
    }

    @Test
    void suspendCanBeConfirmedOrCancelled() {
        assertEquals("160", OrderStateMachine.next("140", OrderAction.SUSPEND, "STAFF"));
        assertEquals("160", OrderStateMachine.next("150", OrderAction.SUSPEND, "COMMUNITY"));
        assertEquals("170", OrderStateMachine.next("160", OrderAction.CONFIRM, "ADMIN"));
        assertEquals("900", OrderStateMachine.next("160", OrderAction.CANCEL, "COMMUNITY"));
    }

    @Test
    void cancelIsOnlyAllowedBeforeCompletion() {
        assertEquals("900", OrderStateMachine.next("000", OrderAction.CANCEL, "ELDER"));
        assertEquals("900", OrderStateMachine.next("100", OrderAction.CANCEL, "FAMILY"));
        assertEquals("900", OrderStateMachine.next("130", OrderAction.CANCEL, "COMMUNITY"));
        assertIllegal("170", OrderAction.CANCEL, "ADMIN");
        assertIllegal("900", OrderAction.SUBMIT, "ELDER");
    }

    @Test
    void illegalJumpReportsConflictWithOriginalStatus() {
        BusinessException ex = assertThrows(BusinessException.class,
                () -> OrderStateMachine.next("000", OrderAction.CHECKIN, "STAFF"));
        assertEquals(409, ex.getCode());
        assertTrue(ex.getMessage().contains("000"));
        assertTrue(ex.getMessage().contains("待提交"));

        BusinessException skip = assertThrows(BusinessException.class,
                () -> OrderStateMachine.next("100", OrderAction.CHECKIN, "STAFF"));
        assertEquals(409, skip.getCode());
        assertTrue(skip.getMessage().contains("100"));
        assertTrue(skip.getMessage().contains("ACCEPT"));
    }

    @Test
    void wrongRoleIsForbidden() {
        BusinessException ex = assertThrows(BusinessException.class,
                () -> OrderStateMachine.next("120", OrderAction.TAKE, "ELDER"));
        assertEquals(403, ex.getCode());

        BusinessException nullRole = assertThrows(BusinessException.class,
                () -> OrderStateMachine.next("100", OrderAction.ACCEPT, null));
        assertEquals(403, nullRole.getCode());
    }

    @Test
    void unknownStatusHasNoAllowedActions() {
        assertTrue(OrderStateMachine.allowedActions("999").isEmpty());
        assertIllegal("999", OrderAction.SUBMIT, "ADMIN");
    }

    private static void assertIllegal(String from, OrderAction action, String role) {
        BusinessException ex = assertThrows(BusinessException.class,
                () -> OrderStateMachine.next(from, action, role));
        assertEquals(409, ex.getCode());
    }
}
