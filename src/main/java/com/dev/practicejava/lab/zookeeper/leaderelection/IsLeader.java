package com.dev.practicejava.lab.zookeeper.leaderelection;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

@Target({ElementType.METHOD, ElementType.TYPE})
@Retention(RetentionPolicy.RUNTIME)
public @interface IsLeader {

    String message() default "Chỉ Leader mới có quyền thực thi tác vụ này.";

}
