package com.dev.practicejava.microsevices_pattern.idempotent.exception;

/**
 * Kịch bản 3: Client retry quá sớm, request đầu chưa xong → 409 Conflict
 */
public class IdempotentConflictException extends RuntimeException {
    public IdempotentConflictException(String idempotencyKey) {
        super("Request với idempotency key [" + idempotencyKey + "] đang được xử lý, vui lòng thử lại sau");
    }
}

