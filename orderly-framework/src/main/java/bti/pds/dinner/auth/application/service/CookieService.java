package bti.pds.dinner.auth.application.service;

import org.jspecify.annotations.NonNull;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseCookie;
import org.springframework.stereotype.Service;


@Service
public class CookieService {
    private final TokenService tokenService;
    private final String cookieName;
    private final int expirationTime;
    private final boolean secure;
    private final String cookieDomain;

    public CookieService(
            TokenService tokenService,
            @Value("${app.security.cookie.name:orderly_token}") String cookieName,
            @Value("${app.security.jwt.expiration-seconds:300}") int expirationTime,
            @Value("${app.security.cookie.secure:false}") boolean secure,
            @Value("${app.security.cookie.domain:localhost}") String cookieDomain
    ) {
        this.tokenService = tokenService;
        this.cookieName = cookieName;
        this.expirationTime = expirationTime;
        this.secure = secure;
        this.cookieDomain = cookieDomain;
    }

    public String generateTokenCookie(String email, String userId, String role) {
        String token = tokenService.generateToken(email, userId, role);

        return buildCookie(token, expirationTime).toString();
    }

    public String getCleanCookie() {
        return buildCookie("", 0).toString();
    }

    private @NonNull ResponseCookie buildCookie(String value, int expirationTime) {
        ResponseCookie.ResponseCookieBuilder builder = ResponseCookie.from(cookieName, value)
                .httpOnly(true)
                .secure(secure)
                .path("/")
                .maxAge(expirationTime)
                .sameSite("lax");
        if (cookieDomain != null && !cookieDomain.isBlank()) {
            builder.domain(cookieDomain);
        }
        return builder.build();
    }
}
