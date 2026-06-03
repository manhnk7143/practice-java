package com.dev.practicejava.config;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.jpa.EntityManagerFactoryBuilder;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Primary;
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
@EnableTransactionManagement
@EnableJpaRepositories(
        basePackages            = "com.dev.practicejava.repository.postgres",
        entityManagerFactoryRef = "postgresEntityManagerFactory",
        transactionManagerRef   = "postgresTransactionManager"
)
public class PostgresDataSourceConfig {

    @Bean
    @Primary
    public DataSource postgresDataSource() {
        HikariConfig config = new HikariConfig();
        config.setDriverClassName("org.postgresql.Driver");
        config.setJdbcUrl("jdbc:postgresql://localhost:15432/test");
        config.setUsername("postgres");
        config.setPassword("admin");
        config.setPoolName("HikariPool-PostgreSQL");
        config.setConnectionTestQuery("SELECT 1");
        config.setConnectionTimeout(10_000L);
        config.setMaximumPoolSize(200);
        config.setMinimumIdle(200);
        config.setKeepaliveTime(TimeUnit.MINUTES.toMillis(10));
        config.setIdleTimeout(TimeUnit.MINUTES.toMillis(10));
        config.setMaxLifetime(TimeUnit.MINUTES.toMillis(30));
        return new HikariDataSource(config);
    }

    @Bean
    public EntityManagerFactoryBuilder postgresEntityManagerFactoryBuilder() {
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
    @Primary
    public LocalContainerEntityManagerFactoryBean postgresEntityManagerFactory(
            @Qualifier("postgresDataSource") DataSource postgresDataSource) {

        return postgresEntityManagerFactoryBuilder()
                .dataSource(postgresDataSource)
                .packages("com.dev.practicejava.entity.postgres")
                .persistenceUnit("postgres")
                .build();
    }

    @Bean
    public PlatformTransactionManager postgresTransactionManager(
            @Qualifier("postgresEntityManagerFactory") LocalContainerEntityManagerFactoryBean postgresEntityManagerFactory) {

        return new JpaTransactionManager(
                Objects.requireNonNull(
                        postgresEntityManagerFactory.getObject(),
                        "postgresEntityManagerFactory.getObject() trả về null — kiểm tra lại cấu hình JPA"
                )
        );
    }
}
