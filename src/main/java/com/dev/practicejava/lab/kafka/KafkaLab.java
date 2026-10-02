package com.dev.practicejava.lab.kafka;

import org.apache.kafka.clients.admin.AdminClientConfig;
import org.apache.kafka.clients.admin.NewTopic;
import org.apache.kafka.clients.consumer.ConsumerConfig;
import org.apache.kafka.clients.producer.ProducerConfig;
import org.apache.kafka.common.serialization.StringDeserializer;
import org.apache.kafka.common.serialization.StringSerializer;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;
import org.springframework.kafka.config.TopicBuilder;
import org.springframework.kafka.core.ConsumerFactory;
import org.springframework.kafka.core.DefaultKafkaConsumerFactory;
import org.springframework.kafka.core.DefaultKafkaProducerFactory;
import org.springframework.kafka.core.KafkaAdmin;
import org.springframework.kafka.core.KafkaTemplate;
import org.springframework.kafka.core.ProducerFactory;

import java.util.HashMap;
import java.util.Map;

@Configuration
@Profile("kafka")
@ComponentScan
public class KafkaLab {

    public static final String PRACTICE_TOPIC = "practice-topic";
    private static final int PRACTICE_TOPIC_PARTITIONS = 3;

    @Value("${lab.kafka.bootstrap-servers}")
    private String bootstrapServers;

    // ==================== PRODUCER ====================

    @Bean
    public ProducerFactory<String, String> producerFactory() {
        Map<String, Object> props = new HashMap<>();
        props.put(ProducerConfig.BOOTSTRAP_SERVERS_CONFIG, bootstrapServers);
        props.put(ProducerConfig.KEY_SERIALIZER_CLASS_CONFIG, StringSerializer.class);   // bắt buộc, không có mặc định
        props.put(ProducerConfig.VALUE_SERIALIZER_CLASS_CONFIG, StringSerializer.class); // bắt buộc, không có mặc định
        props.put(ProducerConfig.ACKS_CONFIG, "all");                // mặc định Kafka 4.x: all
        props.put(ProducerConfig.ENABLE_IDEMPOTENCE_CONFIG, true);   // mặc định Kafka 4.x: true
        return new DefaultKafkaProducerFactory<>(props);
    }

    @Bean
    public KafkaTemplate<String, String> kafkaTemplate(ProducerFactory<String, String> producerFactory) {
        return new KafkaTemplate<>(producerFactory);
    }

    // ==================== CONSUMER ====================

    @Bean
    public ConsumerFactory<String, String> consumerFactory(@Value("${spring.application.name}") String appName) {
        Map<String, Object> props = new HashMap<>();
        props.put(ConsumerConfig.BOOTSTRAP_SERVERS_CONFIG, bootstrapServers);
        props.put(ConsumerConfig.GROUP_ID_CONFIG, appName + "-group");                      // bắt buộc khi subscribe topic; mặc định: null
        props.put(ConsumerConfig.KEY_DESERIALIZER_CLASS_CONFIG, StringDeserializer.class);   // bắt buộc, không có mặc định
        props.put(ConsumerConfig.VALUE_DESERIALIZER_CLASS_CONFIG, StringDeserializer.class); // bắt buộc, không có mặc định
        props.put(ConsumerConfig.AUTO_OFFSET_RESET_CONFIG, "earliest");  // mặc định: latest -> group mới bỏ qua message cũ
        props.put(ConsumerConfig.ENABLE_AUTO_COMMIT_CONFIG, false);      // mặc định: true -> commit theo thời gian, không theo việc xử lý xong
        props.put(ConsumerConfig.MAX_POLL_RECORDS_CONFIG, 500);          // mặc định: 500 - trần số record mỗi lần poll()
        props.put(ConsumerConfig.MAX_POLL_INTERVAL_MS_CONFIG, 300_000);  // mặc định: 300000 - quá hạn không poll() -> bị coi là chết -> rebalance
        return new DefaultKafkaConsumerFactory<>(props);
    }

    // ==================== TOPIC ====================

    @Bean
    public KafkaAdmin kafkaAdmin() {
        return new KafkaAdmin(Map.of(AdminClientConfig.BOOTSTRAP_SERVERS_CONFIG, bootstrapServers));
    }

    @Bean
    public NewTopic practiceTopic() {
        return TopicBuilder.name(PRACTICE_TOPIC)
                .partitions(PRACTICE_TOPIC_PARTITIONS)
                .replicas(1)
                .build();
    }
}
