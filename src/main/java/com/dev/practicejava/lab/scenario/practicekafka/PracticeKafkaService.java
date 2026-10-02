package com.dev.practicejava.lab.scenario.practicekafka;

import com.dev.practicejava.lab.scenario.practicekafka.model.ConsumeResult;
import com.dev.practicejava.lab.scenario.practicekafka.model.ConsumeResult.ConsumedMessage;
import com.dev.practicejava.lab.scenario.practicekafka.model.ProduceRequest;
import com.dev.practicejava.lab.scenario.practicekafka.model.ProduceResult;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.apache.kafka.clients.consumer.Consumer;
import org.apache.kafka.clients.consumer.ConsumerConfig;
import org.apache.kafka.clients.consumer.ConsumerRecords;
import org.apache.kafka.clients.producer.RecordMetadata;
import org.springframework.kafka.core.ConsumerFactory;
import org.springframework.kafka.core.KafkaTemplate;
import org.springframework.kafka.support.SendResult;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import java.util.Properties;
import java.util.concurrent.CompletableFuture;

import static com.dev.practicejava.lab.kafka.KafkaLab.PRACTICE_TOPIC;

@Log4j2
@Service
@RequiredArgsConstructor
public class PracticeKafkaService {

    private static final Duration POLL_TIMEOUT = Duration.ofMillis(500);

    private final KafkaTemplate<String, String> kafkaTemplate;
    private final ConsumerFactory<String, String> consumerFactory;

    public List<ProduceResult> produce(ProduceRequest request) {
        List<CompletableFuture<SendResult<String, String>>> futures = new ArrayList<>();
        for (int i = 1; i <= request.count(); i++) {
            futures.add(kafkaTemplate.send(PRACTICE_TOPIC, request.key(), "producer-" + i));
        }

        List<ProduceResult> results = new ArrayList<>();
        for (CompletableFuture<SendResult<String, String>> future : futures) {
            SendResult<String, String> sendResult = future.join();
            RecordMetadata metadata = sendResult.getRecordMetadata();
            results.add(new ProduceResult(metadata.topic(), metadata.partition(), metadata.offset(),
                    sendResult.getProducerRecord().key(), sendResult.getProducerRecord().value()));
        }

        log.info("Produced {} message(s) with key={}", results.size(), request.key());
        return results;
    }

    /**
     * Mỗi lần gọi: tạo consumer mới -> join group -> poll() 1 lô (tối đa maxRecords) -> commitSync -> close.
     * Lần đầu join group mới có thể mất vài giây (group.initial.rebalance.delay.ms của broker, mặc định 3000).
     */
    public ConsumeResult consume(int maxRecords, long timeoutMs) {
        Properties overrides = new Properties();
        overrides.put(ConsumerConfig.MAX_POLL_RECORDS_CONFIG, String.valueOf(maxRecords));

        try (Consumer<String, String> consumer = consumerFactory.createConsumer(null, null, null, overrides)) {
            consumer.subscribe(List.of(PRACTICE_TOPIC));

            long deadline = System.currentTimeMillis() + timeoutMs;
            ConsumerRecords<String, String> records = ConsumerRecords.empty();
            while (records.isEmpty() && System.currentTimeMillis() < deadline) {
                records = consumer.poll(POLL_TIMEOUT);
            }

            List<ConsumedMessage> messages = new ArrayList<>();
            records.forEach(r -> messages.add(new ConsumedMessage(r.partition(), r.offset(), r.key(), r.value(), r.timestamp())));

            if (!records.isEmpty()) {
                consumer.commitSync();
            }

            log.info("Consumed {} message(s), committed={}", messages.size(), !records.isEmpty());
            return new ConsumeResult(messages.size(), messages);
        }
    }
}
