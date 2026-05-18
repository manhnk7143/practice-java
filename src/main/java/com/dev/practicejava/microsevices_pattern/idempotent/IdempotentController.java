package com.dev.practicejava.microsevices_pattern.idempotent;

import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/ms-pattern")
public class IdempotentController {

    public Object idempotentImpl() {

    }

}
