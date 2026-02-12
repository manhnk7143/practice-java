package com.dev.practicejava.config.resilience4j;

import io.github.resilience4j.bulkhead.Bulkhead;
import io.github.resilience4j.bulkhead.BulkheadConfig;
import io.github.resilience4j.bulkhead.BulkheadRegistry;
import io.github.resilience4j.circuitbreaker.CircuitBreaker;
import io.github.resilience4j.circuitbreaker.CircuitBreakerConfig;
import io.github.resilience4j.circuitbreaker.CircuitBreakerRegistry;
import io.github.resilience4j.micrometer.tagged.*;
import io.github.resilience4j.ratelimiter.RateLimiter;
import io.github.resilience4j.ratelimiter.RateLimiterConfig;
import io.github.resilience4j.ratelimiter.RateLimiterRegistry;
import io.github.resilience4j.retry.Retry;
import io.github.resilience4j.retry.RetryConfig;
import io.github.resilience4j.retry.RetryRegistry;
import io.github.resilience4j.timelimiter.TimeLimiter;
import io.github.resilience4j.timelimiter.TimeLimiterConfig;
import io.github.resilience4j.timelimiter.TimeLimiterRegistry;
import io.micrometer.core.instrument.MeterRegistry;
import lombok.extern.log4j.Log4j2;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.client.HttpServerErrorException;

import java.io.IOException;
import java.net.ConnectException;
import java.time.Duration;
import java.util.concurrent.TimeoutException;

@Log4j2
@Configuration
public class Resilience4jConfig {

    public static final String PAYMENT_SERVICE = "paymentService";
    public static final String INVENTORY_SERVICE = "inventoryService";

    @Bean
    public CircuitBreakerRegistry circuitBreakerRegistry() {
        CircuitBreakerConfig defaultConfig = CircuitBreakerConfig.custom()
                .slidingWindowSize(10) // Số lượng calls để tính failure rate
                .slidingWindowType(CircuitBreakerConfig.SlidingWindowType.COUNT_BASED) // COUNT_BASED: Nhớ N cuộc gọi gần nhất - TIME_BASED: Nhớ các cuộc gọi trong N giây gần nhất (N: slidingWindowSize)
                .minimumNumberOfCalls(5) // Hệ thống chỉ bắt đầu tính tỷ lệ lỗi sau khi đã có ít nhất 5 cuộc gọi.

                .failureRateThreshold(50) // Nếu tỷ lệ lỗi slidingWindowSize (ví dụ 10 calls ở trên) lớn hơn hoặc bằng 50%, cầu chì sẽ nhảy sang trạng thái OPEN.
                .slowCallRateThreshold(100) // Nếu tỷ lệ cuộc gọi chậm lớn hơn hoặc bằng 100%, cầu chì sẽ nhảy sang trạng thái OPEN.
                .slowCallDurationThreshold(Duration.ofMillis(2000)) // Định nghĩa một cuộc gọi là "chậm" nếu nó mất hơn 2 giây.

                .waitDurationInOpenState(Duration.ofSeconds(30)) // Khi ở trạng thái OPEN, Circuit Breaker sẽ chờ 30 giây trước khi chuyển sang trạng thái HALF_OPEN để thử lại.
                .permittedNumberOfCallsInHalfOpenState(3) // Khi ở trạng thái HALF_OPEN, chỉ cho phép 3 cuộc gọi thử nghiệm để kiểm tra xem dịch vụ đã ổn định trở lại hay chưa, nếu cả 3 calls thành công -> CLOSED, nếu vẫn thất bại -> OPEN và đợi 30s.
                .automaticTransitionFromOpenToHalfOpenEnabled(true) // Tự động chuyển từ OPEN sang HALF_OPEN sau thời gian chờ định nghĩa ở trên.
                .recordExceptions(IOException.class,
                        ConnectException.class,
                        TimeoutException.class,
                        HttpServerErrorException.class) // Các exception được coi là lỗi và sẽ được ghi nhận bởi Circuit Breaker
//                .ignoreExceptions(BusinessException.class) // Các exception này sẽ bị bỏ qua, không được ghi nhận là lỗi
                .build();

        CircuitBreakerRegistry registry = CircuitBreakerRegistry.of(defaultConfig);
        registry.getEventPublisher().onEntryAdded(event ->
                registerAllListeners(event.getAddedEntry())
        );

        return registry;
    }

    // --- 1. RETRY CONFIG ---
    @Bean
    public RetryRegistry retryRegistry() {
        RetryConfig config = RetryConfig.custom()
                .maxAttempts(3)
                .waitDuration(Duration.ofSeconds(1))
                .retryExceptions(IOException.class)
                .build();
        return RetryRegistry.of(config);
    }

    // --- 2. RATE LIMITER CONFIG ---
    @Bean
    public RateLimiterRegistry rateLimiterRegistry() {
        RateLimiterConfig config = RateLimiterConfig.custom()
                .limitForPeriod(100)
                .limitRefreshPeriod(Duration.ofSeconds(1))
                .timeoutDuration(Duration.ofMillis(500)) // Thời gian thread chờ để có được quyền (permit)
                .build();
        return RateLimiterRegistry.of(config);
    }

