package com.dev.practicejava.microsevices_pattern.race_condition_concurrency;

import com.dev.practicejava.entity.postgres.VoucherEntity;
import com.dev.practicejava.entity.postgres.VoucherEntity.VoucherStatus;
import com.dev.practicejava.repository.postgres.VoucherRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.redisson.api.RAtomicLong;
import org.redisson.api.RBucket;
import org.redisson.api.RLock;
import org.redisson.api.RedissonClient;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.concurrent.TimeUnit;

/**
 * Scenario 2 — 6 strategies mapped to data test:
 *
 *   Q1  claimNaive        VOUCHER001  — no lock, reproduce bug
 *   Q2  claimPessimistic  VOUCHER005  — SELECT FOR UPDATE
 *   Q2  claimOptimistic   VOUCHER006  — @Version
 *   Q2  claimRedisson     VOUCHER007  — Redisson RLock
 *   Q2/Q4 claimRedisIncr  VOUCHER001  — RAtomicLong INCR + DB fallback
 *   Q5  claimIdempotent   VOUCHER003/008/009 — RBucket SET NX dedup per userId
 */
@Log4j2
@Service
@RequiredArgsConstructor
public class Scenario2Impl {

    private final VoucherRepository voucherRepository;
    private final RedissonClient redissonClient;

    // Self-injection via proxy — ensures @Transactional is applied on internal calls
    @Lazy @Autowired
    private Scenario2Impl self;

    static final String POSTGRES_TRANSACTION_MANAGER = "postgresTransactionManager";
    static final String KEY_COUNTER    = "voucher:counter:";
    static final String KEY_IDEMPOTENT = "voucher:idempotent:";
    static final String KEY_LOCK       = "voucher:lock:";

    // ─────────────────────────────────────────────────────────────
    // Q1: no lock — reproduces the race condition bug
    // ─────────────────────────────────────────────────────────────
    @Transactional(transactionManager = POSTGRES_TRANSACTION_MANAGER)
    public ClaimResult claimNaive(String voucherCode) {
        VoucherEntity voucher = findAndValidate(voucherCode);
        voucher.setUsedCount(voucher.getUsedCount() + 1);
        maybeMarkDepleted(voucher);
        voucherRepository.save(voucher);
        log.info("[NAIVE] {} used={}", voucherCode, voucher.getUsedCount());
        return ClaimResult.ok(voucherCode);
    }

    // ─────────────────────────────────────────────────────────────
    // Q2 fix 1: Pessimistic lock — SELECT FOR UPDATE
    // ─────────────────────────────────────────────────────────────
    @Transactional(transactionManager = POSTGRES_TRANSACTION_MANAGER)
    public ClaimResult claimPessimistic(String voucherCode) {
        VoucherEntity voucher = voucherRepository.findByCodeForUpdate(voucherCode)
                .orElseThrow(() -> new VoucherException.NotFoundException(voucherCode));
        validateVoucher(voucher);
        voucher.setUsedCount(voucher.getUsedCount() + 1);
        maybeMarkDepleted(voucher);
        voucherRepository.save(voucher);
        log.info("[PESSIMISTIC] {} used={}", voucherCode, voucher.getUsedCount());
        return ClaimResult.ok(voucherCode);
    }

    // ─────────────────────────────────────────────────────────────
    // Q2 fix 2: Optimistic lock — @Version on VoucherEntity
    // Throws ObjectOptimisticLockingFailureException on conflict → caller retries
    // ─────────────────────────────────────────────────────────────
    @Transactional(transactionManager = POSTGRES_TRANSACTION_MANAGER)
    public ClaimResult claimOptimistic(String voucherCode) {
        VoucherEntity voucher = findAndValidate(voucherCode);
        voucher.setUsedCount(voucher.getUsedCount() + 1);
        maybeMarkDepleted(voucher);
        voucherRepository.save(voucher);
        log.info("[OPTIMISTIC] {} used={}", voucherCode, voucher.getUsedCount());
        return ClaimResult.ok(voucherCode);
    }

    // ─────────────────────────────────────────────────────────────
    // Q2 fix 3: Redisson RLock — distributed lock
    // NOT @Transactional intentionally: lock must outlive DB commit.
    // tryLock(waitTime=3s, leaseTime=10s):
    //   waitTime  — tối đa 3s chờ acquire (tránh block mãi)
    //   leaseTime — tự release sau 10s nếu thread chết (fail-safe)
    // ─────────────────────────────────────────────────────────────
    public ClaimResult claimRedisson(String voucherCode) {
        RLock lock = redissonClient.getLock(KEY_LOCK + voucherCode);
        boolean acquired;
        try {
            acquired = lock.tryLock(3, 10, TimeUnit.SECONDS);
        } catch (InterruptedException ex) {
            Thread.currentThread().interrupt();
            throw new VoucherException("Lock interrupted: " + voucherCode);
        }
        if (!acquired) {
            throw new VoucherException("Could not acquire lock for: " + voucherCode);
        }
        try {
            VoucherEntity voucher = findAndValidate(voucherCode);
            voucher.setUsedCount(voucher.getUsedCount() + 1);
            maybeMarkDepleted(voucher);
            voucherRepository.save(voucher);
            log.info("[REDISSON] {} used={}", voucherCode, voucher.getUsedCount());
            return ClaimResult.ok(voucherCode);
        } finally {
            if (lock.isHeldByCurrentThread()) lock.unlock();
        }
    }

