package com.dev.practicejava.controller;

import com.dev.practicejava.common.annotation.IsLeader;
import com.dev.practicejava.service.PaymentClient;
import io.github.resilience4j.circuitbreaker.CircuitBreaker;
import io.github.resilience4j.circuitbreaker.CircuitBreakerRegistry;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Collections;
import java.util.HashMap;
import java.util.Map;

@RestController
@RequestMapping("/test")
public class TestController {

    @Value("${spring.application.name}")
    private String appName;

    @Autowired
    private CircuitBreakerRegistry circuitBreakerRegistry;

    @Autowired
    private PaymentClient paymentClient;

    @IsLeader
    @GetMapping
    public ResponseEntity<?> test() {
        return ResponseEntity.ok(Collections.singletonMap(appName, "ok"));
    }

    @GetMapping("/payment-client")
    public ResponseEntity<?> paymentClient(@RequestParam("type") String type) {
        return ResponseEntity.ok(paymentClient.processPayment(type));
    }

    /**
     * Endpoint kiểm tra trạng thái Circuit Breakers
     */
    @GetMapping("/circuit-breakers/status")
    public ResponseEntity<Map<String, Object>> getCircuitBreakersStatus() {
        Map<String, Object> status = new HashMap<>();

        circuitBreakerRegistry.getAllCircuitBreakers().forEach(cb -> {
            CircuitBreaker.Metrics metrics = cb.getMetrics();
            Map<String, Object> cbStatus = new HashMap<>();
            cbStatus.put("state", cb.getState().name());
            cbStatus.put("metrics", metrics);

            status.put(cb.getName(), cbStatus);
        });

        return ResponseEntity.ok(status);
    }

    /**
     * Endpoint để manually transition Circuit Breaker
     * (Chỉ dùng cho testing/debugging)
     */
    @PostMapping("/circuit-breakers/{name}/transition/{state}")
    public ResponseEntity<String> transitionCircuitBreaker(
            @PathVariable String name,
            @PathVariable String state) {

        CircuitBreaker circuitBreaker = circuitBreakerRegistry.circuitBreaker(name);

        switch (state.toUpperCase()) {
            case "OPEN":
                circuitBreaker.transitionToOpenState();
                break;
            case "CLOSED":
                circuitBreaker.transitionToClosedState();
                break;
            case "HALF_OPEN":
                circuitBreaker.transitionToHalfOpenState();
                break;
            default:
                return ResponseEntity.badRequest().body("Invalid state");
        }

        return ResponseEntity.ok("Transitioned to " + state);
    }

}
