package com.dev.practicejava.lab.scenario.idempotency;

import com.dev.practicejava.lab.mysql.entity.IdempotencyKeyEntity;
import com.dev.practicejava.lab.mysql.repository.IdempotencyKeyRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

@Log4j2
@Service
@RequiredArgsConstructor
public class IdempotencyKeyService {

    static final String MYSQL_TRANSACTION_MANAGER = "mysqlTransactionManager";

    private final IdempotencyKeyRepository idempotencyKeyRepository;

    @Transactional(transactionManager = MYSQL_TRANSACTION_MANAGER, propagation = Propagation.REQUIRES_NEW)
    public void insertKey(String idempotentKey, String requestHash) {
        var newKey = IdempotencyKeyEntity.insertNewKey(idempotentKey, requestHash);
        idempotencyKeyRepository.saveAndFlush(newKey);
    }

    @Transactional(transactionManager = MYSQL_TRANSACTION_MANAGER, propagation = Propagation.REQUIRES_NEW)
    public Optional<IdempotencyKeyEntity> getKey(UUID id) {
        return idempotencyKeyRepository.findByIdAndExpiresAtAfter(id, Instant.now());
    }

    @Transactional(transactionManager = MYSQL_TRANSACTION_MANAGER, propagation = Propagation.REQUIRES_NEW)
    public void completeKey(UUID id, String responseBody) {
        var key = idempotencyKeyRepository
                .findWithLockByIdAndExpiresAtAfter(id, Instant.now())
                .orElseThrow(() -> new IllegalStateException(
                        "Không thể update COMPLETED: key [" + id + "] không tồn tại hoặc đã hết hạn"));
        key.setStatus(IdempotencyKeyEntity.IdempotencyStatus.COMPLETED);
        key.setResponseBody(responseBody);
        idempotencyKeyRepository.save(key);
    }

    @Transactional(transactionManager = MYSQL_TRANSACTION_MANAGER, propagation = Propagation.REQUIRES_NEW)
    public void deleteKey(UUID id) {
        idempotencyKeyRepository.deleteById(id);
    }
}
