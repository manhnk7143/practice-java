package com.dev.practicejava.lab.scenario.idempotency.model;

import jakarta.validation.constraints.NotBlank;

public record IdempotentRequest(
        @NotBlank(message = "orderId không được để trống")
        String orderId,

        Double amountMock
) {
}
