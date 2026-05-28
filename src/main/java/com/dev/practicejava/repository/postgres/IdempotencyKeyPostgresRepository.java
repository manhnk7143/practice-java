package com.dev.practicejava.repository.postgres;

import com.dev.practicejava.entity.postgres.IdempotencyKeyPostgresEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface IdempotencyKeyPostgresRepository extends JpaRepository<IdempotencyKeyPostgresEntity, UUID> {
}
