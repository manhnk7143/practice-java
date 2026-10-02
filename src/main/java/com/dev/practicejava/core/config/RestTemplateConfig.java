package com.dev.practicejava.core.config;

import org.apache.hc.client5.http.classic.HttpClient;
import org.apache.hc.client5.http.config.ConnectionConfig;
import org.apache.hc.client5.http.config.RequestConfig;
import org.apache.hc.client5.http.impl.classic.HttpClients;
import org.apache.hc.client5.http.impl.io.PoolingHttpClientConnectionManager;
import org.apache.hc.core5.util.Timeout;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.client.HttpComponentsClientHttpRequestFactory;
import org.springframework.web.client.RestTemplate;

import java.time.Duration;

@Configuration
public class RestTemplateConfig {

    @Bean
    public RestTemplate restTemplate() {
        // 1. Cấu hình Connection Pool (Giống như rổ chứa các kết nối dùng lại)
        PoolingHttpClientConnectionManager connectionManager = new PoolingHttpClientConnectionManager();
        connectionManager.setMaxTotal(200);           // Tổng số kết nối tối đa
        connectionManager.setDefaultMaxPerRoute(50); // Số kết nối tối đa cho mỗi Host cụ thể

        // Cấu hình Connection Timeout
        ConnectionConfig connectionConfig = ConnectionConfig.custom()
                .setConnectTimeout(Timeout.ofMilliseconds(3000)) // Thời gian chờ để thiết lập kết nối với Server
                .setSocketTimeout(Timeout.ofMilliseconds(5000))  // Thời gian chờ dữ liệu trả về từ Server
                .build();
        connectionManager.setDefaultConnectionConfig(connectionConfig);

        // 2. Cấu hình Request Timeout
        RequestConfig requestConfig = RequestConfig.custom()
                .setConnectionRequestTimeout(Timeout.ofMilliseconds(2000)) // Thời gian chờ để lấy kết nối từ Pool
                .setResponseTimeout(Timeout.ofMilliseconds(5000)) // Thời gian chờ response
                .build();

        // 3. Tạo HttpClient với Connection Manager và Request Config
        HttpClient httpClient = HttpClients.custom()
                .setConnectionManager(connectionManager)
                .setDefaultRequestConfig(requestConfig)
                .build();

        // 4. Tạo RestTemplate với HttpClient
        HttpComponentsClientHttpRequestFactory factory = new HttpComponentsClientHttpRequestFactory(httpClient);
        factory.setConnectionRequestTimeout(Duration.ofMillis(2000));

        return new RestTemplate(factory);
    }

}
