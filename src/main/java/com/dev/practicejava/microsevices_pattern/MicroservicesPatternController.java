package com.dev.practicejava.microsevices_pattern;

import com.dev.practicejava.microsevices_pattern.idempotent.IdempotentImplement;
import com.dev.practicejava.microsevices_pattern.idempotent.model.IdempotentRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/test/ms-partten")
@RequiredArgsConstructor
public class MicroservicesPatternController {

    private final IdempotentImplement idempotentImplement;

    @PostMapping("/idempotent")
    public Object handleDuplicateRequest(
            @RequestHeader("Idempotent-Key") String idempotentKey,
            @RequestBody IdempotentRequest request
    ) {
        return idempotentImplement.processRequest(idempotentKey, request);
    }

}
