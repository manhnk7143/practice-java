package com.dev.practicejava.lab.postgres;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.jpa.EntityManagerFactoryBuilder;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Primary;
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
@Profile("postgres")
@ComponentScan
@EnableTransactionManagement
@EnableJpaRepositories(
        basePackages            = "com.dev.practicejava.lab.postgres.repository",
        entityManagerFactoryRef = "postgresEntityManagerFactory",
        transactionManagerRef   = "postgresTransactionManager"
)
public class PostgresLab {

    @Bean
    @Primary
    public DataSource postgresDataSource(@Value("${lab.postgres.url}") String url,
                                         @Value("${lab.postgres.username}") String username,
                                         @Value("${lab.postgres.password}") String password) {
        HikariConfig config = new HikariConfig();
        config.setDriverClassName("org.postgresql.Driver");
        config.setJdbcUrl(url);
        config.setUsername(username);
        config.setPassword(password);
        config.setPoolName("HikariPool-PostgreSQL");
        config.setConnectionTestQuery("SELECT 1");
        config.setConnectionTimeout(10_000L);
        config.setMaximumPoolSize(10);
        config.setMinimumIdle(10);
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
                .packages("com.dev.practicejava.lab.postgres.entity")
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
