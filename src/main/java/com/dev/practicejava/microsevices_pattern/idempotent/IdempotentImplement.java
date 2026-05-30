//package com.dev.practicejava.microsevices_pattern.idempotent;
//
//import com.dev.practicejava.entity.mysql.IdempotencyKeyEntity;
//import com.dev.practicejava.microsevices_pattern.idempotent.model.IdempotentRequest;
//import com.dev.practicejava.repository.mysql.IdempotencyKeyRepository;
//import lombok.RequiredArgsConstructor;
//import lombok.extern.log4j.Log4j2;
//import org.springframework.dao.DataIntegrityViolationException;
//import org.springframework.stereotype.Service;
//import org.springframework.transaction.annotation.Transactional;
//
//import java.nio.charset.StandardCharsets;
//import java.security.MessageDigest;
//import java.security.NoSuchAlgorithmException;
//import java.time.Instant;
//import java.util.HexFormat;
//import java.util.Objects;
//import java.util.UUID;
//import java.util.concurrent.TimeUnit;
//
//@Log4j2
//@Service
//@RequiredArgsConstructor
//public class IdempotentImplement {
//
//    private final IdempotencyKeyRepository idempotencyKeyRepository;
//
//    @Transactional(transactionManager = IdempotencyKeyService.MYSQL_TM)
//    public String processRequest(String idempotentKey, IdempotentRequest request) {
//        String requestHash = computeHash(request);
//        IdempotencyKeyEntity key;
//        try {
//            key = IdempotencyKeyEntity.insertNewKey(idempotentKey, requestHash);
//            idempotencyKeyRepository.saveAndFlush(key);
//        } catch (Exception e) {
//            if (e instanceof DataIntegrityViolationException) {
//                key = idempotencyKeyRepository
//                        .findByIdAndExpiresAtAfter(UUID.fromString(idempotentKey), Instant.now())
//                        .orElse(null);
//                if (key == null) {
//                    return "FAILED";
//                }
//
//                if (!Objects.equals(requestHash, key.getRequestHash())) {
//                    return "Error: same key but different request hash";
//                }
//
//                if (IdempotencyKeyEntity.IdempotencyStatus.COMPLETED.equals(key.getStatus())) {
//                    return "Response from DB: " + key.getResponseBody();
//                }
//
//                if (IdempotencyKeyEntity.IdempotencyStatus.IN_PROGRESS.equals(key.getStatus())) {
//                    return "Request still processing";
//                }
//            }
//            throw new RuntimeException(e);
//        }
//
//        mockHandleBusiness();
//        key.setStatus(IdempotencyKeyEntity.IdempotencyStatus.COMPLETED);
//        key.setResponseStatus(201);
//        key.setResponseBody("SUCCESS");
//        idempotencyKeyRepository.saveAndFlush(key);
//
//        return "Response success";
//    }
//
//    private void mockHandleBusiness() {
//        try {
//            log.info("mockHandleBusiness.......");
//            TimeUnit.SECONDS.sleep(5);
//        } catch (InterruptedException e) {
//            throw new RuntimeException(e);
//        }
//    }
//
//    private String computeHash(Object request) {
//        try {
//            MessageDigest digest = MessageDigest.getInstance("SHA-256");
//            byte[] hashBytes = digest.digest(request.toString().getBytes(StandardCharsets.UTF_8));
//            return HexFormat.of().formatHex(hashBytes);
//        } catch (NoSuchAlgorithmException e) {
//            throw new RuntimeException("Không thể tính hash cho request body", e);
//        }
//    }
//}
