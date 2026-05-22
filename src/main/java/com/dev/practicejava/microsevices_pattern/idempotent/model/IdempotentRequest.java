package com.dev.practicejava.microsevices_pattern.idempotent.model;

import jakarta.validation.constraints.NotBlank;

public record IdempotentRequest(
        @NotBlank(message = "orderId không được để trống")
        String orderId,

        Double amountMock
) {
}