    // --- 3. TIME LIMITER CONFIG ---
    @Bean
    public TimeLimiterRegistry timeLimiterRegistry() {
        TimeLimiterConfig config = TimeLimiterConfig.custom()
                .timeoutDuration(Duration.ofSeconds(5))
                .cancelRunningFuture(true)
                .build();
        return TimeLimiterRegistry.of(config);
    }

    // --- 4. BULKHEAD CONFIG (Semaphore) ---
    @Bean
    public BulkheadRegistry bulkheadRegistry() {
        BulkheadConfig config = BulkheadConfig.custom()
                .maxConcurrentCalls(10) // Tối đa 10 luồng xử lý đồng thời
                .maxWaitDuration(Duration.ofMillis(500)) // Chờ tối đa 500ms để vào được luồng xử lý
                .build();
        return BulkheadRegistry.of(config);
    }

    @Bean
    public TaggedCircuitBreakerMetrics publisher(
            CircuitBreakerRegistry circuitBreakerRegistry,
            RetryRegistry retryRegistry,
            RateLimiterRegistry rateLimiterRegistry,
            BulkheadRegistry bulkheadRegistry,
            TimeLimiterRegistry timeLimiterRegistry,
            MeterRegistry meterRegistry) {

        // Đăng ký tất cả vào MeterRegistry của Micrometer
        TaggedCircuitBreakerMetrics.ofCircuitBreakerRegistry(circuitBreakerRegistry).bindTo(meterRegistry);
        TaggedRetryMetrics.ofRetryRegistry(retryRegistry).bindTo(meterRegistry);
        TaggedRateLimiterMetrics.ofRateLimiterRegistry(rateLimiterRegistry).bindTo(meterRegistry);
        TaggedBulkheadMetrics.ofBulkheadRegistry(bulkheadRegistry).bindTo(meterRegistry);
        TaggedTimeLimiterMetrics.ofTimeLimiterRegistry(timeLimiterRegistry).bindTo(meterRegistry);

        return null; // Micrometer sẽ tự động quản lý các binding này
    }

    @Bean
    public Retry paymentRetry(RetryRegistry retryRegistry) {
        return retryRegistry.retry(PAYMENT_SERVICE);
    }

    @Bean
    public CircuitBreaker paymentCircuitBreaker(CircuitBreakerRegistry registry) {
        CircuitBreakerConfig paymentConfig = CircuitBreakerConfig.from(registry.getDefaultConfig())
                .failureRateThreshold(30) // % lỗi để mở circuit - giảm ngưỡng để phản ứng nhanh hơn với lỗi
                .waitDurationInOpenState(Duration.ofSeconds(20)) // Thời gian chờ trước khi thử lại
                .slidingWindowSize(20) // Số lượng calls để tính failure rate
                .build();
        return registry.circuitBreaker(PAYMENT_SERVICE, paymentConfig);
    }

    @Bean
    public CircuitBreaker inventoryCircuitBreaker(CircuitBreakerRegistry registry) {
        CircuitBreakerConfig inventoryConfig = CircuitBreakerConfig.from(registry.getDefaultConfig())
                .failureRateThreshold(60)
                .slowCallDurationThreshold(Duration.ofMillis(3000))
                .build();
        return registry.circuitBreaker(INVENTORY_SERVICE, inventoryConfig);
    }

    @Bean
    public RateLimiter paymentRateLimiter(RateLimiterRegistry rateLimiterRegistry) {
        return rateLimiterRegistry.rateLimiter(PAYMENT_SERVICE);
    }

    @Bean
    public TimeLimiter paymentTimeLimiter(TimeLimiterRegistry timeLimiterRegistry) {
        return timeLimiterRegistry.timeLimiter(PAYMENT_SERVICE);
    }

    @Bean
    public Bulkhead paymentBulkhead(BulkheadRegistry bulkheadRegistry) {
        return bulkheadRegistry.bulkhead(PAYMENT_SERVICE);
    }

    private void registerAllListeners(CircuitBreaker cb) {
        String name = cb.getName();
        cb.getEventPublisher()
                .onStateTransition(event ->
                        log.info("CB '{}' - State transition: {}", name, event.getStateTransition()))

                .onFailureRateExceeded(event ->
                        log.warn("CB '{}' - Failure rate exceeded: {}%", name, event.getFailureRate()))

                .onCallNotPermitted(event ->
                        log.warn("CB '{}' - Call not permitted (Circuit is OPEN)", name))

                .onError(event ->
                        log.error("CB '{}' - Error recorded: {}", name, event.getThrowable().getMessage()))

                .onSlowCallRateExceeded(event ->
                        log.warn("CB '{}' - Slow call rate exceeded: {}%", name, event.getSlowCallRate()))

                .onSuccess(event ->
                        log.debug("CB '{}' - Call success", name));
    }
}