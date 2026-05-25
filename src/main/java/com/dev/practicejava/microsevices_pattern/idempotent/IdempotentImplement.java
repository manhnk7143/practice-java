package com.dev.practicejava.microsevices_pattern.idempotent;

import com.dev.practicejava.entity.mysql.IdempotencyKeyEntity;
import com.dev.practicejava.microsevices_pattern.idempotent.model.IdempotentRequest;
import com.dev.practicejava.repository.mysql.IdempotencyKeyRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.concurrent.TimeUnit;

@Log4j2
@Service
@RequiredArgsConstructor
public class IdempotentImplement {

//    @PersistenceContext
//    private EntityManager entityManager;

    private final IdempotencyKeyRepository idempotencyKeyRepository;

    @Transactional
    public String processRequest(String idempotentKey, IdempotentRequest request) {

        try {
            String requestHash = computeHash(request);
            var key = IdempotencyKeyEntity.insertNewKey(idempotentKey, requestHash);
            key = idempotencyKeyRepository.saveAndFlush(key);
            System.out.println("key: " + key);

            return "OK";
        } catch (Exception e) {
            log.error("error processing idempotent request", e);
            throw new RuntimeException(e);
        }

//        String requestHash = computeHash(request);
//        var key = idempotencyKeyRepository.findByIdAndExpiresAtAfter(UUID.fromString(idempotentKey), Instant.now()).orElse(null);
//        if (key != null) {
//            log.info("key = {}", key.getId());
//            // check request hash
//            if (!Objects.equals(requestHash, key.getRequestHash())) {
//                // bug client
//                return "request invalid";
//            } else if (IdempotencyKeyEntity.IdempotencyStatus.COMPLETED.equals(key.getStatus())) { // case 2
//                return key.getResponseBody();
//            }
//
//            // check status
//            if (IdempotencyKeyEntity.IdempotencyStatus.IN_PROGRESS.equals(key.getStatus())) { // case 3
//                // return status
//                return "request processing";
//            }
//        }
//
//        if (key == null) {
//            key = IdempotencyKeyEntity.insertNewKey(idempotentKey, requestHash);
//        }
//
//        mockHandleBusiness();
//
//        key.setStatus(IdempotencyKeyEntity.IdempotencyStatus.COMPLETED);
//        key.setResponseStatus(HttpStatus.OK.value());
//        key.setResponseBody("COMPLETED");
//        idempotencyKeyRepository.save(key);
//
//        return "COMPLETED-function";
    }

    private void mockHandleBusiness() {
        try {
            log.info("mockHandleBusiness.......");
            TimeUnit.SECONDS.sleep(5);
        } catch (InterruptedException e) {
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
