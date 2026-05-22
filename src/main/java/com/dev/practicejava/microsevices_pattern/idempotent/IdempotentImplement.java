package com.dev.practicejava.microsevices_pattern.idempotent;

import com.dev.practicejava.entity.mysql.IdempotencyKeyEntity;
import com.dev.practicejava.repository.mysql.IdempotencyKeyRepository;
import jakarta.persistence.EntityManager;
import jakarta.persistence.EntityManagerFactory;
import jakarta.persistence.PersistenceContext;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.util.HexFormat;
import java.util.Objects;
import java.util.UUID;
import java.util.concurrent.TimeUnit;

@Log4j2
@Service
@RequiredArgsConstructor
public class IdempotentImplement {

    @PersistenceContext
    private EntityManager entityManager;

    private final IdempotencyKeyRepository idempotencyKeyRepository;

    @Transactional
    public String processRequest(String idempotentKey, IdempotentRequest request) {
        String requestHash = computeHash(request);
        try {
            var key = IdempotencyKeyEntity.insertNewKey(idempotentKey, requestHash);
            entityManager.persist(key);
            entityManager.flush();
        } catch (Exception e) {
            log.info("IdempotencyKeyEntity insert failed", e);
        }


//        var key = idempotencyKeyRepository.findByIdAndExpiresAtAfter(UUID.fromString(idempotentKey), Instant.now())
//                .orElse(null);
//        String requestHash = computeHash(request);
//        if (key == null) { // happy case
//            key = IdempotencyKeyEntity.insertNewKey(requestHash);
//            idempotencyKeyRepository.save(key);
//        } else {
//            if (IdempotencyKeyEntity.IdempotencyStatus.IN_PROGRESS.equals(key.getStatus())) {
//                // đang xử lí
//                return null;
//            }
//
//            if (!Objects.equals(requestHash, key.getRequestHash())) {
//                // trùng key && khác requestBody
//                return null;
//            }
//        }
//
//        // mock business
//        try {
//            log.info("Call payment service");
//            TimeUnit.MILLISECONDS.sleep(100);
//        } catch (InterruptedException e) {
//            Thread.currentThread().interrupt();
//        }
//
//        key.setStatus(IdempotencyKeyEntity.IdempotencyStatus.COMPLETED);
//        key.setResponseStatus(201);
//        key.setResponseBody("Success");
//        idempotencyKeyRepository.save(key);
//
//        // return success
        return "success";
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
