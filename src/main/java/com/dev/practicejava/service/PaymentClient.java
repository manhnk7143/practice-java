package com.dev.practicejava.service;

import com.dev.practicejava.config.resilience4j.Resilience4jConfig;
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
import io.github.resilience4j.ratelimiter.annotation.RateLimiter;
import io.github.resilience4j.retry.annotation.Retry;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;

@Service
@RequiredArgsConstructor
@Log4j2
public class PaymentClient {

    private final RestTemplate restTemplate;

    /**
     * Gọi Payment Service với Circuit Breaker bảo vệ
     * Thứ tự xử lý: Retry -> CircuitBreaker -> TimeLimiter -> Bulkhead
     */
    @CircuitBreaker(name = Resilience4jConfig.PAYMENT_SERVICE, fallbackMethod = "processPaymentFallback")
    @Retry(name = Resilience4jConfig.PAYMENT_SERVICE)
//    @TimeLimiter(name = Resilience4jConfig.PAYMENT_SERVICE)
    @RateLimiter(name = Resilience4jConfig.PAYMENT_SERVICE)
    public String processPayment(String request) {
        log.info("Request: {}", request);
        return "ok";
    }

    public String processPaymentFallback(String request, Throwable t) {
        log.warn("Fallback triggered for request: {}. Reason: {}", request, t.getMessage());
        return "not-ok";
    }

}
