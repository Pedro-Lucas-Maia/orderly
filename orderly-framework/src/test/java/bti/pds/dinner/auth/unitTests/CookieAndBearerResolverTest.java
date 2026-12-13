package bti.pds.dinner.auth.unitTests;

import bti.pds.dinner.auth.application.service.CookieService;
import bti.pds.dinner.auth.application.service.TokenService;
import bti.pds.dinner.auth.infrastructure.config.SecurityConfig;
import jakarta.servlet.http.Cookie;
import org.junit.jupiter.api.Test;
import org.mockito.Mockito;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.security.oauth2.server.resource.web.BearerTokenResolver;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

class CookieAndBearerResolverTest {

    private final BearerTokenResolver resolver = new SecurityConfig().bearerTokenResolver("orderly_pc_token");

    @Test
    void readsJwtFromConfiguredCookieAndIgnoresOtherInstanceCookies() {
        MockHttpServletRequest request = new MockHttpServletRequest();
        request.setCookies(new Cookie("orderly_burger_token", "burger-jwt"), new Cookie("orderly_pc_token", "pc-jwt"));

        assertEquals("pc-jwt", resolver.resolve(request));
    }

    @Test
    void ignoresCookieFromAnotherInstance() {
        MockHttpServletRequest request = new MockHttpServletRequest();
        request.setCookies(new Cookie("orderly_burger_token", "burger-jwt"));

        assertNull(resolver.resolve(request));
    }

    @Test
    void fallsBackToAuthorizationBearerHeader() {
        MockHttpServletRequest request = new MockHttpServletRequest();
        request.addHeader("Authorization", "Bearer header-jwt");

        assertEquals("header-jwt", resolver.resolve(request));
    }

    @Test
    void cookieServiceUsesInjectedCookieName() {
        TokenService tokenService = Mockito.mock(TokenService.class);
        Mockito.when(tokenService.generateToken("a@b.c", "1", "ROLE_USER")).thenReturn("jwt");
        CookieService service = new CookieService(tokenService, "orderly_pc_token", 300, false, "localhost");

        assertTrue(service.generateTokenCookie("a@b.c", "1", "ROLE_USER").startsWith("orderly_pc_token=jwt"));
        assertTrue(service.getCleanCookie().startsWith("orderly_pc_token="));
    }
}