    // ─────────────────────────────────────────────────────────────
    // Q2 fix 4 / Q4: RAtomicLong INCR — atomic counter in Redis
    //
    // Flow:
    //   1. Lazy init: nếu key chưa tồn tại → set từ DB used_count
    //   2. incrementAndGet() — atomic INCR
    //   3. Nếu counter > limit → decrementAndGet() rollback + throw Depleted
    //   4. Sync count mới về DB
    //
    // Q4 fallback: mọi Redis exception → claimPessimistic
    // ─────────────────────────────────────────────────────────────
    public ClaimResult claimRedisIncr(String voucherCode) {
        VoucherEntity voucher = voucherRepository.findByCode(voucherCode)
                .orElseThrow(() -> new VoucherException.NotFoundException(voucherCode));
        validateVoucher(voucher);

        if (voucher.getUsageLimit() == null) {
            return self.claimPessimistic(voucherCode);
        }

        RAtomicLong counter = redissonClient.getAtomicLong(KEY_COUNTER + voucherCode);
        try {
            // Lazy init từ DB nếu key chưa tồn tại
            if (!counter.isExists()) {
                counter.set(voucher.getUsedCount());
            }

            long newCount = counter.incrementAndGet();

            if (newCount > voucher.getUsageLimit()) {
                counter.decrementAndGet();
                throw new VoucherException.DepletedException(voucherCode);
            }

            voucher.setUsedCount((int) newCount);
            maybeMarkDepleted(voucher);
            voucherRepository.save(voucher);

            log.info("[REDIS_INCR] {} counter={}/{}", voucherCode, newCount, voucher.getUsageLimit());
            return ClaimResult.ok(voucherCode);

        } catch (VoucherException ex) {
            throw ex;
        } catch (Exception ex) {
            // Q4: Redis crash → fallback về pessimistic lock trên DB
            log.warn("[REDIS_INCR] Redis error '{}', fallback to pessimistic", ex.getMessage());
            return self.claimPessimistic(voucherCode);
        }
    }

    // ─────────────────────────────────────────────────────────────
    // Q5: Idempotency — same userId không claim voucher 2 lần
    //
    // RBucket.setIfAbsent() = Redis SET NX, atomic.
    // TTL 30 ngày — đủ cover toàn bộ validity window của voucher.
    // Rollback key khi claim thất bại để user có thể retry.
    // ─────────────────────────────────────────────────────────────
    public ClaimResult claimIdempotent(String voucherCode, Long userId) {
        RBucket<String> idempotentBucket = redissonClient.getBucket(
                KEY_IDEMPOTENT + voucherCode + ":" + userId);

        boolean isNew = idempotentBucket.setIfAbsent("1", Duration.ofDays(30));
        if (!isNew) {
            throw new VoucherException.AlreadyClaimedException(voucherCode, userId);
        }

        try {
            return self.claimPessimistic(voucherCode);
        } catch (Exception ex) {
            idempotentBucket.delete();
            throw ex;
        }
    }

    // ─────────────────────────────────────────────────────────────
    // Q4: Re-sync Redis counter từ DB sau khi Redis restart
    // ─────────────────────────────────────────────────────────────
    public void syncCounterFromDb(String voucherCode) {
        VoucherEntity voucher = voucherRepository.findByCode(voucherCode)
                .orElseThrow(() -> new VoucherException.NotFoundException(voucherCode));
        redissonClient.getAtomicLong(KEY_COUNTER + voucherCode).set(voucher.getUsedCount());
        log.info("[SYNC] {} counter reset to DB value={}", voucherCode, voucher.getUsedCount());
    }

    // ─────────────────────────────────────────────────────────────
    // Shared helpers
    // ─────────────────────────────────────────────────────────────

    private VoucherEntity findAndValidate(String code) {
        VoucherEntity v = voucherRepository.findByCode(code)
                .orElseThrow(() -> new VoucherException.NotFoundException(code));
        validateVoucher(v);
        return v;
    }

    private void validateVoucher(VoucherEntity v) {
        LocalDateTime now = LocalDateTime.now();

        if (v.getStatus() == VoucherStatus.DEPLETED) {
            throw new VoucherException.DepletedException(v.getCode());
        }
        if (v.getStatus() == VoucherStatus.EXPIRED || v.getValidUntil().isBefore(now)) {
            throw new VoucherException.ExpiredException(v.getCode());
        }
        if (v.getStatus() == VoucherStatus.INACTIVE) {
            throw new VoucherException.InactiveException(v.getCode());
        }
        if (v.getValidFrom().isAfter(now)) {
            throw new VoucherException.NotYetValidException(v.getCode());
        }
        // usage_limit = NULL → unlimited, skip quota check
        if (v.getUsageLimit() != null && v.getUsedCount() >= v.getUsageLimit()) {
            throw new VoucherException.DepletedException(v.getCode());
        }
    }

    private void maybeMarkDepleted(VoucherEntity v) {
        if (v.getUsageLimit() != null && v.getUsedCount() >= v.getUsageLimit()) {
            v.setStatus(VoucherStatus.DEPLETED);
        }
    }
}
