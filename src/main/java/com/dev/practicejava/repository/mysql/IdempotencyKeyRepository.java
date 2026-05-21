package com.dev.practicejava.repository.mysql;

import com.dev.practicejava.entity.mysql.IdempotencyKeyEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

public interface IdempotencyKeyRepository extends JpaRepository<IdempotencyKeyEntity, UUID> {

    Optional<IdempotencyKeyEntity> findByIdAndExpiresAtAfter(UUID id, Instant now);

}
