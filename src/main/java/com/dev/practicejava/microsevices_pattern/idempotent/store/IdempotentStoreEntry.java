package com.dev.practicejava.microsevices_pattern.idempotent.store;

import com.dev.practicejava.microsevices_pattern.idempotent.model.IdempotentResponse;

/**
 * DTO lưu trữ trong store, tách biệt với domain model.
 */
public record IdempotentStoreEntry(
        String idempotencyKey,
        String requestHash,
        IdempotentStoreStatus status,
        IdempotentResponse response,   // null nếu đang PROCESSING
        long createdAt
) {
    public boolean isProcessing() {
        return status == IdempotentStoreStatus.PROCESSING;
    }

    public boolean isCompleted() {
        return status == IdempotentStoreStatus.COMPLETED;
    }

    public static IdempotentStoreEntry processing(String key, String hash) {
        return new IdempotentStoreEntry(key, hash, IdempotentStoreStatus.PROCESSING, null, System.currentTimeMillis());
    }

    public static IdempotentStoreEntry completed(String key, String hash, IdempotentResponse response) {
        return new IdempotentStoreEntry(key, hash, IdempotentStoreStatus.COMPLETED, response, System.currentTimeMillis());
    }
}

