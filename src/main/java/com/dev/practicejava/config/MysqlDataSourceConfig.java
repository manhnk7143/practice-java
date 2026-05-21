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

/**
 * Cấu hình Spring Data JPA cho MySQL datasource.
 * <p>
 * FLOW HOÀN CHỈNH (config-time):
 *   HikariConfig
 *     → DataSource (HikariDataSource / connection pool)
 *     → LocalContainerEntityManagerFactoryBean  ←─ EntityManagerFactoryBuilder (vendor adapter + JPA props)
 *         → EntityManagerFactory (runtime object, lấy qua .getObject())
 *             → JpaTransactionManager
 * <p>
 * FLOW RUNTIME (mỗi request):
 *   @Transactional proxy
 *     → TransactionManager.begin()
 *         → HikariCP checkout connection
 *             → EntityManager.createQuery() / persist() / merge()
 *                 → Hibernate generate SQL
 *                     → commit / rollback
 *                         → HikariCP trả connection về pool
 * <p>
 * LƯU Ý KHI SINGLE DATASOURCE:
 *   - Thêm @Primary vào DataSource, EntityManagerFactoryBean, TransactionManager
 *     để Spring Boot auto-config và các component khác biết bean nào là mặc định.
 *   - Nếu chỉ có 1 DB thì có thể bỏ hết @Qualifier và dùng Spring Boot auto-config
 *     qua application.properties. Config thủ công chỉ cần thiết khi multi-datasource.
 */
@Configuration

// Kích hoạt AOP proxy cho @Transactional.
// Khi một method được annotate @Transactional, Spring sẽ wrap nó bằng proxy
// để tự động begin/commit/rollback transaction thông qua TransactionManager bên dưới.
@EnableTransactionManagement

// Yêu cầu Spring Data tự generate implementation cho các JpaRepository interface.
// entityManagerFactoryRef → chỉ định EntityManagerFactory nào được dùng để tạo EntityManager
// transactionManagerRef  → chỉ định TransactionManager nào xử lý @Transactional
// basePackages           → chỉ scan Repository interface trong package này
//                          (bắt buộc phải set khi dùng multi-datasource để tránh nhầm lẫn)
@EnableJpaRepositories(
        basePackages            = "com.dev.practicejava.repository.mysql",
        entityManagerFactoryRef = "mysqlEntityManagerFactory",
        transactionManagerRef   = "mysqlTransactionManager"
)
public class MysqlDataSourceConfig {

    // =========================================================================
    // BƯỚC 1 — DataSource (Connection Pool)
    // =========================================================================

    /**
     * Tạo HikariCP connection pool cho MySQL.
     * <p>
     * HikariConfig: POJO thuần chứa toàn bộ thông số pool.
     * HikariDataSource: nhận config trên và khởi tạo pool thực sự.
     * <p>
     * Pool KHÔNG tạo connection ngay lập tức — connection chỉ được checkout
     * khi một transaction bắt đầu và trả về pool sau khi commit/rollback.
     *
     * @Primary: đánh dấu đây là DataSource mặc định.
     * Cần thiết khi có nhiều DataSource để Spring Boot biết dùng cái nào
     * cho các component không chỉ định @Qualifier rõ ràng.
     */
    @Bean
    @Primary
    public DataSource mysqlDataSource() {
        HikariConfig config = new HikariConfig();

        // Driver class — HikariCP sẽ load driver này qua reflection
        config.setDriverClassName("com.mysql.cj.jdbc.Driver");

        // JDBC URL, username, password — lấy từ EnvConfig hoặc @Value / @ConfigurationProperties
        config.setJdbcUrl("jdbc:mysql://localhost:3306/test");
        config.setUsername("root");
        config.setPassword("admin");

        // Pool identity — hiển thị trong log và JMX metrics
        config.setPoolName("HikariPool-MySQL");

        // Câu query dùng để kiểm tra connection còn sống không trước khi checkout.
        // Với MySQL/PostgreSQL thường dùng "SELECT 1".
        // Một số driver hiện đại tự implement isValid() nên không cần set cái này.
        config.setConnectionTestQuery("SELECT 1");

        // Thời gian tối đa (ms) chờ lấy connection từ pool trước khi ném SQLException.
        // Mặc định 30_000ms. Nên set thấp hơn timeout của upstream (API gateway, load balancer).
        config.setConnectionTimeout(10000L);

        // Số connection tối đa trong pool.
        // Công thức tham khảo: connections = (core_count * 2) + effective_spindle_count
        config.setMaximumPoolSize(10);

        // Số connection tối thiểu HikariCP duy trì khi pool idle.
        // Khuyến nghị của HikariCP: set bằng maximumPoolSize để tránh overhead tạo/đóng connection.
        config.setMinimumIdle(10);

        // Thời gian tối đa một connection có thể idle trước khi HikariCP tự động keepalive hoặc recycle nó. Giúp tránh bị DB server đóng connection do idle timeout.
        config.setKeepaliveTime(TimeUnit.MINUTES.toMillis(10));

        config.setIdleTimeout(TimeUnit.MINUTES.toMillis(10));

        // Thời gian tối đa một connection tồn tại trước khi bị HikariCP tự động đóng và thay thế bằng connection mới. Giúp tránh connection bị DB server đóng đột ngột do max lifetime của DB server (thường 30 phút).
        config.setMaxLifetime(TimeUnit.MINUTES.toMillis(30));



        return new HikariDataSource(config);
    }

    // =========================================================================
    // BƯỚC 2 — EntityManagerFactoryBuilder (JPA Vendor Adapter + Properties)
    // =========================================================================

