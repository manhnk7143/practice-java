package com.dev.practicejava.lab.mysql;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.jpa.EntityManagerFactoryBuilder;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;
import org.springframework.data.jpa.repository.config.EnableJpaRepositories;
import org.springframework.orm.jpa.JpaTransactionManager;
import org.springframework.orm.jpa.LocalContainerEntityManagerFactoryBean;
import org.springframework.orm.jpa.vendor.HibernateJpaVendorAdapter;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.annotation.EnableTransactionManagement;

import javax.sql.DataSource;
import java.util.HashMap;
import java.util.Map;
import java.util.Objects;
import java.util.concurrent.TimeUnit;
import java.util.function.Function;

@Configuration
@Profile("mysql")
@ComponentScan
@EnableTransactionManagement
@EnableJpaRepositories(
        basePackages            = "com.dev.practicejava.lab.mysql.repository",
        entityManagerFactoryRef = "mysqlEntityManagerFactory",
        transactionManagerRef   = "mysqlTransactionManager"
)
public class MysqlLab {

    @Bean
    public DataSource mysqlDataSource(@Value("${lab.mysql.url}") String url,
                                      @Value("${lab.mysql.username}") String username,
                                      @Value("${lab.mysql.password}") String password) {
        HikariConfig config = new HikariConfig();
        config.setDriverClassName("com.mysql.cj.jdbc.Driver");
        config.setJdbcUrl(url);
        config.setUsername(username);
        config.setPassword(password);
        config.setPoolName("HikariPool-MySQL");
        config.setConnectionTestQuery("SELECT 1");
        config.setConnectionTimeout(10000L);
        config.setMaximumPoolSize(10);
        config.setMinimumIdle(10); // HikariCP recommend không set giá trị cho minimumIdle => mặc định = maximumPoolSize
        config.setKeepaliveTime(TimeUnit.MINUTES.toMillis(10));
        config.setIdleTimeout(TimeUnit.MINUTES.toMillis(10));
        config.setMaxLifetime(TimeUnit.MINUTES.toMillis(30));
        return new HikariDataSource(config);
    }

    @Bean
    public EntityManagerFactoryBuilder mysqlEntityManagerFactoryBuilder() {
        HibernateJpaVendorAdapter vendorAdapter = new HibernateJpaVendorAdapter();
        vendorAdapter.setShowSql(false);
        vendorAdapter.setGenerateDdl(true);

        Function<DataSource, Map<String, ?>> jpaPropertiesFactory = dataSource -> {
            Map<String, Object> props = new HashMap<>();
            props.put("hibernate.hbm2ddl.auto", "update");
            props.put("hibernate.format_sql", "true");
            return props;
        };

        return new EntityManagerFactoryBuilder(vendorAdapter, jpaPropertiesFactory, null, null);
    }

    @Bean
    public LocalContainerEntityManagerFactoryBean mysqlEntityManagerFactory(
            @Qualifier("mysqlDataSource") DataSource mysqlDataSource) {

        return mysqlEntityManagerFactoryBuilder()
                .dataSource(mysqlDataSource)
                .packages("com.dev.practicejava.lab.mysql.entity")
                .persistenceUnit("mysql")
                .build();
    }

    @Bean
    public PlatformTransactionManager mysqlTransactionManager(
            @Qualifier("mysqlEntityManagerFactory") LocalContainerEntityManagerFactoryBean mysqlEntityManagerFactory) {

        return new JpaTransactionManager(
                Objects.requireNonNull(
                        mysqlEntityManagerFactory.getObject(),
                        "mysqlEntityManagerFactory.getObject() trả về null — kiểm tra lại cấu hình JPA"
                )
        );
    }
}
