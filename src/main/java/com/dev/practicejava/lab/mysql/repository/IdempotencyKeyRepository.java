package com.dev.practicejava.lab.mysql.repository;

import com.dev.practicejava.lab.mysql.entity.IdempotencyKeyEntity;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

public interface IdempotencyKeyRepository extends JpaRepository<IdempotencyKeyEntity, UUID> {

    Optional<IdempotencyKeyEntity> findByIdAndExpiresAtAfter(UUID id, Instant now);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<IdempotencyKeyEntity> findWithLockByIdAndExpiresAtAfter(UUID id, Instant now);

}
