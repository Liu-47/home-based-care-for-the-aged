package com.homecare.common.security;

import com.homecare.common.config.HomecareProperties;
import com.homecare.common.exception.BusinessException;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class JwtUtilsTest {

    private static JwtUtils jwtUtils(long expireHours) {
        HomecareProperties properties = new HomecareProperties();
        properties.getJwt().setSecret("unit-test-secret-0123456789-abcdefghij");
        properties.getJwt().setExpireHours(expireHours);
        return new JwtUtils(properties);
    }

    private static LoginUser staff() {
        LoginUser user = new LoginUser();
        user.setAccountId(92003L);
        user.setName("演示护工");
        user.setPhone("13900009003");
        user.setRoleCode("STAFF");
        user.setOrgId(91001L);
        RoleConfig.apply(user);
        return user;
    }

    @Test
    void generateAndParseRoundTrip() {
        JwtUtils utils = jwtUtils(2);
        String token = utils.generate(staff());
        LoginUser parsed = utils.parse(token);

        assertEquals(92003L, parsed.getAccountId());
        assertEquals("演示护工", parsed.getName());
        assertEquals("STAFF", parsed.getRoleCode());
        assertEquals("护工", parsed.getRoleName());
        assertEquals("s2", parsed.getEnd());
        assertEquals(91001L, parsed.getOrgId());
        assertTrue(parsed.getPermissions().contains("order:take"));
        assertFalse(parsed.getMenus().isEmpty());
    }

    @Test
    void tamperedTokenIsRejectedAsUnauthorized() {
        JwtUtils utils = jwtUtils(2);
        String token = utils.generate(staff());
        String tampered = token.substring(0, token.length() - 2) + "xx";
        BusinessException ex = assertThrows(BusinessException.class, () -> utils.parse(tampered));
        assertEquals(401, ex.getCode());
    }

    @Test
    void expiredTokenIsRejectedAsUnauthorized() {
        JwtUtils utils = jwtUtils(-1);
        String token = utils.generate(staff());
        BusinessException ex = assertThrows(BusinessException.class, () -> utils.parse(token));
        assertEquals(401, ex.getCode());
    }

    @Test
    void shortSecretIsPaddedAndStillWorks() {
        HomecareProperties properties = new HomecareProperties();
        properties.getJwt().setSecret("short");
        properties.getJwt().setExpireHours(1);
        JwtUtils utils = new JwtUtils(properties);
        LoginUser parsed = utils.parse(utils.generate(staff()));
        assertEquals(92003L, parsed.getAccountId());
    }
}
