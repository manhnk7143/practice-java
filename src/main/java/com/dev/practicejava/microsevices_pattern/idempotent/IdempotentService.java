//package com.dev.practicejava.microsevices_pattern.idempotent;
//
//import com.dev.practicejava.microsevices_pattern.idempotent.exception.IdempotentBodyMismatchException;
//import com.dev.practicejava.microsevices_pattern.idempotent.exception.IdempotentConflictException;
//import com.dev.practicejava.microsevices_pattern.idempotent.store.IdempotentStore;
//import com.dev.practicejava.microsevices_pattern.idempotent.store.IdempotentStoreEntry;
//import lombok.RequiredArgsConstructor;
//import lombok.extern.slf4j.Slf4j;
//import org.springframework.stereotype.Service;
//
//import java.nio.charset.StandardCharsets;
//import java.security.MessageDigest;
//import java.security.NoSuchAlgorithmException;
//import java.util.HexFormat;
//import java.util.Optional;
//
//@Slf4j
//@Service
//@RequiredArgsConstructor
//public class IdempotentService {
//
//    private final IdempotentStore idempotentStore;
//
//    /**
//     * Xử lý request với idempotency key theo đúng 4 kịch bản:
//     * 1. Happy path (lần đầu)              → 201 Created
//     * 2. Retry sau khi success             → 200 OK + cached response
//     * 3. Client retry quá sớm             → 409 Conflict
//     * 4. Reuse key với body KHÁC           → 422 Unprocessable
//     */
//    public IdempotentResponse processIdempotentRequest(String idempotencyKey, IdempotentRequest request) {
//        String requestHash = computeHash(request);
//        Optional<IdempotentStoreEntry> existing = idempotentStore.findByKey(idempotencyKey);
//
//        if (existing.isPresent()) {
//            IdempotentStoreEntry entry = existing.get();
//
//            // --- Kịch bản 3: PROCESSING → 409 Conflict ---
//            if (entry.isProcessing()) {
//                log.warn("Kịch bản 3 - Idempotency key [{}] đang IN_PROGRESS, trả về 409", idempotencyKey);
//                throw new IdempotentConflictException(idempotencyKey);
//            }
//
//            // --- Kịch bản 4: COMPLETED nhưng hash body KHÁC → 422 Unprocessable ---
//            if (!entry.requestHash().equals(requestHash)) {
//                log.error("Kịch bản 4 - Idempotency key [{}] reused với body khác! hash cũ={}, hash mới={}",
//                        idempotencyKey, entry.requestHash(), requestHash);
//                throw new IdempotentBodyMismatchException(idempotencyKey);
//            }
//
//            // --- Kịch bản 2: COMPLETED + hash khớp → trả về cached response ---
//            log.info("Kịch bản 2 - Idempotency key [{}] đã COMPLETED, trả về cached response", idempotencyKey);
//            return entry.response();
//        }
//
//        // INSERT (key, hash, IN_PROGRESS) - insertIfAbsent để tránh race condition
//        boolean inserted = idempotentStore.insertIfAbsent(
//                idempotencyKey,
//                IdempotentStoreEntry.processing(idempotencyKey, requestHash)
//        );
//
//        if (!inserted) {
//            // Race condition: có request khác vừa insert trước (UNIQUE violation)
//            log.warn("Kịch bản 3 (race) - Idempotency key [{}] vừa được insert bởi request khác", idempotencyKey);
//            throw new IdempotentConflictException(idempotencyKey);
//        }
//
//        try {
//            // Kịch bản 1: Happy path - xử lý business logic
//            log.info("Kịch bản 1 - Bắt đầu xử lý request key=[{}], orderId=[{}], amount=[{}]",
//                    idempotencyKey, request.orderId(), request.amountMock());
//
//            processBusinessLogic(request);
//
//            // UPDATE status=COMPLETED
//            IdempotentResponse successResponse = IdempotentResponse.success(idempotencyKey, request.orderId(), false);
//            idempotentStore.update(idempotencyKey, IdempotentStoreEntry.completed(idempotencyKey, requestHash, successResponse));
//
//            log.info("Kịch bản 1 - Xử lý thành công, key=[{}]", idempotencyKey);
//            return successResponse;
//
//        } catch (Exception e) {
//            // Xử lý thất bại → xóa key để client có thể retry
//            log.error("Xử lý thất bại cho idempotency key [{}], xóa key để retry", idempotencyKey, e);
//            idempotentStore.delete(idempotencyKey);
//            throw new RuntimeException("Xử lý request thất bại: " + e.getMessage(), e);
//        }
//    }
//
//    private String computeHash(IdempotentRequest request) {
//        try {
//            // Record.toString() tự sinh ra dạng: IdempotentRequest[orderId=..., amountMock=...]
//            MessageDigest digest = MessageDigest.getInstance("SHA-256");
//            byte[] hashBytes = digest.digest(request.toString().getBytes(StandardCharsets.UTF_8));
//            return HexFormat.of().formatHex(hashBytes);
//        } catch (NoSuchAlgorithmException e) {
//            throw new RuntimeException("Không thể tính hash cho request body", e);
//        }
//    }
//
//    private void processBusinessLogic(IdempotentRequest request) {
//        try {
//            Thread.sleep(100);
//        } catch (InterruptedException e) {
//            Thread.currentThread().interrupt();
//        }
//        // Thực tế: gọi payment gateway, cập nhật DB, gửi notification...
//        log.info("Business logic processed for orderId=[{}], amount=[{}]",
//                request.orderId(), request.amountMock());
//    }
//}
