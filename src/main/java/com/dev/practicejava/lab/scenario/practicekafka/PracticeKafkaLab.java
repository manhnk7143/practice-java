package com.dev.practicejava.lab.scenario.practicekafka;

import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

@Configuration
@Profile("practice-kafka")
@ComponentScan
public class PracticeKafkaLab {
}
