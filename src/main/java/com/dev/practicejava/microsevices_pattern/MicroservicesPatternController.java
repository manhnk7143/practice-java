package com.dev.practicejava.microsevices_pattern;

import com.dev.practicejava.microsevices_pattern.idempotent.IdempotentRequest;
import com.dev.practicejava.microsevices_pattern.idempotent.IdempotentService;
import com.dev.practicejava.microsevices_pattern.idempotent.exception.IdempotentBodyMismatchException;
import com.dev.practicejava.microsevices_pattern.idempotent.exception.IdempotentConflictException;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/ms-pattern")
@RequiredArgsConstructor
public class MicroservicesPatternController {

    private final IdempotentService idempotentService;

    @PostMapping("/idempotent")
    public ResponseEntity<?> idempotentTest(
            @RequestHeader("Idempotency-Key") String idempotencyKey,
            @Valid @RequestBody IdempotentRequest apiRequest) {
        try {
            var response = idempotentService.processIdempotentRequest(idempotencyKey, apiRequest);

            // Kịch bản 1: Request mới xử lý thành công → 201 Created
            // Kịch bản 2: Đã xử lý trước đó (cached) → 200 OK
            if (response.fromCache()) {
                return ResponseEntity.ok(response);
            }
            return ResponseEntity.status(HttpStatus.CREATED).body(response);

        } catch (IdempotentConflictException e) {
            // Kịch bản 3: Request đang IN_PROGRESS → 409 Conflict
            return ResponseEntity.status(HttpStatus.CONFLICT)
                    .body(Map.of("error", "CONFLICT", "message", e.getMessage()));

        } catch (IdempotentBodyMismatchException e) {
            // Kịch bản 4: Reuse key với body khác → 422 Unprocessable
            return ResponseEntity.status(HttpStatus.UNPROCESSABLE_ENTITY)
                    .body(Map.of("error", "BODY_MISMATCH", "message", e.getMessage()));
        }
    }

}
