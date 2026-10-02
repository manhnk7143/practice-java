package com.dev.practicejava.lab.scenario.idempotency;

import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

@Configuration
@Profile("idempotency")
@ComponentScan
public class IdempotencyLab {
}
