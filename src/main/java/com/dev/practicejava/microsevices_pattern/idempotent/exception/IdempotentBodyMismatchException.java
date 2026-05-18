package com.dev.practicejava.microsevices_pattern.idempotent.exception;

/**
 * Kịch bản 4: Reuse key với body KHÁC → 422 Unprocessable
 */
public class IdempotentBodyMismatchException extends RuntimeException {
    public IdempotentBodyMismatchException(String idempotencyKey) {
        super("Idempotency key [" + idempotencyKey + "] đã được dùng với request body khác, không thể tái sử dụng");
    }
}

