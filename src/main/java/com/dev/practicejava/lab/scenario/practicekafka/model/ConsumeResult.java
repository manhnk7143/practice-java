package com.dev.practicejava.lab.scenario.practicekafka.model;

import java.util.List;

public record ConsumeResult(
        int count,
        List<ConsumedMessage> messages
) {

    public record ConsumedMessage(
            int partition,
            long offset,
            String key,
            String value,
            long timestamp
    ) {
    }
}
