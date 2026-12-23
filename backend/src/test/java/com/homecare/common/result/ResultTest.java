package com.homecare.common.result;

import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

class ResultTest {

    @Test
    void okWrapsDataWithSuccessCode() {
        Result<String> result = Result.ok("data");
        assertEquals(200, result.getCode());
        assertEquals("data", result.getData());
    }

    @Test
    void failKeepsErrorCodeAndMessage() {
        Result<Void> result = Result.fail(ErrorCode.FORBIDDEN);
        assertEquals(403, result.getCode());
        assertNull(result.getData());
    }

    @Test
    void pageResultCarriesPagingFields() {
        PageResult<String> page = PageResult.of(1, 10, 1, List.of("row"));
        assertEquals(1, page.getPageNum());
        assertEquals(10, page.getPageSize());
        assertEquals(1, page.getTotal());
        assertEquals(1, page.getList().size());
    }
}
