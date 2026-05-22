package com.dev.practicejava.microsevices_pattern.idempotent.model;

public record IdempotentResponse(
        String idempotencyKey,
        String orderId,
        String status,
        String message,
        boolean fromCache
) {
    public static IdempotentResponse success(String idempotencyKey, String orderId, boolean fromCache) {
        return new IdempotentResponse(idempotencyKey, orderId, "SUCCESS", 
                fromCache ? "Request đã được xử lý trước đó" : "Request đã xử lý thành công", fromCache);
    }
    
    public static IdempotentResponse processing(String idempotencyKey, String orderId) {
        return new IdempotentResponse(idempotencyKey, orderId, "PROCESSING", 
                "Request đang được xử lý bởi request khác", true);
    }
}

