package com.dev.practicejava.lab.scenario.idempotency;

import com.dev.practicejava.lab.scenario.idempotency.model.IdempotentRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.web.bind.annotation.*;

@Log4j2
@RestController
@RequestMapping("/test/ms-partten")
@RequiredArgsConstructor
public class IdempotencyController {

    private final IdempotentImplementV2 idempotentImplementV2;

    @PostMapping("/idempotent")
    public Object handleDuplicateRequest(
            @RequestHeader("Idempotent-Key") String idempotentKey,
            @RequestBody IdempotentRequest request
    ) {
        log.info("handleDuplicateRequest");
        return idempotentImplementV2.processRequest(idempotentKey, request);
    }
}