    /**
     * Tạo builder dùng để xây dựng LocalContainerEntityManagerFactoryBean.
     * <p>
     * Builder này KHÔNG inject DataSource — nó chỉ hold:
     *   - JpaVendorAdapter: nói với Spring "tao dùng Hibernate làm JPA provider"
     *   - jpaPropertiesFactory: function trả về Hibernate-specific properties
     * <p>
     * Tách bean này ra riêng giúp dễ override hoặc tái sử dụng khi có multi-datasource.
     * <p>
     * THAY ĐỔI BOOT 4.x:
     *   Constructor cũ (Boot 3.x): EntityManagerFactoryBuilder(vendorAdapter, Map<String,String>, null)
     *   Constructor mới (Boot 4.x): EntityManagerFactoryBuilder(vendorAdapter, Function<DataSource, Map<String,?>>, null, null)
     *   Package cũ: org.springframework.boot.orm.jpa.EntityManagerFactoryBuilder
     *   Package mới: org.springframework.boot.jpa.EntityManagerFactoryBuilder
     */
    @Bean
    public EntityManagerFactoryBuilder mysqlEntityManagerFactoryBuilder() {

        // HibernateJpaVendorAdapter là bridge giữa Spring JPA abstraction và Hibernate.
        // Nó cũng expose một số shortcut config (showSql, generateDdl, database platform).
        HibernateJpaVendorAdapter vendorAdapter = new HibernateJpaVendorAdapter();

        // Không log SQL ra console trong production — dùng logging framework thay thế.
        vendorAdapter.setShowSql(false);

        // generateDdl = true → Hibernate tự tạo/update schema theo @Entity khi startup.
        // Trong production nên set false và dùng Flyway/Liquibase thay thế.
        vendorAdapter.setGenerateDdl(true);

        // Boot 4.x: tham số thứ 2 đổi từ Map<String, String> sang Function<DataSource, Map<String, ?>>
        // DataSource được pass vào function nhưng thường không cần dùng —
        // chỉ hữu ích khi muốn set properties khác nhau tuỳ theo datasource (multi-datasource nâng cao).
        Function<DataSource, Map<String, ?>> jpaPropertiesFactory = dataSource -> {
            Map<String, Object> props = new HashMap<>();

            // DDL strategy: none | validate | update | create | create-drop
            // "update"   → Hibernate so sánh schema hiện tại với @Entity và ALTER TABLE nếu cần.
            // "validate" → chỉ kiểm tra schema khớp @Entity, không tự sửa — an toàn cho production.
            props.put("hibernate.hbm2ddl.auto", "update");

            // Format SQL trong log cho dễ đọc (chỉ có tác dụng khi showSql = true hoặc logging bật)
            props.put("hibernate.format_sql", "true");

            // Ghi tên parameter thay vì "?" trong log — hữu ích khi debug
            // props.put("hibernate.show_sql", "true");
            // props.put("hibernate.use_sql_comments", "true");

            return props;
        };

        // Tham số cuối (null, null): persistenceUnitManager và persistenceUnitRootLocation
        // — để null là đủ cho single datasource thông thường.
        return new EntityManagerFactoryBuilder(vendorAdapter, jpaPropertiesFactory, null, null);
    }

    // =========================================================================
    // BƯỚC 3 — LocalContainerEntityManagerFactoryBean (JPA core)
    // =========================================================================

    /**
     * Bean trung tâm của toàn bộ JPA config.
     * <p>
     * LocalContainerEntityManagerFactoryBean là FactoryBean — khi Spring gọi .getObject()
     * nó trả về EntityManagerFactory (Hibernate SessionFactory).
     * <p>
     * EntityManagerFactory là object nặng, khởi tạo 1 lần duy nhất lúc context startup:
     *   - Parse toàn bộ @Entity trong packages được chỉ định
     *   - Build Hibernate metamodel
     *   - (nếu generateDdl = true) execute DDL lên DB
     * <p>
     * Tên bean "mysqlEntityManagerFactory" phải khớp với entityManagerFactoryRef
     * trong @EnableJpaRepositories bên trên.
     *
     * @Qualifier("mysqlDataSource") → inject đúng DataSource bean khi có multi-datasource.
     */
    @Bean
    @Primary
    public LocalContainerEntityManagerFactoryBean mysqlEntityManagerFactory(
            @Qualifier("mysqlDataSource") DataSource mysqlDataSource) {

        return mysqlEntityManagerFactoryBuilder()
                // Bind DataSource (connection pool) vào EntityManagerFactory
                .dataSource(mysqlDataSource)
                // Chỉ scan @Entity trong package này — không quét toàn bộ classpath
                .packages("com.dev.practicejava.entity.mysql")
                // persistenceUnit name — dùng để phân biệt khi có multi-datasource
                .persistenceUnit("mysql")
                .build();
    }

    // =========================================================================
    // BƯỚC 4 — JpaTransactionManager (Transaction Management)
    // =========================================================================

    /**
     * TransactionManager chịu trách nhiệm điều phối transaction lifecycle:
     *   begin → (EntityManager operations) → commit | rollback
     *
     * @Transactional trên method sẽ được AOP proxy interceptor gọi
     * TransactionManager.getTransaction() trước khi method execute,
     * và commit() / rollback() sau khi method return / throw exception.
     * <p>
     * JpaTransactionManager nhận EntityManagerFactory (lấy qua .getObject())
     * để biết nó quản lý transaction cho persistence unit nào.
     * <p>
     * Objects.requireNonNull → fail-fast rõ ràng nếu factory bean chưa sẵn sàng,
     * thay vì để NullPointerException âm thầm sau này.
     * <p>
     * Tên bean "mysqlTransactionManager" phải khớp với transactionManagerRef
     * trong @EnableJpaRepositories bên trên.
     */
    @Bean
    @Primary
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