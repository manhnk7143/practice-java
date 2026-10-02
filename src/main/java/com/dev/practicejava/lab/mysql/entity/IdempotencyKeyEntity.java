package com.dev.practicejava.lab.mysql.entity;

import jakarta.persistence.*;
import lombok.Data;
import org.springframework.data.domain.Persistable;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.time.temporal.TemporalUnit;
import java.util.UUID;

@Data
@Entity
@Table(name = "idempotency_keys")
public class IdempotencyKeyEntity implements Persistable<UUID> {

    @Id
    // @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", updatable = false, nullable = false)
    private UUID id;

    @Column(name = "request_hash", length = 64, nullable = false)
    private String requestHash;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", length = 20, nullable = false)
    private IdempotencyStatus status;

    @Column(name = "response_status")
    private Integer responseStatus;

    @Lob
    @Column(name = "response_body")
    private String responseBody;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    @Column(name = "expires_at", nullable = false)
    private Instant expiresAt;


    @Transient
    private boolean isNew = true;

    @Override
    public boolean isNew() {
        return this.isNew;
    }

    @PostLoad
    @PostPersist
    void markNotNew() {
        this.isNew = false;
    }

    public enum IdempotencyStatus {
        IN_PROGRESS,
        COMPLETED
    }

    public static IdempotencyKeyEntity insertNewKey(String key, String requestHash) {
        var newKey = new IdempotencyKeyEntity();
        newKey.setId(UUID.fromString(key));
        newKey.setRequestHash(requestHash);
        newKey.setStatus(IdempotencyStatus.IN_PROGRESS);
        newKey.setCreatedAt(Instant.now());
        newKey.setExpiresAt(Instant.now().plus(1, ChronoUnit.DAYS));

        return newKey;
    }

}
