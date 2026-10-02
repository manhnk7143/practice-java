package com.dev.practicejava.lab.scenario.practicekafka.model;

public record ProduceResult(
        String topic,
        int partition,
        long offset,
        String key,
        String value
) {
}
