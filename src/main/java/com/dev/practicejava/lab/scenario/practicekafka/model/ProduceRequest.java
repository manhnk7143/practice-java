package com.dev.practicejava.lab.scenario.practicekafka.model;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

public record ProduceRequest(
        String key,

        @NotNull(message = "count không được để trống")
        @Min(value = 1, message = "count phải >= 1")
        @Max(value = 10000, message = "count phải <= 10000")
        Integer count
) {
}
