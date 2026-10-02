package com.dev.practicejava.lab.resilience;

import com.dev.practicejava.lab.resilience.Resilience4jConfig;
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
import io.github.resilience4j.ratelimiter.annotation.RateLimiter;
import io.github.resilience4j.retry.annotation.Retry;
import lombok.RequiredArgsConstructor;
import lombok.SneakyThrows;
import lombok.extern.log4j.Log4j2;
import org.springframework.stereotype.Service;

import java.util.concurrent.TimeoutException;

@Service
@RequiredArgsConstructor
@Log4j2
public class PaymentClient {

    /**
     * Gọi Payment Service với Circuit Breaker bảo vệ
     * Thứ tự xử lý: Retry -> CircuitBreaker -> TimeLimiter -> Bulkhead
     */
    @SneakyThrows
    @CircuitBreaker(name = Resilience4jConfig.PAYMENT_SERVICE, fallbackMethod = "processPaymentFallback")
    @Retry(name = Resilience4jConfig.PAYMENT_SERVICE)
//    @TimeLimiter(name = Resilience4jConfig.PAYMENT_SERVICE) // TimeLimiter thường dùng cho các phương thức trả về CompletableFuture hoặc Mono/Flux (Reactive) để có thể timeout bất đồng bộ, tránh block thread chính.
    @RateLimiter(name = Resilience4jConfig.PAYMENT_SERVICE)
    public String processPayment(String type) {
        log.info("Request: {}", type);
        if ("ok".equalsIgnoreCase(type)) {
            return "ok";
        }
        throw new TimeoutException("Simulated payment failure");
    }

    public String processPaymentFallback(String type, Throwable t) {
        log.warn("Fallback triggered for request: {}. Reason: {}", type, t.getMessage());
        return "not-ok";
    }

}
