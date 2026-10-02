package com.dev.practicejava.lab.zookeeper.leaderelection;

import com.dev.practicejava.lab.zookeeper.leaderelection.MyLeaderService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.Around;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.reflect.MethodSignature;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.lang.reflect.Method;

@Aspect
@Component
@Slf4j
@RequiredArgsConstructor
public class LeaderAspect {

    private final MyLeaderService leaderService;

    @Value("${spring.application.name}")
    private String appName;

    @Around("@within(com.dev.practicejava.lab.zookeeper.leaderelection.IsLeader) || " +
            "@annotation(com.dev.practicejava.lab.zookeeper.leaderelection.IsLeader)")
    public Object checkLeader(ProceedingJoinPoint joinPoint) throws Throwable {
        if (!leaderService.isLeader()) {
            MethodSignature signature = (MethodSignature) joinPoint.getSignature();
            Method method = signature.getMethod();

            IsLeader annotation = method.getAnnotation(IsLeader.class);
            if (annotation == null) {
                annotation = joinPoint.getTarget().getClass().getAnnotation(IsLeader.class);
            }

            String message = (annotation != null) ? annotation.message() : "Access Denied";
            log.warn("--- [ACCESS DENIED] --- Method: {} | Instance: {} | Reason: {}",
                    method.getName(), appName, message);

            return null;
        }

        return joinPoint.proceed();
    }
}