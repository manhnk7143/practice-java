package com.dev.practicejava.core.config.security;

import com.dev.practicejava.core.common.Constant;
import com.dev.practicejava.core.common.ResponseApi;
import com.dev.practicejava.core.common.enums.MessageEnum;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.extern.log4j.Log4j2;
import org.jspecify.annotations.NonNull;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.web.access.AccessDeniedHandler;
import tools.jackson.databind.ObjectMapper;

import java.io.IOException;

@Log4j2
public class ApiAccessDeniedHandler implements AccessDeniedHandler {

    @Override
    public void handle(@NonNull HttpServletRequest request, HttpServletResponse response,
                       AccessDeniedException accessDeniedException) throws IOException {
        log.error("Access Denied error: {}", accessDeniedException.getMessage());

        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        response.setStatus(HttpStatus.FORBIDDEN.value());

        ResponseApi<?> responseError = new ResponseApi<>();
        responseError.setStatus(Constant.ERROR);
        responseError.setMessage(HttpStatus.FORBIDDEN.getReasonPhrase());
        responseError.setCode(MessageEnum.ERR_APPLICATION.getCode());
        
        new ObjectMapper().writeValue(response.getOutputStream(), responseError);
    }

}
