package com.dev.practicejava.lab.resilience;

import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

@Configuration
@Profile("resilience")
@ComponentScan
public class ResilienceLab {
}
