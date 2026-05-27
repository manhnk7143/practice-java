package com.dev.practicejava.microsevices_pattern.idempotent;

import com.dev.practicejava.entity.mysql.IdempotencyKeyEntity;
import com.dev.practicejava.microsevices_pattern.idempotent.model.IdempotentRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.Objects;
import java.util.UUID;
import java.util.concurrent.TimeUnit;

@Log4j2
@Service
@RequiredArgsConstructor
public class IdempotentImplementV2 {

    private final IdempotencyKeyService idempotencyKeyService;

    public String processRequest(String idempotentKey, IdempotentRequest request) {
        UUID keyUUID;
        try {
            keyUUID = UUID.fromString(idempotentKey);
        } catch (IllegalArgumentException e) {
            return "Error: idempotentKey không đúng định dạng UUID";
        }

        String requestHash = computeHash(request);

        try {
            idempotencyKeyService.insertKey(idempotentKey, requestHash);
        } catch (DataIntegrityViolationException e) {
            IdempotencyKeyEntity existingKey = idempotencyKeyService.getKey(keyUUID).orElse(null);

            if (existingKey == null) {
                return "Error: key không tồn tại hoặc đã hết hạn";
            }

            if (!Objects.equals(requestHash, existingKey.getRequestHash())) {
                return "Error: same key but different request hash";
            }

            if (IdempotencyKeyEntity.IdempotencyStatus.IN_PROGRESS.equals(existingKey.getStatus())) {
                return "Request still processing";
            }

            if (IdempotencyKeyEntity.IdempotencyStatus.COMPLETED.equals(existingKey.getStatus())) {
                return "Response from DB: " + existingKey.getResponseBody();
            }

            throw new IllegalStateException("Unexpected status for key [" + idempotentKey + "]: " + existingKey.getStatus());
        }

        try {
            mockHandleBusiness();
        } catch (Exception e) {
            try {
                idempotencyKeyService.deleteKey(keyUUID);
            } catch (Exception deleteEx) {
                log.error("Không thể xóa key [{}] sau khi business thất bại. Key có thể bị kẹt IN_PROGRESS!", idempotentKey, deleteEx);
            }
            throw new RuntimeException("Xử lý thất bại: " + e.getMessage(), e);
        }

        String responseBody = "success_for_" + request.orderId();
        try {
            idempotencyKeyService.completeKey(keyUUID, responseBody);
        } catch (Exception e) {
            log.error("CRITICAL: Business đã chạy xong nhưng completeKey thất bại! " +
                    "key=[{}], responseBody=[{}]. Cần recover thủ công!", idempotentKey, responseBody, e);
            throw new RuntimeException("Business đã xử lý nhưng không thể lưu kết quả. Vui lòng kiểm tra trạng thái đơn hàng.", e);
        }

        return "Response success";
    }

    private void mockHandleBusiness() {
        try {
            log.info("mockHandleBusiness.......");
            TimeUnit.SECONDS.sleep(5);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt(); // restore interrupt flag cho upstream (Tomcat, thread pool) biết thread đang bị interrupt
            throw new RuntimeException(e);
        }
    }

    private String computeHash(Object request) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hashBytes = digest.digest(request.toString().getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hashBytes);
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException("Không thể tính hash cho request body", e);
        }
    }

}
