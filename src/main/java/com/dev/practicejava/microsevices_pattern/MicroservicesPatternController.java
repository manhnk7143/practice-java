package com.dev.practicejava.microsevices_pattern;

import com.dev.practicejava.microsevices_pattern.idempotent.IdempotentImplementV2;
import com.dev.practicejava.microsevices_pattern.idempotent.model.IdempotentRequest;
import com.dev.practicejava.microsevices_pattern.race_condition_concurrency.ClaimResult;
import com.dev.practicejava.microsevices_pattern.race_condition_concurrency.Scenario2Impl;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.web.bind.annotation.*;

@Log4j2
@RestController
@RequestMapping("/test/ms-partten")
@RequiredArgsConstructor
public class MicroservicesPatternController {

    private final IdempotentImplementV2 idempotentImplementV2;
    private final Scenario2Impl scenario2;

    @PostMapping("/idempotent")
    public Object handleDuplicateRequest(
            @RequestHeader("Idempotent-Key") String idempotentKey,
            @RequestBody IdempotentRequest request
    ) {
        log.info("handleDuplicateRequest");
        return idempotentImplementV2.processRequest(idempotentKey, request);
    }

    // ── Scenario 2: Race condition / concurrency ──────────────────

    /** Q1 — no lock, reproduces race condition bug → VOUCHER001 */
    @PostMapping("/voucher/naive/{code}")
    public ClaimResult claimNaive(@PathVariable String code) {
        log.info("claimNaive");
        return scenario2.claimNaive(code);
    }

    /** Q2 fix 1 — pessimistic lock (SELECT FOR UPDATE) → VOUCHER005 */
    @PostMapping("/voucher/pessimistic/{code}")
    public ClaimResult claimPessimistic(@PathVariable String code) {
        log.info("claimPessimistic");
        return scenario2.claimPessimistic(code);
    }

    /** Q2 fix 2 — optimistic lock (@Version) → VOUCHER006 */
    @PostMapping("/voucher/optimistic/{code}")
    public ClaimResult claimOptimistic(@PathVariable String code) {
        log.info("claimOptimistic");
        return scenario2.claimOptimistic(code);
    }

    /** Q2 fix 3 — Redisson distributed lock → VOUCHER007 */
    @PostMapping("/voucher/redisson/{code}")
    public ClaimResult claimRedisson(@PathVariable String code) {
        log.info("claimRedisson");
        return scenario2.claimRedisson(code);
    }

    /** Q2 fix 4 / Q4 — Redis INCR counter, fallback to pessimistic on crash → VOUCHER001 */
    @PostMapping("/voucher/redis-incr/{code}")
    public ClaimResult claimRedisIncr(@PathVariable String code) {
        log.info("claimRedisIncr");
        return scenario2.claimRedisIncr(code);
    }

    /**
     * Q5 — idempotency: same userId blocked on second claim
     * Header X-User-Id simulates authenticated user → VOUCHER003/008/009
     */
    @PostMapping("/voucher/idempotent/{code}")
    public ClaimResult claimIdempotent(
            @PathVariable String code,
            @RequestHeader("X-User-Id") Long userId
    ) {
        log.info("claimIdempotent");
        return scenario2.claimIdempotent(code, userId);
    }

    /** Q4 — re-sync Redis counter from DB after Redis restart */
    @PostMapping("/voucher/sync-counter/{code}")
    public void syncCounter(@PathVariable String code) {
        log.info("syncCounter");
        scenario2.syncCounterFromDb(code);
    }
}
